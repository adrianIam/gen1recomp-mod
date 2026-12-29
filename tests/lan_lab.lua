-- Standalone, deterministic test. No OS sockets or game assets.
local T=dofile("book_battlers/lan_turn.lua")
local Pair=dofile("book_battlers/lan_pair.lua")
local Lab=dofile("book_battlers/lan_lab.lua")(T,Pair)
local roll=dofile("book_battlers/questions.lua").random(4321)
local reverse={host="guest",guest="host",tie="tie",none="none"}
for _,c in ipairs(T.cases) do
  assert(T.order(c[1],c[2])==c[3] and T.order(c[2],c[1])==reverse[c[3]])
end
local function first(speed,used,limit)
  return {grade="first",speed=speed,used=used,limit=limit,priority=0}
end
assert(T.order(first(80,5000,10000),first(100,10000,10000))=="tie")
assert(T.order(first(80,4999,10000),first(100,10000,10000))=="host")
assert(T.order(first(80,5001,10000),first(100,10000,10000))=="guest")
local now,devices=0,{}
local function clock() return now end
local drop,duplicate={},{}
local socket={}
function socket.udp()
  local u={ip="192.168.1."..(#devices+1),inbox={}}
  devices[#devices+1]=u
  function u:settimeout(t) assert(t==0);return 1 end
  function u:setoption(k,v) assert(k=="broadcast" and v);return 1 end
  function u:setsockname(_,p) self.port=p==0 and 32100 or p;return 1 end
  function u:close() self.closed=true end
  function u:receivefrom()
    local m=table.remove(self.inbox,1)
    if m then return m[1],m[2],m[3] end
    return nil,"timeout"
  end
  function u:sendto(data,ip,port)
    assert(not self.closed and #data<=120)
    local op=data:match("^PQL2 (%a+)")
    if ip=="255.255.255.255" then assert(data=="PQL2 find") end
    if drop[op] then drop[op]=nil;return 1 end
    for _,dest in ipairs(devices) do
      if not dest.closed and dest.port==port and (ip==dest.ip or ip=="255.255.255.255") then
        local n=duplicate[op] and 2 or 1
        for _=1,n do table.insert(dest.inbox,{data,self.ip,self.port}) end
      end
    end
    return 1
  end
  return u
end
local function open(host)
  return assert(Lab.open(host,{roll=roll,clock=clock,socket=socket}))
end
local host,guest=open(true),open(false)
local function tick(n)
  for _=1,n do guest:update();host:update();now=now+0.1 end
end
drop.find=true
tick(15)
assert(#guest.rooms==1 and guest.rooms[1].id==host.room)
drop.join,drop.result,drop.case,drop.done,drop.ack=true,true,true,true,true
duplicate.case,duplicate.result,duplicate.join=true,true,true
guest:join(guest.rooms[1],host.pin)
tick(10)
assert(host.joined==1 and host.verified==0)
local tag=host.room.." "..guest.attempt
local function inject(message,ip)
  table.insert(host.udp.inbox,{message,ip or guest.udp.ip,guest.udp.port})
end
inject("PQL2 ack "..tag)
inject("PQL2 result "..tag.." 8 "..T.cases[8][2].wire.." tie")
inject("PQL2 result "..tag.." 1 "..T.cases[1][2].wire.." guest")
inject("PQL2 leave "..tag,"192.168.1.77")
inject("PQL2 leave "..host.room.." 000000")
inject("PQL2 leave "..tag..string.rep(" ",121))
inject("PQL2 join "..host.room.." 222222 "..host.pin,"203.0.113.55")
host:update()
assert(host.joined==1 and host.verified==0)
tick(100)
assert(guest.mode=="pass" and host.verified==1 and not guest.pin)
assert(not next(drop))
now=now+5
host:update()
assert(host.stale==1 and host.verified==0)
tick(5)
assert(host.verified==1 and not guest.quiet)
-- Loss, duplication, bogus requests, conflicting commits, mismatch and
-- cancellation use the same socket as the room heartbeats.
local left=host:play()
tick(4)
local right=guest:play()
drop.play,drop.pair,duplicate.play,duplicate.pair=true,true,true,true
tick(20)
assert(left.side==1 and right.side==2 and left.id==right.id and not next(drop))
local head="PQL2 play "..tag.." 1 "
local function submit(body,ip) inject(head..body,ip) end
local valid="1 1 1,right,0,100,5000 -"
submit(valid,"192.168.1.77")
submit("1 2 1,right,0,100,5000 -")
submit("2 1 1,right,0,100,5000 -")
for _,bad in ipairs({"2,right,0,100,5000","1,right,1,100,5000","1,right,0,100,30000",
    "1,right,0,5000,5000","1,timeout,0,4999,5000","1,wrong,0,5001,5000",
    "1,wrong,0,0000000,5000","1,other,0,0,5000","1,wrong,0,-1,5000"}) do
  submit("1 1 "..bad.." -")
end
left:commit("right",6000)
tick(10)
assert(not left.pending and not right.pending)
drop.play,drop.pair=true,true
right:commit("wrong",400)
tick(25)
assert(left.inputs and right.inputs and not next(drop))
submit(valid)
left.hash,right.hash="0123456789abcdef","1123456789abcdef"
tick(15)
assert(left.inputs[2].grade=="wrong" and right.inputs[2].grade=="wrong")
assert(left.error=="State mismatch" and right.error=="State mismatch")
host:cancel();guest:cancel()
drop.play,drop.pair=true,true
tick(20)
assert(not host.pair and not guest.pair and host.verified==1)
submit("ready")
tick(4)
assert(not host.waiting)
host:play();tick(5);guest:play();tick(10)
assert(host.pair.id==2 and guest.pair.id==2)
submit("stop")
submit(valid)
tick(5)
assert(not host.pair.error and not host.pair.pending)
now=now+61
host:update()
guest:update()
assert(host.joined==0 and guest.error=="Connection lost" and host.pair.error=="Partner left")
host:close();guest:close()
-- Old discovery replies expire. A normal host exit also closes a verified test.
host,guest=open(true),open(false)
tick(16);assert(#guest.rooms==1)
host:close();tick(60);assert(#guest.rooms==0)
host=open(true);tick(16)
guest:join(guest.rooms[1],host.pin);tick(40)
assert(host.verified==1)
host:close();guest:update();assert(guest.error=="Host closed room")
guest:close()
-- A brief pause keeps the original sockets alive. At the boundary, buffered
-- heartbeats are too late on both sides. Use a clock with exact timestamps.
for _,gap in ipairs({59.9,60,60.1}) do
  now=0
  host,guest=open(true),open(false)
  guest:update();host:update();guest:update()
  guest:join(guest.rooms[1],host.pin)
  for _=1,15 do guest:update();host:update() end
  assert(host.verified==1 and guest.mode=="pass")
  local token=host.room.." "..guest.attempt
  local sender=guest.udp
  local oldJoin="PQL2 join "..token.." "..host.pin
  now=gap
  inject("PQL2 ack "..token)
  table.insert(guest.udp.inbox,{"PQL2 done "..token,host.udp.ip,host.udp.port})
  host:update();guest:update()
  if gap<60 then
    assert(host.verified==1 and not guest.error and not guest.quiet)
  else
    assert(host.joined==0 and guest.error=="Connection lost")
  end
  guest:close();host:update()
  table.insert(host.udp.inbox,{oldJoin,sender.ip,sender.port})
  host:update()
  assert(host.joined==0)
  host:close()
end
assert(not Lab.open(true,{socket={}}))
print("LAN lab passed: order, PIN privacy on discovery, retries, duplicates, stale messages and cleanup")

-- Exercise the actual controls and text on both screens without a game save.
local oldSocket,oldLove=package.loaded.socket,love
local lines={}
local function noop() end
local font={getWidth=function(_,s) return #s*6 end,setFilter=noop}
love={timer={getTime=clock},graphics={
  newFont=function() return font end,setFont=noop,setColor=noop,push=noop,pop=noop,
  rectangle=function(_,x,y,w,h) assert(x>=0 and y>=0 and x+w<=160 and y+h<=144) end,
  print=function(s,x,y)
    assert(x>=0 and y>=0 and x+font:getWidth(s)<=160 and y+10<=144,s)
    assert(not s:match("[^.]%.%.$"),s)
    lines[#lines+1]=s
  end
}}
local registered
local mod={content={screens={register=function(_,_,obj) registered=obj end}}}
local view=dofile("book_battlers/view.lua")
dofile("book_battlers/lan_screen.lua")(mod,view,Lab,T,dofile("book_battlers/questions.lua").random)
local function screen()
  local key,closed
  local game={input={wasPressed=function(_,k) return k==key end},
              stack={pop=function() closed=true end}}
  local s=registered.new(game)
  return function(button)
    key=button
    s:update()
    if closed then s:exit(); return "closed" end
    lines={}
    s:draw()
    return table.concat(lines,"|")
  end
end
package.loaded.socket={}
local unready=screen()
assert(unready("a"):find("No UDP support"))
unready("b")
assert(unready("b")=="closed")
package.loaded.socket=socket
local h,g=screen(),screen()
assert(h():find(">|Host a test|Join a test",1,true))
assert(g("down"):find("Host a test|>|Join a test",1,true))
g("a")
assert(g("b"):find(">|Join a test",1,true))
local info=h("a")
local room,pin=info:match("ROOM (%d+)|PIN (%d+)")
assert(room and #pin==4,info)
local function selectRoom()
  g("a")
  assert(g():find("Searching"))
  h()
  assert(g():find(">|ROOM "..room,1,true))
  assert(g("a"):find("Enter the host PIN|[0]|0|0|0",1,true))
  assert(g("right"):find("0|[0]|0|0",1,true))
  assert(g("right"):find("0|0|[0]|0",1,true))
  assert(g("right"):find("0|0|0|[0]",1,true))
  assert(g("b"):find(">|ROOM "..room,1,true))
  assert(g("a"):find("[0]|0|0|0",1,true))
end
selectRoom()
g("a");g();h()
assert(g():find("Wrong PIN") and h():find("Players 1 / 8"))
g("b")
selectRoom()
for d in pin:gmatch("%d") do
  for _=1,tonumber(d) do g("up") end
  g("right")
end
g("a")
for _=1,25 do now=now+.1;g();h() end
assert(h():find("Players 2 / 8") and h():find("Verified 1 / 1"))
assert(g():find("PASS 8/8 turns") and h():find("PASS 8/8 turns"))
h("b")
assert(g():find("Host closed room"))
g("b")
assert(g("b")=="closed" and h("b")=="closed")
for _,d in ipairs(devices) do assert(d.closed) end
package.loaded.socket,love=oldSocket,oldLove
print("LAN screens passed: unavailable UDP, discovery, wrong PIN, correct PIN, two PASS screens and exit")
