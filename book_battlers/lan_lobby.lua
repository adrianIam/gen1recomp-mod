-- Room controls shared by the lobby and the in-pair START overlay.
local Lobby={}
Lobby.__index=Lobby
local labels={C="Joining",L="Lost",R="Ready",W="Waiting",P="Paired",I="Busy"}

function Lobby.new(room)
  return setmetatable({room=room,host=room.mode=="host",choice=1,slot=room.slot},Lobby)
end

local function step(self,delta)
  local capacity=self.room.roster.capacity
  repeat
    self.slot=(self.slot-1+delta)%capacity+1
  until self.room.slots[self.slot]
end

function Lobby:players()
  self.page="players"
  if not self.room.slots[self.slot] then self.slot=self.room.slot end
end

function Lobby:controls(hit,quiz)
  local r=self.room
  self.host=r.mode=="host"
  if self.page=="leave" then
    if hit("b") then self.page=nil
    elseif hit("up") or hit("down") then self.confirm=not self.confirm
    elseif hit("a") then
      if self.confirm then return "close" end
      self.page=nil
    end
  elseif self.page=="edit" then
    if r.slots[self.slot]~=self.peer then
      self.page,self.peer="players",nil
      self.slot=r.slot
      self.notice="Player left"
    elseif hit("b") then self.page,self.peer="players",nil
    elseif hit("a") then
      if r:setTimer(self.peer,self.seconds) then
        self.notice="#"..self.slot.." set to "..self.seconds.."s"
      end
      self.page,self.peer="players",nil
    else
      local d=hit("right") and 1 or hit("left") and -1 or hit("up") and 10 or hit("down") and -10 or 0
      self.seconds=math.max(r.roster.min,math.min(r.roster.max,self.seconds+d))
    end
  elseif self.page=="players" then
    if not r.slots[self.slot] then self.slot=r.slot end
    if hit("b") then self.page,self.notice=nil,nil
    elseif hit("up") or hit("down") then
      self.notice=nil
      step(self,hit("up") and -1 or 1)
    elseif not quiz and self.slot~=r.slot and (hit("select") or (not self.host and hit("a"))) then
      return "invite"
    elseif hit("a") and self.host then
      self.page,self.peer,self.notice="edit",r.slots[self.slot],nil
      self.seconds=self.peer.seconds or r.roster.default
    end
  elseif hit("b") then return "hide"
  elseif hit("up") or hit("down") then
    self.choice=(self.choice-1+(hit("up") and -1 or 1))%3+1
  elseif hit("a") then
    if self.choice==1 then self:players()
    elseif self.choice==2 then
      if r:canPlay() then return "play" end
      self.slot=r.slot
      self:players()
    else
      self.page,self.confirm="leave",false
    end
  end
end

local function name(slot,me,host)
  return "#"..slot..(slot==host and " Host" or "")..(slot==me and " (you)" or "")
end

function Lobby:draw(ui,quiz)
  local row,option,line=ui.row,ui.option,ui.line
  local r=self.room
  local mine=r.slots[r.slot]
  self.host=r.mode=="host"
  local leave="Leave room"
  local clock=quiz and quiz.clock
  local countdown=clock and ("Your turn  "..math.ceil(clock.left).."s left")
  if self.page=="leave" then
    row(3,leave.."?",ui.coral)
    line(30,self.host and "Hand over if possible" or "Your seat is released.")
    option(58,"Stay in room",not self.confirm)
    option(78,leave,self.confirm)
    line(128,"A Select   B Cancel",ui.sun)
  elseif self.page=="edit" then
    row(2,"Timer  "..name(self.slot,r.slot,r.hostSlot),ui.mint)
    line(23,self.peer.seconds and "From next turn" or "Confirm to enable play")
    option(43,"<  "..self.seconds..(self.seconds==1 and " second  >" or " seconds  >"),true)
    line(65,"Left/right  +/- 1")
    line(80,"Up/down  +/- 10")
    line(103,countdown or "Range 1 to 99 seconds",countdown and ui.coral or ui.mint)
    line(128,"A Confirm   B Cancel",ui.sun)
  elseif self.page=="players" then
    local list,index={},1
    for i=1,r.roster.capacity do
      if r.slots[i] then
        list[#list+1]=r.slots[i]
        if i==self.slot then index=#list end
      end
    end
    line(1,"Players "..index.."/"..#list.."   You #"..r.slot,ui.sun)
    local first=math.max(1,math.min(index-2,#list-4))
    for j=first,math.min(first+4,#list) do
      local p=list[j]
      local state=labels[p.status] or "Ready"
      if state=="Ready" and not p.seconds then state="Pending" end
      local who="#"..p.slot..(p.slot==r.hostSlot and " Host" or p.slot==r.slot and " You" or "")
      option(18+18*(j-first),who.." "..state,j==index,p.seconds and (p.seconds.."s") or "--")
    end
    local hint=self.host and "-- needs a timer" or "Host controls timers"
    local footer=self.host and "A Edit   B Back" or "Up/down   B Back"
    if not quiz and self.slot~=r.slot then
      hint="SELECT Invite #"..self.slot
      if not self.host then footer="A Invite   B Back" end
    end
    line(110,countdown or self.notice or hint,countdown and ui.coral or ui.mint)
    line(128,footer,ui.sun)
  else
    row(1,"ROOM "..r.room..(self.host and "   PIN "..r.pin or ""),ui.mint)
    line(19,"Players "..(1+r.joined).."/8    You #"..r.slot)
    local info=mine.seconds and "Your timer  "..mine.seconds.."s"
      or (self.host and "Set your timer" or "Host sets your timer")
    line(33,info,ui.sun)
    if r.quiet or (r.stale or 0)>0 then line(47,"Lost signal",ui.coral)
    elseif r.joined==0 then line(47,"Waiting for guests...")
    elseif self.host and r.verified~=r.joined then line(47,"Checking guests...")
    else
      line(47,"PASS "..r.checks.."/"..r.checks..(self.host and ("  Verified "..r.verified.."/"..r.joined) or ""),ui.mint)
    end
    option(64,"Players & timers",self.choice==1)
    local pair=r:canPlay() and "Pair test" or (r.pair and "Ending pair..." or
      (not mine.seconds and "Timer required" or "Waiting for guests"))
    option(84,pair,self.choice==2)
    option(104,leave,self.choice==3)
    line(127,"B Game (stay in room)",ui.sun)
  end
end

return Lobby
