-- Two-turn lab channel. Every peer has its own monotonically increasing
-- request number within a join. The room owns pair IDs and the two seats.
-- Repeat current state instead of relying on ordered or reliable delivery.
local Pair={rounds=2}
local function number(s)
  if s and #s<=8 and s:match("^[1-9]%d*$") then return tonumber(s) end
end

-- Lab parties know exactly one ordinary attack. Never accept a move name,
-- stat or priority over the network. The second attempt is derived from
-- the preceding commitment, including after a timeout.
local function decode(wire,budget,retry)
  local result,flag,used,limit=wire:match("^1,(%a+),([01]),(%d+),(%d+)$")
  if result~="right" and result~="wrong" and result~="timeout" then return end
  if flag~=(retry and "1" or "0") or limit~=tostring(budget) then return end
  if #used>5 or used:match("^0%d") then return end
  used,limit=tonumber(used),tonumber(limit)
  if used>limit or (result=="timeout")~=(used==limit) then return end
  local grade=result=="right" and (retry and "retry" or "first") or result
  return {slot=1,grade=grade,used=used,limit=limit,retry=retry,wire=wire}
end

local function again(previous,side)
  if not previous then return false end
  local grade=previous[side].grade
  return grade=="wrong" or grade=="timeout"
end

local function detach(room,p)
  if room.waiting==p then room.waiting=nil end
  local match=p.match
  if match then
    -- Preserve an agreed final result for a slower peer, even when the
    -- first participant has already returned to the room.
    if not (match.pass and match.turn==Pair.rounds) and not match.failed then
      match.ended=true
    end
    p.match=nil
  end
  p.stopped=true
end
Pair.detach=detach

-- The room host takes one copy at the start of each turn. Roster edits
-- never rewrite a countdown or the denominator of an existing commitment.
local function budgets(m)
  return {m.players[1].seconds*1000,m.players[2].seconds*1000}
end

function Pair.receive(room,p,body)
  if not p.seconds then return end
  local serial,msg=body:match("^(%d+) (.+)$")
  serial=number(serial)
  if not serial or serial<(p.serial or 0) then return end
  if p.offer and msg~="stop" then return end
  if msg=="stop" or msg=="ready" then
    if serial~=p.serial then
      detach(room,p)
      p.serial=serial
    elseif msg=="ready" then return end
    if msg=="stop" then detach(room,p);return end
    p.stopped=false
    if not room.waiting then room.waiting=p;return end
    room.nextPair=(room.nextPair or 0)+1
    local m={id=room.nextPair,turn=1,players={room.waiting,p},inputs={},seen={},hashes={},advance={}}
    m.limits=budgets(m)
    room.waiting.match,room.waiting.side=m,1
    p.match,p.side=m,2
    room.waiting=nil
    return
  end
  local m,i=p.match,p.side
  if not m or serial~=p.serial or m.ended or m.failed then return end
  local id,turn,wire,hash=msg:match("^(%d+) (%d) (%S+) (%S+)$")
  if number(id)~=m.id or tonumber(turn)~=m.turn then return end
  if wire=="next" and hash=="-" and m.pass and m.turn<Pair.rounds then
    m.advance[i]=true
    if m.advance[1] and m.advance[2] then
      m.previous,m.inputs,m.hashes,m.advance=m.inputs,{},{},{}
      m.turn,m.pass,m.seen=m.turn+1,nil,{}
      m.limits=budgets(m)
    end
    return
  end
  local input=decode(wire,m.limits[i],again(m.previous,i))
  if not input then return end
  if not m.inputs[i] then
    if hash=="-" then m.inputs[i]=input end
    return
  end
  if m.inputs[i].wire~=wire or not m.inputs[3-i] or m.hashes[i] then return end
  if hash=="seen" then m.seen[i]=true;return end
  if not m.seen[1] or not m.seen[2] then return end
  if #hash~=16 or not hash:match("^%x+$") then return end
  m.hashes[i]=hash
  if m.hashes[1] and m.hashes[2] then
    m.pass=m.hashes[1]==m.hashes[2]
    m.failed=not m.pass
  end
end

function Pair.reply(p)
  if not p.serial then return end
  if p.stopped then return p.serial.." stopped" end
  local m=p.match
  if not m then return end
  local state="ask "..m.limits[1].." "..m.limits[2]
  if m.ended then state="ended"
  elseif m.failed then state="mismatch"
  elseif m.pass then state="pass"
  elseif m.seen[1] and m.seen[2] then state="go"
  elseif m.inputs[1] and m.inputs[2] then
    state=m.inputs[1].wire.." "..m.inputs[2].wire
  end
  return table.concat({p.serial,m.id,m.turn,p.side,state}," ")
end

-- Local end. No received packet invokes a quiz, writes history or steps
-- the simulation. The screen consumes each committed turn once.
local Client={}
Client.__index=Client
function Pair.new(serial)
  return setmetatable({serial=serial,turn=1},Client)
end

function Client:commit(result,used)
  if self.mine or self.stopping or not self.side then return end
  local retry=again(self.previous,self.side)
  local wire=table.concat({1,result,retry and 1 or 0,used,self.limits[self.side]},",")
  self.mine=assert(decode(wire,self.limits[self.side],retry))
end

function Client:request()
  if self.stopping then return self.serial.." stop" end
  if not self.mine then return self.serial.." ready" end
  local data=self.advance and "next -" or self.mine.wire.." "..(self.hash or (self.pending and "seen" or "-"))
  return table.concat({self.serial,self.id,self.turn,data}," ")
end

function Client:receive(body)
  if self.stopping then
    if body==self.serial.." stopped" then self.stopped=true end
    return
  end
  if self.error then return end
  local serial,id,n,i,state=body:match("^(%d+) (%d+) ([12]) ([12]) (.+)$")
  id,n,i=number(id),tonumber(n),tonumber(i)
  if not id or number(serial)~=self.serial then return end
  if self.id and (id~=self.id or i~=self.side) then return end
  local one,two=state:match("^ask ([1-9]%d?000) ([1-9]%d?000)$")
  if n~=self.turn then
    if not one and state~="ended" then return end
    if not self.advance or n~=self.turn+1 then return end
    self.previous,self.turn,self.pending,self.limits=self.inputs,n,nil,nil
    self.mine,self.inputs,self.hash,self.pass,self.advance=nil,nil,nil,nil,nil
  end
  if state=="ended" then self.error="Partner left";return end
  if one then
    if not self.limits then
      self.id,self.side=id,i
      self.limits={tonumber(one),tonumber(two)}
    end
    return
  end
  if not self.mine then return end
  if state=="mismatch" and self.hash then self.error="State mismatch";return end
  if state=="pass" and self.hash then self.pass=true;return end
  if self.pending then
    if state=="go" then self.inputs=self.pending end
    return
  end
  local a,b=state:match("^(%S+) (%S+)$")
  if not a then return end
  local inputs={decode(a,self.limits[1],again(self.previous,1)),
                decode(b,self.limits[2],again(self.previous,2))}
  if inputs[1] and inputs[2] and inputs[i].wire==self.mine.wire then
    self.pending=inputs
  end
end
return Pair
