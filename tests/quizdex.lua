-- Run from the repository root with Lua 5.3+ (no ROM or graphics needed).
local function part(name) return dofile("book_battlers/"..name..".lua") end
local function read(name)
  local f=assert(io.open("book_battlers/"..name,"rb"))
  local body=f:read("*a")
  f:close()
  return body
end
local function copy(t)
  if type(t)~="table" then return t end
  local out={}
  for k,v in pairs(t) do out[k]=copy(v) end
  return out
end
local Q,make=part("questions"),part("mastery")
local header="Topic,Question,A,B,C,D,Correct,Hint,QuestionID,Difficulty\n"
local row="Algebra,2x=4. What is x?,1,2,3,4,B,,linear,2\n"
local bank=Q.read(header..row)
local question=bank.byTopic.Algebra[1]
local uid=question.uid
assert(uid==Q.read(header..row:gsub("2x=4","3x=6")).byTopic.Algebra[1].uid)
assert(not pcall(Q.read,header..row..row:gsub("2x=4","3x=6")))
local legacy=Q.read("Topic,Question,A,B,C,D,Correct\nWords,Pick,1,2,3,4,A")
assert(legacy.byTopic.Words[1].uid and legacy.byTopic.Words[1].level==nil)
local total=0
for _,path in ipairs({"questions.csv","question_sets/Pikachu-Storm-Year12.csv"}) do
  local pack=Q.read(read(path))
  for _,name in ipairs(pack.names) do
    for _,q in ipairs(pack.byTopic[name]) do
      assert(q.level and q.uid:find("id:",1,true))
      total=total+1
    end
  end
end
assert(total==76)

local function noop() end
local files={}
local mod={id="book_battlers",storage={},log={warn=noop}}
local game={save={meta={playthroughId="one"},player={name="RED"}}}
function mod.storage:read(g,key)
  assert(key=="quizdex/profile")
  local data=files[g.save.meta.playthroughId]
  if not data then return nil,"not_found" end
  return copy(data)
end
function mod.storage:write(g,key,value)
  assert(key=="quizdex/profile")
  if self.fail then return false,"write_failed" end
  files[g.save.meta.playthroughId]=copy(value)
  return true
end
local M=make(mod,bank)
local function grade(outcome)
  local card=Q.deal(question,Q.random(4))
  card.seconds=2.5
  M.record(game,card,outcome,true)
  M.record(game,card,"right",true) -- retries are inert
  return card
