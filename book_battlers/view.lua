-- Draw on Gen 1's 160 by 144 logical canvas. Keep the four choices independent
-- of move count. Long strings can be read in full, one page at a time.
local V = {}
local ink, paper, mint = {0.10,0.14,0.24},{1,.985,.91},{.74,.94,.82}
local sun, faded, white = {1,.83,.37},{.77,.78,.78},{1,1,1}
local coral = {1,.55,.48}
local font
local function getFont()
  if not font then
    font = love.graphics.newFont(10,"mono")
    font:setFilter("nearest","nearest")
  end
  return font
end
local function colour(c)
  love.graphics.setColor(c[1],c[2],c[3],1)
end
local function box(x,y,w,h,c)
  colour(c)
  love.graphics.rectangle("fill",x,y,w,h)
end
local function clean(t)
  return (t:gsub("%s+"," "):gsub("^ ",""):gsub(" $",""))
end
local function cut(t,w)
  local f = getFont()
  if f:getWidth(t) <= w then return t end
  local result = ""
  for ch in t:gmatch("[^\128-\191][\128-\191]*") do
    if f:getWidth(result..ch.."..") > w then break end
    result = result .. ch
  end
  return result..".."
end
local function line(t,x,y,w,c)
  colour(c or ink)
  love.graphics.print(cut(clean(t),w),x,y)
