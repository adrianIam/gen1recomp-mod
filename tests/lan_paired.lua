-- Run alongside tests/lan_engine.lua on the pinned upstream fixtures.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data")
local root=assert(arg[1]).."/book_battlers/"
local function part(file) return dofile(root..file..".lua") end
if bit32 then package.loaded.bit=bit32 end
love=require("tests.love_stub")
local data=require("src.core.Data")
data:load()
require("src.core.Input"):init()
require("src.render.Font").load(data)
local Runtime=require("src.mods.Runtime")
Runtime.install(require("src.mods.Events").new(),require("src.mods.Hooks").new(),{})
local T,Pair=part("lan_turn"),part("lan_pair")
local Engine=part("lan_battle")(Runtime,T,part("quiz_damage"))
local fixture={{species="FIXMON_A",level=12,moves={{id="FIX_TACKLE",pp=17}}},
               {species="FIXMON_C",level=90,moves={{id="FIX_TACKLE",pp=13}}}}
local function open(side,seed) return Engine.new(data,side,seed,fixture) end
-- Observe actual graded damage and native tie draws, not just equal hashes
-- from two equally wrong simulations.
local factors,rolls={},{}
Runtime.hooks:wrap("battle.damage",function(nextFn,c)
  local amount,info=nextFn()
  factors[c.user]=info.typeMult
  return amount,info
end,100)
local function observe(run)
  local b=run.battle
  local rng=b.rng
  rolls[b]={}
  b.rng=function(lo,hi)
    local v=rng(lo,hi)
    table.insert(rolls[b],table.concat({lo or "-",hi or "-",v},":"))
    return v
  end
