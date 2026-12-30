-- Pokequiz. Only attach to supported live single-player encounters.
-- Do not patch the BattleState class, the move database or the party save.
return function(mod)
  local function part(file)
    local src = assert(mod:read(file), "Pokequiz missing " .. file)
    local chunk = assert(load(src, "@" .. file))
    return chunk()
  end
  local Q, view = part("questions.lua"), part("view.lua")
  local Attack,damage = part("attacks.lua"),part("quiz_damage.lua")
  local makeDeck = part("deck.lua")
  local Timer = part("timers.lua")
  local bank = Q.read(mod:read("questions.csv"))
  -- A local topic always takes precedence, including an older copy of the pack.
  local extra=mod:read("question_sets/Pikachu-Storm-Year12.csv")
  if extra then
    local ok,pack=pcall(Q.read,extra)
    if ok then
      for _,name in ipairs(pack.names) do
        if not bank.byTopic[name] then
          bank.names[#bank.names+1]=name
          bank.byTopic[name]=pack.byTopic[name]
        end
      end
    else
      mod.log:warn("Skipping Pikachu Storm: %s",tostring(pack))
    end
  end
  local roll = Q.random(os.time())
  local screenId = "PokequizQuiz"
  local choices = {}
  for i,name in ipairs(bank.names) do
    choices[i] = {name, name}
  end
  local settings={
    {key="topic",label="TOPIC",type="choice",default=bank.names[1],choices=choices},
    {key="mode",label="QUIZ",type="choice",default="fight",
      choices={{"FIGHT","fight"},{"AUTO","auto"},{"PRACTICE","practice"}}},
    {key="attack",label="MOVE",type="choice",default="auto",
      choices={{"AUTO","auto"},{"PICK","pick"}}},
    Timer.settings[1],Timer.settings[2],Timer.settings[3],
    {key="spaced",label="SPACED REVIEW",type="choice",default="on",
      choices={{"ON","on"},{"OFF","off"}}},
    {key="adaptive",label="ADAPTIVE",type="choice",default="on",
      choices={{"ON","on"},{"OFF","off"}}},
  }
  mod.options:define(settings)
  local makeMastery=part("mastery.lua")
  local mastery=makeMastery(mod,bank)
  local dexId=part("quizdex.lua")(mod,bank,mastery,view)
  local deck, previousSave, previousId, sequence = nil,nil,nil,0
  local function learner(game)
    local save=game.save
    local id=save and save.meta and save.meta.playthroughId
    if not deck or previousSave~=save or previousId~=id then
      deck=makeDeck(Q,bank,roll)
      previousSave,previousId=save,id
    end
    sequence=sequence+1
    return {game=game,deck=deck,mastery=mastery,number=sequence}
  end
  local turns=part("lan_turn.lua")
  local Pair=part("lan_pair.lua")
  local Engine=part("lan_battle.lua")(mod,turns,damage)
  local Quiz=part("lan_quiz.lua")(mod,bank,Q,makeDeck,makeMastery,Timer,view,Pair,Engine)
  local Lab=part("lan_lab.lua")(turns,Pair,part("lan_roster.lua"),part("lan_presence.lua"),part("lan_invite.lua"),part("lan_exchange.lua"),
    part("lan_recovery.lua"),part("lan_handoff.lua"))
  local sessions=part("lan_session.lua")(mod,part("lan_world.lua"))
  local Match=part("lan_match.lua")(mod,part("lan_team.lua"),part("lan_action.lua")(Attack),
    Engine,Quiz,learner,part("lan_match_view.lua")(view),part("lan_rewards.lua"))
  local Requests=part("lan_requests.lua")(part("lan_trade.lua"),Match,part("lan_lobby.lua"),part("lan_recovery.lua"))
  local labId=part("lan_screen.lua")(mod,view,Lab,Q.random,Quiz,part("lan_lobby.lua"),sessions,Requests)
  part("settings.lua")(mod,settings,view,bank,dexId,labId)

  -- An analytics failure must never block a move or change the grade.
  local function record(screen,result)
    local ok,err=pcall(mastery.record,screen.game,screen.card,result,screen.practice)
    if not ok then mod.log:warn("Quizdex could not record this result: %s",tostring(err)) end
  end

  local encounters = setmetatable({}, {__mode="k"})
  local checkMusic=part("music.lua")(mod,encounters)
  Attack.install(mod,encounters,damage)
  local function opt(key) return mod.options:get(key) end
  local function currentTopic()
    local name = opt("topic")
    return bank.byTopic[name] and name or bank.names[1]
  end
  local function alive(side)
    return side and side.mon and (side.mon.hp or 0)>0 and not side.faintQueued
  end
  local function supported(b)
    return b and (b.kind=="wild" or b.kind=="trainer")
      and not (b.safari or b.ghost or b.scopeReveal or b.demo or b.noCatch or b.link or b.result)
      and b.game and b.game.stack and b.chooseMenu and b.chooseMove and b.computeDamage
      and b.moveDef and b.effectRecord and b.resolveTurn
      and b.act and b.sayNext and b.enterCommandMenu and b.menuLockedAction and b.fightLockedAction
  end
  local function ready(b,phase)
    return supported(b) and b.game.stack:top()==b and b.phase==phase
      and alive(b.enemy) and alive(b.player) and not b.current and not b.waitingUI
      and not b.draining and not b.animPlaying and b.queue and #b.queue==0
      and not b:menuLockedAction(b.player) and not b:fightLockedAction(b.player)
  end

  local function close(screen)
    if screen.game.stack:top()~=screen then return false end
    screen.game.stack:pop()
    return true
  end
  local function timeout(screen)
    local b,s=screen.battle,screen.session
    if not close(screen) or encounters[b]~=s or not ready(b,screen.origin)
        or s.foe~=b.enemy.mon or screen.pick.owner~=b.player then return end
    -- No choice was made. Leave the card, its answer order and its
    -- previously tried choices intact for the next decision.
    record(screen,"timeout")
    s.clock,s.pending=nil,nil
    Timer.flinch(b)
  end
  local function submit(screen,correct)
    local b,s,pick=screen.battle,screen.session,screen.pick
    if not close(screen) or not ready(b,screen.origin) or s.foe~=b.enemy.mon then return end
    if not Attack.valid(b,pick) then return end
    -- First enter the game's normal move phase, then confirm the exact
    -- instance. It owns PP, initiative, accuracy, secondary effects and XP.
    if correct then
      s.card=nil
      -- Give separate feedback if the attack later misses or is blocked.
      if b.sayAuto then b:sayAuto(screen.card.justMastered and "Mastered!" or "Correct!",25) end
    end
    pick.correct,pick.turn,pick.armed=correct,(b.turnCount or 0)+1,false
    s.pending=pick
    if screen.origin=="menu" then s.nativeMenu(b,"fight") end
    if not pick.struggle and b.phase=="moveSelect" then s.nativeMove(b,pick.index) end
    if b.turnCount~=pick.turn then s.pending=nil end
  end
  local function update(screen,dt)
    if screen.session.lateMap then checkMusic(screen.battle,screen.session) end
    if not screen.card.recorded then Timer.measure(screen,dt) end
    -- Check the deadline before input, including while SELECT is open.
    if Timer.expired(screen.clock,dt) then return timeout(screen) end
    local input=screen.game.input
    local q=screen.card
    if screen.reader then
      if view.advance(screen.reader,input) then
        screen.reader=nil
        if screen.pendingAttack then submit(screen,false) end
      end
      return
    end
    if input:wasPressed("b") then close(screen); return end
    if input:wasPressed("select") then screen.reader=view.inspect(q);return end
    if input:wasPressed("left") or input:wasPressed("right") then
      q.cursor=q.cursor+(q.cursor%2==1 and 1 or -1)
    elseif input:wasPressed("up") or input:wasPressed("down") then
      q.cursor=(q.cursor+1)%4+1
    elseif input:wasPressed("a") then
      if q.tried[q.cursor] then
        screen.reader=view.hint("Try again",q)
      elseif q.cursor==q.correct then
        record(screen,"right")
        if screen.practice then
          screen.session.card=nil
          screen.reader=view.read(q.justMastered and "Mastered!" or "Super effective!",
            q.choices[q.correct].." is correct. Practice complete!")
          screen.pendingClose=true
        else
          submit(screen,true)
        end
      else
        record(screen,"wrong")
        q.tried[q.cursor]=true
        deck.miss(q)
        screen.pendingAttack=not screen.practice
        screen.reader=view.hint(screen.practice and "Try again" or "Incorrect",q)
        if screen.pendingAttack then
          screen.reader.commit=true
          screen.clock=nil -- the answer is locked in, so the hint can be read at leisure
        end
      end
    end
  end

  mod.content.screens:register(screenId, {new=function(game,b,session,practice,pick)
    local screen={game=game,battle=b,session=session,card=session.card,
                  practice=practice,pick=pick,origin=b.phase}
    screen.title=practice and "Practice" or (pick.move.name or pick.move.id)
    screen.footer="A: Pick  B: Back"
    if view.needsReader(screen.card) then screen.footer="SELECT: Read full text" end
    if pick and damage.immune(b,pick.move,b.enemy) then
      screen.footer=pick.selfKO and "Immune + self-KO!" or "Immune! B: Back"
    elseif pick and pick.selfKO then
      screen.footer="Self-KO!  B: Back"
    end
    if not practice and session.tier then
      session.clock=session.clock or Timer.new(session.tier,opt)
      screen.clock=session.clock
      Timer.resume(screen.clock)
    end
    Timer.startMeasure(screen)
    function screen:draw()
      local ok,err=pcall(view.draw,self)
      if not ok then self.failed=tostring(err) end
    end
    function screen:update(dt)
      if not self.failed then
        local ok,err=pcall(update,self,dt)
        if not ok then self.failed=tostring(err) end
        if self.pendingClose and not self.reader then close(self) end
      end
      if self.failed then
        self.session.disabled=true
        close(self)
        mod.log:warn("Quiz unavailable for this encounter: %s",self.failed)
      end
    end
    return screen
  end})

  local function nextCard(game,name,number)
    local spaced,adaptive=opt("spaced")~="off",opt("adaptive")~="off"
    local history
    if spaced or adaptive then history=mastery.history(game,name) end
    return deck.next(name,number,history,spaced,adaptive)
  end

  local function open(b,s,practice,pick)
    if s.disabled or not ready(b,b.phase) then return false end
    checkMusic(b,s)
    local name=currentTopic()
    -- Keep a missed question when a trainer sends out another opponent.
    s.foe=b.enemy.mon
    if not s.card or s.card.topic~=name then
      local ok,card=pcall(nextCard,b.game,name,s.number)
      if not ok then
        mod.log:warn("Quiz selection unavailable, using shuffle: %s",tostring(card))
        card=deck.next(name,s.number)
      end
      s.card=card
    end
    local ok,err=pcall(mod.ui.push,b.game,screenId,b,s,practice,pick)
    if not ok then
      s.disabled=true
      mod.log:warn("Unable to open quiz: %s",tostring(err))
      return false
    end
    return true
  end

  local function attach(b)
    if not supported(b) or encounters[b] then return end
    learner(b.game)
    local s={number=sequence,tier=Timer.tier(b),
             original=rawget(b,"chooseMenu"),entry=rawget(b,"enterCommandMenu"),
             selection=rawget(b,"chooseMove"),nativeMenu=b.chooseMenu,nativeMove=b.chooseMove}
    encounters[b]=s
    checkMusic(b,s,true)
    local enter=b.enterCommandMenu
    local function available(self)
      if opt("mode")=="practice" or opt("attack")=="pick" or not ready(self,"menu") then return end
      if self.player.mon.status=="SLP" or self.player.mon.status=="FRZ" then return end
      return Attack.auto(self,damage)
    end
    s.choose=function(self,choice,...)
      if choice=="fight" then
        local pick=available(self)
        if pick and open(self,s,false,pick) then return true end
      end
      return s.nativeMenu(self,choice,...)
    end
    s.move=function(self,index,...)
      if opt("mode")~="practice" and ready(self,"moveSelect") then
        local pick=Attack.at(self,index)
        if pick and open(self,s,false,pick) then return true end
      end
      return s.nativeMove(self,index,...)
    end
    s.enter=function(self,...)
      checkMusic(self,s)
      local result=enter(self,...)
      if opt("mode")=="auto" then
        local pick=available(self)
        if pick then open(self,s,false,pick) end
      end
      return result
    end
    b.chooseMenu,b.chooseMove,b.enterCommandMenu=s.choose,s.move,s.enter
  end
  local function detach(b)
    local s=encounters[b]
    if not s then return end
    if b.chooseMenu==s.choose then b.chooseMenu=s.original end
    if b.chooseMove==s.move then b.chooseMove=s.selection end
    if b.enterCommandMenu==s.enter then b.enterCommandMenu=s.entry end
    encounters[b]=nil
  end
  mod.events:on("battle.started",function(e)attach(e.battle)end)
  mod.events:on("battle.ended",function(e)detach(e.battle)end)
  -- An attack spends the timer on commitment, even if a knockout cuts
  -- the queue short. Items and switches can end a turn without starting
  -- a normal attack turn, so handle both events.
  local function resetClock(e)
    local s=encounters[e.battle]
    if s then s.clock=nil end
  end
  mod.events:on("battle.turn_started",resetClock)
  mod.events:on("battle.turn_ended",resetClock)
  mod.events:on("screen.popped",function(e)
    if encounters[e.state] then detach(e.state) end
    for b,s in pairs(encounters) do
      local top=b.game.stack:top()
      if top and top.session==s then
        Timer.resume(top.clock)
        Timer.startMeasure(top)
      end
    end
  end)
  mod.hooks:wrap("battle.menu_auxiliary",function(next,game,context)
    local b=game.stack:top()
    local s=encounters[b]
    if s and opt("mode")=="practice" and open(b,s,true) then return true end
    return next(game,context)
  end)
end
