-- Localhost only. This script needs LuaSocket. It never sends a LAN broadcast.
local socket=require("socket")
local random=dofile("book_battlers/questions.lua").random
local turns=dofile("book_battlers/lan_turn.lua")
local Lab=dofile("book_battlers/lan_lab.lua")(turns,dofile("book_battlers/lan_pair.lua"),
  dofile("book_battlers/lan_roster.lua"),dofile("book_battlers/lan_presence.lua"))
local loops={}
local now=0
local function open(host,port)
  local lab=assert(Lab.open(host,{roll=random(#loops+3910),clock=function()return now end,
    bind="127.0.0.1",broadcast="127.0.0.1",port=port,socket=socket}))
  loops[#loops+1]=lab
  return lab
end
local host=open(true,0)
local _,port=host.udp:getsockname()
local function untilTrue(test)
  for _=1,400 do
    for _,v in ipairs(loops) do v:update() end
    if test() then return end
    socket.sleep(.001)
    now=now+.01
  end
  error("loopback condition timed out")
end
local function guest()
  local g=open(false,tonumber(port))
  untilTrue(function() return #g.rooms==1 end)
  assert(g.rooms[1].id==host.room)
  return g
end
local wrong=guest()
wrong:join(wrong.rooms[1],"0000")
untilTrue(function() return wrong.error end)
assert(wrong.error=="Wrong PIN" and host.joined==0)
wrong:close()
local guests={}
for i=1,8 do
  local g=guest()
  guests[i]=g
  g:join(g.rooms[1],host.pin)
end
untilTrue(function() return host.verified==7 and guests[8].error end)
assert(guests[8].error=="Room full" and host.joined==7)
for i=1,7 do assert(guests[i].mode=="pass" and guests[i].index==#turns.cases) end
-- The host counts as seat 1. Join order can differ from device order.
local seats={[1]=host}
for i=1,7 do
  local g=guests[i]
  assert(g.slot>1 and not seats[g.slot])
  seats[g.slot]=g
end
local function synced()
  for i=2,8 do
    if seats[i].revision~=host.revision or seats[i].snapshot~=host.snapshot then return false end
  end
  return true
end
untilTrue(synced)
for i,r in ipairs(seats) do
  assert(r.slot==i and r.joined==7 and not r:play())
  assert(not r.slots[i].seconds)
  if i~=1 then assert(not r:setTimer(r.slots[i],25)) end
end
for _,invalid in ipairs({0,100,-2,15.5,"30"}) do assert(not host:setTimer(host.seat,invalid)) end
local expected={1,5,10,15,20,25,30,99}
local function checkTimers()
  untilTrue(synced)
  for _,r in ipairs(seats) do
    for i=1,8 do assert(r.slots[i].seconds==expected[i],i) end
  end
end
for i=1,8 do assert(host:setTimer(host.slots[i],expected[i])) end
checkTimers()
expected[4]=47
assert(host:setTimer(host.slots[4],47))
checkTimers()
-- Scroll through the full player list in both directions. Keep exactly
-- one visible cursor even when the selected row moves off the first page.
local lobby=dofile("book_battlers/lan_lobby.lua").new(host)
local function press(button)
  return lobby:controls(function(k) return k==button end)
end
local function focused(i)
  local count,selected=0,0
  lobby:draw({line=function() end,option=function(y,label,focus,value)
    count=count+1
    assert(y>=18 and y+16<=110 and #label*6<=102)
    if focus then
      selected=selected+1
      assert(label:sub(1,2)=="#"..i and value==expected[i].."s")
    end
  end})
  assert(count==5 and selected==1)
end
press("a")
for i=1,8 do focused(i);press("down") end
focused(1)
for i=8,4,-1 do press("up");focused(i) end
press("a")
assert(lobby.page=="edit" and lobby.seconds==47)
-- Full room and then two separate areas. Each guest receives only the
-- other positions in its own area, even if the host is on another map.
local function sameViews()
  for i,r in ipairs(seats) do
    if not r.nearby then return false end
    for j,other in ipairs(seats) do
      local p=r.nearby[j]
      local q=other.location
      if j~=i and r.location and q and q.map==r.location.map then
        if not p or p.x~=q.x or p.y~=q.y or p.facing~=q.facing then return false end
      elseif p then return false end
    end
  end
  return true
end
for i,r in ipairs(seats) do r:sample("FIX_TOWN",16*i,16,"right") end
untilTrue(sameViews)
for i=5,8 do seats[i]:sample("FIX_ROUTE",16*i,32,"left") end
untilTrue(sameViews)
local old=host.slots[4]
seats[4]:close()
untilTrue(function()return host.joined==6 and host.verified==6 end)
local again=guest()
again:join(again.rooms[1],host.pin)
untilTrue(function()return host.verified==7 and again.mode=="pass" end)
assert(again.slot==4 and not again:play() and not host:setTimer(old,21))
press("a")
assert(lobby.page=="players" and lobby.notice=="Player left" and not host.slots[4].seconds)
seats[4],expected[4]=again,nil
checkTimers()
-- Reusing a slot must not transfer its old location.
assert(not host.nearby[4] and not seats[2].nearby[4])
again:sample("FIX_ROUTE",98,60,"up")
untilTrue(sameViews)
expected[4]=12
assert(host:setTimer(host.slots[4],12))
checkTimers()

-- Four simultaneous channels. Pair order deliberately differs from seat
-- order. Only seat 4 gets a new allowance, starting on its retry.
local order={8,2,3,1,7,6,5,4}
for j=1,8,2 do
  local x,y=seats[order[j]],seats[order[j+1]]
  assert(x:play())
  untilTrue(function()return host.waiting end)
  assert(y:play())
  untilTrue(function()return x.pair.side and y.pair.side end)
  assert(x.pair.id==y.pair.id and x.pair.side==1 and y.pair.side==2)
end
seats[6]:sample("FIX_TOWN",33,44,"down")
untilTrue(sameViews)
assert(host:setTimer(host.slots[4],7))
untilTrue(synced)
for i,r in ipairs(seats) do
  assert(r.pair.limits[r.pair.side]==expected[i]*1000)
  r.pair:commit("wrong",i)
end
untilTrue(function()
  for _,r in ipairs(seats) do if not r.pair.inputs then return false end end
  return true
end)
for j=1,8 do
  local pair=seats[order[j]].pair
  local other=j%2==0 and j-1 or j+1
  assert(pair.inputs[3-pair.side].used==order[other])
  pair.hash=string.format("%016x",pair.id) -- no battle in this transport test
end
untilTrue(function()
  for _,r in ipairs(seats) do if not r.pair.pass then return false end end
  return true
end)
for _,r in ipairs(seats) do r.pair.advance=true end
untilTrue(function()
  for _,r in ipairs(seats) do if r.pair.turn~=2 then return false end end
  return true
end)
expected[4]=7
for i,r in ipairs(seats) do
  assert(r.pair.limits[r.pair.side]==expected[i]*1000)
  r.pair:commit("right",10)
  assert(r.pair.mine.grade=="retry")
  r:cancel()
end
untilTrue(function()
  for _,r in ipairs(seats) do if r.pair then return false end end
  return host.verified==7
end)
checkTimers()
for i=#loops,1,-1 do loops[i]:close() end
local reopened=open(true,tonumber(port))
reopened:close()
print("UDP loopback passed: discovery, PIN, eight rosters and filtered map views, ninth rejection, rejoin, four pairs, isolated timers and port release")
