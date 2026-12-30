-- Pair tests use disposable history. Challenges use the current local
-- playthrough and share the solo deck, spacing and profile.
return function(mod,bank,Q,makeDeck,makeMastery,Timer,view,Pair,Engine)
  local Quiz={}
  Quiz.__index=Quiz
  function Quiz.new(data,pair,localPlayer)
    local name=mod.options:get("topic")
    if not bank.byTopic[name] then name=bank.names[1] end
    if localPlayer then
      return setmetatable({pair=pair,topic=name,profile=localPlayer.game,mastery=localPlayer.mastery,
        deck=localPlayer.deck,number=localPlayer.number,data=data,footer="SELECT Read START Timers"},Quiz)
    end
    local roll=Q.random(os.time()+math.floor(love.timer.getTime()*1000000))
    local memory={log=mod.log,storage={read=function() return nil,"not_found" end,
                                      write=function() return true end}}
    return setmetatable({pair=pair,topic=name,profile={save={}},mastery=makeMastery(memory,bank),
      deck=makeDeck(Q,bank,roll),data=data,footer="SELECT Read START Timers"},Quiz)
  end
  function Quiz:close()
    if self.engine then self.engine:close() end
  end

  function Quiz:start()
    local p=self.pair
    if not self.engine then self.engine=Engine.new(self.data,p.side,12854+p.id) end
    self:ask()
  end

  function Quiz:ask()
    local p=self.pair
    self.turn=p.turn
    if not self.card or self.correct then
      self.card=self.deck.next(self.topic,self.number or p.id,self.mastery.history(self.profile,self.topic),
        mod.options:get("spaced")~="off",mod.options:get("adaptive")~="off")
    end
    self.title="P"..p.side.." Turn "..p.turn..(self.card.recorded and " Retry" or "")
    local seconds=p.limits[p.side]/1000
    self.clock={total=seconds,left=seconds}
    Timer.resume(self.clock)
  end

  function Quiz:submit(result)
    local clock,q=self.clock,self.card
    local limit=self.pair.limits[self.pair.side]
    local used=result=="timeout" and limit or math.min(limit-1,math.floor((clock.total-clock.left)*1000))
    self.pair:commit(result,math.max(0,used))
    self.clock,self.reader=nil,nil
    self.correct=result=="right"
    if not q.recorded then
      q.seconds=used/1000
      local ok,err=pcall(self.mastery.record,self.profile,q,result,false)
      q.recorded=true
      if not ok then mod.log:warn("Quizdex unavailable: %s",tostring(err)) end
    end
    if result=="wrong" then
      q.tried[q.cursor]=true
      self.deck.miss(q)
      self.reader=view.hint("Incorrect",q)
      self.reader.commit=true
    end
  end

  function Quiz:update(input,dt)
    local p=self.pair
    if p.error or p.stopping or not p.side then return end
    if self.turn~=p.turn then self:start();return end
    if p.mine and not self.reader then
      self.engine:step(p)
      if p.pass and input:wasPressed("a") then
        if p.turn<Pair.rounds then p.advance=true else return "done" end
      end
      return
    end
    self:answer(input,dt)
  end

  function Quiz:answer(input,dt)
    if self.clock and Timer.expired(self.clock,dt) then self:submit("timeout");return end
    if self.reader then
      if view.advance(self.reader,input) then self.reader=nil end
      return
    end
    local q=self.card
    if input:wasPressed("select") then self.reader=view.inspect(q)
    elseif input:wasPressed("left") or input:wasPressed("right") then
      q.cursor=q.cursor+(q.cursor%2==1 and 1 or -1)
    elseif input:wasPressed("up") or input:wasPressed("down") then
      q.cursor=(q.cursor+1)%4+1
    elseif input:wasPressed("a") then
      if q.tried[q.cursor] then self.reader=view.hint("Try again",q)
      else self:submit(q.cursor==q.correct and "right" or "wrong") end
    end
  end
  return Quiz
end
