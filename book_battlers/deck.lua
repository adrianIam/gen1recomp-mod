-- Only fresh deals use the deck. The battle keeps the card for retries.
local gaps={3,7,15,31}
local function preference(recent)
  if #recent<5 then return 0 end
  local right=0
  for _,n in ipairs(recent) do
    if n>0 then right=right+1 end
  end
  local percent=100*right/#recent
  if percent>=80 then return 1 end
  if percent<60 then return -1 end
  return 0
end

local function remaining(e,turn)
  if not e.at then return 0 end -- seen before the upgrade, no known deadline
  local gap=e.last=="right" and gaps[math.min(e.streak,#gaps)] or 1
  return e.at+gap-turn
end

local function add(pool,id,weight)
  pool.total=(pool.total or 0)+weight
  pool[#pool+1]={id=id,limit=pool.total}
end

-- Alternate reviews with new material while both are available. Difficulty
-- affects the draw within a group, so it cannot displace a whole group.
local function selectCard(set,history,direction,last,roll)
  local fresh,due,waiting={},{},{}
  for id,q in ipairs(set) do
    -- Harder draws use the rating, easier draws reverse it, neutral uses 3.
    local weight=3+direction*((q.level or 3)-3)
    local e=history and history.entries[q.uid]
    if not e then
      if #set==1 or id~=last then add(fresh,id,weight) end
    elseif #set==1 or e.at~=history.turn then
      local left=remaining(e,history.turn)
      if left<=0 then
        add(due,id,weight*(1+math.min(31,-left)))
      else
        -- Small topics can run out of eligible cards. Prefer nearer reviews.
        add(waiting,id,weight*math.max(1,math.floor(32/left)))
      end
    end
  end
  local pool=fresh
  if #due>0 and (#fresh==0 or history.turn%2==0) then pool=due end
  if #pool==0 then pool=waiting end
  local ticket=roll(pool.total)
  for _,item in ipairs(pool) do
    if ticket<=item.limit then return item.id end
  end
end

return function(Q,bank,roll)
  local streams={}
  local D={}

  -- With spacing off, keep the session's next-encounter miss queue.
  local function unspaced(s,set,encounter,direction)
    for i,v in ipairs(s.review) do
      if v.encounter~=encounter then
        table.remove(s.review,i)
        s.scheduled[v.id]=nil
        for j,k in ipairs(s.pool) do
          if k==v.id then table.remove(s.pool,j); break end
        end
        return v.id
      end
    end
    if direction~=0 and s.varied then
      s.pool={}
      return selectCard(set,nil,direction,s.last,roll)
    end
    if #s.pool==0 then
      s.pool=Q.order(#set,roll)
      if #set>1 and s.pool[#set]==s.last then
        s.pool[1],s.pool[#set]=s.pool[#set],s.pool[1]
      end
    end
    return table.remove(s.pool)
  end

  function D.next(topic,encounter,history,spaced,adaptive)
    local set=assert(bank.byTopic[topic])
    local s=streams[topic]
    if not s or s.spaced~=spaced then
      s={pool={},review={},scheduled={},spaced=spaced}
      -- Preserve shuffle without replacement on flat or unrated topics.
      if not spaced then
        for _,q in ipairs(set) do
          if (q.level or 3)~=(set[1].level or 3) then s.varied=true; break end
        end
      end
      streams[topic]=s
    end
    local direction=adaptive and preference(history.recent) or 0
    local id
    if spaced then id=selectCard(set,history,direction,nil,roll)
    else id=unspaced(s,set,encounter,direction) end
    s.last=id
    local card=Q.deal(set[id],roll)
    card.id,card.encounter=id,encounter
    return card
  end

  function D.miss(card)
    local s=streams[card.topic]
    if not s.spaced and not s.scheduled[card.id] then
      s.review[#s.review+1]={id=card.id,encounter=card.encounter}
      s.scheduled[card.id]=true
    end
  end
  return D
end
