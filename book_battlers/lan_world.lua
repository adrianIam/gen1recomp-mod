-- Draw-only peers on the active Gen 1 map. Keep them out of the map's
-- objects, NPC interaction list, script queues, saves and random stream.
local World={}
local Actor={passable=true}
Actor.__index=Actor

local function overworld(game)
  local states=game.stack and game.stack.states
  for i=states and #states or 0,1,-1 do
    local state=states[i]
    if state.isOverworld then return state end
  end
end

local function inside(map,x,y)
  return x>=0 and y>=0 and x<=(map.widthCells-1)*16 and y<=(map.heightCells-1)*16
end

function World.sample(game,room)
  if not room.slot then return end
  local ow=overworld(game)
  local player=ow and ow.player
  local map=ow and ow.map
  if player and map and ow.entities and not ow.playerHidden and
     inside(map,player.px,player.py) then
    room:sample(map.id,player.px,player.py,player.facing)
    return ow
  end
  room:sample()
end

function Actor:pose()
  return self.player.sprite,self.px,self.py,self.facing,self.phase,self.flip,false
end

function Actor:draw(camX,camY)
  local player=self.player
  -- Keep the local player visible when both arrive on the same square.
  if self.px==player.px and self.py==player.py then return end
  player.sprite:draw(self.px,self.py,camX,camY,self.facing,self.phase,self.flip)
end

-- Interpolate a short walk over one network sample. Snap on a large
-- correction or a warp. Never ask the local map to approve a remote step.
local function place(actor,pos,now)
  if actor.tx~=pos.x or actor.ty~=pos.y then
    local snap=not actor.px or math.abs(actor.px-pos.x)+math.abs(actor.py-pos.y)>24
    actor.x0,actor.y0=snap and pos.x or actor.px,snap and pos.y or actor.py
    actor.tx,actor.ty,actor.start=pos.x,pos.y,now
  end
  local t=math.min(1,math.max(0,(now-actor.start)*12))
  actor.px=math.floor(actor.x0+(actor.tx-actor.x0)*t+0.5)
  actor.py=math.floor(actor.y0+(actor.ty-actor.y0)*t+0.5)
  actor.cellX,actor.cellY=math.floor((actor.px+8)/16),math.floor((actor.py+8)/16)
  actor.facing=pos.facing
  local walking=actor.px~=actor.tx or actor.py~=actor.ty
  local frame=math.floor(now*60)
  actor.phase=walking and frame%16>=4 and frame%16<12 and 1 or 0
  actor.flip=frame%32>=16
end

local function remove(view,slot)
  local list=view.entities
  for j=#list,1,-1 do
    if list[j]==view.actors[slot] then table.remove(list,j);break end
  end
  view.actors[slot]=nil
end

function World.clear(view)
  if view.actors then
    for slot in pairs(view.actors) do remove(view,slot) end
    view.actors,view.map,view.entities=nil,nil,nil
  end
end

function World.display(view,ow,room)
  if not ow or not room.location or not room.nearby or not ow.player.sprite then
    World.clear(view)
    return
  end
  if view.entities~=ow.entities or view.map~=ow.map then
    World.clear(view)
    view.actors,view.map,view.entities={},ow.map,ow.entities
  end
  local now=room.clock()
  for slot=1,room.roster.capacity do
    local pos=room.nearby[slot]
    local actor=view.actors[slot]
    if pos and slot~=room.slot and inside(ow.map,pos.x,pos.y) then
      if not actor then
        actor=setmetatable({slot=slot},Actor)
        view.actors[slot]=actor
        table.insert(ow.entities,actor)
      end
      actor.player=ow.player
      place(actor,pos,now)
    elseif actor then remove(view,slot) end
  end
end

return World
