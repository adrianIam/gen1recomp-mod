-- Use the engine's music channel so the original map, victory, volume and
-- looping behaviour stay under its control. Never stop a source manually.
local themes={wild="Music_WildBattle", trainer="Music_TrainerBattle",
              gym="Music_GymLeaderBattle", final="Music_FinalBattle"}
return function(mod,encounters)
  local ok,M=pcall(require,"src.core.Music")
  if not ok or not M.current or not M.play then
    mod.log:warn("Book Battlers could not access the game's music player")
    return function() end
  end
  local function restore(b,s,entry)
    if b.result or b.victoryMusicPlayed or s.playing then return end
    local audio=b.data and b.data.audio
    if not audio or not audio.songs then
      if not s.warned then mod.log:warn("No imported music catalogue available");s.warned=true end
      return
    end
    local current=M.current()
    local map=M.mapSong and M.mapSong()
    local late=s.lateMap
    s.lateMap=nil
    if not entry and current and current~=map and current~=late then return end
    local kind=b.musicKind or (b.computeMusicKind and b:computeMusicKind()) or b.kind
    local custom=b.battleTheme and b:battleTheme()
    local function valid(song)
      if song and song~=map and audio.songs[song] then return song end
    end
    local fallback=valid(themes[kind])
    local song=valid(custom) or valid(audio.battle and audio.battle[kind]) or fallback
    if not song then
      if not s.warned then mod.log:warn("No imported battle track for %s",kind);s.warned=true end
      return
    end
    if current==song then return end
    s.playing=true
    local context={reason="battle",kind=kind,trainerId=b.trainer and b.trainer.id}
    M.play(b.data,song,true,context)
    -- A broken custom audio source can have a registered name but fail
    -- to load. Try the imported theme if the map song is still active.
    if fallback and fallback~=song and M.current()==map then
      M.play(b.data,fallback,true,context)
    end
    if M.current()==map and not s.warned then
      mod.log:warn("Battle music stayed on the map track after requesting %s",song)
      s.warned=true
    end
  end
  local function check(b,s,entry)
    local success,err=pcall(restore,b,s,entry)
    s.playing=nil
    if not success and not s.warned then
      mod.log:warn("Battle music unavailable: %s",tostring(err))
      s.warned=true
    end
  end
  mod.events:on("music.started",function(e)
    if e.reason~="map" then return end
    for b,s in pairs(encounters) do
      local top=b.game.stack:top()
      if not b.result and not b.victoryMusicPlayed and (top==b or (top and top.session==s)) then
        s.lateMap=e.song
      end
    end
  end)
  return check
end
