-- Opt-in room, with background service only after the user returns to play.
return function(mod,view,Lab,random,Quiz,Lobby,sessions,Requests)
  local id="PokequizLanLab"
  local ui=view.ui
  local ink,paper={.10,.14,.24},{1,.985,.91}
  local mint,sun,coral={.74,.94,.82},{1,.83,.37},{1,.55,.48}
  local idle={wasPressed=function() return false end}
  local total=Lab.checks
  sessions.open=function(game,entry) mod.ui.push(game,id,entry) end
  mod.content.screens:register(id,{new=function(game,entry)
    local s={isOpaque=true,choice=1,index=1}
    local lab,problem=sessions.resume(game)
    local lobby,quiz,requests
    local function joined()
      lobby=Lobby.new(lab)
      requests=Requests.new(lab,game)
    end
    if lab then
      joined()
      if entry and entry.target then requests:start(entry.target,entry.revision) end
      if entry and entry.multiple then lobby:players() end
      if lab.invitation then requests:controls(function() return false end) end
      s.choice=lobby.host and 1 or 2
    end
    local function hide()
      sessions.hide(game,lab)
      lab,lobby,requests=nil,nil,nil
      game.stack:pop()
    end
    local function endQuiz()
      if quiz then
        lab:cancel()
        quiz:close()
        quiz=nil
      end
    end
    local function stop()
      endQuiz()
      if requests then requests:close() end
      if lab then lab:close(); lab=nil end
      s.room,s.pin,lobby,requests,entry=nil,nil,nil,nil,nil
    end
    local function start()
      -- A separate generator keeps this throwaway code out of battle and deck RNG.
      local roll=random(math.floor(love.timer.getTime()*1000000)+os.time())
      lab,problem=Lab.open(s.choice==1,{roll=roll})
      s.index=1
      if lab and lab.mode=="host" then joined() end
    end
    local function controls(dt)
      local input=game.input
      local function hit(k) return input:wasPressed(k) end
      if hit("b") and not lobby then
        if problem then problem=nil
        elseif s.room then s.room,s.pin=nil,nil
        elseif lab then stop()
        else game.stack:pop() end
        return
      end
      if problem then return end
      if not lab then
        if hit("up") or hit("down") then s.choice=3-s.choice
        elseif hit("a") then start() end
        return
      end
      -- Keep focus on the same room when a different listing expires.
      local focused=lab.rooms[s.index]
      sessions.update(game,lab)
      if lab.mode=="scan" then
        s.index=math.max(1,math.min(s.index,#lab.rooms))
        for i,r in ipairs(lab.rooms) do if r==focused then s.index=i end end
      end
      if lab.error then problem=lab.error; stop(); return end
      if not lobby and lab.mode=="pass" then joined() end
      -- An invitation may win a race against an unacknowledged ready packet.
      if quiz and lab.invitation and not quiz.pair.side then endQuiz() end
      if quiz then
        local pair=quiz.pair
        -- START never pauses a running countdown. The overlay consumes
        -- navigation keys so editing a timer cannot answer a question.
        if lobby.page and (pair.error or (pair.side and quiz.turn~=pair.turn)) then
          -- Ignore the last editor key when a new question takes focus.
          lobby.page,lobby.peer,lobby.notice=nil,nil,nil
          quiz:update(idle,dt)
        elseif lobby.page then
          quiz:update(idle,dt)
          lobby:controls(hit,true)
        elseif hit("start") and not pair.error and (not pair.side or quiz.turn==pair.turn) then
          quiz:update(idle,dt)
          lobby:players()
        elseif hit("b") and (not quiz.reader or pair.error) then endQuiz()
        elseif quiz:update(input,dt)=="done" then endQuiz() end
        return
      end
      if lobby then
        if requests:active() and lobby.page~="edit" and lobby.page~="leave" then
          requests:controls(hit,dt)
          if entry and not requests:active() then hide() end
          return
        end
        if entry and not entry.multiple then hide();return end
        local action=lobby:controls(hit)
        if action=="close" then lab:leave();stop()
        elseif action=="invite" then requests:start(lobby.slot,lab.revision)
        elseif action=="hide" then hide()
        elseif action=="play" then
          quiz=Quiz.new(game.data,assert(lab:play()))
        end
        return
      end
      if lab.mode~="scan" then return end
      if s.room then
        if hit("left") then s.digit=(s.digit-2)%4+1
        elseif hit("right") then s.digit=s.digit%4+1
        elseif hit("up") or hit("down") then
          s.pin[s.digit]=(s.pin[s.digit]+(hit("up") and 1 or -1))%10
        elseif hit("a") then
          lab:join(s.room,table.concat(s.pin))
          s.room,s.pin=nil,nil
        end
      elseif #lab.rooms>0 then
        if hit("up") then s.index=(s.index-2)%#lab.rooms+1
        elseif hit("down") then s.index=s.index%#lab.rooms+1
        elseif hit("a") then
          s.room=lab.rooms[s.index]
          s.pin,s.digit={0,0,0,0},1
        end
      end
    end
    function s:exit()
      if lab and not lab.error then lab:leave() end
      stop()
    end
    function s:update(dt)
      local ok,err=pcall(controls,dt)
      if not ok then
        if mod.log then mod.log:warn("LAN LAB: %s",tostring(err)) end
        if quiz then quiz.pair.error="Turn unavailable"
        else problem="LAN unavailable"; stop() end
      end
    end
    local function row(y,label,colour)
      ui.box(4,y,152,16,colour or paper)
      ui.line(label,9,y+1,143,ink)
    end
    local function option(y,label,selected,value)
      ui.box(4,y,152,16,selected and sun or paper)
      if selected then
        ui.box(6,y+2,148,12,ink)
        ui.line(">",9,y+1,10,sun)
      end
      ui.line(label,21,y+1,value and 102 or 131,selected and paper or ink)
      if value then ui.line(value,126,y+1,26,selected and sun or ink) end
    end
    local function line(y,label,c) ui.line(label,7,y,146,c or paper) end
    local panel={row=row,option=option,line=line,mint=mint,sun=sun,coral=coral}
    local function drawQuiz()
      local p=quiz.pair
      if p.error then
        row(35,p.error,coral)
      elseif not p.side then
        row(30,"Waiting for partner",mint)
        line(58,"Both choose Pair test.")
        line(77,"You #"..lab.slot.."  "..lab.slots[lab.slot].seconds.."s")
        line(92,"B cancels pairing.")
      elseif quiz.clock or quiz.reader then
        return view.draw(quiz)
      elseif not p.pass then
        row(25,"P"..p.side.."  "..p.mine.grade,sun)
        line(55,p.hash and "Comparing states..." or p.inputs and "Resolving..." or "Waiting for partner")
        if lab.quiet or (lab.stale or 0)>0 then line(81,"Signal lost in room",coral) end
      else
        local run=quiz.engine
        local order=({["12"]="P1 then P2",["21"]="P2 then P1",["1"]="P1 only",["2"]="P2 only",[""]="Both timed out"})[run.order]
        row(18,"SYNC "..p.turn.."/2   You: P"..p.side,mint)
        line(34,order or "Check move order",sun)
        for i,b in ipairs(run.owners) do
          line(34+i*13,"P"..i.." "..p.inputs[i].grade.." HP"..b.mon.hp.." PP"..b.curMoves[1].pp)
        end
        line(73,string.format("Timers P1 %ds P2 %ds",p.limits[1]/1000,p.limits[2]/1000))
        line(86,"RNG "..run.battle.rngDraws.."  "..p.hash:sub(1,8),mint)
        if p.advance then line(105,"Waiting for partner")
        else option(104,p.turn==1 and "A  Next turn" or "A  Return to room",true) end
      end
      line(128,p.error and "B Return to room" or "START Timers  B Room",sun)
    end
    local function draw()
      ui.box(0,0,160,144,ink)
      if requests and requests:active() and not quiz and lobby.page~="edit" and lobby.page~="leave" then
        return requests:draw(panel)
      end
      if lobby and (not quiz or lobby.page) then return lobby:draw(panel,quiz) end
      if not quiz or not (quiz.clock or quiz.reader) then line(2,"POKEQUIZ  /  LAN LAB",sun) end
      local footer="B  Back"
      if problem then
        row(24,problem,coral)
        if problem=="Wrong PIN" then
          line(53,"Check the host PIN.")
          line(69,"Go back and rejoin.")
        elseif problem=="Host closed room" then
          line(53,"Start another test")
          line(69,"to reconnect.")
        elseif problem=="Slot still busy" then
          line(53,"Wait up to 60 sec.")
          line(69,"Then try again.")
        elseif problem=="Room full" then
          line(53,"Eight players already.")
        else
          line(53,"Check Wi-Fi and mod")
          line(69,"network permission.")
        end
      elseif not lab then
        option(22,"Host a room",s.choice==1)
        option(41,"Join a room",s.choice==2)
        line(66,"Trusted Wi-Fi only.",mint)
        line(82,"Shares map position.")
        line(98,"Test trades only.")
        footer="A  Select    B  Exit"
      elseif quiz then return drawQuiz()
      elseif s.room then
        row(19,"ROOM  "..s.room.id,mint)
        line(43,"Enter the host PIN")
        for i=1,4 do
          local x=16+(i-1)*33
          ui.box(x,62,28,20,s.digit==i and sun or paper)
          if s.digit==i then
            ui.box(x+2,64,24,16,ink)
            ui.line("["..s.pin[i].."]",x+4,65,22,paper)
            ui.box(x+4,84,20,3,sun)
          else
            ui.line(tostring(s.pin[i]),x+10,65,12,ink)
          end
        end
        line(91,"Left/right  Move")
        line(106,"Up/down     Change")
        footer="A  Join    B  Back"
      elseif lab.mode=="scan" then
        if #lab.rooms==0 then
          row(24,"Searching Wi-Fi...",mint)
          line(55,"Keep both games open")
          line(70,"on the same Wi-Fi.")
          if lab.sendError then line(100,"Broadcast failed",coral)
          elseif lab.clock()-lab.since>8 then line(100,"No rooms found",sun) end
        else
          local r=lab.rooms[s.index]
          line(24,"Select room  "..s.index.."/"..#lab.rooms)
          option(46,"ROOM  "..r.id,true)
          line(74,"Match the host's ID.")
          if #lab.rooms>1 then line(98,"Up/down  Change",mint) end
          footer="A  PIN     B  Back"
        end
      else
        row(20,"ROOM  "..lab.room,mint)
        if lab.quiet then row(55,"Lost signal",coral)
        elseif lab.mode=="join" then line(59,"Joining...",sun)
        else line(59,"Checking "..lab.index.."/"..total,sun) end
        footer="B  Cancel"
      end
      line(128,footer,sun)
    end
    function s:draw()
      local g=love.graphics
      g.push("all")
      g.setFont(ui.font())
      local ok,err=pcall(draw)
      g.pop()
      if not ok then stop(); error(err,0) end
    end
    return s
  end})
  return id
end
