-- The host receives each verified guest's own position and replies with
-- one complete view of the other players on that map. All positions are
-- transient. Neither movement nor visibility can keep a room seat alive.
local P={}
local directions={U="up",D="down",L="left",R="right"}
local codes={up="U",down="D",left="L",right="R"}
local interval=1/12
local function validMap(id)
  return type(id)=="string" and #id<=48 and id:match("^[A-Z0-9_]+$")
end
local function validPixel(n)
  return type(n)=="number" and n>=0 and n<4096
end

-- Seven peers at eight bytes each keep a full field update under 120
-- bytes including the join tag, roster revision and visit identifiers.
local function decode(s)
  local x,y,d=s:match("^(%x%x%x)(%x%x%x)([UDLR])$")
  if x then return {x=tonumber(x,16),y=tonumber(y,16),facing=directions[d],wire=s} end
end

function P.sample(room,map,x,y,facing)
  if not room.slot then return end
  if not validMap(map) or not validPixel(x) or not validPixel(y) or not codes[facing] then
    map=nil
  end
  local old=room.location
  if (old and old.map)~=map then
    room.visit=(room.visit or 0)+1
    room.nearby={}
    room.nextPosition=0
  end
  if not map then room.location=nil;return end
  x,y=math.floor(x),math.floor(y)
  if old and old.map==map and old.x==x and old.y==y and old.facing==facing then return end
  room.location={map=map,x=x,y=y,facing=facing,wire=string.format("%03x%03x%s",x,y,codes[facing])}
end

local function number(s)
  if s and #s<=10 and s:match("^[1-9]%d*$") then return tonumber(s) end
end

function P.move(peer,tail,now)
  local seq,visit,body=tail:match("^ (%d+) (%d+) (.+)$")
  seq,visit=number(seq),number(visit)
  if not seq or not visit or seq<=(peer.moveSeq or 0) or visit<(peer.visit or 0) then return end
  local pos
  if body~="-" then
    local map,wire=body:match("^(%S+) (%S+)$")
    if not validMap(map) then return end
    pos=decode(wire)
    if not pos then return end
    pos.map=map
  end
  if visit==peer.visit and (peer.location and peer.location.map)~=(pos and pos.map) then return end
  peer.moveSeq,peer.visit,peer.location,peer.positionAt=seq,visit,pos,now
end

function P.field(room,tail,now)
  local seq,rev,visit,body=tail:match("^ (%d+) (%d+) (%d+) (%S+)$")
  seq=number(seq)
  if not seq or seq<=(room.fieldSeq or 0) or not room.location or
     number(rev)~=room.revision or number(visit)~=room.visit then return end
  local nearby={}
  if body~="-" then
    if #body%8~=0 or #body>56 then return end
    for j=1,#body,8 do
      local slot=tonumber(body:sub(j,j))
      local seat=room.slots[slot]
      if not seat or slot==room.slot or nearby[slot] or seat.status=="C" or seat.status=="L" then return end
      nearby[slot]=decode(body:sub(j+1,j+7))
      if not nearby[slot] then return end
    end
  end
  room.fieldSeq,room.fieldRev,room.fieldAt,room.nearby=seq,room.revision,now,nearby
end

-- Coalesce intermediate positions, and repeat even an unchanged report
-- once per second to repair packet loss without ordered delivery.
local function report(peer,body,now)
  if peer.lastBody==body and now<peer.repeatAt then return end
  peer.lastBody,peer.repeatAt=body,now+1
  peer.sent=(peer.sent or 0)+1
  return peer.sent.." "..body
end

local function current(peer,now)
  if peer and peer.verified and peer.status~="L" and
     (not peer.last or (peer.positionAt and now-peer.positionAt<4)) then
    return peer.location
  end
end

function P.tick(room,now,send)
  if room.mode=="pass" then
    if room.nearby and (room.quiet or room.fieldRev~=room.revision or
        not room.fieldAt or now-room.fieldAt>=4) then
      room.nearby=nil
    end
    if not room.visit or now<(room.nextPosition or 0) then return end
    room.nextPosition=now+interval
    local p=room.location
    local msg=report(room,room.visit.." "..(p and p.map.." "..p.wire or "-"),now)
    if msg then send(room,room.address,room.port,"move "..room.room.." "..room.attempt.." "..msg) end
  elseif room.mode=="host" then
    if now<(room.nextPosition or 0) and room.fieldRev==room.revision then return end
    room.nextPosition,room.fieldRev=now+interval,room.revision
    room.seat.location=room.location
    local nearby={}
    for slot=1,room.roster.capacity do
      local viewer=room.slots[slot]
      local here=current(viewer,now)
      if here then
        local entries={}
        for i=1,room.roster.capacity do
          local p=current(room.slots[i],now)
          if i~=slot and p and p.map==here.map then
            if slot==room.slot then nearby[i]=p else entries[#entries+1]=i..p.wire end
          end
        end
        if slot~=room.slot then
          local body=room.revision.." "..viewer.visit.." "..(#entries>0 and table.concat(entries) or "-")
          local msg=report(viewer,body,now)
          if msg then send(room,viewer.ip,viewer.port,"field "..viewer.tag.." "..msg) end
        end
      end
    end
    room.nearby=nearby
  end
end

return P
