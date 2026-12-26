-- The regular START menu stays underneath this screen. F10 and QUIZ
-- share both the schema and Gen1Recomp's writer (including change events).
return function(mod,rows,view,bank,dexId,labId)
  local id="PokequizSettings"
  local labels={topic="Topic",mode="Quiz",attack="Moves",slow="Trainers",
                fast="Gym / rival",extraFast="Finals",spaced="Spaced review",adaptive="Adaptive"}
  local help={
    fight="Choose Fight to get a quiz.",
    auto="Opens a quiz right away with Auto moves.",
    practice="Press START in battle to practise without a timer.",
    attack="Auto picks a move. Pick lets you choose.",
    slow="Trainers outside Gyms, except rivals and finals.",
    fast="Gym battles and rivals before the Championship.",
    extraFast="Elite Four, Champion and legendaries.",
    spaced="Review misses sooner. Space out right answers.",
    adaptive="Match difficulty to recent first answers."
  }
  local function read(row)
    local value=mod.options:get(row.key)
    if row.choices then
      for i,c in ipairs(row.choices) do
        if c[2]==value then return c[1],i end
      end
      return row.choices[1][1],1
    end
    local n=math.max(row.min,math.min(row.max,math.floor(tonumber(value) or row.default)))
    return n.." s",n
  end

  mod.content.screens:register(id,{new=function(game)
    local s={game=game,index=1,isOpaque=true}
    local ok,manager=pcall(function() return require("src.mods.ManagerState").new(game) end)
    local writable=ok and type(manager.setOption)=="function"
    local function change(row,dir)
      if not writable then return end
      local _,old=read(row)
      local value
      if row.choices then
        value=row.choices[(old-1+dir)%#row.choices+1][2]
      else
        value=math.max(row.min,math.min(row.max,old+dir*row.step))
      end
      if value==mod.options:get(row.key) then return end
      local saved,result=pcall(manager.setOption,manager,mod.id,row.key,value)
      if not saved or result==false then
        mod.log:warn("Use F10 to edit settings: %s",tostring(result))
        writable=false
      end
    end
    function s:update()
      local input=game.input
      local row=rows[self.index]
      if input:wasPressed("b") or input:wasPressed("start") then
        game.stack:pop()
      elseif input:wasPressed("up") then self.index=(self.index-2)%#rows+1
      elseif input:wasPressed("down") then self.index=self.index%#rows+1
      elseif input:wasPressed("left") then change(row,-1)
      elseif input:wasPressed("right") then change(row,1)
      elseif input:wasPressed("a") then change(row,row.choices and 1 or 5) end
    end
    function s:draw()
      local values={}
      for i,row in ipairs(rows) do values[i]=read(row) end
      local key=rows[self.index].key
      local tip=help[key] or help[mod.options:get("mode")] or help.fight
      if key=="topic" then
        local count=#bank.byTopic[values[1]]
        tip=count..(count==1 and " question" or " questions").." in "..values[1]
      end
      if not writable then tip="Use F10 to change settings." end
      view.settings(rows,labels,values,self.index,tip)
    end
    return s
  end})

  mod.hooks:wrap("ui.start_menu.items",function(nextItems,game,items)
    local list=nextItems(game,items)
    mod.ui.insertBefore(list,"QUIT",{label="QUIZ",keepOpen=true,
      onSelect=function() mod.ui.push(game,id) end})
    mod.ui.insertBefore(list,"QUIT",{label="QUIZDEX",keepOpen=true,
      onSelect=function() mod.ui.push(game,dexId) end})
    return mod.ui.insertBefore(list,"QUIT",{label="LAN LAB",keepOpen=true,
      onSelect=function() mod.ui.push(game,labId) end})
  end)
end
