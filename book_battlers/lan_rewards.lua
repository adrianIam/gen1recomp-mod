-- Pure settlement calculations. No wallet, party or record writes.
local R={rates={[1]=10,[3]=15,[6]=20},cap=999999}
function R.affordable(money,cash)
  return cash==0 or (type(money)=="number" and money>=cash and money+cash<=R.cap)
end

function R.xp(size,level,exp,curve)
  if level>=100 then return 0 end
  local span=curve(level+1)-curve(level)
  local gain=math.max(1,math.floor((span*R.rates[size]+50)/100))
  return math.max(0,math.min(gain,curve(100)-(exp or curve(level))))
end

function R.preview(match,disconnected)
  local won=match.winner==match.side
  local draw=match.winner==0
  local result={wins=won and 1 or 0,losses=(won or draw) and 0 or 1,
    amount=(draw or disconnected) and 0 or (won and match.cash or -match.cash),xp={},total=0}
  if won then
    local data=match.game.data
    local Growth=require("src.pokemon.Growth")
    for i,index in ipairs(match.order) do
      if match.engine.entered[match.side][i] then
        local mon=match.game.save.party[index]
        local growth=data.pokemon[mon.species].growthRate
        local gain=R.xp(match.size,mon.level,mon.exp,function(n)
          return Growth.expForLevel(growth,n,data.growth_rates)
        end)
        result.xp[index]=gain
        result.total=result.total+gain
      end
    end
  end
  return result
end
return R
