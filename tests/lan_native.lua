-- Worker for lan_native.py. The parent always supplies a fresh scratch
-- directory. A scheduled exit discards both games and the Lua runtime.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data")
local root,dir,mode,kind=arg[1],arg[2],arg[3],arg[4]
local first,step,cut=tonumber(arg[5]),tonumber(arg[6]),arg[7]
assert(first==1 or first==2)
local marker=assert(io.open(dir.."/disposable","rb"))
assert(marker:read("*a")=="Pokequiz fixtures")
marker:close()

if bit32 then package.loaded.bit=bit32 end
love=require("tests.love_stub")
local data=require("src.core.Data")
data:load()
local input=require("src.core.Input")
input:init()
require("src.render.Font").load(data)
love.image=nil -- engine's headless evolution path
require("src.mods.Runtime").install(require("src.mods.Events").new(),require("src.mods.Hooks").new(),{})
local Game=require("src.core.Game")
local Save=require("src.core.SaveData")
local Stack=require("src.core.StateStack")
local S=require("src.core.SaveSerializer")
local Pokemon=require("src.pokemon.Pokemon")
local Growth=require("src.pokemon.Growth")
local Protocol=require("src.link.Protocol")
local Rewards=dofile(root.."/book_battlers/lan_rewards.lua")
local J=dofile(root.."/experiments/lan_journal.lua")(Rewards)

-- One synthetic trade evolution and one additional move for a full list.
data.pokemon.FIXMON_C.evolutions={{method="TRADE",species="FIXMON_B"}}
data.moves.FIX_FOURTH=data.moves.FIX_CUT
local function exp(level)
  return Growth.expForLevel("MEDIUM_SLOW",level,data.growth_rates)
end
local function team(side)
  local party={}
  for i,level in ipairs({6,15,99,100,25,30}) do
    local species=i<3 and "FIXMON_A" or (side==1 and "FIXMON_C" or "FIXMON_B")
    local m=Pokemon.new(data,species,level,function() return side+6 end)
    m.ot,m.otId="FIX"..side,side*100+i
    if i<=3 then m.exp=exp(level+1)-1 end
    if i==1 then
      m.hp,m.status=0,"PAR"
      for _,id in ipairs({"FIX_SCRATCH","FIX_CUT","FIX_FOURTH"}) do
        table.insert(m.moves,{id=id,pp=3})
      end
    end
    party[i]=m
  end
  return party
end

