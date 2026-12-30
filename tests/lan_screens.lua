-- Launch main.lua in the pinned engine sandbox. Supply fixture aliases in
-- place of imported data and redirect ALL sockets (including discovery) to
-- loopback. Drive the entire pair via button edges and inspect the 160x144 UI.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data")
local root=assert(arg[1]).."/book_battlers/"
if bit32 then package.loaded.bit=bit32 end
love=require("tests.love_stub")
local data=require("src.core.Data")
data:load()
require("src.core.Input"):init()
require("src.render.Font").load(data)
data.pokemon.ONIX=data.pokemon.FIXMON_A
data.moves.TACKLE=data.moves.FIX_TACKLE
local Runtime=require("src.mods.Runtime")
Runtime.install(require("src.mods.Events").new(),require("src.mods.Hooks").new(),{})
local clock,lines=0,{}
love.timer={getTime=function() return clock end}
love.graphics.print=function(s,x,y)
  assert(x>=0 and y>=0 and x+love.graphics.getFont():getWidth(s)<=160 and y+10<=144,s)
  lines[#lines+1]=s
end
love.graphics.rectangle=function(_,x,y,w,h)
  assert(x>=0 and y>=0 and x+w<=160 and y+h<=144)
end
local socket=require("socket")
local hostPort
local opened,closed=0,0
package.loaded.socket={udp4=function()
  opened=opened+1
  local u=assert(socket.udp4())
  local function bind(_,_,port)
    assert(u:setsockname("127.0.0.1",0))
    if port~=0 then local _,p=u:getsockname();hostPort=tonumber(p) end
    return 1
  end
  return {setsockname=bind,close=function() closed=closed+1;u:close() end,
    settimeout=function() return u:settimeout(0) end,setoption=function() return 1 end,
    sendto=function(_,msg,_,port)
      return u:sendto(msg,"127.0.0.1",port==47683 and hostPort or port)
    end,
    receivefrom=function(_,len)
      local msg,ip,port=u:receivefrom(len)
      if not msg then return nil,ip end
      return msg,ip,tonumber(port)==hostPort and 47683 or port
    end}
end}
local screens={}
local mod={id="book_battlers",events=Runtime.events,hooks=Runtime.hooks,
  log={warn=function(_,...) error(string.format(...)) end},
  options={define=function() end,get=function() return nil end},
  content={screens={register=function(_,id,obj) screens[id]=obj end}}}
function mod:read(file)
  local f=assert(io.open(root..file))
  local text=f:read("*a")
  f:close()
  return text
end
local Sandbox=require("src.mods.Sandbox")
local env=Sandbox.envFor({modId=mod.id,permissions={engine_internals=true,network=true}})
assert(Sandbox.compile(mod:read("main.lua"),"@main.lua",env))()(mod)
local function screen(x)
  local key
  local stack=setmetatable({},{__index=require("src.core.StateStack")})
  stack:init()
  local player={px=x,py=48,facing="up",sprite={}}
  local ow={isOverworld=true,map={id="FIX_TOWN",widthCells=20,heightCells=18},
    player=player,entities={player}}
  stack:push(ow)
  local game={data=data,stack=stack,input={wasPressed=function(_,k) return key==k end}}
  return function(k)
    if stack:top()==ow and k~="background" then
      stack:push(screens.PokequizLanLab.new(game))
    end
    key=k
    local runs=0
    Runtime.call("core.update",function(g,dt)
      assert(g==game and dt==1/60)
      runs=runs+1
      stack:update(dt)
    end,game,1/60)
    assert(runs==1 and not game.save and not game.linkNet and #Runtime.errors==0)
    lines={}
    stack:draw()
    return table.concat(lines,"|")
  end,ow
end
local h,hMap=screen(32)
local g,gMap=screen(48)
local function wait(left,right)
  local a,b
  for _=1,600 do
    clock=clock+1/60
    a,b=h(),g()
    if a:find(left,1,true) and b:find(right or left,1,true) then return a,b end
  end
  error(a.." / "..b)
end
assert(h():find("Host a room") and g():find("Join a room") and opened==0)
local info=h("a")
local pin=assert(info:match("PIN (%d+)"))
local room=assert(info:match("ROOM (%d+)"))
-- Keep hosting in the background while the guest discovers and joins.
assert(h("b")=="")
g("down");g("a")
for _=1,60 do
  clock=clock+1/60
  h("background");g()
end
assert(g():find(">|ROOM "..room,1,true))
g("a")
for digit in pin:gmatch("%d") do
  for _=1,tonumber(digit) do g("up") end
  g("right")
end
g("a")
for _=1,150 do
  clock=clock+1/60
  h("background");g()
end
assert(g():find("Host sets your timer"))
assert(#hMap.entities==2 and hMap.entities[2].px==48 and #gMap.entities==1)
assert(g("b")=="")
-- Run both game loops beyond the 60 s room expiry without either menu.
for _=1,130 do
  clock=clock+0.5
  h("background");g("background")
end
assert(#hMap.entities==2 and #gMap.entities==2 and gMap.entities[2].px==32)
assert(h("open"):find("Verified 1/1") and g("open"):find("ROOM "..room))
assert(opened==2 and closed==0 and #hMap.entities==1 and #gMap.entities==1)
assert(h("a"):find(">|#1 Host Pending",1,true))
h("a");h("up");h("up")
assert(h("a"):find("#1 set to 30s"))
h("down");h("a")
assert(h("a"):find("#2 set to 10s"))
h("b")
wait("Your timer 30s","Your timer 10s")
assert(h("down"):find(">|Pair test",1,true))
assert(g("down"):find(">|Pair test",1,true))
h("a");h();g("a")
wait("P1 Turn 1","P2 Turn 1")
-- The host edits the guest's timer during the question. Only the next
-- countdown should change, even when that question is a retry.
assert(h("start"):find(">|#2 Paired",1,true))
h("a");h("up");h("up")
assert(h("a"):find(">|#2 Paired|30s",1,true))
h("b")
clock=clock+10
assert(g("a"):find("P2 timeout"))
if h("a"):find("Incorrect") then h("b") end
local l,r=wait("SYNC 1/2")
assert(l:find("Timers P1 30s P2 10s") and r:find("Timers P1 30s P2 10s"))
assert(l:find("P2 timeout HP%d+ PP17") and r:find("P1 only") and l:find(">|A Next turn",1,true))
h("a");g("a")
l,r=wait("P1 Turn 2","P2 Turn 2 Retry")
assert(l:find("30s") and r:find("30s"))
-- Neither player's clock pauses for the roster. Editing keys do not
-- select answers. Opening the overlay as guest confers no authority.
h("start");g("start")
assert(g("a"):find("Your turn"))
clock=clock+30
h("b");g("b")
l,r=wait("SYNC 2/2")
assert(l:find("Timers P1 30s P2 30s") and r:find("Timers P1 30s P2 30s"))
assert(l:find("Both timed out") and r:find(">|A Return to room",1,true))
h("a");g("a")
wait(">|Pair test")
h("a");h()
assert(h("start"):find("#2 Ready"))
assert(h("a"):find("From next turn"))
g("a")
-- Pairing can complete while the host is editing. A B press on the same
-- frame must not cancel the pair or commit the unfinished edit.
clock=clock+0.3
g()
assert(h("b"):find("P1 Turn 1"))
wait("P1 Turn 1","P2 Turn 1")
h("b")
wait("Verified 1/1","Partner left")
g("b")
wait(">|Pair test")
g("down");g("a");g("down");g("a")
wait("Players 1/8",">|Join a room")
h("down");h("a");h("down");h("a")
assert(h():find(">|Host a room",1,true))
assert(#hMap.entities==1 and #gMap.entities==1)
assert(closed==opened and not Runtime.wantsHook("battle.turn_order"))
print("Sandbox screens passed: opt-in sockets, background join, timer changes, retries, exit and cleanup")
