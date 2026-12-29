-- Stage 1 only. Feed an agreed pair of ordinary moves to an isolated
-- LinkBattle, without changing Wire, LinkState, the live stack or game.save.
return function(mod,turn,damage)
  local Engine={}
  Engine.__index=Engine

  local function action(owner,move,input)
    -- Match the legacy priority fallback in Gen1Recomp's TurnOrder.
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
      if c.target~=run.owners[3-i] then return nextFn() end
      run.armed[c.user]=nil
      local grade=run.inputs[i].grade
      return damage.graded(nextFn,c,grade=="first" or grade=="retry")
    end)
  end

  -- Both actions have already crossed the room channel. LinkBattle only
  -- receives the remote slot once, and never has to parse a quiz packet.
  local function adapter()
    local net={}
    function net:update() end
    function net:send(msg)
      if msg.type=="action" then
        assert(msg.kind=="move" and msg.slot==self.localSlot)
      else
        assert(msg.type=="hash")
      end
    end
    function net:poll()
      if not self.remote then return {} end
      local slot=self.remote
      self.remote=nil
      return {{type="action",kind="move",slot=slot}}
    end
    return net
  end

  function Engine.new(data,side,seed,fixture)
    local Link=require("src.link.LinkBattle")
    local Protocol=require("src.link.Protocol")
    -- A low-damage mirror matchup for two turns. Only the headless suite
    -- supplies a different packed fixture. No party ever crosses the LAN.
    local party=fixture or {{species="ONIX",level=12,moves={{id="TACKLE",pp=17}}}}
    local save={player={name="LAB"},party={},inventory={},pokedex={seen={},owned={}},
      options={animations=false,textSpeed=1}}
    save.party[1]=assert(Protocol.unpackMon(data,party[1],{strict=true,forceLevel=50}))
    local function confirm(_,key) return key=="a" end
    local game={save=save,data=data,input={wasPressed=confirm,isDown=confirm}}
    local net=adapter()
    local b=assert(Link.new(game,net,{role=side==1 and "host" or "guest",
      myParty=party,theirParty=party,theirName="LAB",strict=true,forceLevel=50,
      seed=seed,ruleset="gen1_faithful"}))
    -- No battle intro, command menu or finish path. Only advance the native
    -- turn queue, with the lab screen presenting the summary.
    b.phase="menu"
    local run=setmetatable({battle=b,net=net,side=side,owners={[side]=b.player,[3-side]=b.enemy}},Engine)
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

  function Engine:step(pair)
    if not pair.inputs or pair.hash then return end
    local b,n=self.battle,pair.turn
    if not self.inputs then
      assert(n==(b.turnCount or 0)+1 and pair.side==self.side)
      self.inputs,self.order,self.moves,self.armed,self.frames=pair.inputs,"",{},{},0
      for i,owner in ipairs(self.owners) do
        local slot=owner.curMoves[self.inputs[i].slot]
        assert(slot.pp>0)
        self.moves[i]=assert(b:moveDef(slot))
      end
      b:clearTurnFlinches()
      self.net.localSlot=self.inputs[self.side].slot
      self.net.remote=self.inputs[3-self.side].slot
      b:resolveTurn(b.player.curMoves[self.net.localSlot])
    end
    for _=1,16 do
      self.frames=self.frames+1
      assert(self.frames<=5000 and not b.result,"Incomplete lab turn")
      b:update(1/60)
      if b.localHashes[n] then
        local parts=b.localParts[n]
        pair.hash=require("src.link.Fingerprint").digest(table.concat({
          pair.id,n,self.inputs[1].wire,self.inputs[2].wire,self.order,b.rngDraws,
          b.localHashes[n],parts.actives,parts.volatile,parts.bench},"|"))
        self.inputs,self.armed=nil,nil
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
