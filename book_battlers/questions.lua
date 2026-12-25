-- Shared question format. Treat spreadsheet fields as data, never as code.
local Q = {}

local function trim(s)
  return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Catch legacy spreadsheet encodings before handing text to the renderer.
-- LuaJIT's mod environment does not provide Lua 5.3's utf8 library.
local function validText(s)
  local function cont(x) return x and x>=128 and x<=191 end
  local i = 1
  while i <= #s do
    local a,b,c,d = s:byte(i,i+3)
    if a<128 then
      if a<32 and a~=9 and a~=10 and a~=13 then return false end
      i=i+1
    elseif a>=194 and a<=223 and cont(b) then
      i=i+2
    elseif a>=224 and a<=239 and cont(b) and cont(c) then
      if (a==224 and b<160) or (a==237 and b>=160) then return false end
      i=i+3
    elseif a>=240 and a<=244 and cont(b) and cont(c) and cont(d) then
      if (a==240 and b<144) or (a==244 and b>143) then return false end
      i=i+4
    else return false end
  end
  return true
end

local function parse(s)
  assert(type(s) == "string" and #s > 0, "questions.csv is missing or empty")
  assert(#s <= 1000000, "questions.csv is over 1 MB")
  assert(validText(s), "Save questions.csv as UTF-8 without control characters")
  s = trim(s:gsub("^\239\187\191", ""))
  local first = s:match("^[^\r\n]+") or ""
  local sep = first:find("\t") and "\t" or first:find(";") and ";" or ","
  local rows, row, cell, quoted, closed = {}, {}, {}, false, false
  local function finishCell()
    row[#row+1] = trim(table.concat(cell))
    cell, closed = {}, false
  end
  local function finishRow()
    finishCell()
    if table.concat(row) ~= "" then rows[#rows+1] = row end
    row = {}
  end
  local i = 1
  while i <= #s do
    local c = s:sub(i, i)
    if quoted then
      if c == '"' then
        if s:sub(i+1, i+1) == '"' then
          cell[#cell+1] = '"'
          i = i + 1
        else
          quoted, closed = false, true
        end
      else
        cell[#cell+1] = c
      end
    elseif c == sep then
      finishCell()
    elseif c == "\n" or c == "\r" then
      finishRow()
      if c == "\r" and s:sub(i+1, i+1) == "\n" then i = i+1 end
    elseif c == '"' and #cell == 0 and not closed then
      quoted = true
    elseif closed and not c:match("%s") then
      error("Check quotation marks near row " .. (#rows+1))
    else
      cell[#cell+1] = c
    end
    i = i+1
  end
  assert(not quoted, "Missing closing quote near row " .. (#rows+1))
  finishRow()
  return rows
end

function Q.read(s)
  local rows = parse(s)
  local cols = {}
  for i, name in ipairs(rows[1] or {}) do
    name = name:lower()
    assert(not cols[name], "Repeated column: " .. name)
    cols[name] = i
  end
  for _, name in ipairs({"topic", "question", "a", "b", "c", "d", "correct"}) do
    assert(cols[name], "Missing column: " .. name)
  end
  assert(#rows >= 2, "Add at least one question")
  local bank = { names = {}, byTopic = {} }
  local seen, ids = {}, {}
  for i = 2, #rows do
    local row = rows[i]
    local function check(test, msg)
      assert(test, "questions.csv row " .. i .. ": " .. msg)
    end
    check(#row <= #rows[1], "too many columns")
    local function get(name, limit)
      local v = row[cols[name]] or ""
      check(v ~= "" or name == "hint", "empty " .. name)
      check(#v <= limit, name .. " is too long")
      return v
    end
    local name = get("topic", 280)
    local prompt, hint = get("question", 2000), get("hint", 2000)
    local key = get("correct", 1):upper()
    check(key:match("^[ABCD]$"), "Correct must be A, B, C or D")
    local values, answers = {}, {}
    for _, letter in ipairs({"a","b","c","d"}) do
      local v = get(letter, 720)
      check(not values[v:lower()], "give four different answers")
      values[v:lower()] = true
      answers[#answers+1] = v
    end
    if not bank.byTopic[name] then
      bank.names[#bank.names+1] = name
      bank.byTopic[name], seen[name] = {}, {}
    end
    check(not seen[name][prompt:lower()], "question repeated in this topic")
    seen[name][prompt:lower()] = true
    -- Scope IDs to the topic. Legacy sheets keep their history when rows
    -- or choices move. Explicit IDs also survive edits to the prompt.
    local code = row[cols.questionid] or ""
    local identity = code ~= "" and "id:"..code or "text:"..prompt:lower()
    local uid = #name..":"..name..identity
    check(not ids[uid], "repeated QuestionID in topic "..name)
    ids[uid] = true
    local level = tonumber(row[cols.difficulty])
    if not level or level%1~=0 or level<1 or level>5 then level=nil end
    local set = bank.byTopic[name]
    set[#set+1] = {uid=uid, topic=name, number=#set+1, level=level,
                   prompt=prompt, answers=answers, key=key:byte()-64, hint=hint}
  end
  return bank
end

-- Keep the quiz shuffle independent of the game's battle RNG.
function Q.random(seed)
  local n = (tonumber(seed) or 1) % 2147483646 + 1
  return function(max)
    n = (n * 16807) % 2147483647
    return (n % max) + 1
  end
end

function Q.order(count, roll)
  local seq = {}
  for i = 1, count do seq[i] = i end
  for i = count, 2, -1 do
    local j = roll(i)
    seq[i],seq[j] = seq[j],seq[i]
  end
  return seq
end

function Q.deal(question, roll)
  local order, choices, correct = Q.order(4, roll), {}, nil
  for i, id in ipairs(order) do
    choices[i] = question.answers[id]
    if id == question.key then correct = i end
  end
  return { uid=question.uid, topic=question.topic, prompt=question.prompt, choices=choices, correct=correct,
           hint=question.hint, cursor=1, tried={} }
end

return Q
