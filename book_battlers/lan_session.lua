-- Only an explicit B from a joined room hands the socket to the game loop.
-- During a pair the lab screen owns both the socket and the battle.
return function(mod,World)
  local hidden,sessions={},{}
  local updating
  local function discard(game)
    local entry=hidden[game]
    if entry then
      hidden[game]=nil
      World.clear(entry)
      if entry.room.error then entry.room:close() else entry.room:leave() end
    end
  end
  local function current(game)
    local entry=hidden[game]
    if not entry then return end
    local top=game.stack and game.stack.top and game.stack:top()
    if game.save~=entry.save or (top and top.screenId=="TitleState") then
      discard(game)
      return
    end
    return entry.room
  end
  local function update(game,room,view)
    local ow=World.sample(game,room)
    room:update()
    if view and not room.error then World.display(view,ow,room) end
  end
  mod.events:on("session.ending",function(e) discard(e.game) end)
  mod.events:on("world.interacted",function(event)
    -- The engine emits "none" only after checking NPCs, counters, signs,
    -- hidden objects, bookshelves and map scripts.
    if updating and event.kind=="none" then updating.tap=event end
  end)
  mod.hooks:wrap("core.update",function(nextFn,game)
    local room=current(game)
    if room and room.udp then
      local ok=pcall(update,game,room,hidden[game])
      if not ok then room.error="LAN unavailable" end
      if room.error then World.clear(hidden[game]);room:close() end
    end
    local entry=hidden[game]
    if not entry or not room.udp or not sessions.open then return nextFn() end
    entry.tap=nil
    updating=entry
    local result=nextFn()
    updating=nil
    if current(game)==room and (entry.tap or room.invitation) then
      local prompt=World.prompt(game,entry)
      if prompt then sessions.open(game,prompt) end
    end
    return result
  end)
  sessions.update=update
  function sessions.hide(game,room)
    hidden[game]={room=room,save=game.save}
  end
  function sessions.resume(game)
    local room=current(game)
    if hidden[game] then World.clear(hidden[game]) end
    hidden[game]=nil
    if room and room.error then return nil,room.error end
    return room
  end
  return sessions
end
