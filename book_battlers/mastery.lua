-- One profile per playthrough. Only a newly dealt card can change it.
-- Save counters and short histories, never the live battle or its answers.
local key="quizdex/profile"
local goal=3
local window=8
local function blank()
  return {version=1,serial=0,entries={},turns={}}
end

local function count(v)
  return type(v)=="number" and v>=0 and v%1==0
end

local function valid(data)
  if type(data)~="table" or data.version~=1 or not count(data.serial)
      or type(data.entries)~="table" then return false end
  -- Profiles saved before spaced repetition lack both turns and at.
  if data.turns~=nil then
    if type(data.turns)~="table" then return false end
    for topic,n in pairs(data.turns) do
      if type(topic)~="string" or not count(n) then return false end
    end
  end
  for id,e in pairs(data.entries) do
    if type(id)~="string" or type(e)~="table" or type(e.recent)~="table"
      or #e.recent>20 then return false end
    if e.at~=nil and not count(e.at) then return false end
    for _,field in ipairs({"right","wrong","timeouts","ms","streak","best","practice"}) do
      if not count(e[field]) then return false end
    end
    if e.last~="right" and e.last~="wrong" and e.last~="timeout" then return false end
    for _,n in ipairs(e.recent) do
      if type(n)~="number" or n%1~=0 or n==0 or math.abs(n)>data.serial then return false end
    end
  end
  return true
end

local function group(name)
  return {name=name,total=0,seen=0,mastered=0,review=0,right=0,answers=0,
    timeouts=0,ms=0,practice=0,recent={},levels={}}
end

local function add(g,q,e)
  g.total=g.total+1
  local level=q.level or 0
  local bucket=g.levels[level] or {right=0,answers=0,total=0}
  g.levels[level]=bucket
  bucket.total=bucket.total+1
  if not e then return end
  g.seen=g.seen+1
  if e.streak>=goal then g.mastered=g.mastered+1 end
  if e.last~="right" then g.review=g.review+1 end
  g.right=g.right+e.right
  g.answers=g.answers+e.right+e.wrong
  bucket.right=bucket.right+e.right
  bucket.answers=bucket.answers+e.right+e.wrong
  g.timeouts=g.timeouts+e.timeouts
  g.ms=g.ms+e.ms
  g.practice=g.practice+e.practice
  for _,n in ipairs(e.recent) do g.recent[#g.recent+1]=n end
end

-- Signed sequence numbers preserve the order of first answers even if
-- the CSV is rearranged. Timeouts do not enter either accuracy window.
local function finish(g,limit)
  table.sort(g.recent,function(a,b) return math.abs(a)>math.abs(b) end)
  for i=#g.recent,(limit or 20)+1,-1 do g.recent[i]=nil end
end

return function(mod,bank)
  local M={goal=goal}
  local current
  local function profile(game)
    local save=game.save
    local id=save.meta and save.meta.playthroughId
    if current and current.save==save and current.id==id then return current end
    local data,writable
    local legacy=not mod.storage
    local missing=legacy
    if mod.storage then
      local ok,result,code=pcall(mod.storage.read,mod.storage,game,key)
      if ok and valid(result) then data,writable=result,true end
      missing=ok and result==nil and code=="not_found"
    end
    if missing and mod.save and mod.save.get and mod.save.set then
      -- Older hosts attach the profile to the next ordinary game save.
      -- On upgrade import a copy only if the dedicated record is absent.
      local ok,result=pcall(mod.save.get,mod.save,"quizdex")
      if ok and result==nil then data,writable=blank(),true
      elseif ok and valid(result) then
        if legacy then data=result
        else
          data=blank()
          data.serial=result.serial
          for name,n in pairs(result.turns or {}) do data.turns[name]=n end
          for uid,entry in pairs(result.entries) do
            local copy={}
            for k,v in pairs(entry) do copy[k]=v end
            copy.recent={}
            for i,n in ipairs(entry.recent) do copy.recent[i]=n end
            data.entries[uid]=copy
          end
        end
        writable=true
      end
    elseif missing and not legacy then
      data,writable=blank(),true
    end
    -- Never replace an unknown version or a profile we could not read.
    if not writable then mod.log:warn("Quizdex unavailable on disk. Tracking this session only.") end
    data=data or blank()
    data.turns=data.turns or {}
    current={save=save,id=save.meta and save.meta.playthroughId,data=data,topics={},
             writable=writable,legacy=legacy,warning=not writable}
    return current
  end

  -- Reuse the signed Quizdex answers after a restart or CSV reordering.
  -- Only the per-topic outcome counter includes timeouts.
  function M.history(game,topic)
    local p=profile(game)
    local h=p.topics[topic]
    if not h then
      h={entries=p.data.entries,turn=p.data.turns[topic] or 0,recent={}}
      for _,q in ipairs(bank.byTopic[topic]) do
        local e=h.entries[q.uid]
        if e then
          for i=1,math.min(window,#e.recent) do h.recent[#h.recent+1]=e.recent[i] end
        end
      end
      finish(h,window)
      p.topics[topic]=h
    end
    return h
  end

  function M.record(game,card,result,practice)
    if card.recorded then return end
    card.recorded=true
    local p=profile(game)
    local d=p.data
    local h=M.history(game,card.topic)
    local e=d.entries[card.uid]
    if not e then
      e={right=0,wrong=0,timeouts=0,ms=0,streak=0,best=0,practice=0,recent={}}
      d.entries[card.uid]=e
    end
    h.turn=h.turn+1
    d.turns[card.topic]=h.turn
    e.at=h.turn
    e.last=result
    if result=="timeout" then
      e.timeouts=e.timeouts+1
    else
      local win=result=="right"
      e[result]=e[result]+1
      e.streak=win and e.streak+1 or 0
      e.best=math.max(e.best,e.streak)
      card.justMastered=e.streak==goal
      e.ms=e.ms+math.floor((card.seconds or 0)*1000+0.5)
      if practice then e.practice=e.practice+1 end
      d.serial=d.serial+1
      local signed=win and d.serial or -d.serial
      table.insert(e.recent,1,signed)
      e.recent[21]=nil
      table.insert(h.recent,1,signed)
      h.recent[window+1]=nil
    end
    if p.writable then
      if p.legacy then
        local ok,result=pcall(mod.save.set,mod.save,"quizdex",d)
        p.warning=not ok or result==false
      else
        local ok,written=pcall(mod.storage.write,mod.storage,game,key,d)
        p.warning=not (ok and written)
      end
      if p.warning then mod.log:warn("Quizdex could not save. Will retry on the next result.") end
    end
  end

  -- Recompute from the active bank so archived or replaced topics never
  -- inflate the current completion percentage. Called only on opening.
  function M.report(game)
    local p=profile(game)
    local all=group((game.save.player or {}).name or "Trainer")
    local report={all=all,topics={},entries=p.data.entries,warning=p.warning}
    for i,name in ipairs(bank.names) do
      local topic=group(name)
      report.topics[i]=topic
      for _,q in ipairs(bank.byTopic[name]) do
        local e=p.data.entries[q.uid]
        add(topic,q,e)
        add(all,q,e)
      end
      finish(topic)
    end
    finish(all)
    return report
  end
  return M
end
