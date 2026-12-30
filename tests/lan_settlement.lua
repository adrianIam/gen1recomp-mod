-- Disposable persistence experiment only. A pending record and its local
-- changes must be in ONE snapshot. The game has no equivalent write path
-- in LAN LAB. Nothing here can open a playthrough or invoke an autosave.
local S=require("src.core.SaveSerializer")
local function copy(x) return assert(S.decode(S.encode(x))) end
local function same(a,b) return S.encode(a)==S.encode(b) end
local function trainer(id,mon)
  return {id=id,party={mon},cash=1000,wins=0,losses=0,xp=0,seen={}}
end
local function pair() return {trainer("left","mon-A"),trainer("right","mon-B")} end
local function assets(p)
  return {id=p.id,party=p.party,cash=p.cash,wins=p.wins,losses=p.losses,xp=p.xp}
end
local function agreement(players,id,kind,amount)
  local t={id=id,kind=kind,before={},after={}}
  for i,p in ipairs(players) do
    t.before[i]=copy(assets(p))
    local a=copy(t.before[i])
    if kind=="trade" then a.party[1]=players[3-i].party[1]
    else
      if i==1 then a.cash,a.wins,a.xp=a.cash+amount,a.wins+1,a.xp+200
      else a.cash,a.losses=a.cash-amount,a.losses+1 end
    end
    t.after[i]=a
  end
  return t
end
local function prepare(p,i,t)
  if p.pending or p.seen[t.id] or not same(assets(p),t.before[i]) then return false end
  p.pending=copy(t)
  return true
end
local function matches(p,i,t)
  if p.pending and not same(p.pending,t) then return false end
  if p.seen[t.id] then return same(assets(p),t.after[i]) end
  return p.pending and same(assets(p),t.before[i])
end
local function apply(players,i,t)
  local p=players[i]
  if not matches(p,i,t) or not matches(players[3-i],3-i,t) then return false end
  if not p.seen[t.id] then
    for k,v in pairs(copy(t.after[i])) do p[k]=v end
    p.seen[t.id]=true
  end
  return true
end
local function release(players,i,t)
  if not players[1].seen[t.id] or not players[2].seen[t.id] then return false end
  if not matches(players[1],1,t) or not matches(players[2],2,t) then return false end
  players[i].pending=nil
  return true
end
-- Close and reopen independent disposable files. Assume each individual
-- write finishes. The cuts below are BETWEEN writes, never torn files.
local function save(path,record)
  local f=assert(io.open(path,"wb"))
  assert(f:write(S.encode(record)))
  assert(f:close())
end
local function loadRecord(path)
  local f=assert(io.open(path,"rb"))
  local text=f:read("*a")
  f:close()
  return assert(S.decode(text))
end
local paths={os.tmpname(),os.tmpname()}
local count=0
for _,kind in ipairs({"trade","prize","friendly"}) do
  for _,first in ipairs({1,2}) do
    for _,resume in ipairs({1,2}) do
      for cut=0,6 do
        local players=pair()
        local t=agreement(players,"match1",kind,kind=="prize" and 200 or 0)
        for i=1,2 do save(paths[i],players[i]) end
        for step=1,cut do
          local i=step%2==1 and first or 3-first
          if step<=2 then assert(prepare(players[i],i,t))
          elseif step<=4 then assert(apply(players,i,t))
          else assert(release(players,i,t)) end
          save(paths[i],players[i])
        end
        players={}
        for _,i in ipairs({resume,3-resume}) do players[i]=loadRecord(paths[i]) end
        if cut<2 then
          assert(not apply(players,first,t))
          assert(same(assets(players[1]),t.before[1]) and same(assets(players[2]),t.before[2]))
        else
          if cut==3 then
            assert(players[first].pending and players[3-first].pending)
            assert(not release(players,first,t))
            assert(not prepare(players[first],first,agreement(players,"another","trade",0)))
            local bad=copy(players)
            bad[3-first].pending.id="unrelated"
            assert(not apply(bad,3-first,t))
            bad=copy(players);bad[3-first].cash=1
            assert(not apply(bad,3-first,t))
          end
          for _,op in ipairs({apply,release,apply,release}) do
            for _,i in ipairs({resume,3-resume}) do
              assert(op(players,i,t))
              save(paths[i],players[i])
              players[i]=loadRecord(paths[i])
            end
          end
          for i=1,2 do
            assert(not players[i].pending and players[i].seen[t.id])
            assert(same(assets(players[i]),t.after[i]) and not prepare(players[i],i,t))
          end
          assert(players[1].cash+players[2].cash==2000 and players[1].party[1]~=players[2].party[1])
          if kind=="prize" then
            local second=agreement(players,"match2",kind,200)
            for i=1,2 do assert(prepare(players[i],i,second)) end
            for i=1,2 do assert(apply(players,i,second)) end
            assert(players[1].cash==1400 and players[2].cash==600)
            assert(players[1].wins==2 and players[2].losses==2 and players[1].xp==400)
            assert(not apply(players,1,t))
          end
        end
        count=count+1
      end
    end
  end
end
for _,path in ipairs(paths) do assert(os.remove(path)) end
print(count.." disposable file reloads passed for trades, prizes and friendly results. No live save integration.")
