-- LAN transport. Only opted-in challenges exchange selected battle data.
return function(turn,Pair,Roster,Presence,Invite,Exchange)
  local Lab = {port=47683,checks=#turn.cases,roster=Roster,setTimer=Roster.assign,sample=Presence.sample,
    exchange=Exchange.exchange,invite=Invite.invite,respond=Invite.respond}
  Lab.__index = Lab
  local prefix = "PQL6 "
  local expiry = 60
  local cases = turn.cases
  local function validId(s) return s and s:match("^%d%d%d%d%d%d$") end
  local function localIP(ip)
    local a,b=ip:match("^(%d+)%.(%d+)%.%d+%.%d+$")
    a,b=tonumber(a),tonumber(b)
    return a==10 or a==127 or (a==192 and b==168) or
      (a==172 and b>=16 and b<=31) or (a==169 and b==254)
  end
  local function send(self, address, port, body)
    local ok=self.udp:sendto(prefix..body,address,port)
    self.sendError=not ok
  end

  -- A host listens on a fixed port. Discovery and replies use a guest's
  -- ephemeral port. Dependencies may be supplied by the headless tests.
  function Lab.open(host, config)
    config=config or {}
    local socket=config.socket
    if not socket then
      local ok,s=pcall(require,"socket")
      if not ok then return nil,"No LuaSocket" end
      socket=s
    end
    local new=socket.udp4 or socket.udp
    if not new then return nil,"No UDP support" end
    local udp=new()
    if not udp then return nil,"UDP unavailable" end
    local function fail(why) udp:close(); return nil,why end
    local clock=config.clock or love.timer.getTime
    local port=config.port or Lab.port
    if not udp:settimeout(0) then return fail("Socket setup failed") end
    if not udp:setsockname(config.bind or "*",host and port or 0) then
      return fail(host and "Host port busy" or "Cannot bind UDP")
    end
    if not host and not udp:setoption("broadcast",true) then
      return fail("Broadcast unavailable")
    end
    local now=clock()
    local self=setmetatable({udp=udp,port=port,clock=clock,
      broadcast=config.broadcast or "255.255.255.255",roll=config.roll,
      mode=host and "host" or "scan",rooms={},peers={},departed={},nextSend=now,
      since=now,joined=0,verified=0},Lab)
    if host then
      Roster.host(self)
      self.room=tostring(self.roll(900000)+99999)
      self.pin=tostring(self.roll(9000)+999)
    end
    return self
  end

  function Lab:join(room,pin)
    if self.mode~="scan" or not room or not pin:match("^%d%d%d%d$") then return end
    self.room,self.address,self.pin=room.id,room.ip,pin
    self.attempt=tostring(self.roll(900000)+99999)
    self.mode,self.index="join",0
    self.since,self.nextSend=self.clock(),0
  end

  function Lab:close()
    if not self.udp then return end
    if self.mode=="host" then
      for _,p in pairs(self.peers) do
        send(self,p.ip,p.port,"closed "..p.tag)
      end
    elseif self.attempt then
      send(self,self.address,self.port,"leave "..self.room.." "..self.attempt)
    end
    self.udp:close()
    self.udp,self.pin=nil,nil
  end

  function Lab:canPlay()
    if not self.udp or self.pair or self.error or self.quiet or not self.slot then return false end
    if self.command or self.invitation or not self.slots[self.slot].seconds then return false end
    return self.mode=="pass" or (self.mode=="host" and self.verified>0)
  end

  function Lab:play()
    if not self:canPlay() then return end
    self.serial=(self.serial or 0)+1
    self.pair=Pair.new(self.serial)
    self.nextPlay=0
    return self.pair
  end

  function Lab:cancel()
    if self.pair then self.pair.stopping=true; self.nextPlay=0 end
  end

  local function tickPair(self,now)
    local client=self.pair
    if not client or now<self.nextPlay then return end
    self.nextPlay=now+0.2
    if self.mode=="host" then
      Pair.receive(self,self.seat,client:request())
      local reply=Pair.reply(self.seat)
      if reply then client:receive(reply) end
    else
      send(self,self.address,self.port,"play "..self.room.." "..self.attempt.." "..client:request())
    end
    if client.stopped then self.pair=nil end
  end

  local function forget(self,key,peer,now)
    Pair.detach(self,peer)
    Invite.detach(peer)
    self.slots[peer.slot]=nil
    -- Remember recent departures so a delayed join cannot reclaim a seat.
    local list=self.departed
    if #list>=32 then table.remove(list,1) end
    list[#list+1]={key=key,tag=peer.tag,untilTime=now+expiry}
    self.peers[key]=nil
    self.joined=self.joined-1
  end

  local function hostReceive(self,ip,port,body,now)
    if body=="find" then
      send(self,ip,port,"room "..self.room)
      return
    end
    local op,id,attempt,tail=body:match("^(%a+) (%d+) (%d+)(.*)$")
    if id~=self.room or not validId(attempt) then return end
    local key=ip..":"..port
    local p=self.peers[key]
    local tag=id.." "..attempt
    if p and now-p.last>=expiry then return end
    if op=="join" and tail:match("^ %d%d%d%d$") then
      if tail~=" "..self.pin then
        send(self,ip,port,"reject "..tag.." pin")
        return
      end
      if p and p.tag~=tag then
        send(self,ip,port,"reject "..tag.." busy")
        return
      end
      if not p then
        for _,old in ipairs(self.departed) do
          if key==old.key and tag==old.tag and now<old.untilTime then return end
        end
        p={ip=ip,port=port,tag=tag,index=1,nextSend=0,last=now}
        if not Roster.add(self,p) then
          send(self,ip,port,"reject "..tag.." full")
          return
        end
        self.peers[key]=p
        self.joined=self.joined+1
      end
      -- Repeated joins cannot rewind the test or take another seat.
      return
    end
    if not p or p.tag~=tag then return end
    if op=="leave" and tail=="" then
      forget(self,key,p,now)
    elseif op=="duel" and p.verified then
      local reply=Exchange.relay(p,tail)
      if reply then send(self,ip,port,"duel "..tag.." "..reply) end
    elseif op=="request" and p.verified then
      Invite.receive(self,p,tail,now)
    elseif op=="move" and p.verified then
      Presence.move(p,tail,now)
    elseif op=="play" and p.verified and tail:sub(1,1)==" " then
      Pair.receive(self,p,tail:sub(2))
      local reply=Pair.reply(p)
      if reply then send(self,ip,port,"pair "..tag.." "..reply) end
    elseif op=="result" then
      local c=cases[p.index]
      if not c or tail~=" "..p.index.." "..c[2].wire.." "..c[3] then return end
      if turn.order(c[1],c[2])~=c[3] then self.error="Order mismatch"; return end
      p.last,p.nextSend,p.index=now,0,p.index+1
    elseif op=="ack" and tail=="" and p.index>#cases then
      p.last,p.verified=now,true
    end
  end

  local function guestReceive(self,ip,port,body,now)
    if port~=self.port then return end
    if self.mode=="scan" then
      local id=body:match("^room (%d+)$")
      if not validId(id) then return end
      for _,r in ipairs(self.rooms) do
        if r.ip==ip and r.id==id then r.last=now; return end
      end
      if #self.rooms<12 then self.rooms[#self.rooms+1]={id=id,ip=ip,last=now} end
      return
    end
    if ip~=self.address then return end
    local op,id,attempt,tail=body:match("^(%a+) (%d+) (%d+)(.*)$")
    if id~=self.room or attempt~=self.attempt then return end
    local tag=id.." "..attempt
    if op=="closed" and tail=="" then
      self.error="Host closed room"
    elseif op=="reject" and self.mode=="join" then
      if tail==" pin" then self.error="Wrong PIN"
      elseif tail==" full" then self.error="Room full"
      elseif tail==" busy" then self.error="Slot still busy" end
    elseif op=="duel" and self.mode=="pass" then
      Exchange.accept(self,tail:sub(2))
    elseif op=="notice" and self.mode=="pass" then
      Invite.notice(self,tail)
    elseif op=="field" and self.mode=="pass" then
      Presence.field(self,tail,now)
    elseif op=="pair" and self.mode=="pass" and self.pair and tail:sub(1,1)==" " then
      self.pair:receive(tail:sub(2))
    elseif op=="case" and self.mode~="pass" then
      local n,wire=tail:match("^ (%d) (.+)$")
      n=tonumber(n)
      local c=cases[n]
      if not c or (n~=self.index+1 and n~=self.index) or wire~=c[1].wire then return end
      local result=turn.order(c[1],c[2])
      if result~=c[3] then self.error="Order mismatch"; return end
      self.pin=nil
      self.mode,self.index,self.since="testing",n,now
      send(self,ip,port,"result "..tag.." "..n.." "..c[2].wire.." "..result)
    elseif op=="done" and self.index==#cases and Roster.accept(self,tail) then
      self.mode,self.since="pass",now
      send(self,ip,port,"ack "..tag)
    end
  end

  local function tickHost(self,now)
    self.verified,self.stale=0,0
    for key,p in pairs(self.peers) do
      if now-p.last>=expiry then
        forget(self,key,p,now)
      else
        if now-p.last>=4 then self.stale=self.stale+1
        elseif p.verified then self.verified=self.verified+1 end
      end
    end
    local roster=Roster.snapshot(self,now)
    for _,p in pairs(self.peers) do
      if now>=p.nextSend then
        local c=cases[p.index]
        local message=c and "case "..p.tag.." "..p.index.." "..c[1].wire
          or "done "..p.tag.." "..p.slot.." "..roster
        send(self,p.ip,p.port,message)
        p.nextSend=now+(p.verified and 1 or 0.4)
      end
    end
  end

  function Lab:update()
    if not self.udp or self.error then return end
    local now=self.clock()
    -- A queued response after a long suspension cannot revive an expired test.
    if self.mode=="join" and now-self.since>=10 then self.error="No host reply";return end
    if (self.mode=="testing" or self.mode=="pass") and now-self.since>=expiry then
      self.error="Connection lost"
      return
    end
    -- Limit work per frame. Only battle frames can carry a team.
    for _=1,32 do
      local msg,ip,port=self.udp:receivefrom(1201)
      if not msg then
        if ip~="timeout" then self.error="UDP read failed" end
        break
      end
      if #msg<=1200 and msg:sub(1,#prefix)==prefix and localIP(ip)
          and (#msg<=120 or msg:sub(#prefix+1,#prefix+5)=="duel ") then
        local receive=self.mode=="host" and hostReceive or guestReceive
        receive(self,ip,tonumber(port),msg:sub(#prefix+1),now)
        if self.error then return end
      end
    end
    if self.mode=="host" then
      tickHost(self,now)
    elseif self.mode=="scan" then
      for i=#self.rooms,1,-1 do
        if now-self.rooms[i].last>4 then table.remove(self.rooms,i) end
      end
      if now>=self.nextSend then
        send(self,self.broadcast,self.port,"find")
        self.nextSend=now+1
      end
    elseif self.mode=="join" then
      if now>=self.nextSend then
        send(self,self.address,self.port,"join "..self.room.." "..self.attempt.." "..self.pin)
        self.nextSend=now+0.7
      end
    else
      self.quiet=now-self.since>=4
    end
    Invite.tick(self,now,send)
    Exchange.tick(self,now,send)
    tickPair(self,now)
    Presence.tick(self,now,send)
  end
  return Lab
end
