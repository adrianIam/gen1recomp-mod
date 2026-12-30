-- Use actual learned moves and the normal damage pipeline. A particular
-- question is never tied to a slot number in the player's move list.
local Attack={}

-- Fixed damage, retaliation and one-hit KOs bypass the ordinary damage
-- formula. Leave them to the native menu. Self-KO attacks use the formula.
local special={
  OHKO_EFFECT=true, SPECIAL_DAMAGE_EFFECT=true, SUPER_FANG_EFFECT=true
}

function Attack.at(b,index,owner,target)
  local p=owner or b.player
  local action=p.curMoves[index]
  if not action or (action.pp or 0)<=0 or p.disabledSlot==index then return end
  local move=b:moveDef(action)
  if not move or (move.power or 0)<=0 or move.category=="status" then return end
  if move.fixedDamage or move.id=="COUNTER" or special[move.effect] then return end
  local record=b:effectRecord(move.effect)
  if record and (record.chooseDamage or record.callsMove or record.perform) then return end
  if record and record.gate and not (move.effect=="DREAM_EATER_EFFECT" and (target or b.enemy).mon.status=="SLP") then return end
  return {index=index,instance=action,move=move,owner=p,
          selfKO=(record and record.explode) or move.effect=="EXPLODE_EFFECT"}
end

function Attack.auto(b,damage)
  local best=nil
  for i=1,#b.player.curMoves do
    local candidate=Attack.at(b,i)
    if candidate then
      candidate.immune=damage.immune(b,candidate.move,b.enemy)
      if not best or (best.immune and not candidate.immune) or
         (best.immune==candidate.immune and candidate.move.power>best.move.power) then
        best=candidate
      end
    end
  end
  if not best and not b:playerHasPP() and b.data.moves.STRUGGLE then
    local m=b.data.moves.STRUGGLE
    return {struggle=true,move=m,owner=b.player,immune=damage.immune(b,m,b.enemy)}
  end
  return best
end

function Attack.valid(b,pick)
  if pick.struggle then return b.player==pick.owner and not b:playerHasPP() end
  local live=Attack.at(b,pick.index)
  return live and live.owner==pick.owner and live.instance==pick.instance
      and live.move==pick.move
end

-- The battle engine queues actions. Mark exactly the selected player's
-- action, arm it only after the engine emits move_used, and clear on exit
-- even if a miss, flinch, confusion, faint or early win prevented damage.
function Attack.install(mod,encounters,damage)
  mod.events:on("battle.turn_started",function(e)
    local s=encounters[e.battle]
    if not s then return end
    local a=s.pending
    if not a then return end
    local selected=a.instance==e.playerAction or (a.struggle and e.playerAction and e.playerAction.struggle)
    if a.turn~=e.turn or not selected then s.pending=nil end
  end)
  mod.events:on("battle.move_used",function(e)
    local s=encounters[e.battle]
    local a=s and s.pending
    if a and e.user==a.owner then
      a.armed=not e.isCalled and e.move==a.move and e.target==e.battle.enemy
    end
  end)
  mod.hooks:wrap("battle.damage",function(nextDamage,c)
    local b=c.battle
    local s=encounters[b]
    local a=s and s.pending
    if not a or not a.armed or a.turn~=b.turnCount or a.move~=c.move or
       a.owner~=c.user or c.user~=b.player or c.target~=b.enemy or
       (c.opts and c.opts.typeless) then return nextDamage(c) end
    a.armed=false
    return damage.graded(nextDamage,c,a.correct)
  end)
  mod.events:on("battle.turn_ended",function(e)
    local s=encounters[e.battle]
    local a=s and s.pending
    if not a then return end
    if not e.battle.result and a.instance and a.owner==e.battle.player
        and e.battle:menuLockedAction(a.owner)==a.instance then
      -- Preserve a grade only for a forced continuation of this exact move,
      -- such as the release of a charged attack. Never carry into a new choice.
      a.armed=false
      a.turn=e.turn+1
    else
      s.pending=nil
    end
  end)
end
return Attack
