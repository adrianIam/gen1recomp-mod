-- Only battle inputs cross the room. Exclude adventure level, HP, status,
-- PP, XP, names, original trainer, extra mod state and unselected slots.
-- Part of the challenge handshake. An earlier test build reconstructed
-- moves with more than 35 base PP using a different PP Up rule.
local Team={rules="team-2"}
local keys={"hp","attack","defense","speed","special"}
local function id(s)
  return type(s)=="string" and #s<=24 and s:match("^[A-Z0-9_]+$")
end

local function stat(value,max)
  value=value or 0
  assert(type(value)=="number" and value>=0 and value<=max and value%1==0)
  return value
end

function Team.encode(party,order,size)
  assert(#order==size and (size==1 or size==3 or size==6))
  local roster,used={},{}
  for _,index in ipairs(order) do
    local mon=party[index]
    assert(not used[index] and index>=1 and index<=6 and mon and id(mon.species))
    used[index]=true
    local values={}
    for i,k in ipairs(keys) do
      values[i]=string.format("%x%04x",stat((mon.dvs or {})[k],15),stat((mon.statExp or {})[k],65535))
    end
    local fields={mon.species,table.concat(values)}
    assert(#mon.moves>=1 and #mon.moves<=4)
    for _,m in ipairs(mon.moves) do
      assert(id(m.id))
      fields[#fields+1]=m.id..":"..stat(m.ppUps,3)
    end
    roster[#roster+1]=table.concat(fields,",")
  end
  return table.concat(roster,";")
end

function Team.decode(data,wire,size)
  local maxPP=require("src.pokemon.Pokemon").maxPP
  local party={}
  for text in (wire..";"):gmatch("([^;]*);") do
    local species,values,moves=text:match("^([%w_]+),(%x+),(.+)$")
    if not id(species) or not data.pokemon[species] or #values~=25 or #party>=size then return end
    local mon={species=species,level=50,moves={},dvs={},statExp={}}
    for i,k in ipairs(keys) do
      local n=5*i-4
      mon.dvs[k]=tonumber(values:sub(n,n),16)
      mon.statExp[k]=tonumber(values:sub(n+1,n+4),16)
    end
    for field in (moves..","):gmatch("([^,]*),") do
      local move,up=field:match("^([%w_]+):([0-3])$")
      local def=id(move) and data.moves[move]
      if not def or #mon.moves==4 then return end
      up=tonumber(up)
      table.insert(mon.moves,{id=move,ppUps=up,pp=maxPP(def.pp,up)})
    end
    party[#party+1]=mon
  end
  if #party==size then return party end
end
return Team
