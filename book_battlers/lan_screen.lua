-- Opt-in diagnostic only. The screen owns its socket for its entire lifetime.
return function(mod,view,Lab,turn,random)
  local id="PokequizLanLab"
  local ui=view.ui
  local ink,paper={.10,.14,.24},{1,.985,.91}
  local mint,sun,coral={.74,.94,.82},{1,.83,.37},{1,.55,.48}
  local total=#turn.cases
  mod.content.screens:register(id,{new=function(game)
    local s={isOpaque=true,choice=1,index=1}
    local lab,problem
    local function stop()
      if lab then lab:close(); lab=nil end
      s.room,s.pin=nil,nil
    end
    local function start()
      -- A separate generator keeps this throwaway code out of battle and deck RNG.
      local roll=random(math.floor(love.timer.getTime()*1000000)+os.time())
      lab,problem=Lab.open(s.choice==1,{roll=roll})
      s.index=1
    end
    local function controls()
      local input=game.input
      local function hit(k) return input:wasPressed(k) end
      if hit("b") then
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
      lab:update()
      if lab.mode=="scan" then
        s.index=math.max(1,math.min(s.index,#lab.rooms))
        for i,r in ipairs(lab.rooms) do if r==focused then s.index=i end end
      end
      if lab.error then problem=lab.error; stop(); return end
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
    function s:exit() stop() end
    function s:update()
      if not pcall(controls) then problem="LAN unavailable"; stop() end
    end
    local function row(y,label,colour)
      ui.box(4,y,152,16,colour or paper)
      ui.line(label,9,y+1,143,ink)
    end
    local function option(y,label,selected)
      ui.box(4,y,152,16,selected and sun or paper)
      if selected then
        ui.box(6,y+2,148,12,ink)
        ui.line(">",9,y+1,10,sun)
      end
      ui.line(label,21,y+1,131,selected and paper or ink)
    end
    local function line(y,label,c) ui.line(label,7,y,146,c or paper) end
    local function draw()
      ui.box(0,0,160,144,ink)
      line(2,"POKEQUIZ  /  LAN LAB",sun)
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
        option(22,"Host a test",s.choice==1)
        option(41,"Join a test",s.choice==2)
        line(66,"Trusted Wi-Fi only.",mint)
        line(82,"Test data only.")
        line(98,"No trades or rewards.")
        footer="A  Select    B  Exit"
      elseif lab.mode=="host" then
        row(19,"ROOM  "..lab.room,mint)
        row(37,"PIN   "..lab.pin,sun)
        line(60,"Players   "..(1+lab.joined).." / 8")
        line(76,"Verified  "..lab.verified.." / "..lab.joined)
        if lab.joined==0 then line(101,"Waiting for guests...",mint)
        elseif lab.stale>0 then line(101,"Lost signal",coral)
        elseif lab.verified==lab.joined then row(99,"PASS  "..total.."/"..total.." turns",mint)
        else line(101,"Testing...",sun) end
        footer="B  Close room"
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
          line(55,"Keep the host on")
          line(70,"its LAN LAB screen.")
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
        elseif lab.mode=="pass" then
          row(52,"PASS  "..total.."/"..total.." turns",mint)
          line(80,"Check the host also")
          line(95,"shows PASS.")
        elseif lab.mode=="join" then line(59,"Joining...",sun)
        else line(59,"Checking "..lab.index.."/"..total,sun) end
        footer="B  Leave test"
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
