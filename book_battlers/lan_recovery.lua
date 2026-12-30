-- Shared policy for a live room and the disconnected-device tests.
local R={grace=60,silence=4}

function R.majority(slots,now)
  local count,live=0,0
  for _,p in pairs(slots) do
    if p.verified or (p.status and p.status~="C") then
      count=count+1
      if p.last and now-p.last<R.silence or not p.last and p.status~="L" then live=live+1 end
    end
  end
  return 2*live>count
end

function R.oldest(members,eligible)
  local best
  for i,p in pairs(members) do
    if eligible[i] and (not best or p.admitted<members[best].admitted or
       p.admitted==members[best].admitted and i<best) then best=i end
  end
  return best
end

function R.paused(room,other)
  if room.quiet or room.election then return true end
  local peer=room.slots[other]
  return peer and (peer.status=="L" or not R.majority(room.slots,room.clock()))
end

-- The current battle holds the exact remaining allowance during a pause.
-- Only elapsed local question time counts, never the time waiting to resume.
function R.pause(match,now)
  if not match.paused then
    match.paused=now
    local clock=match.quiz and match.quiz.clock
    if clock then clock.deadline=nil end
  end
end
function R.resume(match,now)
  if not match.paused then return end
  local clock=match.quiz and match.quiz.clock
  if clock then clock.deadline=now+clock.left end
  match.paused=nil
end
return R
