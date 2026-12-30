-- One invitation panel, opened from the map or over the room menu.
return function(Trade,Match,Lobby,Recovery)
  local R={}
  R.__index=R
  local sizes={1,3,6}
  local wins={firstout=2,secondout=1,firstlost=2,secondlost=1}
  local results={void="No majority",firstout="P1 forfeited",secondout="P2 forfeited",
    firstlost="P1 disconnected",secondlost="P2 disconnected",funds="Prize unavailable",timers="Host must set timers",short="Party too small",
    failed="Match stopped",complete="Match complete",declined="Invite declined",cancelled="Cancelled",
    left="Player left",busy="Player unavailable",swapped="Test trade complete"}

  function R.new(room,game)
    return setmetatable({room=room,data=game.data,game=game},R)
  end

  function R:start(slot,revision)
    self.draft={slot=slot,revision=revision,page="choose",choice=1,format=1,cash=0,digit=6}
  end

  function R:active()
    return self.draft or self.room.command or self.room.invitation
  end

  local function compose(self,d,hit)
    if hit("b") then
      if d.page=="choose" then self.draft=nil
      elseif d.page=="price" then d.page="format"
      else d.page="choose" end
      return
    end
    local delta=hit("up") and 1 or hit("down") and -1 or 0
    local move=hit("right") and 1 or hit("left") and -1 or 0
    local size
    if d.page=="choose" then
      if delta~=0 then d.choice=3-d.choice end
      if hit("a") then
        if d.choice==1 then d.page="format" else size=0 end
      end
    elseif d.page=="format" then
      d.format=(d.format-1+move-delta)%3+1
      if hit("a") then d.page="price" end
    else
      d.digit=(d.digit-1+move)%6+1
      local power=10^(6-d.digit)
      local old=math.floor(d.cash/power)%10
      d.cash=math.floor(d.cash+((old+delta)%10-old)*power)
      if hit("a") then size=sizes[d.format] end
    end
    if size then
      self.room:invite(d.slot,d.revision,size,size==0 and 0 or d.cash)
      self.draft=nil
    end
  end

  function R:close()
    if self.match then self.match:close() end
    self.overlay=nil
  end

  local idle={wasPressed=function() return false end}
  function R:controls(hit,dt)
    local r=self.room
    local v=r.invitation
    if self.match and v and v.phase=="battle" and Recovery.paused(r,v.other) then
      Recovery.pause(self.match,r.clock())
      return
    end
    if r.command or r.quiet then return end
    if not v then
      if self.draft then compose(self,self.draft,hit) end
      return
    end
    self.draft=nil
    if r.changedHost then
      r.changedHost=nil
      if v.phase=="battle" and self.match and self.match.phase=="final" then
        r:respond("finish")
        return
      end
    end
    -- Consume any button already pressed when a new question appears.
    if self.id~=v.id or self.phase~=v.phase then
      self.id,self.phase,self.choice=v.id,v.phase,1
      if v.phase=="battle" then
        self.match=Match.new(r,self.game,v)
      elseif v.done then
        if self.match and wins[v.phase] then
          self.match:result(wins[v.phase],v.phase=="firstlost" or v.phase=="secondlost")
        end
        self:close()
      end
      if v.phase=="pick" then
        self.trade=Trade.new(self.data,r.slot,v.other)
      elseif v.phase=="confirm" then self.trade:review(v)
      elseif v.phase=="swapped" then self.trade:finish(v) end
      return
    end
    local side=v.side
    if v.done then
      if self.match and self.match.reward and hit("select") then
        self.breakdown=not self.breakdown
        return
      end
      if hit("a") or hit("b") then
        r:respond("back")
        self.trade,self.match,self.breakdown=nil,nil,nil
      end
      return
    end
    if v.phase=="battle" then
      local m=self.match
      Recovery.resume(m,r.clock())
      if self.overlay then
        m:update(idle,dt)
        self.overlay:controls(hit,true)
        if not self.overlay.page then self.overlay=nil end
      elseif hit("start") then
        m:update(idle,dt)
        self.overlay=Lobby.new(r)
        self.overlay:players()
      else m:update(self.game.input,dt) end
      return
    end
    if hit("up") or hit("down") then self.choice=3-self.choice end
    if v.phase=="offered" and side==2 then
      if hit("b") then r:respond("decline")
      elseif hit("a") then r:respond(self.choice==1 and "decline" or "accept") end
    elseif v.phase=="pick" and v.picks[side]==0 and hit("a") then
      self.trade:pick(self.choice)
      r:respond("pick"..self.choice)
    elseif v.phase=="confirm" and not v.confirmed[side] and (hit("a") or hit("b")) then
      local ok=hit("a") and self.choice==2
      self.trade:confirm(ok)
      r:respond(ok and "yes" or "cancel")
    elseif hit("b") and not v.confirmed[side] then r:respond("cancel") end
  end

  local function terms(size,cash)
    if size==0 then return "Disposable parties" end
    return size.."v"..size.."   Prize "..cash
  end
  local function healthLabel(u) return u.mon.species.." HP "..u.mon.hp end
  local function name(mon) return mon.species.." Lv"..mon.level end

  function R:draw(ui)
    local r=self.room
    local d,v=self.draft,r.invitation
    local line,row,option=ui.line,ui.row,ui.option
    if self.match and self.match.paused and v and v.phase=="battle" then
      row(34,"Battle paused",ui.sun)
      line(61,"Waiting for players")
      line(83,"Reconnect over Wi-Fi")
      return
    end
    if r.command or r.quiet then
      row(42,r.quiet and "Lost signal" or "Sending...",ui.sun)
      line(68,"Waiting for room")
      return
    end
    if not v then
      row(3,"Invite player #"..d.slot,ui.mint)
      if d.page=="choose" then
        option(32,"Challenge",d.choice==1)
        option(52,"Trade test",d.choice==2)
        line(78,d.choice==1 and "Lv50 quiz battle" or "Disposable parties")
        line(96,d.choice==1 and "Quizdex counts" or "No save changes",ui.sun)
        line(128,"A Select   B Back")
      elseif d.page=="format" then
        line(26,"Battle format",ui.sun)
        for i,n in ipairs(sizes) do option(26+20*i,n.."v"..n,d.format==i) end
        line(106,"No XP or payout")
        line(128,"A Prize   B Back")
      else
        line(26,sizes[d.format].."v"..sizes[d.format].."  Test prize",ui.sun)
        local value=string.format("%06d",d.cash)
        option(45,value:sub(1,d.digit-1).."["..value:sub(d.digit,d.digit).."]"..value:sub(d.digit+1),true)
        line(68,"Left/right  Move")
        line(82,"Up/down     Change")
        line(103,"No money moves",ui.sun)
        line(128,"A Send   B Back")
      end
      return
    end
    local side=v.side
    local choice=self.choice
    local trade=v.size==0
    if v.phase=="battle" then
      if self.overlay then return self.overlay:draw(ui,self.match.quiz or {}) end
      return self.match:draw(ui)
    end
    local label=trade and "Trade test" or "Challenge"
    row(3,label.."   #"..v.other,ui.mint)
    if v.done then
      if self.match and self.match.reward and (v.phase=="complete" or wins[v.phase]) then
        local m=self.match
        if self.breakdown then
          row(3,"XP preview by slot",ui.mint)
          for i,index in ipairs(m.order) do
            local mon=m.game.save.party[index]
            local earned=m.reward.xp[index]
            local amount=earned and "+"..earned or m.engine.entered[side][i] and "0" or "Bench"
            line(7+i*16,"#"..index.." "..mon.species.." "..amount,earned and ui.sun or nil)
          end
          line(125,"SELECT Back   A Done")
          return
        end
        line(23,m.winner==0 and "Draw" or m.winner==side and "You won" or "You lost",ui.sun)
        line(40,v.phase~="complete" and results[v.phase] or "Turn "..m.turn.."   "..m.hash:sub(1,8))
        line(55,"You "..healthLabel(m.engine.owners[side]))
        line(68,"Foe "..healthLabel(m.engine.owners[3-side]))
        line(84,"Preview only   "..m.reward.wins.."W "..m.reward.losses.."L",ui.sun)
        line(98,string.format("%d XP   Cash %+d",m.reward.total,m.reward.amount),ui.mint)
        option(117,"A Done   SELECT XP",true)
        return
      end
      line(28,results[v.phase],ui.sun)
      if v.phase=="swapped" then
        line(49,"Sent "..name(self.trade.sent))
        line(65,"Got  "..name(self.trade.received))
      else
        line(50,terms(v.size,v.cash))
        if v.phase=="failed" then line(67,"Check game versions")
        elseif v.phase=="funds" then line(67,"Try less or zero") end
      end
      line(93,trade and "No save changes" or "No XP or payout")
      option(117,"A  Done",true)
    elseif v.phase=="offered" then
      line(23,terms(v.size,v.cash))
      line(39,trade and "No save changes" or "Lv50  Quizdex counts",ui.sun)
      if side==1 then
        line(72,"Waiting for reply")
        line(128,"B Cancel")
      else
        line(60,"Accept invitation?")
        option(79,"Decline",choice==1)
        option(99,"Accept",choice==2)
        line(128,"A Select   B Decline")
      end
    elseif v.phase=="pick" then
      line(26,"Choose a test offer")
      if v.picks[side]==0 then
        for i,mon in ipairs(self.trade.session.party) do option(28+20*i,name(mon),choice==i) end
        line(128,"A Offer   B Cancel")
      else
        line(52,"Waiting for #"..v.other)
        line(128,"B Cancel")
      end
      line(96,"Disposable parties",ui.sun)
    elseif v.phase=="confirm" then
      line(24,"Give "..name(self.trade.sent))
      line(40,"Get  "..name(self.trade.expected))
      line(58,"Test parties only",ui.sun)
      if v.confirmed[side] then line(85,"Waiting for #"..v.other)
      else
        option(79,"Cancel",choice==1)
        option(99,"Confirm trade",choice==2)
        line(128,"A Select   B Cancel")
      end
    end
  end

  return R
end