end
local function same(a,b,n)
  local x,y=a.battle,b.battle
  assert(x.linkRole=="host" and y.linkRole=="guest")
  assert(x.turnCount==n and y.turnCount==n and a.order==b.order)
  assert(x.rngDraws==y.rngDraws and x.localHashes[n]==y.localHashes[n])
  if rolls[x] then assert(table.concat(rolls[x],"|")==table.concat(rolls[y],"|")) end
  for k,v in pairs(x.localParts[n]) do assert(v==y.localParts[n][k],k) end
  for i=1,2 do
    local u,v=a.owners[i],b.owners[i]
    assert(u.mon.level==50 and v.mon.level==50)
    assert(u.mon.hp==v.mon.hp and u.mon.status==v.mon.status)
    assert(u.curMoves[1].pp==v.curMoves[1].pp and factors[u]==factors[v])
  end
  assert(x.playerParty[2].hp==y.enemyParty[2].hp and x.enemyParty[2].hp==y.playerParty[2].hp)
  assert(fixture[1].level==12 and fixture[1].moves[1].pp==17 and fixture[2].level==90)
  assert(#Runtime.errors==0)
end

local function trial(seed,left,right,expected,tie,prepare,immune)
  local room,p,q={},{seconds=30},{seconds=5}
  local x,y=Pair.new(1),Pair.new(1)
  local function deliver(client,peer)
    local msg=client:request()
    for _=1,2 do
      Pair.receive(room,peer,msg)
      local reply=Pair.reply(peer)
      if reply then client:receive(reply) end
    end
  end
  deliver(x,p);deliver(y,q);deliver(x,p)
  local a,b=open(1,seed),open(2,seed)
  for _,run in ipairs({a,b}) do
    observe(run)
    if prepare then prepare(run.owners[1],run.owners[2]) end
  end
  x:commit(left[1],left[2])
  y:commit(right[1],right[2])
  -- No guest delivery, then no guest confirmation. Neither can step.
  for _=1,10 do deliver(x,p);a:step(x);b:step(y) end
  assert(not x.pending and not y.pending)
  deliver(y,q)
  for _=1,10 do deliver(x,p);a:step(x);b:step(y) end
  assert(x.pending and y.pending and not x.inputs and not y.inputs)
  assert(not a.battle.turnCount and not b.battle.turnCount)
  for _=1,500 do
    deliver(x,p);deliver(y,q)
    a:step(x);b:step(y)
    if x.pass and y.pass then break end
  end
  assert(x.pass and y.pass and x.hash==y.hash)
  for _=1,10 do deliver(y,q);deliver(x,p);b:step(y);a:step(x) end
  same(a,b,1)
  if expected then assert(a.order==expected,a.order) end
  local first=rolls[a.battle][1] or ""
  assert((first:sub(1,4)=="0:1:")==tie,first)
  for i,answer in ipairs({left,right}) do
    local user=a.owners[i]
    if answer[1]=="timeout" then
      assert(user.curMoves[1].pp==17 and not factors[user])
    else
      assert(user.curMoves[1].pp==16)
      if immune then
        assert(user.mon.hp==user.mon.stats.hp)
      elseif seed==12854 and user.curMoves[1].id~="COUNTER" then
        assert(factors[user]==(answer[1]=="right" and 20 or 5))
      end
    end
  end
  a:close();b:close()
end
local first,fast={"right",6000},{"right",4000}
local miss,late,lateB={"wrong",100},{"timeout",30000},{"timeout",5000}
local function speeds(a,b) a.curStats.speed,b.curStats.speed=80,100 end
trial(12854,first,fast,"12",false,speeds)
trial(12854,miss,fast,"21",false,speeds)
trial(12854,first,{"right",1000},nil,true,function(a,b)
  a.curStats.speed,b.curStats.speed=100,100
end)
trial(12854,first,{"right",3800},nil,true,function(a,b)
  a.curStats.speed,b.curStats.speed=80,100 -- adjusted tie at 112
end)
trial(12854,first,fast,"21",false,function(a,b)
  speeds(a,b)
  a.stages.speed=-1
end)
trial(12854,first,fast,"21",false,function(a,b)
  speeds(a,b)
  a.mon.status="PAR"
end)
-- Only the priority varies here. This does not exercise retaliation damage.
for _,name in ipairs({"QUICK_ATTACK","COUNTER"}) do
  local def={}
  for k,v in pairs(data.moves.FIX_TACKLE) do def[k]=v end
  def.id=name
  data.moves[name]=def
  trial(12854,first,fast,"21",false,function(a,b)
    speeds(a,b)
    local user=name=="QUICK_ATTACK" and b or a
    user.curMoves[1].id=name
  end)
  data.moves[name]=nil
end
local chart=data.type_chart.matchups
table.insert(chart,{attacker="NORMAL",defender="GRASS",multiplier=0})
trial(12854,first,fast,"12",false,speeds,true)
table.remove(chart)
for seed=1,24 do
  trial(seed,late,fast,"2",false)
  trial(seed,first,lateB,"1",false)
  trial(seed,late,lateB,"",false)
  trial(seed,miss,miss,nil,true)
end
print("105 paired link trials passed: grades, order, exact ties, timeout, mirrored RNG, party, PP and state")

-- The same channel with four actual loopback sockets and the screen's
-- local quiz controller. Only the test clock and player keys are scripted.
local socket=require("socket")
local Lab=part("lan_lab")(T,Pair,part("lan_roster"),part("lan_presence"),part("lan_invite"),part("lan_exchange"),part("lan_recovery"),part("lan_handoff"))
local Q=part("questions")
local bank=Q.read([[Topic,Question,A,B,C,D,Correct,Hint,QuestionID,Difficulty
One,Private prompt?,x,y,z,w,B,Private hint,Q1,1
Two,Other prompt?,k,l,m,n,D,Other hint,Q2,2]])
local now=0
local function clock() return now end
love.timer={getTime=clock}
local topic
local mod={options={get=function(_,key) if key=="topic" then return topic end end}}
local Quiz=part("lan_quiz")(mod,bank,Q,part("deck"),part("mastery"),part("timers"),part("view"),Pair,
  {new=function(_,side,seed) return open(side,seed) end})
local labs,quizzes={},{}
local function connect(port)
  local lab=assert(Lab.open(not port,{roll=Q.random(104+#labs),clock=clock,socket=socket,
    bind="127.0.0.1",broadcast="127.0.0.1",port=port or 0}))
  labs[#labs+1]=lab
  return lab
end
local host=connect()
local _,port=host.udp:getsockname()
local function untilTrue(stop)
  for _=1,500 do
    for _,lab in ipairs(labs) do lab:update();assert(not lab.error,lab.error) end
    if stop() then return end
    now=now+0.05
  end
  error("room stalled")
end
for i=2,4 do
  local g=connect(tonumber(port))
  untilTrue(function() return g.rooms[1] end)
  g:join(g.rooms[1],host.pin)
end
untilTrue(function() return host.verified==3 end)
for i,lab in ipairs(labs) do
  assert(host:setTimer(host.slots[lab.slot],i%2==1 and 30 or 5))
end
untilTrue(function()
  for _,lab in ipairs(labs) do
    if lab.revision~=host.revision then return false end
  end
  return true
end)
local function press(q,key)
  return q:update({wasPressed=function(_,k) return k==key end},0)
end
local function begin(i)
  local lab=labs[i]
  topic=i%2==1 and "One" or "Two"
  local q=Quiz.new(data,assert(lab:play()))
  quizzes[i]=q
  return q
end
local function startPair(i)
  local a=begin(i)
  untilTrue(function() return host.waiting end)
  local b=begin(i+1)
  untilTrue(function() return a.pair.side and b.pair.side end)
  assert(a.pair.side==1 and b.pair.side==2 and a.pair.id==b.pair.id)
  press(a);press(b)
  return a,b
end
local function check(a,b,n)
  untilTrue(function()
    press(a);press(b)
    assert(not a.pair.error and not b.pair.error)
    return a.pair.pass and b.pair.pass
  end)
  same(a.engine,b.engine,n)
end
local function nextTurn(a,b)
  press(a,"a");press(b,"a")
  untilTrue(function() return a.pair.turn==2 and b.pair.turn==2 end)
  press(a);press(b)
end
local function leave(i)
  assert(press(quizzes[i],"a")=="done")
  quizzes[i]:close()
  labs[i]:cancel()
  untilTrue(function() return not labs[i].pair end)
end
local a,b=startPair(1)
local c,d=startPair(3)
assert(a.pair.id~=c.pair.id)
local bc,cc=b.card,c.card
-- One increase and one decrease per match, before anyone commits.
for i,seconds in ipairs({10,30,1,99}) do
  assert(host:setTimer(host.slots[labs[i].slot],seconds))
end
assert(a.clock.total==30 and b.clock.total==5 and c.clock.total==30 and d.clock.total==5)
assert(a.pair.limits[2]==5000 and b.pair.limits[1]==30000)
assert(c.pair.limits[2]==5000 and d.pair.limits[1]==30000)
a.card.cursor=a.card.correct
press(a,"a")
c.card.cursor=c.card.correct%4+1
press(c,"a")
assert(c.reader and c.card.tried[c.card.cursor])
press(c,"b")
d.card.cursor=d.card.correct
press(d,"a")
now=now+5
press(b,"a")
assert(b.pair.mine.grade=="timeout" and b.pair.mine.used==5000)
-- Interrupt before release, with a committed grade and local card.
-- Resume the same endpoints and reject stale inputs from another turn.
untilTrue(function() return b.pair.pending and d.pair.pending and not labs[2].quiet end)
now=now+59
untilTrue(function() return c.pair.inputs and d.pair.inputs end)
assert(not c.engine.battle.turnCount and not d.engine.battle.turnCount)
local old=b.pair:request()
check(a,b,1)
assert(a.engine.order=="1" and a.engine.owners[2].curMoves[1].pp==17)
nextTurn(a,b)
assert(b.card==bc and a.clock.total==10 and b.clock.total==30)
assert(a.pair.limits[2]==30000 and b.pair.limits[1]==10000)
for _=1,5 do
  labs[2].udp:sendto("PQL8 play "..host.room.." "..labs[2].attempt.." "..old,"127.0.0.1",tonumber(port))
end
a.card.cursor=a.card.correct
b.card.cursor=b.card.correct
press(a,"a");press(b,"a")
assert(b.pair.mine.grade=="retry" and a.pair.mine.grade=="first")
check(a,b,2)
assert(b.mastery.history(b.profile,"Two").turn==1 and b.mastery.report(b.profile).all.timeouts==1)
assert(a.mastery.history(a.profile,"One").turn==2)
assert(a.mastery.history(a.profile,"Two").turn==0)
leave(1);leave(2)
assert(host.mode=="host" and host.verified==3 and labs[2].mode=="pass")
assert(c.pair.id==d.pair.id and not c.pair.error and not d.pair.error)
check(c,d,1)
assert(c.engine.order=="21")
nextTurn(c,d)
assert(c.card==cc and c.card.tried[c.card.cursor])
assert(c.clock.total==1 and d.clock.total==99)
assert(c.pair.limits[2]==99000 and d.pair.limits[1]==1000)
c.card.cursor=c.card.correct
d.card.cursor=d.card.correct
press(c,"a");press(d,"a")
assert(c.pair.mine.grade=="retry")
check(c,d,2)
assert(c.engine.order=="21")
local report=c.mastery.report(c.profile)
assert(report.all.answers==1 and report.all.right==0 and report.all.timeouts==0)
assert(d.mastery.report(d.profile).all.answers==2)
leave(3);leave(4)
local e,f=startPair(1)
assert(e.pair.id~=a.pair.id and host.verified==3)
assert(e.clock.total==10 and f.clock.total==30)
host:cancel()
untilTrue(function() return f.pair.error=="Partner left" end)
e:close();f:close()
for i=#labs,1,-1 do labs[i]:close() end
print("UDP paired engine passed: concurrent pairs, interrupted exchange, return, retries and isolated Quizdex")
