-- Two independent Gen 1 overworlds, fixture assets and loopback sockets.
-- Run from the pinned engine with the mod checkout as the first argument.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data")
local root=assert(arg[1]).."/book_battlers/"
if bit32 then package.loaded.bit=bit32 end
love=require("tests.love_stub")
local data=require("src.core.Data")
data:load()
-- Complete the upstream mini-fixture's optional tables and provide the
-- tile ID list expected by Map.new. No imported assets or disk saves.
data.field.playerSprites.walk="SPRITE_FIX_PLAYER"
data.field.flyWarps={}
data.field.waterTilesets={}
data.field.forcedMovement=nil
data.field.cardKeyDoors=nil
data.field.hiddenExtras=nil
data.tilesets.FIX_OUT.walkable={0,1,2}
local OW=require("src.world.OverworldController")
local Game=require("src.core.Game")
local Runtime=require("src.mods.Runtime")
Runtime.install(require("src.mods.Events").new(),require("src.mods.Hooks").new(),{})
local Collision=require("src.world.Collision")
local Badges=require("src.inventory.Badges")
local function snapshot(game)
  game.overworld:captureSave(game.save)
  return require("src.core.SaveSerializer").encode(game.save)
end
Game.data=data
Game.input=require("src.core.Input")
Game.input:init()
require("src.render.Font").load(data)
Game.renderer={worldViewSize=function()return 160,144 end}
local function device(x,dir,won)
  Game.save=require("src.core.SaveData").newGame(data.field.boot)
  Game.save.flags.TEST_GYM=won
  if won then Game.save.inventory[Badges.itemFor(Badges.list(data)[1])]=1 end
  Game.stack=setmetatable({states={}},{__index=require("src.core.StateStack")})
  local ow=setmetatable({},{__index=OW})
  Game.stack:push(ow,"FIX_TOWN",x,6,dir)
  return {save=Game.save,stack=Game.stack,overworld=ow,renderer=Game.renderer,
    input=Game.input,data=data}
end
local a,b=device(5,"right",true),device(6,"left",false)
local left,right=a.overworld,b.overworld
local function change(game,id,x,y,dir)
  OW._setGameForTest(game)
  game.overworld:setMap(id,x,y,dir)
end

local Sandbox=require("src.mods.Sandbox")
local env=Sandbox.envFor({modId="book_battlers",permissions={engine_internals=true,network=true}})
local function part(name)
  local file=assert(io.open(root..name..".lua"))
  local src=file:read("*a")
  file:close()
  return assert(Sandbox.compile(src,"@"..name,env))()
end
local sessions=part("lan_session")(Runtime,part("lan_world"))
local Lab=part("lan_lab")(part("lan_turn"),part("lan_pair"),part("lan_roster"),part("lan_presence"),part("lan_invite"),part("lan_exchange"),part("lan_recovery"),part("lan_handoff"))
local now=0
local socket=require("socket")
local function connect(port)
  return assert(Lab.open(not port,{socket=socket,roll=part("questions").random(port or 5),
    clock=function()return now end,bind="127.0.0.1",broadcast="127.0.0.1",port=port or 0}))
end
local host=connect()
local _,port=host.udp:getsockname()
local guest=connect(tonumber(port))
for _=1,30 do
  now=now+.05
  guest:update();host:update()
  if guest.mode=="scan" and guest.rooms[1] then guest:join(guest.rooms[1],host.pin) end
