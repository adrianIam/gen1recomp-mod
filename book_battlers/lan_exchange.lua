-- One outstanding exchange per accepted challenge. The host holds a
-- completed pair of messages until both send the next sequence number.
-- Retries never reveal an opponent's choice before the local choice locks.
local X={max=1100}
local function valid(body)
  return body and #body<=X.max and body:match("^[%w_,:;%.%-]+$")
end

function X.relay(p,tail)
  local o=p.offer
  if not o or o.phase~="battle" then return end
  local id,n,body=tail:match("^ (%d+) (%d+) (%S+)$")
  if id~=tostring(o.id) or #n>8 or not valid(body) then return end
  local side=p==o.players[1] and 1 or 2
  local frame=o.frame
  if n==tostring(frame and frame.n or 0) and frame then
    if frame[side]~=body then return end
  elseif n==tostring(frame and frame.n+1 or 1) then
    local pending=o.pending or {n=tonumber(n)}
    if pending[side] and pending[side]~=body then return end
    pending[side]=body
    o.pending=pending
    if not pending[3-side] then return end
    frame=pending
    frame.timers=o.players[1].seconds.." "..o.players[2].seconds
    o.frame,o.pending=frame,nil
  else return end
  return table.concat({id,n,frame.timers,frame[3-side]}," ")
end

function X.accept(room,reply)
  local s=room.exchangeState
  if not s or s.reply then return end
  local id,n,a,b,body=reply:match("^(%d+) (%d+) ([1-9]%d?) ([1-9]%d?) (%S+)$")
  if id~=tostring(s.id) or n~=tostring(s.n) or not valid(body) then return end
  s.reply,s.limits=body,{tonumber(a)*1000,tonumber(b)*1000}
end

function X.exchange(room,id,n,body)
  local v=room.invitation
  if not v or v.phase~="battle" or v.id~=id then return end
  local s=room.exchangeState
  if not s or s.id~=id or s.n~=n then
    assert(valid(body),"Invalid match message")
    s={id=id,n=n,body=body,nextSend=0}
    room.exchangeState=s
  end
  assert(s.body==body,"Changed committed action")
  return s.reply,s.limits
end

function X.tick(room,now,send)
  local s,v=room.exchangeState,room.invitation
  if not s then return end
  if not v or s.id~=v.id or v.phase~="battle" then room.exchangeState=nil;return end
  if s.reply or now<s.nextSend then return end
  s.nextSend=now+0.12
  local tail=" "..s.id.." "..s.n.." "..s.body
  if room.mode=="host" then
    local reply=X.relay(room.seat,tail)
    if reply then X.accept(room,reply) end
  else send(room,room.address,room.port,"duel "..room.room.." "..room.attempt..tail) end
end
return X
