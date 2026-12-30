-- Numbered seats are local to one room. A host holds the actual peer in
-- each seat. Guests only see seat numbers, connection state and seconds.
local R={capacity=8,default=10,min=1,max=99}

function R.host(room)
  room.slot=1
  room.seat={slot=1,verified=true}
  room.slots={[1]=room.seat}
  room.revision=0
end

function R.add(room,peer)
  for i=1,R.capacity do
    if not room.slots[i] then
      peer.slot,peer.admitted=i,room.revision+1
      room.slots[i]=peer
      return true
    end
  end
end

function R.assign(room,peer,seconds)
  -- The editor retains the original peer. A departure and reuse of the
  -- same seat must never confirm a timer for a different player.
  if room.mode~="host" or not peer or room.slots[peer.slot]~=peer or
      type(seconds)~="number" or seconds%1~=0 or seconds<R.min or seconds>R.max then
    return false
  end
  peer.seconds=math.floor(seconds)
  return true
end

local function status(room,p,now)
  if not p.verified then return "C" end
  if p.last and now-p.last>=4 then return "L" end
  if p.offer then return "I" end
  if p.match then return "P" end
  if room.waiting==p then return "W" end
  return "R"
end

-- The regular heartbeat carries the entire roster. No sequence of edits
-- must arrive in order. 00 denotes a timer the host hasn't confirmed.
function R.snapshot(room,now)
  local seats={}
  for i=1,R.capacity do
    local p=room.slots[i]
    if p then
      p.status=status(room,p,now)
      seats[i]=string.format("%s%02d",p.status,p.seconds or 0)
    else
      seats[i]="-00"
    end
  end
  local body=table.concat(seats)
  if body~=room.snapshot then
    room.snapshot=body
    room.revision=room.revision+1
    for _,peer in pairs(room.peers) do
      if peer.verified then peer.nextSend=0 end
    end
  end
  return room.revision.." "..body
end

function R.accept(room,tail)
  local slot,rev,body=tail:match("^ ([1-8]) ([1-9]%d*) (%S+)$")
  if not slot or #rev>10 or #body~=3*R.capacity then return end
  slot,rev=tonumber(slot),tonumber(rev)
  if room.slot and slot~=room.slot then return end
  if room.revision and rev<=room.revision then
    return rev==room.revision and body==room.snapshot
  end
  local seats,count={},0
  for i=1,R.capacity do
    local value=body:sub(i*3-2,i*3)
    if value~="-00" then
      local state,t=value:match("^([LCPWRI])(%d%d)$")
      if not state or (t=="00" and (state=="P" or state=="W")) then return end
      seats[i]={slot=i,status=state,seconds=t~="00" and tonumber(t) or nil}
      count=count+1
    end
  end
  local host=seats[room.hostSlot or 1]
  if not host or not seats[slot] or slot==room.hostSlot or host.status=="L" or host.status=="C" then return end
  room.slots,room.slot,room.joined=seats,slot,count-1
  room.revision,room.snapshot=rev,body
  return true
end

return R