-- Flat filenames under the disposable directory only. No native path is
-- ever opened, even when the engine checks options or alternate slots.
local fs,armed
Save.portableFs=function() return assert(fs) end
local function mount(side)
  local function path(name)
    assert(name:match("^[%w_./%-]+$"))
    return dir.."/"..side.."_"..name:gsub("/","_")
  end
  fs={createDirectory=function() return true end}
  function fs.read(name)
    local f=io.open(path(name),"rb")
    if not f then return end
    local bytes=f:read("*a")
    f:close()
    return bytes
  end
  function fs.getInfo(name)
    local bytes=fs.read(name)
    if bytes then return {type="file",size=#bytes} end
  end
  local main="saves/red/slot1.lua"
  function fs.write(name,bytes)
    local partial=armed and ((cut=="stage" and name==main..".tmp") or
      (cut=="main" and name==main) or (cut=="backup" and name==main..".bak"))
    local f=assert(io.open(path(name),"wb"))
    assert(f:write(partial and bytes:sub(1,math.floor(#bytes/2)) or bytes))
    assert(f:close())
    if partial or (armed and cut=="written" and name==main) then os.exit(75) end
    return true
  end
  function fs.remove(name)
    local ok=os.remove(path(name))
    if armed and cut=="removed" and name==main and ok then os.exit(75) end
    return ok
  end
  Save.resetSlotState()
end

local owners={"fixture-left","fixture-right"}
local function open(side,new)
  mount(side)
  local save
  if new then
    local slot=assert(Save.createSlot("red"))
    assert(Save.setActiveSlot("red",slot))
    save=Save.newGame({startMap="FIX_TOWN",startMoney=1000})
    save.meta.playthroughId=owners[side]
    save.party=team(side)
    save.modData.book_battlers={fixtureJournal={owner=owners[side],wins=0,losses=0,history={}}}
  else
    save=assert(Save.load("red"))
  end
  assert(save.meta.playthroughId==owners[side])
  local stack=setmetatable({},{__index=Stack})
  stack:init()
  local game=setmetatable({save=save,data=data,stack=stack,input=input,_syncOff=true},{__index=Game})
  game:adoptSave(save)
  if new then assert(game:writeSave()) end
  return game,save.modData.book_battlers.fixtureJournal
end

local trade=kind=="trade"
local terms={id="pair-1",players=owners,confirmed={true,true},kind=trade and "trade" or "battle"}
local selection
if trade then
  terms.offers={Protocol.packMon(team(1)[5]),Protocol.packMon(team(2)[5])}
  selection=5
else
  terms.winner,terms.cash,terms.size=1,kind=="friendly" and 0 or 200,6
  selection={order={2,1,4,3,6,5},entered={true,true,true,true,false,true}}
end
local function receipt(side)
  return J.receipt(open(side).save,terms,side)
end
local function advance(side)
  local peer=receipt(3-side)
  local game=open(side)
  return J.advance(game,terms,side,peer)
end

local function prompt(side,interrupt)
  local game=open(side)
  local what=J.prompt(game,terms,side)
  if not what then return false end
  assert(game.fixturePrompt and game.stack:top() and not J.prompt(game,terms,side))
  if interrupt==what then os.exit(75) end
  for frame=1,1200 do
    input.pressed={a=true}
    game.stack:update(1/60)
    if not game.fixturePrompt then
      assert(not game.stack:top())
      return true
    end
  end
  error(what.." prompt stalled")
end

local function start()
  for side=1,2 do open(side,true) end
  for i=1,6 do
    local side=i%2==1 and first or 3-first
    armed=i==step
    if i<=2 then
      local game=open(side)
      J.prepare(game,terms,side,selection)
    else
      assert(advance(side))
    end
    if armed and cut=="after" then os.exit(75) end
    assert(not armed,"missed write interruption")
  end
  if step==7 then
    for side=1,2 do while prompt(side,cut) do end end
    error("missed prompt interruption")
  elseif step==8 then
    armed=true
    assert(prompt(trade and 2 or 1))
    error("missed prompt save")
  end
end

local function verify(side,cancelled)
  local game,j=open(side)
  local save=game.save
  local party,original=save.party,team(side)
  assert(not j.pending and not j.guard)
  assert(save.money==1000+(cancelled and 0 or (terms.cash or 0)*(side==1 and 1 or -1)))
  assert(j.wins==((not cancelled and not trade and side==1) and 1 or 0))
  assert(j.losses==((not cancelled and not trade and side==2) and 1 or 0))
  if cancelled or (not trade and side==2) then
    assert(S.encode(party)==S.encode(original))
  elseif trade then
    assert(#party==6 and party[6].otId==(3-side)*100+5 and party[6].traded)
    assert(party[6].species=="FIXMON_B" and save.pokedex.owned.FIXMON_B)
    if side==2 then assert(save.pokedex.owned.FIXMON_C) end
    table.remove(original,5)
    for i=1,5 do assert(S.encode(party[i])==S.encode(original[i])) end
  else
    for _,slot in ipairs({1,2,3,5}) do
      local m=original[slot]
      assert(party[slot].exp==m.exp+Rewards.xp(6,m.level,m.exp,exp))
    end
    assert(party[1].level==7 and party[1].hp==party[1].stats.hp-original[1].stats.hp)
    assert(party[1].hp>0 and party[1].status=="PAR" and #party[1].moves==4)
    assert(party[1].moves[1].id=="FIX_EMBERISH" and party[1].moves[2].pp==3)
    assert(party[2].level==16 and party[2].species=="FIXMON_B" and save.pokedex.owned.FIXMON_B)
    assert(party[3].level==100 and party[3].exp==exp(100))
    for _,i in ipairs({4,6}) do assert(S.encode(party[i])==S.encode(original[i])) end
  end
end

local function resume()
  local restart=assert(tonumber(arg[8]))
  for _,side in ipairs({restart,3-restart}) do
    local pending,owner=J.pending(open(side).save)
    if pending then
      assert(side==owner and S.encode(pending)==S.encode(terms))
      terms=pending
    end
  end
  local a,b=receipt(first),receipt(3-first)
  local completed=step
  if cut=="stage" or cut=="backup" then completed=step-1 end
  local expected={{"absent","absent"},{"prepared","absent"},{"prepared","prepared"},
    {"applied","prepared"},{"applied","applied"},{"released","applied"},{"released","released"}}
  local phases=expected[math.min(6,completed)+1]
  assert(a.phase==phases[1] and b.phase==phases[2],a.phase.." / "..b.phase)
  if completed==3 then
    assert(not advance(first) and not prompt(first))
    local game,j=open(first)
    assert(j.pending and not pcall(J.prepare,game,terms,first,selection))
    game.save.money=0
    assert(not pcall(J.receipt,game.save,terms,first))
    game=open(first)
    game.save.meta.playthroughId="fixture-other"
    assert(not pcall(J.receipt,game.save,terms,first))
    game=open(first)
    assert(not pcall(J.advance,game,terms,first,a))
    b.terms=b.terms.."different"
    assert(not pcall(J.advance,game,terms,first,b))
  end
  if step==7 then
    local side=trade and 2 or 1
    local game,j=open(side)
    assert(j.pending.queue[1].kind==cut)
    if cut=="levelup" then assert(game.save.party[1].moves[1].id=="FIX_EMBERISH") end
    if cut=="trade" then assert(game.save.party[6].species=="FIXMON_C") end
  end
  for round=1,3 do
    for _,side in ipairs({restart,3-restart}) do advance(side) end
  end
  for side=1,2 do
    while prompt(side) do end
    local phase=receipt(side).phase
    assert(phase==(completed==0 and "absent" or completed==1 and "cancelled" or "released"))
    assert(not advance(side))
    if completed>0 then
      local game=open(side)
      assert(not pcall(J.prepare,game,terms,side,selection))
    end
    verify(side,completed<2)
  end
end

-- Additional happy paths run on the same two slots to catch stale receipts
-- and ensure a repeat win gives full XP without reopening an earlier ID.
local function repeatWins()
  for side=1,2 do open(side,true) end
  local baseline=team(2)[5].exp
  terms.winner=2
  terms.size=1
  selection={order={5},entered={true}}
  terms.confirmed[1]=false
  assert(not pcall(J.prepare,open(1),terms,1,selection))
  terms.confirmed[1]=true
  for i,size in ipairs({1,3}) do
    terms.id,terms.size="again-"..i,size
    if i==2 then selection.order={5,1,2} end
    for side=1,2 do J.prepare(open(side),terms,side,selection) end
    for _=1,2 do
      assert(advance(1))
      assert(advance(2))
    end
    baseline=baseline+Rewards.xp(size,25,baseline,exp)
    local win,w=open(2)
    local lose,l=open(1)
    assert(not w.pending and not l.pending and w.wins==i and l.losses==i)
    assert(win.save.money==1000+200*i and lose.save.money==1000-200*i)
    assert(win.save.party[5].exp==baseline and win.save.party[1].level==6)
    assert(not advance(1) and not advance(2))
  end
  terms.id="again-1"
  assert(not pcall(J.prepare,open(2),terms,2,selection),"reused ID with altered terms")
  terms.id,terms.kind,terms.verdict="expired","expiry","void"
  assert(not pcall(J.expiredWin,open(2),terms,2,selection))
  terms.verdict="firstlost"
  J.expiredWin(open(2),terms,2,selection)
  assert(not pcall(J.expiredWin,open(2),terms,2,selection))
  local win,w=open(2)
  assert(win.save.money==1400 and w.wins==3 and open(1).save.money==600)
  assert(win.save.party[5].exp==baseline+Rewards.xp(3,25,baseline,exp))
end

-- The two peer workers have different temporary roots. Only the receiver
-- ever reads its own save. The parent can drop or delay compact receipts.
local function peer()
  local socket=require("socket")
  local R=dofile(root.."/experiments/lan_receipt.lua")
  local port=assert(tonumber(arg[8]))
  local side=first
  local udp=assert(socket.udp())
  assert(udp:setpeername("127.0.0.1",port))
  assert(udp:settimeout(0.03))
  if cut~="reopen" then
    local game=open(side,true)
    if cut~="absent" then J.prepare(game,terms,side,selection) end
  else
    local pending,owner=J.pending(open(side).save)
    assert(owner==side and S.encode(pending)==S.encode(terms))
    terms=pending
    assert(receipt(side).phase=="applied")
  end
  local terminal=step==1 and "cancelled" or "released"
  for _=1,250 do
    local mine=receipt(side)
    local message=R.encode(mine)
    assert(udp:send(message))
    local wire=udp:receive(128)
    if wire=="check" then
      assert(mine.phase==terminal)
      while prompt(side) do end
      verify(side,terminal=="cancelled")
      udp:close()
      return
    end
    local other=wire and R.decode(mine,wire)
    if other and J.advance(open(side),terms,side,other) and cut=="crash" then
      assert(receipt(side).phase=="applied")
      os.exit(75)
    end
  end
  error("timed out waiting for peer receipt")
end

if mode=="peer" then peer()
elseif mode=="repeat" then repeatWins()
elseif mode=="cut" then start()
elseif mode=="resume" then resume()
else error("unknown test mode") end
