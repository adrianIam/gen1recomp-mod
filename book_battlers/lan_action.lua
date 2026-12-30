-- Resolve a command against the local simulation on both devices.
-- The peer supplies no move definition, PP, Speed, priority or retry flag.
return function(Attack)
  local A={}
  function A.available(owner,j)
    local m=owner.curMoves[j]
    return m and m.pp>0 and owner.disabledSlot~=j
  end

  function A.fight(run,i)
    local b,u=run.battle,run.owners[i]
    if b:lockedAction(u) then return "locked" end
    if u.mon.status=="SLP" or u.mon.status=="FRZ" then return "asleep" end
    for j=1,#u.curMoves do if A.available(u,j) then return "move" end end
    return "struggle"
  end

  function A.decode(run,i,wire,limit,retry)
    local kind,index,result,used=wire:match("^(%a+),([0-6]),(%a+),(%d+)$")
    if not kind or #used>5 or used:match("^0%d") then return end
    index,used=tonumber(index),tonumber(used)
    local b,u=run.battle,run.owners[i]
    local a={kind=kind,wire=wire,used=used,limit=limit,grade=kind,native=true}
    if kind=="switch" then
      local m=run.parties[i][index]
      if not m or m==u.mon or m.hp<=0 or b:menuLockedAction(u) then return end
      a.index=index
    elseif kind~=A.fight(run,i) then return
    elseif kind=="move" or kind=="struggle" then
      if result~="right" and result~="wrong" and result~="timeout" then return end
      if used>limit or (result=="timeout")~=(used==limit) then return end
      a.grade=result=="right" and (retry and "retry" or "first") or result
      if kind=="move" then
        if not A.available(u,index) then return end
        a.slot,a.instance=index,u.curMoves[index]
        a.native=not Attack.at(b,index,u,run.owners[3-i])
      else
        if index~=0 or not b.data.moves.STRUGGLE then return end
        a.instance,a.native={id="STRUGGLE",pp=1,struggle=true},false
      end
      a.quiz=true
      return a
    elseif index~=0 then return
    elseif kind=="locked" then a.instance=b:lockedAction(u)
    elseif kind=="asleep" then a.kind,a.slot,a.instance="move",1,u.curMoves[1]
    else return end
    if result=="skip" and used==0 then return a end
  end
  return A
end
