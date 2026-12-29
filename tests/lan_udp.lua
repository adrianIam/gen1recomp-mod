-- Localhost only. This script needs LuaSocket. It never sends a LAN broadcast.
local socket=require("socket")
local random=dofile("book_battlers/questions.lua").random
local turns=dofile("book_battlers/lan_turn.lua")
local Lab=dofile("book_battlers/lan_lab.lua")(turns,dofile("book_battlers/lan_pair.lua"))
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
guests[1]:close()
untilTrue(function()return host.joined==6 and host.verified==6 end)
local again=guest()
again:join(again.rooms[1],host.pin)
untilTrue(function()return host.verified==7 and again.mode=="pass" end)
for i=#loops,1,-1 do loops[i]:close() end
local reopened=open(true,tonumber(port))
reopened:close()
print("UDP loopback passed: discovery, PIN, seven guests, full room, rejoin and port release")
