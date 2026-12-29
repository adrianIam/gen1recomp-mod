-- Only an explicit B from a joined room hands the socket to the game loop.
-- During a pair the lab screen owns both the socket and the battle.
return function(mod)
  local hidden={}
  local function discard(game)
    local entry=hidden[game]
    if entry then
      hidden[game]=nil
      entry.room:close()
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
  mod.events:on("session.ending",function(e) discard(e.game) end)
  mod.hooks:wrap("core.update",function(nextFn,game)
    local room=current(game)
    if room and room.udp then
      local ok=pcall(room.update,room)
      if not ok then room.error="LAN unavailable" end
      if room.error then room:close() end
    end
    return nextFn()
  end)
  return {
    hide=function(game,room)
      hidden[game]={room=room,save=game.save}
    end,
    resume=function(game)
      local room=current(game)
      hidden[game]=nil
      if room and room.error then return nil,room.error end
      return room
    end
  }
end
