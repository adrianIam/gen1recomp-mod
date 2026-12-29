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
package.loaded.socket={udp4=function()
  local u=assert(socket.udp4())
  local function bind(_,_,port)
    assert(u:setsockname("127.0.0.1",0))
    if port~=0 then local _,p=u:getsockname();hostPort=tonumber(p) end
    return 1
  end
  return {setsockname=bind,close=function() u:close() end,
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
local function screen()
  local key
  local game={data=data,input={wasPressed=function(_,k) return key==k end}}
  local s=screens.PokequizLanLab.new(game)
  return function(k)
    key=k
    s:update(1/60)
    lines={}
    s:draw()
    assert(not game.save and not game.linkNet and #Runtime.errors==0)
    return table.concat(lines,"|")
  end
end
local h,g=screen(),screen()
local function wait(left,right)
  local a,b
  for _=1,600 do
    clock=clock+1/60
    a,b=h(),g()
    if a:find(left,1,true) and b:find(right or left,1,true) then return a,b end
  end
  error(a.." / "..b)
end
local pin=assert(h("a"):match("PIN (%d+)"))
g("down");g("a")
wait("Players",">|ROOM")
g("a")
for digit in pin:gmatch("%d") do
  for _=1,tonumber(digit) do g("up") end
  g("right")
end
g("a")
wait(">|A Pair test")
h("a");h();g("a")
wait("P1 Turn 1","P2 Turn 1")
-- Let P2 time out and P1 answer. Dismiss a hint if the shuffled choice missed.
clock=clock+5
g("a")
if h("a"):find("Incorrect") then h("b") end
local l,r=wait("SYNC 1/2")
assert(l:find("P2 timeout HP%d+ PP17") and r:find("P1 only") and l:find(">|A Next turn",1,true))
h("a");g("a")
wait("P1 Turn 2","P2 Turn 2 Retry")
clock=clock+30
l,r=wait("SYNC 2/2")
assert(l:find("Both timed out") and r:find(">|A Return to room",1,true))
h("a");g("a")
wait("Verified 1 / 1",">|A Pair test")
h("a");h();g("a")
wait("P1 Turn 1","P2 Turn 1")
h("b")
wait("Verified 1 / 1","Partner left")
g("b")
wait(">|A Pair test")
g("b");h("b")
assert(h():find(">|Host a test",1,true) and g():find(">|Join a test",1,true))
assert(not Runtime.wantsHook("battle.turn_order"))
print("Sandbox screens passed: matching test, retry, two SYNC screens, room return, rematch and cancel")
