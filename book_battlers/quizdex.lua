-- A 160 x 144 field guide. All artwork uses filled pixel rectangles.
-- The quiz and this guide share a font, UTF-8 wrapping and the long reader.
return function(mod,bank,mastery,view)
  local id="PokequizDex"
  local ui=view.ui
  local box,write=ui.box,ui.line
  local ink={.07,.15,.23}
  local teal={.02,.36,.38}
  local lcd={.91,.98,.89}
  local stripe={.81,.93,.84}
  local grey={.63,.78,.73}
  local red={.83,.12,.21}
  local ruby={.54,.07,.16}
  local gold={1,.81,.22}
  local white={1,1,.96}
  local blue={.12,.74,.91}
  local green={.11,.73,.47}
  local function right(text,x,y,w,c)
    local t=ui.cut(tostring(text),w)
    write(t,x-ui.font():getWidth(t),y,w,c or ink)
  end
  local function line(t,x,y,w,c) write(tostring(t),x,y,w,c or ink) end
  local function pct(n,d) return d==0 and "--" or math.floor(n*100/d+.5).."%" end
  local function mean(ms,n) return n==0 and "--" or ("%.1fs"):format(ms/1000/n) end
  local function ratio(n,d) return n.."/"..d end
  local function bar(x,y,w,a,b)
    box(x,y,w,5,grey)
    if a>0 then box(x,y,math.max(1,math.floor(w*a/b)),5,teal) end
  end
  local function star(x,y,c)
    box(x+4,y,1,2,c)
    box(x+3,y+2,3,1,c)
    box(x,y+3,9,1,c)
    box(x+1,y+4,7,1,c)
    box(x+2,y+5,5,2,c)
    box(x+1,y+7,3,1,c)
    box(x+5,y+7,3,1,c)
    box(x+1,y+8,1,1,c)
    box(x+7,y+8,1,1,c)
  end
  local function frame(s)
    box(0,0,160,144,red)
    box(0,0,160,1,{1,.43,.39})
    box(0,18,160,2,ruby)
    -- Cyan reader lens, status lamps and the trainer nameplate.
    box(6,2,10,16,ink)
    box(3,5,16,10,ink)
    box(5,3,12,14,white)
    box(4,5,14,10,white)
    box(6,6,10,8,teal)
    box(7,4,8,12,teal)
    box(6,6,10,6,blue)
    box(8,4,6,9,blue)
    box(8,6,3,3,white)
    for i,c in ipairs({gold,green,blue}) do
      box(16+i*6,4,5,5,ruby)
      box(17+i*6,4,3,3,c)
    end
    box(22,12,16,2,ruby)
    line("QUIZDEX",42,4,52,ruby)
    line("QUIZDEX",42,3,52,white)
    box(96,3,61,13,ruby)
    right(s.report.warning and "UNSAVED" or s.report.all.name,153,3,54,
          s.report.warning and gold or white)
    box(3,20,154,108,ink)
    box(5,22,150,104,lcd)
    box(0,129,160,15,ink)
  end
  local function control(x,key,label)
    local w=ui.font():getWidth(key)+4
    box(x,130,w,12,gold)
    line(key,x+2,130,w-4)
    line(label,x+w+2,130,156-x-w,white)
    return x+w+ui.font():getWidth(label)+8
  end
  local function footer(first,action,second,other)
    local x=control(4,first,action)
    control(x,second,other)
    control(115,"B","Back")
  end

  local function index(s)
    local topics,g=s.report.topics,s.report.all
    box(5,22,150,16,stripe)
    line("Seen "..ratio(g.seen,g.total),8,24,73)
    star(72,25,teal)
    right("Mastered "..g.mastered,151,24,69)
    local first=math.max(1,math.min(s.index-2,#topics-5))
    for i=first,math.min(#topics,first+5) do
      local t=topics[i]
      local y=39+14*(i-first)
      local selected=i==s.index
      local fg=selected and white or ink
      local accent=selected and gold or teal
      box(5,y,147,14,selected and teal or (i%2==0 and stripe or lcd))
      if selected then
        box(6,y+3,2,8,gold)
        box(8,y+5,2,4,gold)
      end
      line(("%02d"):format(i),11,y+1,16,accent)
      line(t.name,26,y+1,t.mastered==t.total and 94 or 98,fg)
      if t.mastered==t.total then star(122,y+2,accent) end
      right(t.mastered==t.total and t.total or ratio(t.mastered,t.total),150,y+1,32,fg)
    end
    if #topics>6 then
      box(152,39,2,84,grey)
      local h=math.max(4,math.floor(84*6/#topics))
      box(152,39+math.floor((84-h)*(first-1)/(#topics-6)),2,h,ink)
    end
    footer("A","Stats","SEL","Profile")
  end

  local function heading(title,page)
    box(5,22,150,15,teal)
    line(title,8,23,112,white)
    right(page,151,23,33,gold)
  end
  local function window(recent,start)
    local n,k=0,0
    for i=start,start+9 do
      if recent[i] then
        n=n+1
        if recent[i]>0 then k=k+1 end
      end
    end
    return pct(k,n)
  end
  local function stats(g)
    line("Mastered",8,38,49)
    right(ratio(g.mastered,g.total),100,38,42)
    bar(105,42,45,g.mastered,g.total)
    line("Seen "..g.seen,8,51,75)
    right("Review "..g.review,151,51,70)
    box(5,65,150,14,stripe)
    line("First try",8,66,55)
    right(ratio(g.right,g.answers),111,66,48)
    right(pct(g.right,g.answers),151,66,41,teal)
    line("Avg "..mean(g.ms,g.answers),8,80,73)
    right("Timeouts "..g.timeouts,151,80,70)
    line("Practice "..g.practice,8,94,76)
    right("Battle "..(g.answers-g.practice),151,94,66)
    box(5,109,150,17,stripe)
    if #g.recent==0 then
      line("3 in a row = mastery",8,111,145,teal)
    else
      line("Last "..math.min(10,#g.recent),8,111,42)
      for j=1,10 do
        local n=g.recent[math.min(10,#g.recent)+1-j]
        local x=50+7*(j-1)
        box(x,114,5,7,not n and grey or (n>0 and teal or ruby))
        if n then
          box(x+1,117,3,1,white)
          if n>0 then box(x+2,116,1,3,white) end
        end
      end
      right(window(g.recent,1),152,111,31,teal)
    end
  end
  local function levels(g)
    line("Difficulty",8,37,60)
    right("First try",151,37,60)
    local y=50
    for i=1,6 do
      local k=i%6
      local b=g.levels[k]
      if b then
        box(5,y,150,12,(y-50)%24==0 and stripe or lcd)
        line(k==0 and "Other" or "Lv "..k,8,y,39)
        bar(45,y+4,30,b.right,b.answers)
        right(ratio(b.right,b.answers),116,y,40)
        right(pct(b.right,b.answers),151,y,34,teal)
        y=y+12
      end
    end
    if #g.recent>10 and y<=112 then
      line("Prior "..(#g.recent-10).."  "..window(g.recent,11),8,112,140,teal)
    end
  end

  local function entry(s)
    local q=s.cards[s.cursor]
    local e=s.report.entries[q.uid]
    local title=s.filter and "Review "..ratio(s.cursor,#s.cards)
      or ("No. %03d / %03d"):format(q.number,#s.cards)
    heading("< "..title.." >",q.level and "Lv "..q.level or "--")
    if not e then
      line("???   Unseen",8,46,140)
      line("Try this question to",8,71,140)
      line("unlock its entry.",8,85,140)
    else
      local earned=e.streak>=mastery.goal
      local badge=e.last~="right" and "Review" or (earned and "Mastered" or "Learning")
      line(badge,8,38,50,earned and teal or ink)
      for i=1,mastery.goal do
        local x=47+11*i
        star(x,40,i<=e.streak and teal or grey)
      end
      right("Run "..e.streak,151,38,57)
      local prompt=ui.layout(q)
      local lines=prompt.lines
      local rows=math.min(5,math.max(3,#lines))
      box(5,51,150,rows*12+2,stripe)
      for i=1,math.min(5,#lines) do
        local t=lines[i]
        if i==5 and #lines>5 then
          t=ui.cut(t,136)
          if t==lines[i] then t=t..".." end
        end
        local y=52+(i-1)*12+math.max(0,3-#lines)*6
        local x=prompt.width==93 and 80-math.floor(ui.font():getWidth(t)/2) or 7
        line(t,x,y,146,prompt.focus and i>=prompt.focus and teal or ink)
      end
      local n=e.right+e.wrong
      local bottom=rows==3 and 92 or 113
      line("First "..ratio(e.right,n),8,bottom,76)
      right("Avg "..mean(e.ms,n),151,bottom,68)
      if rows==3 then
        line("Best "..e.best,8,108,66)
        right("Timeouts "..e.timeouts,151,108,78)
      end
    end
    if s.report.topics[s.index].review>0 then
      footer(e and "A" or "<>",e and "Read" or "Move","SEL",s.filter and "All" or "Filter")
    elseif e then footer("<>","Move","A","Read")
    else control(5,"<>","Move"); control(115,"B","Back") end
  end

  local guide="Earn a star for each correct first try. Three in a row means mastery. "..
    "A wrong first try resets that question's streak. Timeouts keep the streak. "..
    "Retries do not count. Review means the last first try was wrong or timed out. "..
    "Last 10 reads left to right. Plus is correct. Minus is wrong. "..
    "Practice counts too. Use SELECT in a topic's cards to filter for review."
  local function cards(s,filter)
    local t=s.report.topics[s.index]
    local list={}
    for _,q in ipairs(bank.byTopic[t.name]) do
      local e=s.report.entries[q.uid]
      if not filter or (e and e.last~="right") then list[#list+1]=q end
    end
    if #list>0 then s.cards,s.filter,s.cursor=list,filter,1 end
  end
  mod.content.screens:register(id,{new=function(game)
    local s={game=game,isOpaque=true,page="index",index=1,report=mastery.report(game)}
    local selected=mod.options:get("topic")
    for i,t in ipairs(s.report.topics) do if t.name==selected then s.index=i end end
    function s:draw()
      if self.reader then view.draw(self); return end
      local g=love.graphics
      g.push("all")
      g.setFont(ui.font())
      frame(self)
      if self.page=="index" then index(self)
      elseif self.page=="entry" then entry(self)
      else
        local profile=self.page=="profile"
        local group=profile and self.report.all or self.report.topics[self.index]
        heading(profile and "Trainer report" or group.name,self.levels and "2/2" or "1/2")
        if self.levels then levels(group) else stats(group) end
        footer("<>","Page","A",profile and "Guide" or "Cards")
      end
      g.pop()
    end
    function s:update()
      local input=game.input
      local function hit(k) return input:wasPressed(k) end
      if self.reader then
        if view.advance(self.reader,input) then self.reader=nil end
        return
      end
      if hit("b") then
        if self.page=="index" then game.stack:pop()
        elseif self.page=="entry" then self.page="topic"
        else self.page="index" end
        return
      end
      local vert=hit("up") and -1 or hit("down") and 1 or 0
      local horiz=hit("left") and -1 or hit("right") and 1 or 0
      if self.page=="index" then
        self.index=(self.index-1+vert+6*horiz)%#self.report.topics+1
        self.levels=false
        if hit("a") then self.page="topic"
        elseif hit("select") then self.page="profile" end
      elseif self.page=="entry" then
        self.cursor=(self.cursor-1+vert+horiz)%#self.cards+1
        local q=self.cards[self.cursor]
        if hit("select") then cards(self,not self.filter)
        elseif hit("a") and self.report.entries[q.uid] then
          local e=self.report.entries[q.uid]
          self.reader=view.read("No. "..q.number,q.prompt.."   Best run: "..e.best..
            ". Timeouts: "..e.timeouts..".")
        end
      elseif horiz~=0 then self.levels=not self.levels
      elseif hit("a") then
        if self.page=="profile" then self.reader=view.read("Quizdex guide",guide)
        else cards(self,false); self.page="entry" end
      end
    end
    return s
  end})
  return id
end
