-- Feed agreed actions to a temporary level-50
-- LinkBattle, without changing Wire, LinkState, the live stack or game.save.
return function(mod,turn,damage)
  local Engine={}
  Engine.__index=Engine

  local function action(owner,move,input)
    -- Match the legacy priority fallback in Gen1Recomp's TurnOrder.
    move=move or {}
    local priority=move.priority or (move.id=="QUICK_ATTACK" and 1 or move.id=="COUNTER" and -1 or 0)
    return {speed=require("src.battle.TurnOrder").effectiveSpeed(owner),
      priority=priority,grade=input.grade,used=input.used,limit=input.limit}
  end

  local function attach(run,battle)
    run.removeOrder=mod.hooks:wrap("battle.turn_order",function(nextFn,a,am,b,bm,ctx)
      if a~=battle.player or b~=battle.enemy or not run.inputs then return nextFn() end
      local first=action(run.owners[1],run.moves[1],run.inputs[1])
      local second=action(run.owners[2],run.moves[2],run.inputs[2])
      local order=turn.order(first,second)
      if order=="none" then return run.side==1 end -- no roll, both skip
      if order~="tie" then return order==(run.side==1 and "host" or "guest") end
      if first.speed==second.speed then return nextFn() end
      -- An adjusted tie need not be a raw Speed tie. Ask native ordering
      -- for its shared coin flip with equal speeds, retaining guest inversion.
      return nextFn(a,am,a,bm,ctx)
    end)

    run.removeMove=mod.events:on("battle.move_used",function(e)
      if battle~=e.battle or not run.inputs then return end
      local i=e.user==e.battle.player and run.side or 3-run.side
      run.armed[e.user]=nil
      if not e.isCalled and e.move==run.moves[i] then
        run.order=run.order..i
        run.armed[e.user]=e.move
      end
    end)
    run.removeDamage=mod.hooks:wrap("battle.damage",function(nextFn,c)
      if battle~=c.battle or not run.inputs or run.armed[c.user]~=c.move
          or (c.opts and c.opts.typeless) then return nextFn() end
      local i=c.user==c.battle.player and run.side or 3-run.side
      if c.target~=(i==run.side and battle.enemy or battle.player) then return nextFn() end
      run.armed[c.user]=nil
      local input=run.inputs[i]
      if input.native then return nextFn() end
      local grade=input.power or input.grade
      return damage.graded(nextFn,c,grade=="first" or grade=="retry")
    end)
  end

  -- Both actions have already crossed the room channel. LinkBattle only
  -- receives the remote action once. It never parses a quiz packet.
  local function adapter()
    local net={}
    function net:update() end
    function net:send(msg)
      if msg.type=="action" then
        assert(msg.kind=="move" or msg.kind=="switch" or msg.kind=="struggle" or msg.kind=="locked")
      else
        assert(msg.type=="hash")
      end
    end
    function net:poll()
      if not self.remote then return {} end
      local input=self.remote
      self.remote=nil
      return {{type="action",kind=input.kind or "move",slot=input.slot,index=input.index}}
    end
    return net
  end

  function Engine.new(data,side,seed,fixture,opponent)
    local Link=require("src.link.LinkBattle")
    local Protocol=require("src.link.Protocol")
    -- Pair test defaults to a low-damage mirror. Matches supply both copies.
    local party=fixture or {{species="ONIX",level=12,moves={{id="TACKLE",pp=17}}}}
    local save={player={name="LAB"},party={},inventory={},pokedex={seen={},owned={}},
      options={animations=false,textSpeed=1}}
    save.party[1]=assert(Protocol.unpackMon(data,party[1],{strict=true,forceLevel=50}))
    local function confirm(_,key) return key=="a" end
    local game={save=save,data=data,input={wasPressed=confirm,isDown=confirm}}
    local net=adapter()
    local b=assert(Link.new(game,net,{role=side==1 and "host" or "guest",
      myParty=party,theirParty=opponent or party,theirName="LAB",strict=true,forceLevel=50,
      seed=seed,ruleset="gen1_faithful"}))
    -- No battle intro, command menu or finish path. Only advance the native
    -- turn queue, with the lab screen presenting the summary.
    b.phase="menu"
    local run=setmetatable({battle=b,net=net,side=side,owners={[side]=b.player,[3-side]=b.enemy}},Engine)
    run.parties={[side]=b.playerParty,[3-side]=b.enemyParty}
    run.active,run.entered,run.carry={1,1},{{true},{true}},{}
    if opponent then
      -- Native LinkBattle queues the party picker after the turn hash.
      -- The room instead exchanges both free replacements together, even
      -- on a double KO. No menu or finish handler can touch the live game.
      b.playerMonFainted=function() end
      b.enemyMonFainted=function() end
    end
    local execute=b.executeAction
    function b:executeAction(user,target,move)
      local i=user==self.player and side or 3-side
      if run.inputs[i].grade=="timeout" then
        -- Same no-slot flinch on both machines, including status checks.
        user.flinched=true
        move={}
      end
      return execute(self,user,target,move)
    end
    attach(run,b)
    return run
  end

  function Engine:replace(i,index)
    local b=self.battle
    local mon=self.parties[i][index]
    assert(self.owners[i].mon.hp<=0 and mon and mon.hp>0)
    local owner=require("src.battle.BattleState").makeBattler(b.data,mon,i==self.side,nil)
    if i==self.side then b.player=owner else b.enemy=owner end
    b:syncSides()
    self.owners[i],self.active[i],self.entered[i][index],self.carry[i]=owner,index,true,nil
  end

  local function begin(run,pair)
    local b=run.battle
    assert(pair.turn==(b.turnCount or 0)+1 and pair.side==run.side)
    run.inputs,run.order,run.moves,run.armed,run.frames=pair.inputs,"",{},{},0
    for i,owner in ipairs(run.owners) do
      local input=run.inputs[i]
      if input.kind~="switch" then
        local slot=input.instance or assert(owner.curMoves[input.slot])
        input.instance=slot
        run.moves[i]=slot.id and b:moveDef(slot)
        if input.kind=="locked" and run.carry[i] and run.carry[i].slot==slot then
          input.native,input.power=false,run.carry[i].grade
        end
      end
    end
    b:clearTurnFlinches()
    local mine=run.inputs[run.side]
    run.net.remote=run.inputs[3-run.side]
    if mine.kind=="switch" then b:resolveSwitch(b.playerParty[mine.index])
    else b:resolveTurn(mine.instance) end
  end

  local function capture(run,pair)
    local b,n=run.battle,pair.turn
    run.owners[run.side],run.owners[3-run.side]=b.player,b.enemy
    local live={}
    for i,owner in ipairs(run.owners) do
      local input=run.inputs[i]
      for j,mon in ipairs(run.parties[i]) do
        if mon.hp>0 then live[i]=true end
        if mon==owner.mon then run.active[i],run.entered[i][j]=j,true end
      end
      run.carry[i]=nil
      if input.instance and not input.native and input.grade~="timeout"
          and b:menuLockedAction(owner)==input.instance then
        run.carry[i]={slot=input.instance,grade=input.power or input.grade}
      end
    end
    if not live[1] or not live[2] then
      run.winner=live[1] and 1 or live[2] and 2 or 0
    end
    local parts=b.localParts[n]
    pair.hash=require("src.link.Fingerprint").digest(table.concat({
      pair.id,n,run.inputs[1].wire,run.inputs[2].wire,run.order,b.rngDraws,
      b.localHashes[n],parts.actives,parts.volatile,parts.bench,
      run.active[1],run.active[2],run.winner or "-"},"|"))
    run.inputs,run.armed=nil,nil
    b.localHashes[n-1],b.localParts[n-1]=nil,nil
  end

  function Engine:step(pair)
    if not pair.inputs or pair.hash then return end
    local b=self.battle
    if not self.inputs then begin(self,pair) end
    for _=1,16 do
      self.frames=self.frames+1
      assert(self.frames<=5000 and not b.result,"Incomplete turn")
      b:update(1/60)
      if b.localHashes[pair.turn] and b.phase=="menu" then
        capture(self,pair)
        return
      end
    end
  end

  function Engine:close()
    local b=self.battle
    if not b then return end
    self.removeOrder()
    self.removeMove()
    self.removeDamage()
    b.executeAction=nil
    self.battle=nil
    b:exit()
  end
  return Engine
end
