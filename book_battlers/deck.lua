-- The deck lives outside the battle. A miss is scheduled once for the next
-- encounter. A cancelled question stays the same when the player returns.
return function(Q, bank, roll)
  local streams={}
  local D={}
  local function stream(topic)
    local s=streams[topic]
    if not s then
      s={pool={}, review={}, scheduled={}, last=false}
      streams[topic]=s
    end
    return s
  end
  function D.next(topic, encounter)
    local s=stream(topic)
    local set=assert(bank.byTopic[topic])
    local id
    for i,v in ipairs(s.review) do
      if v.encounter~=encounter then
        id=v.id
        table.remove(s.review,i)
        s.scheduled[id]=nil
        for j,k in ipairs(s.pool) do
          if k==id then table.remove(s.pool,j); break end
        end
        break
      end
    end
    if not id then
      if #s.pool==0 then
        s.pool=Q.order(#set,roll)
        if #set>1 and s.pool[#set]==s.last then
          s.pool[1],s.pool[#set]=s.pool[#set],s.pool[1]
        end
      end
      id=table.remove(s.pool)
    end
    s.last=id
    local card=Q.deal(set[id],roll)
    card.id,card.topic,card.encounter=id,topic,encounter
    return card
  end
  function D.miss(card)
    local s=stream(card.topic)
    if not s.scheduled[card.id] then
      s.review[#s.review+1]={id=card.id,encounter=card.encounter}
      s.scheduled[card.id]=true
    end
  end
  return D
end