end
assert(M.report(game).all.seen==0)
assert(not grade("right").justMastered)
grade("timeout")
assert(not grade("right").justMastered)
assert(grade("right").justMastered)
M=make(mod,bank)
local g=M.report(game).all
assert(g.mastered==1 and g.right==3 and g.timeouts==1 and g.ms==7500)
grade("wrong")
local t=M.report(game).topics[1]
assert(t.mastered==0 and t.review==1 and t.answers==4 and t.levels[2].right==3)
assert(M.report(game).entries[uid].best==3)
for i=1,30 do grade(i%2==0 and "right" or "wrong") end
local recent=M.report(game).all.recent
assert(#recent==20 and recent[1]==34 and recent[2]==-33)
game.save.meta.playthroughId="two"
assert(M.report(game).all.seen==0)
mod.storage.fail=true
grade("wrong")
assert(M.report(game).warning and not files.two)
mod.storage.fail=false
grade("right")
assert(not M.report(game).warning and files.two.serial==2)
game.save.meta.playthroughId="one"
assert(M.report(game).all.answers==34)
files.future={version=100}
game.save.meta.playthroughId="future"
grade("right")
assert(M.report(game).warning and files.future.version==100)
local old={save={},log=mod.log}
function old.save:get(k) return self[k] end
function old.save:set(k,v) self[k]=v end
M=make(old,bank)
grade("right")
assert(make(old,bank).report(game).all.right==1)

game.save.meta.playthroughId="import"
old.storage=mod.storage
M=make(old,bank)
grade("right")
assert(files.import.serial==2 and old.save.quizdex.serial==1)
assert(files.import.turns.Algebra==2 and old.save.quizdex.turns.Algebra==1)

-- Drive the real profile and deck with deterministic first draws.
do
  local makeDeck=part("deck")
  local easy="Mix,Easy?,1,2,3,4,A,,e,1\n"
  local hard="Mix,Hard?,1,2,3,4,B,,h,5\n"
  local other="Mix,Other?,1,2,3,4,C,,u,\n"
  local mixed=Q.read(header..easy..hard..other..row)
  local set=mixed.byTopic.Mix
  local profile=make(mod,mixed)
  local function result(q,outcome,practice)
    local c=Q.deal(q,Q.random(12))
    profile.record(game,c,outcome,practice)
    profile.record(game,c,"right",true) -- same-card retry
    return c
  end
  local function history() return profile.history(game,"Mix") end
  local function draw(h,spaced,adaptive,ticket)
    local function roll(max)
      local n=ticket or 1
      ticket=nil
      assert(n<=max)
      return n
    end
    return makeDeck(Q,mixed,roll).next("Mix",1,h,spaced,adaptive).id
  end

  -- Put the deadline on an even outcome so the due group goes first.
  -- Leave an unseen card available so early fallback cannot mask a bug.
  local function boundary(run,outcome,gap)
    game.save.meta.playthroughId=outcome..run
    if run%2==1 then result(set[2],"right") end
    for i=1,run do result(set[1],"right",true) end
    result(set[1],outcome)
    local h=history()
    local at=h.turn
    local entry=h.entries[set[1].uid]
    assert(entry.at==at and entry.last==outcome)
    if outcome=="timeout" then assert(entry.streak==3 and #h.recent==4) end
    result(question,"wrong")
    assert(h.turn==at and profile.history(game,"Algebra").turn==1)
    for i=1,gap-1 do result(set[2],"right") end
    assert(h.turn==at+gap-1 and draw(h,true,false)~=1)
    result(set[2],"timeout") -- an intervening timeout counts for spacing
    profile=make(mod,mixed)
    assert(history().turn==at+gap and draw(history(),true,false)==1)
    assert(profile.report(game).topics[1].review==(outcome=="right" and 1 or 2))
  end
  for i,gap in ipairs({3,7,15,31,31}) do boundary(i-1,"right",gap) end
  boundary(0,"wrong",1)
  boundary(3,"timeout",1)

  -- Exact weights, including unrated cards, with and without spacing.
  local function weights(sequence,adaptive,a,b,c)
    local h={turn=0,entries={},recent={}}
    for sign in sequence:gmatch(".") do
      h.recent[#h.recent+1]=sign=="+" and 1 or -1
    end
    local counts={0,0,0}
    for ticket=1,9 do
      local id=draw(h,true,adaptive,ticket)
      counts[id]=counts[id]+1
      if a~=b then assert(draw(h,false,adaptive,ticket)==id) end
    end
    assert(counts[1]==a and counts[2]==b and counts[3]==c)
  end
  weights("++++",true,3,3,3)
  weights("++---",true,5,1,3)
  weights("+++--",true,3,3,3)
  weights("++++-",true,1,5,3)
  weights("+++++",false,3,3,3)
  weights("++++++--",true,3,3,3)
  weights("+++++++-",true,1,5,3)

  -- First answers interleave across cards, Practice and Battle. The oldest
  -- drops out even across a restart and a change in CSV order.
  game.save.meta.playthroughId="rolling"
  for i=1,9 do result(set[1+i%2],i<=2 and "wrong" or "right",i%2==1) end
  result(set[1],"timeout")
  assert(#history().recent==8 and history().recent[8]==-2)
  local reordered=Q.read(header..other..hard..easy..row)
  profile=make(mod,reordered)
  assert(history().turn==10 and history().recent[1]==9 and history().recent[8]==-2)
  assert(profile.history(game,"Algebra").turn==0)
  assert(#profile.report(game).all.recent==9)
  game.save.meta.playthroughId="new"
  assert(history().turn==0 and #history().recent==0)

  -- v0.5.0 has history but no review counters. Preserve it and consider
  -- seen cards due until their first result on the new version.
  files.upgrade=copy(files.rolling)
  files.upgrade.turns=nil
  for _,e in pairs(files.upgrade.entries) do e.at=nil end
  game.save.meta.playthroughId="upgrade"
  assert(history().turn==0 and #history().recent==8 and draw(history(),true,true)==1)
  result(set[1],"right")
  assert(files.upgrade.turns.Mix==1 and files.upgrade.serial==10)
  assert(files.upgrade.entries[set[1].uid].timeouts==1)
  files.invalid=copy(files.upgrade)
  files.invalid.turns.Mix="bad"
  game.save.meta.playthroughId="invalid"
  result(set[2],"wrong")
  assert(profile.report(game).warning and files.invalid.turns.Mix=="bad")

  -- All three are waiting. A small topic stays playable without an
  -- immediate repeat. With spacing off the old queue is still available.
  game.save.meta.playthroughId="small"
  for _,q in ipairs(set) do result(q,"right") end
  assert(draw(history(),true,true)~=3)
  local deck=makeDeck(Q,mixed,Q.random(25))
  local first=deck.next("Mix",1,history(),false,false)
  deck.miss(first)
  deck.miss(first)
  assert(deck.next("Mix",1,history(),false,false).uid~=first.uid)
  assert(deck.next("Mix",2,history(),false,false).uid==first.uid)
  assert(deck.next("Mix",3,history(),false,false).uid~=first.uid)
  local words=make(mod,legacy).history(game,"Words")
  assert(makeDeck(Q,legacy,Q.random(9)).next("Words",1,words,true,true))
  -- No difficulty variation means Adaptive alone preserves the shuffle.
  for _,rating in ipairs({"","4"}) do
    local flat=Q.read(header..(easy..hard..other):gsub(",%d?\n",","..rating.."\n"))
    local plain=makeDeck(Q,flat,Q.random(10))
    local adaptive=makeDeck(Q,flat,Q.random(10))
    for i=1,9 do
      local h={recent={5,4,3,2,1}}
      assert(plain.next("Mix",i).id==adaptive.next("Mix",i,h,false,true).id)
    end
  end
end

-- Exercise Pokequiz's actual registered screens and battle hooks.
local screens,events,hooks={},{},{}
mod.options={mode="practice",attack="auto",topic="Algebra",slow=2}
function mod.options:define(rows)
  for _,option in ipairs(rows) do
    if self[option.key]==nil then self[option.key]=option.default end
  end
end
function mod.options:get(k) return self[k] end
mod.content={screens={register=function(_,id,s) screens[id]=s end}}
mod.events={on=function(_,name,fn)
  events[name]=events[name] or {}
  table.insert(events[name],fn)
end}
local function emit(name,payload)
  for _,f in ipairs(events[name] or {}) do f(payload) end
end
mod.hooks={wrap=function(_,name,fn) hooks[name]=fn end}
function mod:read(path)
  if path=="questions.csv" then
    return header..row.."Tiny,One?,1,2,3,4,A,,a,2\nTiny,Two?,1,2,3,4,B,,b,2\nTiny,Three?,1,2,3,4,C,,c,2\n"
  end
  if path:match("^question_sets") then return nil end
  return read(path)
end
game.save={meta={playthroughId="battle"},player={name="TRAINER"}}
local stack={}
game.stack=stack
function stack:top() return self[#self] end
function stack:pop() emit("screen.popped",{state=table.remove(self)}) end
game.input={wasPressed=function(self,k) return k==self.key end}
mod.ui={
  push=function(g,id,...) table.insert(stack,screens[id].new(g,...)) end,
  insertBefore=function(items,_,item) table.insert(items,item);return items end
}
local time=0
local font={setFilter=noop,getWidth=function(_,s) return #s*5 end}
love={timer={getTime=function()return time end},
 graphics={newFont=function()return font end,push=noop,pop=noop,setFont=noop,
 setColor=noop,rectangle=noop,print=noop}}
local function press(k,dt)
  time=time+(dt or 0)
  game.input.key=k
  local screen=stack:top()
  screen:update(dt or 0)
  assert(not screen.failed,screen.failed)
  game.input.key=nil
end
local attack={id="TACKLE",name="Tackle",power=35,type="NORMAL"}
local b={kind="trainer",phase="menu",game=game,queue={},data={},
 player={mon={hp=10},curMoves={{pp=5}}},enemy={mon={hp=10}},
 moveDef=function()return attack end, effectRecord=noop,computeDamage=noop,
 act=noop,sayAuto=noop,sayNext=noop,enterCommandMenu=noop,menuLockedAction=noop,
 fightLockedAction=noop,clearTurnFlinches=noop,resolveTurn=noop,
 chooseMenu=function(self) self.phase="moveSelect" end,
 chooseMove=function(self) self.turnCount=(self.turnCount or 0)+1; self.phase="menu" end}
stack[1]=b
part("main")(mod)
emit("battle.started",{battle=b})
local function practice()
  assert(hooks["battle.menu_auxiliary"](noop,game,{}))
  return stack:top().card
end
local card=practice()
press("b",1)
assert(not files.battle)
time=time+20
assert(practice()==card)
stack[#stack+1]={} -- F10 pause
time=time+15
stack:pop()
card.cursor=card.correct%4+1
press("a",2)
assert(files.battle.entries[uid].ms==3000)
press("b");press("a");press("b") -- revisit a crossed-out option
card.cursor=card.correct
press("a");press("b")
assert(stack:top()==b and files.battle.serial==1 and files.battle.entries[uid].wrong==1)
mod.options.mode="fight"
assert(b:chooseMenu("fight"))
press("select",.5);press("a",1.6)
assert(stack:top()==b and files.battle.entries[uid].timeouts==1)
assert(b:chooseMenu("fight"))
card=stack:top().card;card.cursor=card.correct
press("a",.1)
assert(files.battle.serial==1)
assert(b:chooseMenu("fight"))
card=stack:top().card;card.cursor=card.correct
press("a",.75)
assert(files.battle.serial==2 and files.battle.entries[uid].right==1)
assert(files.battle.entries[uid].ms==3750 and files.battle.turns.Algebra==3)
local items=hooks["ui.start_menu.items"](function(_,items) return items end,game,{})
assert(items[1].label=="QUIZ" and items[2].label=="QUIZDEX" and items[3].label=="LAN LAB")
items[3].onSelect()
stack:top():draw()
press("b")
assert(stack:top()==b and files.battle.serial==2)
items[2].onSelect()
local dex=stack:top()
assert(dex.report.all.right==1 and dex.report.all.practice==1)
for _,button in ipairs({"select","left","a","b","b","a","a","a","b","b","b"}) do
  dex:draw()
  press(button)
end
assert(dex.page=="index")
press("b")
assert(stack:top()==b)

-- The in-game rows scroll within the six-row viewport and use the same
-- option values that the F10 writer updates.
assert(mod.options.spaced=="on" and mod.options.adaptive=="on")
package.loaded["src.mods.ManagerState"]={new=function()
  return {setOption=function(_,id,k,v)
    assert(id==mod.id)
    mod.options[k]=v
    return true
  end}
end}
items[1].onSelect()
local settings=stack:top()
local function checkRow(label,value)
  local shown={}
  love.graphics.print=function(t,x,y)
    assert(x>=0 and x+font:getWidth(t)<=160 and y>=0 and y+12<=144)
    if y>=16 and y<101 then
      assert(y+12<=100)
      shown[t]=y
    end
  end
  settings:draw()
  love.graphics.print=noop
  assert(shown[label] and shown[label]==shown[value])
end
press("up")
checkRow("Adaptive","ON")
press("left")
assert(mod.options.adaptive=="off" and mod.options.spaced=="on")
press("up")
press("a")
assert(mod.options.spaced=="off")
mod.options.adaptive="on" -- external F10 change
checkRow("Spaced review","OFF")
press("down")
checkRow("Adaptive","ON")
press("up");press("right")
assert(mod.options.spaced=="on")
press("b")

-- Across Practice and Battle the first missed card is due after one
-- intervening result, even though its immediate retry was correct.
mod.options.topic,mod.options.mode="Tiny","practice"
local missed=practice()
missed.cursor=missed.correct%4+1
press("a");press("b")
missed.cursor=missed.correct
press("a");press("b")
assert(files.battle.turns.Tiny==1)
mod.options.mode="fight"
assert(b:chooseMenu("fight"))
local intervening=stack:top().card
assert(intervening.uid~=missed.uid)
intervening.cursor=intervening.correct
press("a")
assert(files.battle.turns.Tiny==2)
mod.options.mode="practice"
local due=practice()
assert(due.uid==missed.uid and due~=missed and not next(due.tried))
press("b")
assert(files.battle.turns.Tiny==2)

-- A storage exception on the first draw must leave the quiz playable.
emit("battle.ended",{battle=b})
game.save.meta.playthroughId="unreadable"
function mod.storage:read() error("simulated read failure") end
emit("battle.started",{battle=b})
local offline=practice()
offline.cursor=offline.correct
press("a");press("b")
assert(stack:top()==b and not files.unreadable)
items[2].onSelect()
assert(stack:top().report.warning and stack:top().report.all.right==1)
print("Quizdex tests passed")
