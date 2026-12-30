-- Local match controller. No real party is given to LinkBattle. Exchange
-- an ordered team once, then commands, state checks and free replacements.
return function(mod,Team,Action,Engine,Quiz,learner,draw,Rewards)
  local M={}
  M.__index=M

  function M.new(room,game,v)
    local s=setmetatable({room=room,game=game,id=v.id,side=v.side,size=v.size,other=v.other,
      cash=v.cash,phase="check",turn=0,seq=1,order={},selected={},cursor=1,retry={}},M)
    local party=game.save.party or {}
    if #party<v.size then room:respond("short");return s end
    if not Rewards.affordable(game.save.money,v.cash) then room:respond("funds");return s end
    local fp=require("src.link.Fingerprint")
    local version=require("src.core.Version")
    s.check=fp.digest(table.concat({Team.rules,version.engine,version.linkProtocol,fp.compute(game.data,{}),
      v.size,v.cash,room.room,v.id},"|"))
    return s
  end

  function M:close()
    if self.engine then self.engine:close() end
  end

  local function exchange(s,msg)
    local reply,limits=s.room:exchange(s.id,s.seq,msg)
    if reply then s.seq=s.seq+1 end
    return reply,limits
  end

  local function scroll(s,hit,count)
    local delta=hit("up") and -1 or hit("down") and 1 or 0
    if delta~=0 then s.cursor=(s.cursor-1+delta)%count+1;s.note=nil end
  end

  local function chooseTeam(s,hit)
    local party=s.game.save.party
    scroll(s,hit,math.min(6,#party))
    if hit("b") then
      local index=table.remove(s.order)
      if not index then s.room:respond("cancel");return end
      s.selected[index],s.cursor=nil,index
    elseif hit("a") and not s.selected[s.cursor] then
      table.insert(s.order,s.cursor)
      s.selected[s.cursor]=#s.order
      if #s.order==s.size then s.phase="review"
      else repeat s.cursor=s.cursor%#party+1 until not s.selected[s.cursor] end
    end
  end

  local function setup(s)
    local peer=exchange(s,s.team)
    if not peer then return end
    local data=s.game.data
    local mine=assert(Team.decode(data,s.team,s.size))
    local theirs=assert(Team.decode(data,peer,s.size))
    local teams={[s.side]=s.team,[3-s.side]=peer}
    s.start=require("src.link.Fingerprint").digest(s.check.."|"..teams[1].."|"..teams[2])
    s.engine=Engine.new(data,s.side,tonumber(s.start:sub(1,7),16),mine,theirs)
    s.quiz=Quiz.new(data,s,learner(s.game))
    s.phase="ready"
  end

  function M:commit(result,used)
    assert(not self.mine)
    local wire=table.concat({self.kind,self.pick,result,used},",")
    self.mine=assert(Action.decode(self.engine,self.side,wire,self.limits[self.side],self.retry[self.side]))
    self.phase="send"
  end

  function M:result(winner,disconnected)
    if not self.engine or self.turn==0 then return end
    self.winner=winner
    self.reward=Rewards.preview(self,disconnected)
    self.hash=self.hash or self.start
  end

  local function choose(s,kind,pick)
    s.kind,s.pick=kind,pick or 0
    if kind=="move" or kind=="struggle" then
      s.phase="quiz"
      s.quiz:ask()
    else s:commit("skip",0) end
  end

  local function nextTurn(s)
    -- Both summaries have been dismissed. Snapshot the timers once here,
    -- including after an incorrect answer or a skipped question.
    local ready="go,"..(s.hash or s.start)
    local reply,limits=exchange(s,ready)
    if not reply then return end
    assert(reply==ready,"Different start states")
    s.phase,s.turn,s.cursor,s.limits="command",s.turn+1,1,limits
    s.mine,s.inputs,s.hash,s.note=nil,nil,nil,nil
    local b=s.engine.battle
    if b:menuLockedAction(b.player) then choose(s,"locked") end
  end

  local function command(s,hit)
    local e=s.engine
    local b=e.battle
    if s.phase=="command" then
      scroll(s,hit,3)
      if hit("b") then s.phase="leave";s.cursor=1
      elseif hit("a") then
        if s.cursor==3 then s.phase="leave";s.cursor=1
        elseif s.cursor==2 then s.phase="party";s.cursor=1
        else
          local kind=Action.fight(e,s.side)
          if kind=="move" then s.phase="moves";s.cursor=1
          else choose(s,kind) end
        end
      end
    elseif s.phase=="leave" then
      scroll(s,hit,2)
      if hit("a") and s.cursor==2 then s.room:respond("forfeit")
      elseif hit("a") or hit("b") then s.phase=s.confirmReturn or "command";s.confirmReturn=nil;s.cursor=1 end
    elseif s.phase=="moves" then
      scroll(s,hit,#b.player.curMoves)
      if hit("b") then s.phase="command";s.cursor=1
      elseif hit("a") and Action.available(b.player,s.cursor) then choose(s,"move",s.cursor) end
    else
      scroll(s,hit,s.size)
      if hit("b") and s.phase=="party" then s.phase="command";s.cursor=2
      elseif hit("a") and s.cursor~=e.active[s.side] and b.playerParty[s.cursor].hp>0 then
        if s.phase=="replace" then s.replacement=s.cursor;s.phase="swap"
        else choose(s,"switch",s.cursor) end
      end
    end
  end

  local function collect(s)
    local wire=exchange(s,s.mine.wire)
    if not wire then return end
    local i=3-s.side
    local other=assert(Action.decode(s.engine,i,wire,s.limits[i],s.retry[i]),"Illegal action")
    s.inputs={[s.side]=s.mine,[i]=other}
    for j,a in ipairs(s.inputs) do
      if a.quiz then s.retry[j]=a.grade=="wrong" or a.grade=="timeout" end
    end
    s.phase="resolve"
  end

  local function replacements(s)
    local wire=exchange(s,"replace,"..s.replacement)
    if not wire then return end
    local other=assert(tonumber(wire:match("^replace,([0-6])$")))
    local picks={[s.side]=s.replacement,[3-s.side]=other}
    for i,index in ipairs(picks) do
      if index==0 then assert(s.engine.owners[i].mon.hp>0)
      else s.engine:replace(i,index) end
    end
    s.hash=s.hash..","..picks[1]..","..picks[2]
    s.phase="ready"
  end

  local function update(s,input,dt)
    local function hit(key) return input:wasPressed(key) end
    if s.quiz and (s.quiz.clock or s.quiz.reader) then
      s.quiz:answer(input,dt)
      return
    end
    local phase=s.phase
    if phase=="check" then
      local reply=exchange(s,s.check)
      if reply then assert(reply==s.check,"Different engine or battle data");s.phase="team" end
    elseif phase=="team" then chooseTeam(s,hit)
    elseif phase=="review" then
      if hit("b") then
        s.phase,s.cursor="team",table.remove(s.order)
        s.selected[s.cursor]=nil
      elseif hit("a") then
        s.team=Team.encode(s.game.save.party,s.order,s.size)
        s.phase="teams"
      end
    elseif phase=="teams" then setup(s)
    elseif phase=="ready" then nextTurn(s)
    elseif phase=="swap" then replacements(s)
    elseif phase=="send" then collect(s)
    elseif phase=="resolve" then
      s.engine:step(s)
      if s.hash then s.phase="verify" end
    elseif phase=="verify" then
      local reply=exchange(s,s.hash)
      if reply then
        assert(reply==s.hash,"Divergent turn")
        s.phase="summary"
        if s.engine.winner then
          s:result(s.engine.winner,false)
          s.room:respond("finish")
          s.phase="final"
        end
      end
    elseif phase=="summary" then
      if hit("a") then
        local b=s.engine.battle
        if b.player.mon.hp<=0 then s.phase="replace";s.cursor=1
        elseif b.enemy.mon.hp<=0 then s.phase="swap";s.replacement=0
        else s.phase="ready" end
      end
    elseif phase~="final" then command(s,hit) end
    if phase==s.phase and hit("b") then
      if phase=="check" or phase=="teams" or phase=="ready" and s.turn==0 then s.room:respond("cancel")
      elseif phase=="send" or phase=="ready" or phase=="swap" or phase=="verify" then
        s.confirmReturn=phase
        s.phase,s.cursor="leave",1
      end
    end
  end

  function M:update(input,dt)
    local ok,err=pcall(update,self,input,dt)
    if not ok then
      self:close()
      self.room:respond("failed")
      mod.log:warn("LAN battle stopped: %s",tostring(err))
    end
  end

  M.draw=draw
  return M
end