end
local function wrap(s,w)
  local f,out,cur = getFont(),{},""
  for word in clean(s):gmatch("%S+") do
    local combined = cur == "" and word or cur .. " " .. word
    if f:getWidth(combined) <= w then
      cur = combined
    else
      if cur ~= "" then out[#out+1]=cur end
      cur = ""
      for ch in word:gmatch("[^\128-\191][\128-\191]*") do
        if f:getWidth(cur..ch)>w then
          out[#out+1],cur=cur,""
        end
        cur=cur..ch
      end
    end
  end
  if cur ~= "" then out[#out+1]=cur end
  return out
end

function V.read(title, text)
  local lines=wrap(text,146)
  return {title=title,lines=lines,page=1,pages=math.max(1,math.ceil(#lines/8))}
end

-- Short questions stay visible on every hint page. For long prompts
-- reserve space for the beginning of the hint on the last question page.
function V.hint(title,card)
  local prompt=wrap(card.prompt,146)
  local hint=wrap("Hint: "..(card.hint~="" and card.hint or "Try a different answer."),146)
  local lines={}
  local index=1
  local firstHint=1
  while #prompt-index+1>7 do
    local count=math.min(8,#prompt-index-2)
    for j=1,8 do lines[#lines+1]=j<=count and prompt[index+j-1] or "" end
    index=index+count
    firstHint=firstHint+1
  end
  local start=1
  local capacity=8-(#prompt-index+1)
  repeat
    for j=index,#prompt do lines[#lines+1]=prompt[j] end
    for j=start,math.min(#hint,start+capacity-1) do lines[#lines+1]=hint[j] end
    start=start+capacity
  until start>#hint
  return {title=title,lines=lines,page=1,pages=math.ceil(#lines/8),
          hint=true,questionRows=#prompt-index+1,firstHint=firstHint}
end

-- true closes a reader. The caller decides what happens on return.
function V.advance(r,input)
  if input:wasPressed("b") then return true end
  if input:wasPressed("left") or input:wasPressed("up") then
    r.page=math.max(1,r.page-1)
  elseif input:wasPressed("a") or input:wasPressed("down") or input:wasPressed("right") then
    if r.page==r.pages then return true end
    r.page=r.page+1
  end
  return false
end

-- Reserve the seconds badge in the heading and use the line underneath
-- for fractional seconds. The question and all four choices keep their space.
local function countdown(clock,width,right)
  if not clock then return end
  local label=tostring(math.ceil(clock.left)).."s"
  local tone=clock.left<=2 and coral or clock.left<=5 and sun or mint
  local labelWidth=getFont():getWidth(label)
  box(right-26,1,26,12,tone)
  line(label,right-13-math.floor(labelWidth/2),1,25,ink)
  box(2,14,math.max(1,math.ceil((width-4)*clock.left/clock.total)),2,tone)
end

local function drawReader(r,clock)
  box(0,0,160,144,ink)
  line(r.title,6,1,clock and 80 or 113,sun)
  countdown(clock,160,116)
  line(r.page.."/"..r.pages,121,2,38,white)
  box(2,17,156,109,paper)
  for k=1,8 do
    local text=r.lines[(r.page-1)*8+k]
    if text then
      local y=18+(k-1)*13
      if r.hint and r.page>=r.firstHint and k>r.questionRows then box(3,y,154,13,mint) end
      line(text,6,y,146)
    end
  end
  local footer=r.page==r.pages and "A: Done    B: Back" or "A: More    B: Back"
  if r.commit then footer=r.page==r.pages and "A / B: Play turn" or "A: More  B: Play turn" end
  line(footer,6,128,149,white)
end

-- Balance short paragraphs without creating extra lines. Keep measured
-- quantities together. Long custom entries still use the paged reader.
local units={m=true,s=true,V=true,A=true,T=true,kg=true,kV=true,MV=true,
  MW=true,ms=true,mC=true,mWb=true,["µC"]=true,["µF"]=true,["Ω"]=true,
  ["kΩ"]=true,["kV/m"]=true,["m/s"]=true,["m/s²"]=true}
local function balanced(text)
  if #text>240 then return wrap(text,146) end
  local words={}
  for word in text:gmatch("%S+") do
    local last=words[#words]
    if last and last:match("%d$") and units[(word:gsub("[.,?)]*$",""))] then
      words[#words]=last.." "..word
    else
      words[#words+1]=word
    end
  end
  local font=getFont()
  local cost,stop={[#words+1]=0},{}
  for i=#words,1,-1 do
    local str=""
    for j=i,#words do
      str=str=="" and words[j] or str.." "..words[j]
      local w=font:getWidth(str)
      if w>146 then break end
      local score=100000+(146-w)^2+cost[j+1]
      if not cost[i] or score<cost[i] then cost[i],stop[i]=score,j end
    end
    if not stop[i] then return wrap(text,146) end
  end
  local lines,i={},1
  while i<=#words do
    lines[#lines+1]=table.concat(words," ",i,stop[i])
    i=stop[i]+1
  end
  return lines
end

-- Keep the last question separate from the givens when there is room.
-- A period must be followed by whitespace, so 0.4 and 7.5 stay intact.
local function layout(q)
  if q.layout then return q.layout end
  local prompt=clean(q.prompt)
  local given,ask=prompt:match("^(.*%.)%s+([^?]+%?)$")
  local lines=wrap(prompt,146)
  local focus
  if given then
    local a,b=balanced(given),balanced(ask)
    if #a+#b<=5 then
      lines=a
      focus=#a+1
      for _,v in ipairs(b) do lines[#lines+1]=v end
    end
  end
  local compact=not focus and #wrap(prompt,83)<=3
  if compact then lines=wrap(prompt,83) end
  q.layout={lines=lines,focus=focus,width=compact and 93 or 160}
  return q.layout
end

local function promptPanel(state)
  local p=layout(state.card)
  local w=math.max(p.width,math.min(160,getFont():getWidth(state.title)+(state.clock and 36 or 8)))
  local count=math.min(5,#p.lines)
  local h=math.max(3,count)*12+20
  box(0,0,w,h,ink)
  box(2,16,w-4,h-18,paper)
  line(state.title,5,1,w-(state.clock and 36 or 8),sun)
  countdown(state.clock,w,w-2)
  local y=17+math.max(0,3-count)*6
  for i=1,count do
    local text=p.lines[i]
    if i==5 and #p.lines>5 then text=cut(text,128).."..." end
    if p.focus and i>=p.focus then
      box(2,y,w-4,12,mint)
      box(2,y,2,12,{.08,.50,.48})
    end
    line(text,6,y,w-10)
    y=y+12
  end
end

function V.settings(rows,labels,values,index,tip)
  local g=love.graphics
  g.push("all")
  g.setFont(getFont())
  box(0,0,160,144,ink)
  line("Pokequiz",6,1,100,sun)
  line(index.."/"..#rows,76,1,30,white)
  line("Settings",109,1,49,mint)
  local first=math.max(1,math.min(index-3,#rows-5))
  for i=first,math.min(first+5,#rows) do
    local row=rows[i]
    local y=16+(i-first)*14
    local selected=i==index
    box(2,y,156,14,selected and sun or (row.choices and paper or mint))
    local value=cut(values[i],row.key=="topic" and 99 or 72)
    local x=146-getFont():getWidth(value)
    line(labels[row.key],7,y+1,x-16)
    line(value,x,y+1,100)
    if selected then
      line("<",x-9,y+1,9)
      line(">",148,y+1,10)
    end
  end
  local lines=wrap(tip,148)
  for i=1,math.min(2,#lines) do
    local t=lines[i]
    if i==2 and #lines>2 then t=cut(t,132).."..." end
    line(t,6,101+(i-1)*12,148,white)
  end
  line(rows[index].choices and "<> Edit | A Next | B Back"
                           or "<> 1 sec | A +5 | B Back",5,129,151,sun)
  g.pop()
end

function V.draw(state)
  local g=love.graphics
  g.push("all")
  local ok,err=pcall(function()
    g.setFont(getFont())
    if state.reader then drawReader(state.reader,state.clock); return end
    local q=state.card
    promptPanel(state)
    box(0,78,160,66,ink)
    for i=1,4 do
      local x=2+((i-1)%2)*79
      local y=80+math.floor((i-1)/2)*24
      local selected=q.cursor==i
      box(x,y,77,22,selected and sun or q.tried[i] and faded or mint)
      if selected and state.pair then
        box(x+1,y+1,75,20,ink)
        box(x+3,y+3,71,16,sun)
      end
      line(q.tried[i] and "x" or string.char(64+i),x+3,y+5,9)
      local choice=clean(q.choices[i])
      local shown=cut(choice,58)
      local offset=math.floor((58-getFont():getWidth(shown))/2)
      line(shown,x+14+offset,y+5,58)
    end
    line(state.footer or "A: Pick  SELECT: Read",4,129,152,white)
  end)
  g.pop()
  if not ok then error(err,0) end
end

-- SELECT shows the complete question and focused answer even if it spans
-- multiple lines or is too long for a cell. Do not remove regional accents.
function V.inspect(card)
  return V.read("Question",card.prompt.."    "..string.char(64+card.cursor)..") "..card.choices[card.cursor])
end
function V.needsReader(q)
  if #layout(q).lines>5 then return true end
  for _,a in ipairs(q.choices) do if getFont():getWidth(clean(a))>58 then return true end end
  return false
end
-- Shared text metrics and drawing primitives for the Quizdex screen.
V.ui={font=getFont,line=line,box=box,cut=cut,layout=layout}
return V
