-- Optional headless probe. Run from the pinned Gen1Recomp checkout with its
-- fixture data. No ROM, stored profiles, disk saves or network sockets.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data","Use the upstream test fixtures")
local root=assert(arg[1],"Pass the Pokequiz repository directory").."/book_battlers/"
local turn=dofile(root.."lan_turn.lua")
local timer=dofile(root.."timers.lua")
if bit32 then package.loaded.bit=bit32 end
love=require("tests.love_stub")
local data=require("src.core.Data")
data:load()
local input=require("src.core.Input")
input:init()
require("src.render.Font").load(data)
local Pokemon=require("src.pokemon.Pokemon")
local Save=require("src.core.SaveData")
local Stack=require("src.core.StateStack")
local Net=require("src.link.Net")
local Session=require("src.link.Session")
local Protocol=require("src.link.Protocol")
local Battle=require("src.link.LinkBattle")
local Runtime=require("src.mods.Runtime")
Runtime.install(require("src.mods.Events").new(),require("src.mods.Hooks").new(),{})
-- These are ordinary link instances. The installed lab hooks must defer
-- to native order and damage, including in the original negative control.
local LabEngine=dofile(root.."lan_battle.lua")(Runtime,turn,dofile(root.."quiz_damage.lua"))
local idle=LabEngine.new(data,1,1,{{species="FIXMON_A",level=12,moves={{id="FIX_TACKLE",pp=17}}}})
local function game(host,n)
  local stack=setmetatable({},{__index=Stack})
  stack:init()
  local save=Save.newGame()
  save.player.name=host and "ALPHA" or "BETA"
  for i=1,n do
    local m=Pokemon.new(data,host and "FIXMON_A" or "FIXMON_B",host and 12 or 90)
    m.hp,m.status,m.moves[1].pp,m.ot=m.hp-5,"PAR",17,save.player.name
    save.party[i]=m
  end
  return {save=save,stack=stack,data=data,input=input}
end

