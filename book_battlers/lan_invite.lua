-- Host-owned invitations. One outstanding request per join. Retry the
-- same command until the host echoes its number in a versioned snapshot.
local I={}
local finished={firstout=true,secondout=true,firstlost=true,secondlost=true,void=true,
  timers=true,funds=true,short=true,failed=true,complete=true,declined=true,cancelled=true,left=true,busy=true,swapped=true}
local function integer(s)
  if s and #s<=9 and s:match("^%d+$") and tostring(tonumber(s))==s then return tonumber(s) end
end

local function changed(p)
  p.note=(p.note or 0)+1
  p.nextNote=0
end

local function publish(o,phase)
  o.phase=phase
  for _,p in ipairs(o.players) do changed(p) end
  if finished[phase] then o.players=nil end
end

local function free(room,p,now)
  return p and p.verified and not p.offer and not p.match and p~=room.waiting
    and (not p.last or now-p.last<4)
end

local function start(room,p,body,now)
  local dest,rev,size,cash=body:match("^send ([1-8]) (%d+) ([0136]) (%d+)$")
  rev,size,cash=integer(rev),integer(size),integer(cash)
  if not rev or not cash or cash>999999 or size==0 and cash~=0 or not free(room,p,now) then return end
  local slot=tonumber(dest)
  local other=room.slots[slot]
  if slot==p.slot then return end
  room.offerId=(room.offerId or 0)+1
  local o={id=room.offerId,players={p},slots={p.slot,slot},size=size,cash=cash,
    picks={0,0},confirmed={0,0}}
  p.offer=o
  -- A stale menu may still name a player who left. Tying the request to
  -- when the target joined allows unrelated roster edits in the meantime.
  if not free(room,other,now) or rev>room.revision or rev<(other.admitted or 1) then
    publish(o,"busy")
    return
  end
  o.players[2],other.offer=other,o
  publish(o,"offered")
end

local function action(room,p,body,now)
  if not p.offer then start(room,p,body,now);return end
  local o=p.offer
  local op,id=body:match("^(%w+) (%d+)$")
  if integer(id)~=o.id then return end
  local side=p.slot==o.slots[1] and 1 or 2
  if finished[o.phase] then
    if op=="back" then p.offer=nil end
  elseif op=="cancel" then
    publish(o,"cancelled")
  elseif o.phase=="offered" and side==2 then
    if op=="decline" then publish(o,"declined")
    elseif op=="accept" then
      if o.size==0 then publish(o,"pick")
      elseif not (p.seconds and o.players[1].seconds) then publish(o,"timers")
      else publish(o,"battle") end
    end
  elseif o.phase=="battle" then
    if op=="forfeit" then publish(o,side==1 and "firstout" or "secondout")
    elseif op=="short" or op=="failed" or op=="funds" then publish(o,op)
    elseif op=="finish" then
      o.finished=o.finished or {}
      o.finished[side]=true
      if o.finished[3-side] then publish(o,"complete") end
    end
  elseif o.phase=="pick" and o.picks[side]==0 and (op=="pick1" or op=="pick2") then
    o.picks[side]=tonumber(op:sub(-1))
    publish(o,o.picks[3-side]>0 and "confirm" or "pick")
  elseif o.phase=="confirm" and op=="yes" then
    o.confirmed[side]=1
    publish(o,o.confirmed[3-side]==1 and "swapped" or "confirm")
  end
end

function I.receive(room,p,tail,now)
  local n,body=tail:match("^ (%d+) (.+)$")
  n=integer(n)
  if not n or n~=(p.ackCmd or 0)+1 then return end
  p.ackCmd=n
  action(room,p,body,now)
  changed(p)
end

function I.detach(p,expired,majority)
  local o=p.offer
  if o and not finished[o.phase] then
    if expired and o.phase=="battle" then
      local other=o.players[p.slot==o.slots[1] and 2 or 1]
      if majority and other.status~="L" then
        publish(o,p.slot==o.slots[1] and "firstlost" or "secondlost")
      else publish(o,"void") end
    else publish(o,"left") end
  end
  p.offer=nil
