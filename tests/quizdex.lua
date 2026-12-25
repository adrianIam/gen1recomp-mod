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

-- Exercise Pokequiz's actual registered screens and battle hooks.
local screens,events,hooks={},{},{}
mod.options={mode="practice",attack="auto",topic="Algebra",slow=2}
function mod.options:define() end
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
  if path=="questions.csv" then return header..row end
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
assert(files.battle.entries[uid].ms==3750)
local items=hooks["ui.start_menu.items"](function(_,items) return items end,game,{})
assert(items[1].label=="QUIZ" and items[2].label=="QUIZDEX")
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
print("Quizdex tests passed")
