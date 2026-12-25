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

function V.draw(state)
  local g=love.graphics
  g.push("all")
  local ok,err=pcall(function()
    g.setFont(getFont())
    if state.reader then drawReader(state.reader,state.clock); return end
    local q=state.card
    local small=wrap(q.prompt,83)
    local panelWidth=#small<=3 and 93 or 160
    local question=panelWidth==93 and small or wrap(q.prompt,149)
    local top=math.max(0,3-math.min(#question,3))*6
    box(0,0,panelWidth,58,ink)
    box(2,16,panelWidth-4,40,paper)
    line(state.title,5,1,panelWidth-(state.clock and 36 or 8),sun)
    countdown(state.clock,panelWidth,panelWidth-2)
    for i=1,math.min(3,#question) do
      local s=question[i]
      if i==3 and #question>3 then s=cut(s,129).."..." end
      line(s,5,17+top+(i-1)*12,panelWidth-10)
    end
    -- Leave a strip of the real battle scene visible behind the answer panel.
    box(0,78,160,66,ink)
    for i=1,4 do
      local x=2+((i-1)%2)*79
      local y=80+math.floor((i-1)/2)*24
      local selected=q.cursor==i
      box(x,y,77,22,selected and sun or q.tried[i] and faded or mint)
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
  if #wrap(q.prompt,149)>3 then return true end
  for _,a in ipairs(q.choices) do if getFont():getWidth(clean(a))>58 then return true end end
  return false
end
return V