end
assert(host.verified==1)
sessions.hide(a,host)
sessions.hide(b,guest)
local function frames(n,onFrame)
  for i=1,n do
    now=now+1/60
    for _,game in ipairs({a,b}) do
      Runtime.call("core.update",function(g)
        assert(g==game)
        g.overworld.player:update()
      end,game,1/60)
    end
    assert(#Runtime.errors==0 and not host.error and not guest.error)
    if onFrame then onFrame(i) end
  end
end
local function remote(ow)
  local actor
  for _,e in ipairs(ow.entities) do
    if e.slot then assert(not actor);actor=e end
  end
  return actor
end
frames(30)
local ra,rb=assert(remote(left)),assert(remote(right))
assert(ra.slot==2 and ra.cellX==6 and ra.facing=="left")
assert(rb.slot==1 and rb.cellX==5 and rb.facing=="right")
assert(ra.passable and rb.passable and not Collision.occupied(left.entities,6,6))
assert(#left.npcs==1 and #left.entities==3 and #data.maps.FIX_TOWN.objects==1)
assert(not left:npcAtCell(6,6) and left:npcAtCell(4,4)==left.npcs[1])
-- Exercise the actual interact dispatch where the other player stands on a sign.
local textId
function left:showMapText(id) textId=id end
local prompted
sessions.open=function(game,entry) prompted={game=game,entry=entry} end
local function interact(game)
  prompted=nil
  OW._setGameForTest(game)
  Runtime.call("core.update",function(g) g.overworld:interact() end,game,1/60)
end
interact(a)
assert(textId=="TEXT_FIXTOWN_SIGN" and not prompted)
-- Facing back at the first player, there is no sign. The vanilla
-- interaction reaches the fallback and opens a request for seat 1.
interact(b)
assert(prompted and prompted.game==b and prompted.entry.target==1)
assert(prompted.entry.revision==guest.revision)
-- The same incoming request must survive a covering screen, a local
-- script and a step without opening a prompt above them.
prompted=nil
assert(host:invite(2,host.revision,3,100))
a.stack:push({screenId="PokequizLanLab"})
b.stack:push({screenId="BattleState"})
frames(20)
assert(guest.invitation and not prompted)
b.stack:pop()
right._modScriptLock=true
frames(12)
assert(not prompted)
right._modScriptLock=nil
right.player.inputLocked=true
frames(12)
assert(not prompted)
right.player.inputLocked=false
frames(2)
assert(prompted.game==b)
sessions.open=nil
a.stack:pop()
assert(guest:respond("decline"))
frames(10)
assert(host.invitation.phase=="declined" and guest.invitation.phase=="declined")
assert(host:respond("back") and guest:respond("back"))
frames(10)
assert(not host.invitation and not guest.invitation)
-- Run the real field renderer under the headless graphics stub.
local actorDraw=ra.draw
local visited=0
function ra:draw(camX,camY)
  visited=visited+1
  return actorDraw(self,camX,camY)
end
OW._setGameForTest(a)
a.worldBgBattleInStack=Game.worldBgBattleInStack
left:drawWorld()
assert(visited==1)
local draws=0
local draw,printText=love.graphics.draw,love.graphics.print
love.graphics.draw=function(...) draws=draws+1;return draw(...) end
love.graphics.print=function() error("unexpected name or number above avatar") end
ra:draw(0,0)
assert(draws>0 and ra:pose()==left.player.sprite)
-- Stand on the same tile and then cross through one another using the real
-- player movement functions. The remote walk must not gate local input.
local function step(ow,dir)
  assert(ow.player:tryMove(dir,ow.map,ow.entities)=="moved")
end
step(left,"right")
local animated=false
frames(42,function()
  local actor=assert(remote(right))
  if actor.px>80 and actor.px<96 then animated=true end
end)
assert(animated and ra.px==left.player.px and rb.px==right.player.px)
local oldDraws=draws
ra:draw(0,0)
assert(draws==oldDraws)
love.graphics.draw,love.graphics.print=draw,printText
step(right,"left")
step(left,"right")
frames(42)
assert(ra.px==80 and rb.px==112 and ra.py==96)
assert(left.player:tryMove("up",left.map,left.entities)=="turned")
frames(18)
assert(rb.facing=="up" and rb.px==112)
assert(#left.scriptMoves==0 and #right.scriptMoves==0 and #left.pendingScripts==0)
-- Moving to a different map rebuilds the engine draw list. Returning must
-- never resurrect an old actor, even when the map object is cached.
local before=snapshot(a)
local old=right.entities
change(b,"FIX_ROUTE",5,2,"up")
frames(20)
assert(not remote(left) and not remote(right) and #old==2)
assert(before==snapshot(a))
change(a,"FIX_ROUTE",7,2,"left")
frames(25)
assert(remote(left).px==80 and remote(right).px==112)
change(b,"FIX_TOWN",2,5,"down")
frames(20)
assert(not remote(left) and not remote(right))
change(a,"FIX_TOWN",4,5,"down")
frames(20)
assert(remote(left).px==32 and remote(right).px==64)
assert(a.save.flags.TEST_GYM and not b.save.flags.TEST_GYM)
assert(Badges.count(data,a.save)==1 and Badges.count(data,b.save)==0 and a.save~=b.save)
assert(#data.maps.FIX_TOWN.objects==1 and #data.maps.FIX_ROUTE.objects==1)
assert(#left.npcs==1 and #right.npcs==1)
-- A menu above the world keeps its position. Reopening the lab removes
-- only the visual objects. Resuming reattaches at most once.
b.stack:push({})
frames(70)
assert(remote(left) and remote(right))
b.stack:pop()
assert(sessions.resume(a)==host and not remote(left))
sessions.hide(a,host)
frames(12)
assert(remote(left) and #left.entities==3)
before=snapshot(a)
Runtime.emit("session.ending",{game=b})
assert(not guest.udp and not remote(right))
for i=1,10 do
  now=now+.05
  Runtime.call("core.update",function()end,a,.05)
end
assert(host.joined==0 and not remote(left) and #left.entities==2 and before==snapshot(a))
Runtime.emit("session.ending",{game=a})
assert(not host.udp and #Runtime.errors==0)
print("Two fixture worlds passed: draw, sign, pass-through, facing, map changes, separate story flags and cleanup")
