-- A small membership snapshot for trusted private Wi-Fi. Only participating
-- clients keep their battle frames. A candidate receives no team information
-- until it takes over as host. Traffic remains on the joined UDP sockets.
return function(Recovery,Exchange,localIP)
  local H={}
  local function entries(r)
    local members,offers={},{}
    for i=1,8 do
      local p=r.slots[i]
      if p and p.verified then
        members[#members+1]=table.concat({i,p.ip or "-",p.port or 0,p.admitted or 0,p.seconds or 0},",")
        local o=p.offer
        if o and o.players and o.players[1]==p then
          offers[#offers+1]=table.concat({o.id,i,o.slots[2],o.size,o.cash,o.phase,
            o.picks[1],o.picks[2],o.confirmed[1],o.confirmed[2],
            o.finished and o.finished[1] and 1 or 0,o.finished and o.finished[2] and 1 or 0},",")
        end
      end
    end
    return table.concat({r.term,r.slot,r.revision,r.offerId or 0,
      table.concat(members,";"),#offers==0 and "-" or table.concat(offers,";")}," ")
  end

  -- Clocks on different devices need not agree. Append elapsed milliseconds
  -- at send time, outside the change detector so heartbeats stay bounded.
  local function timestamp(r,wire,now)
    local ages={}
    for i=1,8 do
      local p=r.slots[i]
      local ms=p and p.last and math.max(0,math.floor((now-p.last)*1000)) or 0
      ages[i]=string.format("%05d",math.min(ms,Recovery.grace*1000))
    end
    return wire.." "..table.concat(ages)
  end

  local function decode(r,body,now)
    local term,h,rev,max,members,offers,ages=body:match("^(%d+) ([1-8]) (%d+) (%d+) (%S+) (%S+) (%d+)$")
    if not h or tonumber(term)~=r.term or #rev>9 or #max>9 or #ages~=40 then return end
    h=tonumber(h)
    if h~=r.hostSlot then return end
    local plan={host=h,rev=tonumber(rev),max=tonumber(max),members={},count=0,offers={}}
    for value in members:gmatch("[^;]+") do
      local i,ip,port,admitted,t=value:match("^([1-8]),([%d%.%-]+),(%d+),(%d+),(%d%d?)$")
      i,port=tonumber(i),tonumber(port)
      if not i or plan.members[i] or #admitted>9 then return end
      if i==h then ip,port=r.address,r.port
      elseif not localIP(ip) or port<1 or port>65535 then return end
      local elapsed=tonumber(ages:sub(5*i-4,5*i))/1000
      if elapsed>Recovery.grace then return end
      plan.members[i]={slot=i,ip=ip,port=port,admitted=tonumber(admitted),last=now-elapsed,
        seconds=t~="0" and tonumber(t) or nil}
      plan.count=plan.count+1
    end
    if not plan.members[h] or not plan.members[r.slot] then return end
    if offers~="-" then
      for value in offers:gmatch("[^;]+") do
        local id,a,b,size,cash,phase,x,y,u,v,f,g=value:match(
          "^(%d+),([1-8]),([1-8]),([0136]),(%d+),(%a+),([012]),([012]),([01]),([01]),([01]),([01])$")
        a,b=tonumber(a),tonumber(b)
        if not id or #id>9 or #cash>6 or a==b or not plan.members[a] or not plan.members[b] then return end
        if phase~="battle" and phase~="offered" and phase~="pick" and phase~="confirm" then return end
        if phase=="battle" and not (plan.members[a].seconds and plan.members[b].seconds) then return end
        plan.offers[#plan.offers+1]={id=tonumber(id),slots={a,b},phase=phase,size=tonumber(size),
          cash=tonumber(cash),picks={tonumber(x),tonumber(y)},confirmed={tonumber(u),tonumber(v)},
          finished={f=="1",g=="1"}}
      end
    end
    return plan
  end

  local function target(r,plan,i,send,msg)
    local p=plan.members[i]
    if p and i~=r.slot and p.ip then send(r,p.ip,p.port,msg) end
  end

  local function announce(r,send)
    local e=r.announcement
    for i in pairs(e.plan.members) do
      if not e.left or i~=e.plan.host then target(r,e.plan,i,send,e.msg) end
    end
  end

  local function token(term,i)
    return tostring(100000+(term*8+i)%900000)
  end

  local function change(r,plan,leader,left,now,send)
    local old=plan.host
    local promote=r.slot==leader
    local epoch=r.term+1
    local previous=r.since
    local observed=r.election and r.election.seen
    r.term,r.hostSlot,r.plan,r.election=epoch,leader,nil,nil
    r.quiet,r.nearby,r.fieldSeq,r.moveSeq,r.nextPosition=false,nil,nil,nil,0
    r.cmd,r.ackCmd,r.command,r.note,r.serial=0,0,nil,nil,0
    r.snapshot,r.revision,r.since=nil,plan.rev+1,now
    if r.pair then r.pair.error="Host changed";r.pair.stopped=true end
    local v=r.invitation
    if v and not v.done then
      local found
      for _,o in ipairs(plan.offers) do
        if o.id==v.id and not (left and v.other==old) then found=true end
      end
      if not found then v.phase,v.done="left",true end
    end
    if v and v.phase=="battle" then Exchange.restart(r) end
    -- A command in flight to the old endpoint cannot acknowledge an
    -- action in the new term. Terminal votes are independently idempotent.
    r.changedHost=true
    r.peers,r.departed={},{}
    r.joined=plan.count-1-(left and 1 or 0)
    if not promote then
      r.revision,r.backupSeen=0,0
      r.index=r.checks
      local p=plan.members[leader]
      r.mode,r.address,r.port,r.attempt,r.pin="pass",p.ip,p.port,token(epoch,r.slot),nil
      r.seat=nil
      if r.discovery then r.discovery:close();r.discovery=nil end
      return
    end
    r.announcement={plan=plan,left=left,untilTime=now+60,nextSend=0,
      msg=table.concat({"leader",r.room,epoch,leader,left and 1 or 0}," ")}
    r.mode,r.offerId,r.slots,r.verified,r.stale="host",plan.max,{},0,0
    r.pin=tostring(r.roll(9000)+999)
    for i,m in pairs(plan.members) do
      if not left or i~=old then
        local p={slot=i,admitted=m.admitted,seconds=m.seconds,verified=true,index=r.checks+1,nextSend=0}
        r.slots[i]=p
        if i==leader then r.seat=p
        else
          p.ip,p.port,p.tag=m.ip,m.port,r.room.." "..token(epoch,i)
          -- The outgoing host last heard each guest at m.last. An election
          -- vote proves renewed contact. Silence must never extend grace.
          p.last=m.last
          if i==old then p.last=math.min(now-Recovery.silence,previous)
          elseif observed and observed[i] then p.last=now end
          r.peers[m.ip..":"..m.port]=p
        end
      end
    end
    for _,o in ipairs(plan.offers) do
      local a,b=r.slots[o.slots[1]],r.slots[o.slots[2]]
      if a and b then
        a.offer,b.offer,o.players=o,o,{a,b}
        a.note,b.note,a.nextNote,b.nextNote=1,1,0,0
        if o.phase=="battle" then o.recover={} end
      end
    end
    r.nextBackup,r.backupNumber,r.backupSeen=0,0,0
    announce(r,send)
  end

  -- The host can explicitly relinquish authority. Silence by itself is
  -- insufficient: an election requires votes from a strict majority.
  function H.leave(r,send)
    local eligible={}
    for i,p in pairs(r.slots) do
      if i~=r.slot and p.verified and r.clock()-p.last<4 then eligible[i]=true end
    end
    local leader=Recovery.oldest(r.slots,eligible)
    if not leader or not Recovery.majority(r.slots,r.clock()) then return end
    local body=timestamp(r,entries(r),r.clock())
    for _,p in pairs(r.peers) do
      if p.verified then
        for _=1,3 do send(r,p.ip,p.port,"handover "..p.tag.." "..leader.." "..body) end
      end
    end
    return true
  end

  local function source(plan,i,ip,port)
    local p=plan and plan.members[i]
    return p and p.ip==ip and p.port==port
  end

  function H.receive(r,ip,port,body,now,send)
    local op,id,rest=body:match("^(%a+) (%d+) (.+)$")
    if id~=r.room or not r.slot then return end
    if op=="backup" or op=="handover" then
      if r.mode~="pass" or ip~=r.address or port~=r.port then return end
      local tag,n,wire=rest:match("^(%d+) (%d+) (.+)$")
      if tag~=r.attempt or #n>9 then return end
      n=tonumber(n)
      local plan=decode(r,wire,now)
      if not plan then return end
      if op=="handover" then
        if plan.members[n] and n~=plan.host then change(r,plan,n,true,now,send) end
      elseif n>(r.backupSeen or 0) then
        r.plan,r.backupSeen=plan,n
      end
      return
    end
    local plan=r.plan
    if not plan then return end
    if op=="leader" then
      local term,i,left=rest:match("^(%d+) ([1-8]) ([01])$")
      i=tonumber(i)
      if tonumber(term)==r.term+1 and i~=r.hostSlot and source(plan,i,ip,port) then
        change(r,plan,i,left=="1",now,send)
        r.backupSeen=0
      end
    elseif op=="vote" and r.election then
      local term,rev,i,choice=rest:match("^(%d+) (%d+) ([1-8]) ([0-8])$")
      i=tonumber(i)
      if tonumber(term)~=r.term or tonumber(rev)~=plan.rev or not source(plan,i,ip,port) then return end
      r.election.seen[i]=true
      if tonumber(choice)==r.slot then r.election.votes[i]=true end
    end
  end

  function H.tick(r,now,send)
    if r.mode=="host" then
      local e=r.announcement
      if e and now>=e.untilTime then r.announcement=nil
      elseif e and now>=e.nextSend then announce(r,send);e.nextSend=now+0.5 end
      if r.joined==0 then r.plan=nil;return end
      local wire=entries(r)
      if wire==r.lastBackup and now<(r.nextBackup or 0) then return end
      r.lastBackup=wire
      wire=timestamp(r,wire,now)
      r.plan=decode(r,wire,now)
      r.nextBackup=now+0.4
      r.backupNumber=(r.backupNumber or 0)+1
      for _,p in pairs(r.peers) do
        if p.verified then send(r,p.ip,p.port,"backup "..p.tag.." "..r.backupNumber.." "..wire) end
      end
      return
    end
    if not r.quiet then r.election=nil;return end
    local plan=r.plan
    if not plan or plan.count<3 then return end
    local e=r.election
    if not e then
      e={start=now,seen={[r.slot]=true},votes={},nextSend=0}
      r.election=e
    end
    if now<e.nextSend then return end
    e.nextSend=now+0.2
    if not e.choice and now-e.start>=1 then
      e.choice=Recovery.oldest(plan.members,e.seen)
      if e.choice==r.slot then e.votes[r.slot]=true end
    end
    local count=0
    for _ in pairs(e.votes) do count=count+1 end
    if count*2>plan.count then change(r,plan,r.slot,false,now,send);return end
    for i in pairs(plan.members) do
      if i~=plan.host then
        target(r,plan,i,send,table.concat({"vote",r.room,r.term,plan.rev,r.slot,e.choice or 0}," "))
      end
    end
  end
  return H
end