end

function I.void(slots)
  for _,p in pairs(slots) do
    if p.offer and p.offer.phase=="battle" then publish(p.offer,"void") end
  end
end

local function snapshot(p)
  local head=" "..p.note.." "..(p.ackCmd or 0).." "
  local o=p.offer
  if not o then return head.."idle" end
  local side=p.slot==o.slots[1] and 1 or 2
  return head..table.concat({o.id,side,o.slots[3-side],o.size,o.cash,o.phase,
    o.picks[1],o.picks[2],o.confirmed[1],o.confirmed[2]}," ")
end

function I.notice(room,tail)
  local ver,ack,body=tail:match("^ (%d+) (%d+) (.+)$")
  ver,ack=integer(ver),integer(ack)
  if not ver or ver<=(room.note or 0) or not ack or ack>(room.cmd or 0) or ack<(room.ackCmd or 0) then return end
  local v
  if body~="idle" then
    local id,side,other,size,cash,phase,x,y,u,w=body:match(
      "^(%d+) ([12]) ([1-8]) ([0136]) (%d+) (%a+) ([012]) ([012]) ([01]) ([01])$")
    id,cash,size=integer(id),integer(cash),integer(size)
    if not id or id==0 or not cash or cash>999999 or tonumber(other)==room.slot then return end
    if not (finished[phase] or phase=="battle" or phase=="offered" or phase=="pick" or phase=="confirm") then return end
    local old=room.invitation
    if old and old.id==id then
      if old.side~=tonumber(side) or old.other~=tonumber(other) or
        old.size~=size or old.cash~=cash or (old.done and phase~=old.phase) then return end
      if old.picks[1]~=0 and old.picks[1]~=tonumber(x) or
        old.picks[2]~=0 and old.picks[2]~=tonumber(y) then return end
    end
    if (size~=0 or phase=="offered") and (x..y..u..w)~="0000" then return end
    if size==0 and (cash~=0 or phase=="battle" or phase=="timers" or phase=="complete" or phase=="short" or phase=="funds") then return end
    if size~=0 and (phase=="pick" or phase=="confirm" or phase=="swapped") then return end
    if (phase=="confirm" or phase=="swapped") and (x=="0" or y=="0") then return end
    if phase=="swapped" and (u~="1" or w~="1") then return end
    v={id=id,side=tonumber(side),other=tonumber(other),size=size,cash=cash,phase=phase,
      picks={tonumber(x),tonumber(y)},confirmed={u=="1",w=="1"},done=finished[phase]}
  end
  room.note,room.ackCmd,room.invitation=ver,ack,v
  if ack==room.cmd then room.command=nil end
end

local function queue(room,body)
  if room.command or room.pair or room.error or not room.udp or not room.slot then return false end
  room.cmd=(room.cmd or 0)+1
  room.command=" "..room.cmd.." "..body
  room.nextCmd=0
  return true
end

function I.invite(room,slot,revision,size,cash)
  if room.invitation or slot==room.slot or room.quiet then return false end
  return queue(room,table.concat({"send",slot,revision,size,cash}," "))
end

function I.respond(room,op)
  local v=room.invitation
  if not v then return false end
  return queue(room,op.." "..v.id)
end

function I.tick(room,now,send)
  if room.command and now>=room.nextCmd then
    room.nextCmd=now+0.25
    if room.mode=="host" then I.receive(room,room.seat,room.command,now)
    else send(room,room.address,room.port,"request "..room.room.." "..room.attempt..room.command) end
  end
  if room.mode~="host" then return end
  local seat=room.seat
  if seat.note and seat.note~=room.note then I.notice(room,snapshot(seat)) end
  for _,p in pairs(room.peers) do
    if p.note and now>=p.nextNote then
      send(room,p.ip,p.port,"notice "..p.tag..snapshot(p))
      p.nextNote=now+1
    end
  end
end

return I
