-- Deterministic Wi-Fi partitions with a monotonic clock and addressable
-- datagrams. No game, imported data, OS sockets or real save files.
local function part(name) return dofile("book_battlers/"..name..".lua") end
local R=part("lan_recovery")
local Lab=part("lan_lab")(part("lan_turn"),part("lan_pair"),part("lan_roster"),
  part("lan_presence"),part("lan_invite"),part("lan_exchange"),R,part("lan_handoff"))
local now,devices,isolated,rooms,block
local function clock() return now end
local function open(i,host)
  local socket={}
  function socket.udp()
    local u={ip="192.168.1."..i,inbox={},id=i}
    function u:settimeout() return true end
    function u:setoption() return true end
    function u:setsockname(_,p)
      self.port=p==0 and 34000+i or p
      for _,s in ipairs(devices) do
        if s.ip==self.ip and s.port==self.port and not s.closed then return end
      end
      devices[#devices+1]=u
      return true
    end
    function u:getsockname() return self.ip,self.port end
    function u:close() self.closed=true end
    function u:receivefrom()
      local t=table.remove(self.inbox,1)
      if t then return table.unpack(t) end
      return nil,"timeout"
    end
    function u:sendto(msg,ip,port)
      assert(#msg<=1200 and not self.closed)
      for _,s in ipairs(devices) do
        if not s.closed and s.port==port and (ip==s.ip or ip=="255.255.255.255") and
            isolated[self.id]==isolated[s.id] and not (block and block(self.id,s.id,msg)) then
          table.insert(s.inbox,{msg,self.ip,self.port})
        end
      end
      return 1
    end
    return u
  end
  local r=assert(Lab.open(host,{socket=socket,roll=part("questions").random(124*i),clock=clock}))
  rooms[i]=r
  return r
end
local function advance(seconds)
  for _=1,math.floor(seconds*20+0.5) do
    now=now+0.05
    for _,r in ipairs(rooms) do r:update() end
  end
end
local function join(i,host)
  local r=open(i,false)
  advance(1.3)
  local entry
  for _,v in ipairs(r.rooms) do if v.ip==host.udp.ip then entry=v end end
  r:join(assert(entry),host.pin)
  advance(2)
  assert(r.mode=="pass" and not r.error,r.error)
  assert(host:setTimer(host.slots[r.slot],5+i))
  advance(1)
  return r
end
local function setup(n)
  now,devices,isolated,rooms,block=0,{},{},{},nil
  local h=open(1,true)
  h:setTimer(h.seat,10)
  for i=2,n do join(i,h) end
  return table.unpack(rooms)
end
local function invite(a,b)
  assert(a:invite(b.slot,a.revision,3,100))
  advance(0.6)
  assert(b:respond("accept"))
  advance(1)
  assert(a.invitation.phase=="battle" and b.invitation.phase=="battle")
  return a.invitation.id
end
local function exchange(a,b,n)
  local id=a.invitation.id
  a:exchange(id,n,"left"..n);b:exchange(id,n,"right"..n)
  advance(1)
  assert(a:exchange(id,n,"left"..n)=="right"..n)
  assert(b:exchange(id,n,"right"..n)=="left"..n)
end
-- A planned departure can hand off even a room of two. A later player
-- discovers it on the usual port and occupies the vacated first seat.
local a,b,c,d,e=setup(2)
a:leave()
advance(1)
assert(b.mode=="host" and b.slot==2 and b.seat.seconds==7 and b.joined==0)
c=join(3,b)
assert(c.slot==1 and c.hostSlot==2)
d=join(4,b)
b:leave()
advance(1)
assert(c.mode=="host" and d.hostSlot==c.slot and c.term==3)
assert(c.seat.seconds==8 and d.slots[d.slot].seconds==9)
assert(R.oldest({[6]={admitted=2},[2]={admitted=2},[1]={admitted=5}},{true,true,[6]=true})==2)
-- A half-joined device cannot enter the last verified membership simply
-- by going quiet. Verify that the host and guests agree on its status.
a,b=setup(2)
c=open(3,false)
advance(1.2)
block=function(from,to,msg) return from==1 and to==3 and msg:find("^PQL8 case") end
c:join(c.rooms[1],a.pin)
advance(5)
assert(a.slots[3] and a.slots[3].status=="C" and b.slots[3].status=="C")
isolated[2]=true
advance(5)
assert(not R.majority(a.slots,now))
-- A failed host, majority election, two simultaneous matches. One side
-- lacks frame 2 and the peer already submitted frame 3. Preserve both.
a,b,c,d,e=setup(5)
local id=invite(b,c)
local other=invite(d,e)
exchange(b,c,1);exchange(d,e,1)
block=function(from,to,msg) return from==1 and to==3 and msg:find("^PQL8 duel") end
b:exchange(id,2,"left2");c:exchange(id,2,"right2")
advance(1)
local result,limits=b:exchange(id,2,"left2")
assert(result=="right2" and not c:exchange(id,2,"right2"))
b:exchange(id,3,"left3")
isolated[1]=true;block=nil
advance(7)
assert(b.mode=="host" and b.hostSlot==2 and b.term==2 and c.hostSlot==2 and d.hostSlot==2)
assert(b.slots[3].seconds==8 and b.slots[4].seconds==9)
local restored,timers=c:exchange(id,2,"right2")
assert(restored=="left2" and timers[1]==limits[1] and timers[2]==limits[2])
exchange(b,c,3);exchange(d,e,2)
isolated[1]=nil
advance(2)
assert(a.mode=="pass" and a.hostSlot==2 and a.slots[1].seconds==10)
exchange(b,c,4)
assert(c:respond("forfeit"))
advance(1)
assert(b.invitation.phase=="secondout" and c.invitation.phase=="secondout")
assert(d.invitation.id==other)
exchange(d,e,3)
-- Drop the host's own socket. Its battle has the same grace period.
a,b,c=setup(3)
id=invite(a,c)
exchange(a,c,1)
isolated[1]=true
advance(9)
assert(b.mode=="host" and c.hostSlot==2 and R.paused(c,1))
isolated[1]=nil
advance(2)
assert(a.mode=="pass" and not R.paused(c,1))
exchange(a,c,2)
-- The original host still owns the discovery port. If it takes over
-- again, a fresh guest needs the current term to accept future backups.
b:leave()
advance(1)
assert(a.mode=="host" and a.term==3)
d=join(4,a)
assert(d.term==3 and d.plan and d.plan.host==1)
-- The old host cannot keep a second room alive after the grace window.
a,b,c=setup(3)
invite(a,c)
isolated[1]=true
advance(62)
assert(b.mode=="host" and c.invitation.phase=="firstlost" and a.error=="No majority")
-- A handover must not restart the grace window of a player who was
-- already missing. Test direct departure and election with a majority.
for _,planned in ipairs({true,false}) do
  a,b,c,d,e=setup(5)
  invite(c,d)
  exchange(c,d,1)
  isolated[3]=true
  advance(48)
  assert(R.paused(d,3))
  if planned then a:leave() else isolated[1]=true end
  advance(7)
  assert(b.mode=="host" and R.paused(d,3))
  assert(b.slots[3] and now-b.slots[3].last>=54,"handover reset missing player's grace period")
  advance(6)
  assert(not b.slots[3] and d.invitation.phase=="firstlost")
end
-- The oldest surviving member can be the higher seat after a rejoin.
a,b,c=setup(3)
b:leave()
advance(1)
d=join(4,a)
assert(d.slot==2)
a:leave()
advance(1)
assert(c.mode=="host" and d.hostSlot==3 and c.joined==1)
-- A two-device partition has no majority. A 59-second interruption
-- resumes the exact frame. At expiry no winner can be declared.
a,b=setup(2)
id=invite(a,b)
exchange(a,b,1)
isolated[2]=true
advance(58)
assert(R.paused(a,2) and R.paused(b,1) and b.mode=="pass")
isolated[2]=nil
advance(1.5)
assert(not R.paused(a,2) and not R.paused(b,1))
exchange(a,b,2)
isolated[2]=true
advance(61)
assert(a.invitation.phase=="void" and b.error=="Connection lost")
-- A minority containing two of four cannot take over. A split must not
-- manufacture two winners or a second voting majority.
a,b,c,d=setup(4)
invite(a,b)
isolated[3],isolated[4]=true,true
advance(6)
assert(R.paused(b,1) and d.mode=="pass" and c.mode=="pass")
advance(55)
assert(a.invitation.phase=="void" and b.invitation.phase=="void")
-- One absent guest with two active members in three does forfeit.
a,b,c=setup(3)
invite(a,b)
isolated[2]=true
advance(61)
assert(a.invitation.phase=="secondlost")
advance(3)
assert(a.invitation.phase=="secondlost" and a.joined==1 and c.slots[1])
local m={quiz={clock={left=2,deadline=5}}}
R.pause(m,3);R.pause(m,59);R.resume(m,62);R.resume(m,64)
assert(m.quiz.clock.deadline==64)
print("Handoff, rediscovery, active pair replay, majority, split and disconnect checks passed")
