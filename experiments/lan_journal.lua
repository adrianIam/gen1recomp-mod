-- Fixture-only settlement experiment. Outside the installable mod.
-- The driver supplies an isolated Game and reads receipts only from disk.
-- Each transition writes exactly one snapshot. On ANY failure discard the
-- in-memory Game and load again before advertising a state or retrying.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data")
local S=require("src.core.SaveSerializer")
local Protocol=require("src.link.Protocol")
local Experience=require("src.battle.Experience")
local Growth=require("src.pokemon.Growth")
local Stats=require("src.pokemon.Stats")
local Evolution=require("src.pokemon.Evolution")

local function journal(save)
  local j=assert(save.modData.book_battlers.fixtureJournal)
  assert(j.owner==save.meta.playthroughId and j.owner:match("^fixture%-"))
  return j
end

-- Private precondition, never included in a peer receipt. Detect local
-- edits before allowing any further work on a pending exchange.
local function snapshot(save,j)
  return S.encode({party=save.party,money=save.money,dex=save.pokedex,
    wins=j.wins,losses=j.losses,work=j.pending})
end

local function persist(game,j)
  j.guard=j.pending and snapshot(game.save,j) or nil
  assert(game:writeSave(),"discard this Game and reload the native slot")
end

local function state(save,t,side)
  local j=journal(save)
  assert((side==1 or side==2) and j.owner==t.players[side])
  assert(t.players[1]~=t.players[2] and type(t.id)=="string" and #t.id>0)
  local p=j.pending
  if p then
    assert(j.guard==snapshot(save,j),"pending assets changed")
    assert(S.encode(p.terms)==S.encode(t) and p.side==side,"different agreement")
    return p.phase,j
  end
  local past=j.history[t.id]
  if past then
    assert(past.terms==S.encode(t),"operation ID reused")
    return past.phase,j
  end
  return "absent",j
end

local function finish(j,t,phase)
  j.history[t.id]={terms=S.encode(t),phase=phase}
  j.pending=nil
end

local function addXP(game,slot,gain,queue)
  local mon=game.save.party[slot]
  local data=game.data
  local def=data.pokemon[mon.species]
  mon.exp=mon.exp+gain
  local level=Growth.levelForExp(def.growthRate,mon.exp,100,data.growth_rates)
  if level==mon.level then return end
  -- A fractional level span cannot cross more than one normal level.
  assert(level==mon.level+1)
  local stats=Stats.calc(def,level,mon.dvs,mon.statExp)
  Experience.commit(data,mon,{level=level,stats=stats,hp=mon.hp+(stats.hp-mon.stats.hp)})
  if #Experience.movesLearnedAt(def,level)>0 then
    table.insert(queue,{kind="moves",slot=slot})
  end
  if Evolution.pendingFor(game,mon,{kind="levelup"}) then
    table.insert(queue,{kind="levelup",slot=slot})
  end
end

local function applyBattle(game,j,reward,queue)
  local save=game.save
  save.money=save.money+reward.amount
  j.wins,j.losses=j.wins+reward.wins,j.losses+reward.losses
  for slot in ipairs(save.party) do
    local gain=reward.xp[slot]
    if gain and gain>0 then addXP(game,slot,gain,queue) end
  end
end

local function applyTrade(game,p)
  local party=game.save.party
  local session=Protocol.TradeSession.new(game.data,party,{strict=true})
  session:handle({type="party",mons={p.terms.offers[3-p.side]}})
  assert(session.stage=="picking" and session:canPick(p.slot))
  session:pick(p.slot)
  session:handle({type="pick",index=1})
  assert(session.stage=="confirming")
  -- Both positive confirmations already persisted before this point.
  session:confirm(true)
  session:handle({type="confirm",ok=true})
  assert(session.stage=="done")
  local received,evolution=session:apply(game)
  assert(received==party[#party])
  if evolution then table.insert(p.queue,{kind="trade",slot=#party}) end
end

return function(Rewards)
  local J={}

  function J.receipt(save,t,side)
    local phase=state(save,t,side)
    return {side=side,terms=S.encode(t),phase=phase}
  end

  -- Reopen a pending operation without reconstructing a lost battle.
  function J.pending(save)
    local p=journal(save).pending
    if not p then return end
    state(save,p.terms,p.side)
    return assert(S.decode(S.encode(p.terms))),p.side
  end

  local function battleReward(game,t,side,localChoice,disconnected)
    assert(t.winner==1 or t.winner==2)
    assert(t.cash>=0 and t.cash%1==0 and Rewards.affordable(game.save.money,t.cash))
    assert(Rewards.rates[t.size] and #localChoice.order==t.size)
    local used={}
    for _,slot in ipairs(localChoice.order) do
      assert(game.save.party[slot] and not used[slot])
      used[slot]=true
    end
    return Rewards.preview({side=side,winner=t.winner,size=t.size,cash=t.cash,game=game,
      order=localChoice.order,engine={entered={[side]=localChoice.entered}}},disconnected)
  end

  -- Only a terminal disconnect verdict from the majority room can
  -- settle without a peer. Never open a money transfer in this path.
  function J.expiredWin(game,t,side,localChoice)
    local phase,j=state(game.save,t,side)
    assert(phase=="absent" and t.kind=="expiry" and t.winner==side)
    assert(t.verdict==(side==1 and "secondlost" or "firstlost"))
    local reward=battleReward(game,t,side,localChoice,true)
    assert(reward.amount==0)
    local p={terms=assert(S.decode(S.encode(t))),side=side,phase="released",queue={}}
    applyBattle(game,j,reward,p.queue)
    if #p.queue==0 then finish(j,t,"released") else j.pending=p end
    persist(game,j)
  end

  function J.prepare(game,t,side,localChoice)
    local phase,j=state(game.save,t,side)
    assert(phase=="absent" and t.confirmed[1] and t.confirmed[2])
    local p={terms=assert(S.decode(S.encode(t))),side=side,phase="prepared",queue={}}
    if t.kind=="trade" then
      p.slot=localChoice
      local offered=Protocol.packMon(game.save.party[p.slot])
      assert(S.encode(offered)==S.encode(t.offers[side]))
      assert(Protocol.unpackMon(game.data,t.offers[3-side],{strict=true}))
    else
      assert(t.kind=="battle")
      p.reward=battleReward(game,t,side,localChoice,false)
    end
    j.pending=p
    persist(game,j)
  end

  -- Reconcile one side from a freshly reloaded peer receipt. An absent
  -- peer cannot authorize a mutation. It must first durably reject the
  -- operation so that a late prepare cannot revive a cancelled exchange.
  function J.advance(game,t,side,peer)
    local phase,j=state(game.save,t,side)
    assert(peer.side==3-side and peer.terms==S.encode(t))
    local other=peer.phase
    local p=j.pending
    if phase=="absent" and other=="prepared" then
      finish(j,t,"cancelled")
    elseif phase=="prepared" and other=="cancelled" then
      finish(j,t,"cancelled")
    elseif phase=="prepared" and (other=="prepared" or other=="applied") then
      if t.kind=="trade" then applyTrade(game,p)
      else applyBattle(game,j,p.reward,p.queue) end
      p.phase="applied"
    elseif phase=="applied" and (other=="applied" or other=="released") then
      if #p.queue==0 then finish(j,t,"released") else p.phase="released" end
    else
      return false
    end
    persist(game,j)
    return true
  end

  -- The native callback and completed queue entry share a save. A crash
  -- inside a prompt reloads the last completed step, including its party.
  function J.prompt(game,t,side)
    if game.fixturePrompt then return false end
    local phase,j=state(game.save,t,side)
    if phase~="released" or not j.pending then return false end
    local q=j.pending.queue
    local task=assert(q[1])
    local mon=game.save.party[task.slot]
    game.fixturePrompt=true
    local function done()
      assert(game.fixturePrompt and table.remove(q,1)==task)
      game.fixturePrompt=nil
      if #q==0 then finish(j,t,"released") end
      persist(game,j)
    end
    if task.kind=="moves" then Evolution.learnEvolutionMoves(game,mon,done)
    else Evolution.request(game,mon,{kind=task.kind},done) end
    return task.kind
  end

  return J
end
