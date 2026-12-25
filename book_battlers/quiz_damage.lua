-- A quiz result only changes the matchup for the pending player attack.
-- Work on copies. No edits to a battler, registered move, or global type chart.
local Damage = {}

local function copy(t)
  local out = {}
  for k,v in pairs(t or {}) do out[k]=v end
  return out
end

-- Use the live merged matchup data. Transform, Conversion and switching
-- can change the target between choosing a move and actually landing it.
function Damage.immune(b,move,target)
  local chart=b.data and b.data.type_chart
  for _,row in ipairs(chart and chart.matchups or {}) do
    if row.attacker==move.type and row.multiplier==0 then
      for _,kind in ipairs(target.curTypes or {}) do
        if kind==row.defender then return true end
      end
    end
  end
  return false
end

-- Ask the engine for its pre-matchup damage. "typeless" skips STAB, type
-- effects and randomisation together. Pass the real screen owner explicitly,
-- then apply the same-type bonus, quiz factor and roll in engine order.
function Damage.graded(nextDamage,ctx,correct)
  local chart=ctx.battle.data and ctx.battle.data.type_chart
  if not chart or not chart.matchups or Damage.immune(ctx.battle,ctx.move,ctx.target) then
    return nextDamage(ctx)
  end
  local request=copy(ctx)
  request.opts=copy(ctx.opts)
  request.opts.typeless=true
  request.opts.screens=request.opts.screens or ctx.target
  local amount,info=nextDamage(request)
  if amount<=0 or info.missed then return amount,info end
  for _,kind in ipairs(ctx.user.curTypes or {}) do
    if kind==ctx.move.type then
      amount=math.floor(amount*3/2)
      break
    end
  end
  local factor=correct and 20 or 5
  amount=math.floor(amount*factor/10)
  if amount>1 then
    local roll=request.opts.rng or ctx.rng
    amount=math.floor(amount*roll(ctx.ruleset.randMin,ctx.ruleset.randMax)/255)
  end
  local result=copy(info)
  result.typeMult=factor
  return math.max(1,amount),result
end

return Damage
