return function(view)
  local waiting={check="Checking game data",teams="Exchanging teams",ready="Getting ready",
    send="Action locked",resolve="Resolving turn",verify="Comparing states",
    swap="Choosing replacement",final="Confirming result"}
  local function health(mon)
    return mon.species.." "..mon.hp.."/"..mon.stats.hp..(mon.status and " "..mon.status or "")
  end
  local function action(a)
    if a.kind=="switch" then return "Switch "..a.index end
    if not a.quiz then return "Forced move" end
    return a.grade.." "..a.instance.id
  end
  return function(s,ui)
    local line,row,option=ui.line,ui.row,ui.option
    local e,p,q=s.engine,s.phase,s.quiz
    local b=e and e.battle
    if q and (q.clock or q.reader) then return view.draw(q) end
    if p=="team" or p=="review" then
      local review=p=="review"
      row(1,review and "Check team order" or "Pick "..(#s.order+1).."/"..s.size.."   First leads",ui.mint)
      local party=s.game.save.party
      for j=1,(review and s.size or math.min(6,#party)) do
        local i=review and s.order[j] or j
        local mon=party[i]
        local n=s.selected[i]
        local label=(n and n.." " or "- ")..mon.species.." Lv"..mon.level
        if review then line(2+j*16,j..". #"..i.." "..mon.species,j==1 and ui.sun or nil)
        else option(2+j*16,label,j==s.cursor) end
      end
      line(114,review and "Send selected team?" or "Lv50   Fully healed",ui.sun)
      line(128,review and "A Send   B Undo" or (#s.order==0 and "A Pick   B Cancel" or "A Pick   B Undo"))
    elseif p=="command" or p=="moves" then
      row(1,"Turn "..s.turn.."   Lv50   "..math.floor(s.limits[s.side]/1000).."s",ui.mint)
      line(18,"Foe "..health(b.enemy.mon))
      line(33,"You "..health(b.player.mon),ui.sun)
      if p=="command" then
        option(51,"Fight",s.cursor==1)
        option(70,"Switch",s.cursor==2)
        option(89,"Forfeit",s.cursor==3)
        if s.retry[s.side] then line(109,"Retry pending",ui.sun) end
        line(128,"A Select  START Timers")
      else
        for i,m in ipairs(b.player.curMoves) do
          option(32+i*18,m.id,s.cursor==i,b.player.disabledSlot==i and "Off" or m.pp.."PP")
        end
        line(128,"A Move   B Back")
      end
    elseif p=="party" or p=="replace" then
      row(1,p=="party" and "Switch to" or "Choose replacement",ui.mint)
      for i,m in ipairs(b.playerParty) do
        option(1+i*17,(m==b.player.mon and "* " or "")..health(m),s.cursor==i)
      end
      line(128,p=="party" and "A Switch   B Back" or "A Send out")
    elseif p=="leave" then
      row(4,"Forfeit this match?",ui.coral)
      line(31,"Foe wins the prize.")
      option(64,"Keep playing",s.cursor==1)
      option(84,"Forfeit",s.cursor==2)
      line(127,"A Select   B Back")
    elseif p=="summary" or p=="final" then
      row(1,"Turn "..s.turn.."   "..s.hash:sub(1,8),ui.mint)
      local order=e.order
      line(20,order=="12" and "P1 then P2" or order=="21" and "P2 then P1" or
        order~="" and "P"..order.." moved" or "No attacks",ui.sun)
      for i,u in ipairs(e.owners) do
        line(40+(i-1)*35,"P"..i.." "..action(s.inputs[i]),i==s.side and ui.mint or nil)
        line(54+(i-1)*35,health(u.mon))
      end
      line(110,"You are P"..s.side,ui.sun)
      line(128,p=="final" and waiting.final or "A Next   START Timers")
    else
      row(27,waiting[p] or "Please wait",ui.mint)
      line(57,"Player #"..s.other)
      if p~="resolve" then line(128,e and s.turn>0 and "B Forfeit menu" or "B Cancel test") end
    end
  end
end
