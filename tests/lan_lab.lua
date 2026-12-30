-- Standalone, deterministic test. No OS sockets or game assets.
local T=dofile("book_battlers/lan_turn.lua")
local Pair=dofile("book_battlers/lan_pair.lua")
local Lab=dofile("book_battlers/lan_lab.lua")(T,Pair,dofile("book_battlers/lan_roster.lua"),
  dofile("book_battlers/lan_presence.lua"),dofile("book_battlers/lan_invite.lua"),dofile("book_battlers/lan_exchange.lua"),
  dofile("book_battlers/lan_recovery.lua"),dofile("book_battlers/lan_handoff.lua"))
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
    assert(not self.closed and #data<=1200)
    local op=data:match("^PQL7 (%a+)")
    if ip=="255.255.255.255" then assert(data=="PQL7 find") end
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
inject("PQL7 ack "..tag)
inject("PQL7 result "..tag.." 8 "..T.cases[8][2].wire.." tie")
inject("PQL7 result "..tag.." 1 "..T.cases[1][2].wire.." guest")
inject("PQL7 leave "..tag,"192.168.1.77")
inject("PQL7 leave "..host.room.." 000000")
inject("PQL7 leave "..tag..string.rep(" ",121))
inject("PQL7 join "..host.room.." 222222 "..host.pin,"203.0.113.55")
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
assert(host.slot==1 and guest.slot==2)
assert(not host:play() and not guest:play())
inject("PQL7 play "..tag.." 1 ready")
tick(2)
assert(not host.waiting)
local function rosterMessage(rev,body,slot)
  return "PQL7 done "..tag.." "..(slot or 2).." "..rev.." "..body
end
local before=rosterMessage(host.revision,host.snapshot)
assert(host:setTimer(host.seat,30) and host:setTimer(host.slots[2],5))
drop.done=true
tick(2)
assert(not guest.slots[2].seconds)
tick(15)
assert(guest.slots[2].seconds==5 and guest.slots[1].seconds==30)
local rev=guest.revision
local function toGuest(body,ip)
  table.insert(guest.udp.inbox,{body,ip or host.udp.ip,host.udp.port})
end
local changed=host.snapshot:gsub("R05","R20")
toGuest(before)
toGuest(rosterMessage(rev,changed))
toGuest(rosterMessage(rev+1,host.snapshot:sub(4)))
toGuest(rosterMessage(rev+1,"R30P00"..string.rep("-00",6)))
toGuest(rosterMessage(rev+1,host.snapshot,3))
toGuest(rosterMessage(rev+1,changed),"192.168.1.200")
toGuest((rosterMessage(rev+1,changed):gsub(" "..guest.attempt.." "," 123456 ")))
inject("PQL7 timer "..tag.." 2 30")
tick(3)
assert(guest.revision==rev and guest.slots[2].seconds==5 and host.slots[2].seconds==5)
-- The field is independent of the timer snapshot. Neither a lost report
-- nor an out-of-order frame may change the roster or replay an old visit.
host:sample("FIX_TOWN",40,64,"right")
guest:sample("FIX_TOWN",80,96,"down")
drop.move,drop.field=true,true
tick(28)
assert(host.nearby[2].x==80 and guest.nearby[1].x==40 and not next(drop))
local previous=guest.fieldSeq
local function field(seq,revision,visit,poses)
  return "PQL7 field "..tag.." "..seq.." "..revision.." "..visit.." "..poses
end
local saved=field(previous,rev,guest.visit,"1028040R")
duplicate.move,duplicate.field=true,true
host:sample("FIX_TOWN",60,64,"up")
guest:sample("FIX_TOWN",120,96,"left")
tick(3)
assert(guest.fieldSeq>previous and guest.nearby[1].x==60 and host.nearby[2].x==120)
local seq=guest.fieldSeq
toGuest(saved)
for _,bad in ipairs({"1028040X","1028040R1028040R","3028040R","2028040R","A028040R","102804"}) do
  toGuest(field(seq+9,rev,guest.visit,bad))
end
toGuest(field(seq+9,rev+1,guest.visit,"-"))
toGuest(field(seq+9,rev,guest.visit,"-"),"192.168.1.200")
local move="PQL7 move "..tag.." "
inject(move.."1 1 FIX_TOWN 050060D")
inject(move.."999 1 ANOTHER_MAP 000000L")
inject(move.."999 1 FIX_TOWN 000000Z")
inject(move.."999 1 FIX_TOWN 000000L","192.168.1.200")
tick(1)
assert(guest.fieldSeq==seq and guest.nearby[1].x==60 and host.nearby[2].x==120)
local delayed=field(seq+20,rev,guest.visit,"1028040R")
guest:sample("FIX_ROUTE",30,30,"right")
toGuest(delayed)
tick(4)
assert(not next(guest.nearby) and not host.nearby[2])
guest:sample("FIX_TOWN",0,0,"down")
toGuest(delayed)
tick(4)
assert(guest.nearby[1].x==60 and host.nearby[2].x==0)
-- Lose only field traffic while both heartbeat paths keep working.
for _=1,45 do drop.move,drop.field=true,true;tick(1) end
assert(not guest.nearby and not host.nearby[2] and host.verified==1 and not guest.quiet)
drop.move,drop.field=nil,nil
tick(23)
assert(guest.nearby[1].x==60 and host.nearby[2].x==0)
guest:sample()
tick(3)
assert(not host.nearby[2])
assert(guest.revision==rev and guest.slots[2].seconds==5)
-- Invite commands carry a sequence and bind every vote to one offer.
-- Delayed packets must neither open an old request nor accept a new one.
drop.request,drop.notice=true,true
duplicate.request,duplicate.notice=true,true
assert(guest:invite(1,guest.revision,6,999999))
local sent="PQL7 request "..tag..guest.command
tick(24)
assert(not guest.command and host.invitation.phase=="offered" and not next(drop))
assert(guest.invitation.size==6 and host.invitation.cash==999999)
local oldId=host.invitation.id
assert(not host:play() and not guest:play())
assert(host:respond("decline"))
tick(3)
assert(guest.invitation.phase=="declined")
assert(guest:respond("back") and host:respond("back"))
tick(5)
assert(not guest.invitation and not host.invitation)
inject(sent)
tick(4)
assert(not guest.invitation and not host.invitation)
assert(host:invite(2,host.revision,0,0))
tick(5)
assert(guest.invitation.id~=oldId and guest.invitation.side==2)
local request="PQL7 request "..tag.." "..(guest.cmd+1).." "
inject(request.."accept "..guest.invitation.id,"192.168.1.125")
inject(request.."accept "..guest.invitation.id..string.rep(" ",121))
local bad="PQL7 notice "..tag.." "..(guest.note+1).." "..guest.cmd.." "
toGuest(bad..guest.invitation.id.." 2 1 0 0 swapped 1 2 1 0")
toGuest(bad.."idle","192.168.1.125")
tick(3)
assert(host.invitation.phase=="offered" and guest.invitation.phase=="offered")
-- Even with a current sequence a response to the previous ID is inert.
assert(guest:respond("accept"))
local accept=guest.command
guest.command=accept:gsub("accept %d+$","accept "..oldId)
tick(5)
assert(host.invitation.phase=="offered" and guest.invitation.phase=="offered")
assert(guest:respond("accept"))
tick(5)
assert(host.invitation.phase=="pick")
assert(host:respond("pick2") and guest:respond("pick1"))
tick(5)
assert(host.invitation.phase=="confirm" and guest.invitation.phase=="confirm")
assert(host:respond("pick1") and guest:respond("yes"))
tick(5)
assert(host.invitation.phase=="confirm" and guest.invitation.picks[1]==2)
assert(host:respond("cancel"))
tick(5)
assert(host.invitation.phase=="cancelled" and guest.invitation.phase=="cancelled")
assert(host:respond("back") and guest:respond("back"))
tick(5)
assert(not guest.invitation and not host.invitation)
local left=host:play()
tick(4)
local right=guest:play()
drop.play,drop.pair,duplicate.play,duplicate.pair=true,true,true,true
tick(20)
assert(left.side==1 and right.side==2 and left.id==right.id and not next(drop))
-- A stale or conflicting ask cannot rewrite a live timer on either end.
toGuest("PQL7 pair "..tag.." 1 1 1 2 ask 30000 20000")
host:setTimer(host.slots[2],20)
tick(4)
assert(guest.slots[2].seconds==20 and right.limits[2]==5000)
local head="PQL7 play "..tag.." 1 "
local function submit(body,ip) inject(head..body,ip) end
local valid="1 1 1,right,0,100,5000 -"
submit(valid,"192.168.1.77")
submit("1 2 1,right,0,100,5000 -")
submit("2 1 1,right,0,100,5000 -")
submit("1 1 1,right,0,100,20000 -")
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
assert(host.pair.id==2 and guest.pair.id==2 and guest.pair.limits[2]==20000)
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
  local oldJoin="PQL7 join "..token.." "..host.pin
  now=gap
  inject("PQL7 ack "..token)
  table.insert(guest.udp.inbox,{"PQL7 done "..token.." 2 "..host.revision.." "..host.snapshot,host.udp.ip,host.udp.port})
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
local callbacks={}
local function register(_,name,fn) callbacks[name]=fn end
local mod={events={on=register},hooks={wrap=register},content={screens={register=function(_,_,obj) registered=obj end}}}
local view=dofile("book_battlers/view.lua")
local sessions=dofile("book_battlers/lan_session.lua")(mod,dofile("book_battlers/lan_world.lua"))
local Lobby=dofile("book_battlers/lan_lobby.lua")
local Requests=dofile("book_battlers/lan_requests.lua")(dofile("book_battlers/lan_trade.lua"))
dofile("book_battlers/lan_screen.lua")(mod,view,Lab,dofile("book_battlers/questions.lua").random,nil,Lobby,sessions,Requests)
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
assert(h():find(">|Host a room|Join a room",1,true))
assert(g("down"):find("Host a room|>|Join a room",1,true))
g("a")
assert(g("b"):find(">|Join a room",1,true))
local info=h("a")
local room,pin=info:match("ROOM (%d+) PIN (%d+)")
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
assert(g():find("Wrong PIN") and h():find("Players 1/8"))
g("b")
selectRoom()
for d in pin:gmatch("%d") do
  for _=1,tonumber(d) do g("up") end
  g("right")
end
g("a")
for _=1,25 do now=now+.1;g();h() end
assert(h():find("Players 2/8") and h():find("Verified 1/1"))
assert(g():find("PASS 8/8") and h():find("PASS 8/8"))
assert(h():find(">|Players & timers",1,true))
assert(g():find("Host sets your timer"))
assert(g("a"):find(">|#2 You Pending|--",1,true))
assert(g("a"):find("Host controls timers"))
g("b")
assert(h("a"):find(">|#1 Host Pending|--",1,true))
assert(h("a"):find(">|< 10 seconds >",1,true))
assert(h("down"):find("< 1 second >"))
assert(h("b"):find(">|#1 Host Pending|--",1,true))
h("a")
assert(h("a"):find(">|#1 Host Ready|10s",1,true))
assert(h("down"):find(">|#2 Pending|--",1,true))
h("a")
for _=1,10 do h("up") end
assert(h():find("< 99 seconds >"))
assert(h("a"):find(">|#2 Ready|99s",1,true))
h("b")
assert(g():find("Your timer 99s"))
assert(h("up"):find(">|Leave room",1,true))
assert(h("a"):find(">|Stay in room",1,true))
assert(h("b"):find(">|Leave room",1,true))
h("a")
assert(h("down"):find(">|Leave room",1,true))
h("a")
assert(g():find("Players 1/8") and g():find("PIN"))
g("up");g("a");g("down");g("a")
assert(g("b")=="closed" and h("b")=="closed")
-- A background session belongs only to the original game and save.
local game={save={},stack={top=function()return {screenId="Map"} end}}
local function frame()
  local n=0
  local result=callbacks["core.update"](function()n=n+1;return true end,game)
  assert(result and n==1)
end
for _,why in ipairs({"title","save","exit"}) do
  local lab=open(true)
  sessions.hide(game,lab)
  frame()
  assert(lab.udp)
  if why=="title" then
    local previous=game.stack.top
    game.stack.top=function() return {screenId="TitleState"} end
    frame()
    game.stack.top=previous
  elseif why=="save" then game.save={};frame()
  else callbacks["session.ending"]({game=game}) end
  assert(not lab.udp and not sessions.resume(game))
end
for _,d in ipairs(devices) do assert(d.closed) end
package.loaded.socket,love=oldSocket,oldLove
print("LAN screens passed: unavailable UDP, discovery, wrong PIN, correct PIN, two PASS screens and exit")
