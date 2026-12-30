-- Eight independent clients, real loopback sockets, native Gen 1 engine.
assert(os.getenv("POKEPORT_DATA_DIR")=="tests/fixture_data")
local root=assert(arg[1]).."/book_battlers/"
local function part(file) return dofile(root..file..".lua") end
if bit32 then package.loaded.bit=bit32 end
love=require("tests.love_stub")
local data=require("src.core.Data")
data:load()
require("src.core.Input"):init()
require("src.render.Font").load(data)
-- Test-only aliases for LAN LAB's disposable native trade adapter.
data.pokemon.ONIX,data.pokemon.RATTATA=data.pokemon.FIXMON_A,data.pokemon.FIXMON_B
data.moves.TACKLE=data.moves.FIX_TACKLE
local Runtime=require("src.mods.Runtime")
Runtime.install(require("src.mods.Events").new(),require("src.mods.Hooks").new(),{})
local socket=require("socket")
local clock=0
local function now() return clock end
love.timer={getTime=now}
local T,Pair=part("lan_turn"),part("lan_pair")
local Team,Rewards=part("lan_team"),part("lan_rewards")
local Action=part("lan_action")(part("attacks"))
local Lab=part("lan_lab")(T,Pair,part("lan_roster"),part("lan_presence"),part("lan_invite"),part("lan_exchange"),part("lan_recovery"),part("lan_handoff"))
local Q=part("questions")
local bank=Q.read([[Topic,Question,A,B,C,D,Correct,Hint,QuestionID,Difficulty
One,Private prompt?,x,y,z,w,B,Private hint,Q1,1
Two,Other prompt?,k,l,m,n,D,Other hint,Q2,2]])
local encode=require("src.core.SaveSerializer").encode
local rooms,players={},{}
local port=0
local cut,restored
local Recovery=part("lan_recovery")
local function player(slot)
  local topic=slot%2==1 and "One" or "Two"
  local roll=Q.random(710+slot)
  local p={written=0,asked=0}
  local mod={hooks=Runtime.hooks,events=Runtime.events,log={warn=function(_,...) error(string.format(...)) end},
    options={get=function(_,key) if key=="topic" then return topic end end},
    storage={read=function() return p.history,"not_found" end,write=function(_,_,_,profile)
      p.history=profile
      p.written=p.written+1
      assert(not profile.turns[topic=="One" and "Two" or "One"])
      return true
    end}}
  local game={data=data,save={player={name="PRIVATE"},money=1000,party={}}}
  for j=1,6 do
    game.save.party[j]={species=j%2==0 and "FIXMON_A" or "FIXMON_B",level=j*15,hp=0,status="PAR",
      dvs={speed=slot},statExp={special=65535},ot="PRIVATE",nickname="HIDDEN",
      moves={{id="FIX_TACKLE",pp=0,ppUps=1},{id="FIX_CUT",pp=1}}}
  end
  p.game,p.before=game,encode(game.save)
  local Engine=part("lan_battle")(mod,T,part("quiz_damage"))
  local Quiz=part("lan_quiz")(mod,bank,Q,part("deck"),part("mastery"),part("timers"),part("view"),Pair,Engine)
  local function learner()
    return {game=game,deck=part("deck")(Q,bank,roll),mastery=part("mastery")(mod,bank),number=1}
  end
  p.Match=part("lan_match")(mod,Team,Action,Engine,Quiz,learner,nil,Rewards)
  local r=assert(Lab.open(slot==1,{roll=roll,clock=now,bind="127.0.0.1",broadcast="127.0.0.1",
    port=port,socket=socket}))
  rooms[slot],players[slot]=r,p
  local udp=r.udp
  local dropped,duplicated
  r.udp=setmetatable({sendto=function(_,text,ip,dest)
    if slot==1 and cut and not restored then return 1 end
    assert(#text<=1200 and not text:find("PRIVATE") and not text:find("HIDDEN") and not text:find("Private"))
    if text:find("PQL8 duel",1,true) then
      if not dropped then dropped=true;return 1 end
      if not duplicated then duplicated=true;assert(udp:sendto(text,ip,dest)) end
    end
    return udp:sendto(text,ip,dest)
  end,receivefrom=function(_,n)
    local text,ip,source=udp:receivefrom(n)
    if slot==1 and cut and not restored then return nil,"timeout" end
    return text,ip,source
  end},{__index=function(_,k) return function(_,...) return udp[k](udp,...) end end})
  if slot==1 then local _,n=r.udp:getsockname();port=tonumber(n) end
  return r
end
local function tick()
  clock=clock+1/60
  for _,r in ipairs(rooms) do r:update();assert(not r.error,r.error) end
end
local function wait(predicate)
  for _=1,600 do tick();if predicate() then return end end
  error("Match wait expired")
end
local host=player(1)
for j=2,8 do
  local r=player(j)
  wait(function()return r.rooms[1] end)
  r:join(r.rooms[1],host.pin)
  wait(function()return host.verified==j-1 end)
end
for j=1,8 do host:setTimer(host.slots[j],j+5) end
wait(function()return rooms[8].slots[8].seconds end)
local function challenge(i,size,cash)
  local a,b=rooms[i],rooms[i+1]
  assert(a:invite(i+1,a.revision,size,cash))
  wait(function()return b.invitation end)
  assert(b:respond("accept"))
  wait(function()return a.invitation.phase=="battle" and b.invitation.phase=="battle" end)
  for j=i,i+1 do
    local p=players[j]
    p.m=p.Match.new(rooms[j],p.game,rooms[j].invitation)
  end
end
local function leave(i,phase)
  local a,b=rooms[i],rooms[i+1]
  wait(function()return not a.command and not b.command and a.invitation.phase==phase and b.invitation.phase==phase end)
  assert(a:respond("back") and b:respond("back"))
  wait(function()return not a.invitation and not b.invitation end)
end
challenge(1,3,1001)
leave(1,"funds")
local saved=players[2].game.save.party
players[2].game.save.party={}
challenge(1,3,0)
leave(1,"short")
players[2].game.save.party=saved
local sizes={1,3,6,3}
for i,size in ipairs(sizes) do challenge(i*2-1,size,i==2 and 0 or 200) end
local function press(m,key)
  m:update({wasPressed=function(_,k) return key==k end},1/60)
end
local function turn(p,j)
  local m=p.m
  local phase,engine=m.phase,m.engine
  if phase=="team" then
    if #m.order==0 and m.cursor==1 then press(m,"down") else press(m,"a") end
  elseif phase=="review" then
    assert(m.order[1]==2)
    press(m,"a")
  elseif phase=="command" then
    local b=engine.battle
    assert(b.player.mon.level==50 and b.enemy.mon.level==50)
    if m.turn==1 then
      assert(b.player.mon.hp==b.player.mon.stats.hp and b.player.curMoves[1].pp==42 and not b.player.mon.status)
    end
    if j==3 and m.turn==2 and m.cursor==1 then press(m,"down") else press(m,"a") end
  elseif phase=="party" or phase=="replace" then
    local mon=engine.battle.playerParty[m.cursor]
    press(m,(mon.hp==0 or mon==engine.battle.player.mon) and "down" or "a")
  elseif phase=="moves" then press(m,"a")
  elseif phase=="quiz" then
    local q=m.quiz
    local card=q.card
    if not card.recorded then p.asked=p.asked+1 end
    if j==3 and m.turn==1 then
      p.wrong=card
      card.cursor=card.correct%4+1
      p.crossed=card.cursor
    elseif j==4 and m.turn==1 then
      p.timeout=card
      q.clock.deadline=clock
    else
      if j==3 and m.turn==3 then assert(card==p.wrong and card.tried[p.crossed]) end
      if j==4 and m.turn==2 then assert(card==p.timeout and q.clock.total==31,q.clock.total) end
      card.cursor=card.correct
    end
    press(m,"a")
  elseif phase=="send" and m.quiz.reader then press(m,"b")
  elseif phase=="summary" then
    if j==4 and m.turn==1 then
      assert(m.mine.grade=="timeout" and engine.battle.player.curMoves[1].pp==42)
      local leader=rooms[2].mode=="host" and rooms[2] or rooms[1]
      leader:setTimer(leader.slots[4],31)
    end
    if j==3 and m.turn==2 then assert(m.retry[1] and engine.active[1]==2) end
    if j==3 and m.turn==3 then assert(m.mine.grade=="retry") end
    press(m,"a")
  else press(m) end
  assert(encode(p.game.save)==p.before and #Runtime.errors==0)
end
for frame=1,6000 do
  tick()
  if not cut and players[1].m.phase=="quiz" then
    cut=clock
    players[1].question=players[1].m.quiz.card
  end
  if cut and not restored and clock-cut>=9 then
    assert(rooms[2].mode=="host" and rooms[2].hostSlot==2)
    assert(players[1].m.quiz.card==players[1].question)
    restored=true
  end
  local done=0
  for j,p in ipairs(players) do
    local r=rooms[j]
    if r.invitation.phase=="complete" then done=done+1
    elseif not r.command then
      assert(r.invitation.phase=="battle",r.invitation.phase)
      if Recovery.paused(r,p.m.other) then Recovery.pause(p.m,clock)
      else Recovery.resume(p.m,clock);turn(p,j) end
    end
  end
  if done==8 then break end
  assert(frame<6000,"match stalled")
end
assert(restored and rooms[1].mode=="pass" and rooms[1].hostSlot==2)
for i=1,8,2 do
  local a,b=players[i].m,players[i+1].m
  assert(a.winner==b.winner and a.turn==b.turn and a.hash==b.hash)
  assert(a.reward.amount+b.reward.amount==0 and a.reward.wins+b.reward.wins==1)
  local w=a.winner==1 and a or b
  assert(w.reward.total>0 and w.reward.xp[2])
  assert(w.reward.amount==w.cash and Rewards.preview(w,true).amount==0)
  for j=i,i+1 do
    local p=players[j]
    assert(p.written==p.asked and p.asked>0)
    p.m:close()
  end
  print(a.size.."v"..a.size.." completed in "..a.turn.." turns with matched state and isolated Quizdex")
  leave(i,"complete")
end
-- R6, second round. The successor plays. Two trainers walk while the
-- two matches and a native sample trade share the room.
challenge(1,3,0)
challenge(3,3,200)
local Trade=part("lan_trade")
local a,b=rooms[5],rooms[6]
assert(a:invite(6,a.revision,0,0))
wait(function()return b.invitation end)
assert(b:respond("accept"))
wait(function()return a.invitation.phase=="pick" and b.invitation.phase=="pick" end)
local offers={Trade.new(data,5,6),Trade.new(data,6,5)}
local function tradeMove(r,i)
  local v,t=r.invitation,offers[i]
  if r.command then return end
  if v.phase=="pick" and not t.session.myPick then
    t:pick(i)
    assert(r:respond("pick"..i))
  elseif v.phase=="confirm" and not t.session.myConfirm then
    t:review(v)
    t:confirm(true)
    assert(r:respond("yes"))
  elseif v.phase=="swapped" and not t.received then
    t:finish(v)
    assert(t.received.otId==7-i)
  end
end
local observed=0
for frame=1,6000 do
  local x=math.floor(frame/8)%16
  rooms[7]:sample("FIX_TOWN",16*x,64,"right")
  rooms[8]:sample("FIX_TOWN",256-16*x,64,"left")
  tick()
  local done=0
  for j=1,4 do
    local p,r=players[j],rooms[j]
    if r.invitation.phase=="complete" then done=done+1
    elseif not r.command then
      assert(r.invitation.phase=="battle")
      turn(p,j)
    end
  end
  if players[1].m.turn>=1 and players[3].m.turn>=1 then
    tradeMove(a,1);tradeMove(b,2)
  end
  local others=rooms[7].nearby
  if others and others[8] and rooms[8].nearby and rooms[8].nearby[7] then
    assert(not others[1] and others[8].facing=="left")
    observed=observed+1
  end
  if done==4 and offers[1].received and offers[2].received then break end
  assert(frame<6000,"mixed room stalled")
end
assert(observed>10 and rooms[2].mode=="host" and rooms[2].verified==7)
for j,p in ipairs(players) do
  if j<=4 then
    assert(p.m.hash==players[j%2==1 and j+1 or j-1].m.hash)
    p.m:close()
  end
  assert(encode(p.game.save)==p.before and p.asked==p.written)
end
leave(1,"complete");leave(3,"complete");leave(5,"swapped")
print("Eight clients passed two matches, a native sample trade and two moving explorers")
for _,r in ipairs(rooms) do r:close() end
assert(not Runtime.wantsHook("battle.turn_order"))

-- The same legality and grading checks run for the local and remote player.
-- A forced continuation keeps its own attack grade without a second quiz.
local party=players[1].game.save.party
local order={6,4,2,5,1,3}
local encoded=Team.encode(party,order,6)
assert(not Team.decode(data,encoded..";",6))
assert(not Team.decode(data,encoded:gsub("FIX_CUT","NOT_A_MOVE"),6))
assert(not Team.decode(data,encoded:gsub("FIXMON_A","NO_MON"),6))
assert(not Team.decode(data,encoded,3))
assert(not pcall(Team.encode,party,{2,2,3},3))
local team=assert(Team.decode(data,encoded,6))
local boosted={{species="FIXMON_A",moves={{id="FIX_BIG",pp=0,ppUps=3}}}}
data.moves.FIX_BIG={pp=40}
local high=Team.decode(data,Team.encode(boosted,{1},1),1)
assert(high[1].moves[1].pp==61 and boosted[1].moves[1].pp==0)
data.moves.FIX_BIG=nil
local Engine=part("lan_battle")(Runtime,T,part("quiz_damage"))
local run=Engine.new(data,1,12345,team,team)
local function decode(s) return Action.decode(run,1,s,10000,false) end
assert(not decode("move,4,right,0") and not decode("move,1,timeout,5000"))
assert(not decode("move,1,retry,0") and not decode("switch,1,skip,0"))
assert(not decode("move,1,right,10000") and not decode("switch,2,right,0"))
assert(not decode("struggle,0,right,5000") and not decode("locked,0,skip,0"))
local u=run.owners[1]
local slot=u.curMoves[1]
u.disabledSlot=1
assert(not decode("move,1,right,0"))
u.disabledSlot=nil
local special={id="STATUS",power=0,category="status",effect="NO_ADDITIONAL_EFFECT"}
data.moves.STATUS=special
slot.id=special.id
local status=assert(decode("move,1,right,200"))
assert(status.quiz and status.native and status.grade=="first")
assert(decode("move,1,timeout,10000").grade=="timeout")
special.power,special.category,special.fixedDamage=40,"physical",20
assert(decode("move,1,right,200").native)
slot.id="FIX_TACKLE"
u.charging=slot
assert(decode("locked,0,skip,0").instance==slot)
assert(not decode("move,1,right,100") and not decode("switch,2,skip,0"))
u.charging=nil
local m={order=order,side=1,winner=1,engine=run,game=players[1].game,size=6,cash=50}
run.entered[1][3]=true
u.mon.hp=0
local r=Rewards.preview(m)
assert(r.xp[6] and r.xp[2] and not r.xp[4] and r.amount==50 and r.wins==1)
m.winner=0
r=Rewards.preview(m)
assert(r.total==0 and r.amount==0 and r.wins+r.losses==0)
m.winner=2
assert(Rewards.preview(m).losses==1 and Rewards.preview(m).total==0)
assert(Rewards.preview(m,true).amount==0)
run:close()
local function curve(n) return n*2000 end
for i,size in ipairs({1,3,6}) do
  assert(Rewards.xp(size,42,nil,curve)==100+i*100)
  assert(Rewards.xp(size,100,nil,curve)==0 and Rewards.xp(size,99,199998,curve)==2)
end
assert(Rewards.xp(1,20,nil,function(n)return n*15 end)==2)
assert(Rewards.xp(3,10,nil,function(n)return n end)==1)
assert(Rewards.affordable(999999,0) and not Rewards.affordable(999999,1))
assert(Rewards.affordable(999899,100) and not Rewards.affordable(99,100))
print("Team validation, action legality, special moves, entrant previews, rounding and wallet limits passed")
