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
data.pokemon.RATTATA=data.pokemon.FIXMON_B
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
      assert(#msg<=1200 and not msg:find("PRIVATE"))
      assert(not msg:find("FIXMON") or msg:find("^PQL7 duel "))
      return u:sendto(msg,"127.0.0.1",port==47683 and hostPort or port)
    end,
    receivefrom=function(_,len)
      local msg,ip,port=u:receivefrom(len)
      if not msg then return nil,ip end
      return msg,ip,tonumber(port)==hostPort and 47683 or port
    end}
end}
local screens,profiles,writes={},{},0
local mod={id="book_battlers",events=Runtime.events,hooks=Runtime.hooks,
  ui={push=function(game,id,entry) game.stack:push(screens[id].new(game,entry)) end},
  log={warn=function(_,...) error(string.format(...)) end},
  storage={read=function(_,game) return profiles[game],"not_found" end,
    write=function(_,game,key,v) profiles[game]=v;writes=writes+1;return true end},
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
  local key,openedLab
  local stack=setmetatable({},{__index=require("src.core.StateStack")})
  stack:init()
  local player={px=x,py=48,facing="up",sprite={}}
  local ow={isOverworld=true,map={id="FIX_TOWN",widthCells=20,heightCells=18},
    player=player,entities={player}}
  function ow:update()
    if key=="a" then
      Runtime.emit("world.interacted",{mapId=self.map.id,x=x==32 and 3 or 2,y=3,kind=self.kind or "none"})
    end
  end
  stack:push(ow)
  -- Keep an unrelated synthetic playthrough behind each screen so any
  -- accidental access to the live save or write path fails this test.
  local save={player={name="PRIVATE_"..x},money=700+x,flags={localOnly=true},
    party={{species="FIXMON_C",level=x,hp=0,status="PAR",moves={{id="FIX_CUT",pp=0}}}},quizdex={answers=4}}
  local encode=require("src.core.SaveSerializer").encode
  local before=encode(save)
  local game={data=data,stack=stack,save=save,input={wasPressed=function(_,k) return key==k end},
    writeSave=function()error("unexpected live save") end}
  return function(k)
    if stack:top()==ow and (not openedLab or k=="open") then
      openedLab=true
      stack:push(screens.PokequizLanLab.new(game))
    end
    key=k
    local runs=0
    Runtime.call("core.update",function(g,dt)
      assert(g==game and dt==1/60)
      runs=runs+1
      stack:update(dt)
    end,game,1/60)
    assert(runs==1 and game.save==save and encode(save)==before and not game.linkNet and #Runtime.errors==0)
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
-- A sign or an NPC gets first use of A. A challenge on a free square
-- waits through scripted input before the recipient sees the terms.
local trades={}
Runtime.events:on("trade.completed",function(e) trades[#trades+1]=e end)
hMap.kind="sign";assert(h("a")=="")
hMap.kind="npc";assert(h("a")=="")
hMap.kind=nil
assert(h("a"):find("Invite player #2"))
assert(h("a"):find(">|1v1",1,true))
assert(h("down"):find(">|3v3",1,true))
assert(h("a"):find("00000[0]",1,true))
h("left");h("left")
assert(h("up"):find("000[1]00",1,true))
gMap.engaging=true
h("a")
for i=1,30 do
  clock=clock+1/60
  h()
  assert(g()=="")
end
gMap.engaging=false
local function dismiss()
  h("a");g("a")
  for i=1,20 do clock=clock+1/60;h();g() end
end
local a1,b1=wait("Waiting for reply",">|Decline")
assert(a1:find("3v3 Prize 100") and b1:find("3v3 Prize 100"))
g("a")
wait("Invite declined")
dismiss()
assert(h()=="" and g()=="")
-- Re-invite from the map and fully exchange two disposable test picks.
local function offers(cancel)
  wait("Choose a test offer")
  h("a");g("down");g("a")
  local x,y=wait(">|Cancel","Give RATTATA")
  assert(x:find("Give ONIX Lv11") and x:find("Get RATTATA Lv22"))
  assert(y:find("Get ONIX Lv11") and y:find(">|Cancel",1,true))
  local before=#trades
  h("down");h("a")
  wait("Waiting for #2",">|Cancel")
  assert(#trades==before)
  if cancel then
    g("b")
    wait("Cancelled")
    assert(#trades==before)
  else
    g("down");g("a")
    local ls,rs=wait("Test trade complete")
    assert(ls:find("Got RATTATA Lv22") and rs:find("Got ONIX Lv11"))
    assert(#trades==before+2)
    assert(trades[before+1].sent.otId==trades[before+2].received.otId)
    assert(trades[before+2].sent.otId==trades[before+1].received.otId)
  end
  dismiss()
end
g("a");g("down");g("a")
wait("Accept invitation?","Waiting for reply")
h("down");h("a")
offers(false)
assert(h()=="" and g()=="")
-- A player-list invitation also works across different maps.
gMap.map.id="FIX_ROUTE"
assert(h("open"):find("Verified 1/1") and g("open"):find("ROOM "..room))
assert(opened==2 and closed==0 and #hMap.entities==1 and #gMap.entities==1)
assert(h("a"):find(">|#1 Host Pending",1,true))
assert(h("down"):find("SELECT Invite"))
assert(h("select"):find("Invite player #2"))
h("down");h("a")
wait("Waiting for reply","Accept invitation?")
g("down");g("a")
offers(true)
h("select");h("down");h("a")
wait("Waiting for reply","Accept invitation?")
g("down");g("a")
offers(false)
assert(#trades==4)
-- A guest can send a zero-prize challenge from the list before timers.
g("a");g("up")
assert(g("a"):find("Invite player #1"))
g("a");g("up");g("a");g("a")
wait("6v6 Prize 0","Waiting for reply")
h("down");h("a")
wait("Host must set timers")
dismiss()
g("b");h("up")
assert(h():find(">|#1 Host Pending",1,true))
h("a");h("up");h("up")
assert(h("a"):find("#1 set to 30s"))
h("down");h("a")
assert(h("a"):find("#2 set to 10s"))
h("b")
wait("Your timer 30s","Your timer 10s")
-- Accept an undersized match, then compete on fully restored 1v1 copies.
local function challenge(size)
  h("a");h("select");h("a")
  if size==3 then h("down") end
  h("a");h("a")
  wait("Waiting for reply","Accept invitation?")
  g("down");g("a")
end
challenge(3)
wait("Party too small")
dismiss()
h("b")
challenge(1)
wait("Pick 1/1")
assert(h("a"):find("Check team order"))
assert(h("b"):find("Pick 1/1"))
h("a");g("a")
h("a");g("a")
wait(">|Fight")
assert(h("a"):find("30PP"))
g("a")
assert(h("a"):find("P1 Turn 1"))
assert(g("a"):find("P2 Turn 1"))
assert(h("start"):find("Your turn"))
h("b")
for j=1,31 do clock=clock+1;h();g() end
local s1,s2=wait("No attacks")
assert(writes==2 and s1:find("P1 timeout") and s2:find("P2 timeout"))
h("a");g("a")
wait(">|Fight")
h("a");g("a")
wait("FIX_CUT")
assert(h("a"):find("Turn 2 Retry") and g("a"):find("Turn 2 Retry"))
local keypad={[h]=0,[g]=0}
local function play(device,screen)
  local k
  if screen:find("Incorrect") or screen:find("Try again") then k="b"
  elseif screen:find("SELECT Read") then
    keypad[device]=keypad[device]%8+1
    k=({"a","right","a","down","a","left","a","up"})[keypad[device]]
  elseif screen:find("START Timers") or screen:find("A Move") then k="a" end
  return device(k)
end
local l,r=h(),g()
for i=1,3000 do
  clock=clock+1/60
  l,r=play(h,l),play(g,r)
  if l:find("Preview only") and r:find("Preview only") then break end
end
assert(l:find("Preview only") and r:find("Preview only"),l.." / "..r)
assert(l:match("Turn %d+ %x+")==r:match("Turn %d+ %x+"))
assert(l:find("You won") and r:find("You lost") or l:find("You lost") and r:find("You won"))
dismiss()
assert(not Runtime.wantsHook("battle.turn_order"))
h("b")
-- Connected forfeits require a second input and use the ordinary prize.
h("a");h("select");h("a");h("a");h("up");h("a")
wait("Waiting for reply","Accept invitation?")
g("down");g("a")
wait("Pick 1/1")
h("a");g("a");h("a");g("a")
wait(">|Fight")
assert(g("b"):find(">|Keep playing",1,true))
assert(g("a"):find(">|Fight",1,true))
g("b");g("down");g("a")
l,r=wait("You won","You lost")
assert(l:find("Cash +1",1,true) and r:find("Cash -1",1,true))
assert(h("select"):find("XP preview by slot"))
assert(g("select"):find("#1 FIXMON_C 0"))
assert(h("select"):find("Preview only"))
dismiss()
h("b")
local after=writes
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
assert(writes==after)
assert(closed==opened and not Runtime.wantsHook("battle.turn_order"))
print("Sandbox screens passed: nearby and list invitations, delayed prompts, test trades, timers, retries and cleanup")