local function trial(seed,mode,hostExpires,probe)
  math.randomseed(1024)
  local a,b=game(true,3),game(false,3)
  local left,right=Net.loopbackPair()
  local function start(ctor,localGame,peer,net,role)
    local s=Session.new(net,{role=role,kind="link"})
    local battle=assert(ctor(localGame,s,{myParty=Protocol.packParty(localGame.save.party),
      theirParty=Protocol.packParty(peer.save.party),theirName=peer.save.player.name,
      forceLevel=50,seed=seed,strict=true}))
    localGame.stack:push(battle)
    return battle
  end
  local x=start(Battle.newHost,a,b,left,"host")
  local y=start(Battle.newGuest,b,a,right,"guest")
  local function advance(stop,atMenu)
    for _=1,5000 do
      if stop() then return end
      for _,v in ipairs({x,y}) do
        input.pressed=(atMenu and v.phase=="menu") and {} or {a=true}
        v.game.stack:update(1/60)
      end
    end
    error("Engine stalled before turn completion")
  end
  advance(function()return x.phase=="menu" and y.phase=="menu" end,true)
  x.player.curStats.speed,x.enemy.curStats.speed=mode=="unequal" and 80 or 100,100
  y.player.curStats.speed,y.enemy.curStats.speed=x.enemy.curStats.speed,x.player.curStats.speed
  local single=mode=="equal" or mode=="unequal"
  local timeoutX=mode=="both" or (single and hostExpires)
  local timeoutY=mode=="both" or (single and not hostExpires)
  local ppX,ppY=x.player.curMoves[1].pp,y.player.curMoves[1].pp

  -- The test supplies the same two timeout flags to both views. Only the
  -- side seeing two actions calls this hook. Real ties use the engine.
  local calls=0
  local remove=Runtime.hooks:wrap("battle.turn_order",function(nextFn,user)
    if not probe or not single then return nextFn() end
    calls=calls+1
    local first=turn.order({grade=timeoutX and "timeout" or "first"},
                           {grade=timeoutY and "timeout" or "first"})
    return first==(user==x.player and "host" or "guest")
  end)
  if timeoutX then timer.flinch(x) end
  if timeoutY then timer.flinch(y) end
  advance(function()return x.localHashes[1] and y.localHashes[1] end)
  remove()
  assert(#Runtime.errors==0)
  if not probe then return x.rngDraws~=y.rngDraws end
  assert(calls==(single and 1 or 0))
  assert(x.rngDraws==y.rngDraws and x.localHashes[1]==y.localHashes[1])
  for k,v in pairs(x.localParts[1]) do assert(v==y.localParts[1][k],k) end
  if timeoutX then assert(x.player.curMoves[1].pp==ppX and y.enemy.curMoves[1].pp==ppX) end
  if timeoutY then assert(y.player.curMoves[1].pp==ppY and x.enemy.curMoves[1].pp==ppY) end
end

local splits,count=0,0
for _,h in ipairs({true,false}) do
  for i=1,12 do
    local seed=12854*i+(h and 0 or 1)
    if trial(seed,"equal",h,false) then splits=splits+1 end
    for _,mode in ipairs({"equal","unequal","both","ordinary"}) do
      trial(seed,mode,h,true)
      count=count+1
    end
  end
end
print("Control only: unilateral tie rolls with the forced solo handler",splits,"of 24")
print("Simulated turn checks passed",count)
idle:close()
assert(not Runtime.wantsHook("battle.turn_order") and not Runtime.wantsHook("battle.damage"))

-- Negative controls. Stop after each confirmation or write, then inspect the
-- two last durable snapshots. The other device never has to come back online.
local codec=require("src.core.SaveSerializer")
local LinkState=require("src.link.LinkState")
local screens=require("src.ui.Screens")
Net.lanIP=function()return "127.0.0.1" end
screens.push=function(_,id)assert(id=="TradeAnim")end
local function capture(g)
  g.snapshot=codec.encode(g.save)
  g.writes=0
  function g:writeSave()
    self.writes=self.writes+1
    self.snapshot=codec.encode(self.save)
  end
end
local function restored(g)return assert(codec.decode(g.snapshot))end
local function trade(hostFirst,decline)
  input.pressed={}
  local a,b=game(true,1),game(false,1)
  capture(a)
  capture(b)
  local left,right=Net.loopbackPair()
  local x=LinkState.newFromSession(a,left,"trade",true)
  local y=LinkState.newFromSession(b,right,"trade",false)
  a.stack:push(x)
  b.stack:push(y)
  local function unchanged()
    assert(a.writes+b.writes==0)
    assert(restored(a).party[1].ot=="ALPHA" and restored(b).party[1].ot=="BETA")
  end
  for _=1,3 do x:update(1/60);y:update(1/60) end
  x.net:send(x.trade:pick(1))
  y.net:send(y.trade:pick(1))
  x:update(1/60)
  y:update(1/60)
  assert(x.trade.stage=="confirming" and y.trade.stage=="confirming")
  unchanged()
  local first,second=x,y
  if not hostFirst then first,second=y,x end
  first.net:send(first.trade:confirm(true))
  unchanged()
  second.net:send(second.trade:confirm(not decline))
  unchanged()
  first:update(1/60)
  if decline then
    second:update(1/60)
    unchanged()
    return
  end
  assert(a.writes+b.writes==1)
  local duplicate=restored(a).party[1].ot==restored(b).party[1].ot
  second:update(1/60)
  assert(a.writes==1 and b.writes==1)
  assert(restored(a).party[1].ot=="BETA" and restored(b).party[1].ot=="ALPHA")
  return duplicate
end
local duplicates=0
for _,hostFirst in ipairs({true,false}) do
  trade(hostFirst,true)
  if trade(hostFirst,false) then duplicates=duplicates+1 end
end
print("Risk check: duplicated trades after one native write",duplicates,"of 2")

-- Hypothetical two-write prize transfer. No such path exists in Pokequiz.
for _,amount in ipairs({0,100}) do
  for _,winnerFirst in ipairs({true,false}) do
    local a,b=game(true,1),game(false,1)
    capture(a)
    capture(b)
    local total=a.save.money+b.save.money
    local function difference()return restored(a).money+restored(b).money-total end
    a.save.money,b.save.money=a.save.money+amount,b.save.money-amount
    local first,second=a,b
    if not winnerFirst then first,second=b,a end
    first:writeSave()
    assert(difference()==(winnerFirst and amount or -amount))
    print("Model only: prize",amount,"balance change at interruption",difference())
    second:writeSave()
    assert(difference()==0)
  end
end
