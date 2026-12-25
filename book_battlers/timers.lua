-- Battle timing is independent of the question bank and the speed at
-- which the game runs its fixed simulation steps.
local T={}
local defaults={slow=10,fast=5,extraFast=3}
local elite={OPP_LORELEI=true,OPP_BRUNO=true,OPP_AGATHA=true,OPP_LANCE=true}
local legendary={ARTICUNO=true,ZAPDOS=true,MOLTRES=true,MEWTWO=true}
local function setting(key,label)
  return {key=key,label=label,type="number",default=defaults[key],min=1,max=99,step=1}
end
T.settings={setting("slow","SLOW SEC"),setting("fast","FAST SEC"),setting("extraFast","EXTRA FAST SEC")}

function T.tier(b)
  if b.kind=="wild" then
    local foe=b.enemy and b.enemy.mon
    if foe and legendary[foe.species] then return "extraFast" end
    return
  end
  if b.kind~="trainer" then return end
  local id=b.oppClass or (b.trainer and b.trainer.id)
  if elite[id] or id=="OPP_RIVAL3" then return "extraFast" end
  local map=b.currentMapId and b:currentMapId()
  if b.isGymLeader or id=="OPP_RIVAL1" or id=="OPP_RIVAL2" or
     (type(map)=="string" and map:match("_GYM$")) then return "fast" end
  return "slow"
end

local function now()
  return love.timer and love.timer.getTime and love.timer.getTime()
end

-- Count active reading and thinking time on the card, even if B closes
-- and reopens it. Reset the baseline after a covering menu is popped.
function T.startMeasure(screen)
  screen.lastMeasure=now()
end

function T.measure(screen,dt)
  local t=now()
  local delta=t and screen.lastMeasure and t-screen.lastMeasure or dt or 0
  screen.card.seconds=(screen.card.seconds or 0)+math.max(0,delta)
  screen.lastMeasure=t
end

function T.new(tier,opt)
  if not tier then return end
  local seconds=tonumber(opt(tier))
  if not seconds or seconds~=seconds then seconds=defaults[tier] end
  seconds=math.max(1,math.min(99,math.floor(seconds)))
  return {total=seconds,left=seconds,tier=tier}
end

-- Resume the remaining budget even if the player backs out and reopens
-- the same question, or a settings screen temporarily covers the battle.
function T.resume(clock)
  if not clock then return end
  local t=now()
  clock.deadline=t and t+clock.left
end

function T.expired(clock,dt)
  if not clock then return false end
  local t=now()
  if t and clock.deadline then
    clock.left=math.max(0,clock.deadline-t)
  else
    clock.left=math.max(0,clock.left-math.max(0,dt or 0))
  end
  return clock.left<=0
end

function T.flinch(b)
  -- A non-nil action visits the native status checks and residual effects.
  -- No move id or move slot is selected, so no player PP is spent.
  b:clearTurnFlinches()
  b.player.flinched=true
  b.moveSwapIndex=nil
  b:sayAuto("Time's up!",35)
  b:resolveTurn({})
end
return T
