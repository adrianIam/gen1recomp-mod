-- The lab compares two synthetic actions. Always use host/guest order,
-- regardless of which device is evaluating them. Never draw battle RNG here.
local T = {}
local function score(a)
  if a.grade ~= "first" then return a.speed, 1 end
  -- (effective speed) * (1 + unused fraction / 2), as an exact ratio.
  return a.speed * (3 * a.limit - a.used), 2 * a.limit
end

function T.order(a, b)
  if a.grade == "timeout" then
    return b.grade == "timeout" and "none" or "guest"
  end
  if b.grade == "timeout" then return "host" end
  if a.priority ~= b.priority then
    return a.priority > b.priority and "host" or "guest"
  end
  local an, ad = score(a)
  local bn, bd = score(b)
  if an * bd == bn * ad then return "tie" end -- native shared roll needed
  return an * bd > bn * ad and "host" or "guest"
end

-- Canonical fixture strings double as a strict allow-list for the lab.
-- Only these exact inputs are accepted. No arbitrary stats come from Wi-Fi.
local function action(grade, speed, used, limit, priority)
  return {grade=grade, speed=speed, used=used, limit=limit, priority=priority or 0,
          wire=table.concat({grade,speed,used,limit,priority or 0},",")}
end
local first = action("first",80,6000,30000)
local fast = action("first",100,4000,5000)
local missed = action("wrong",100,100,5000)
local timeout = action("timeout",100,5000,5000)
T.cases = {
  {first, fast, "host"}, -- 112 vs 110
  {action("retry",80,100,30000), fast, "guest"},
  {missed, fast, "guest"},
  {first, action("wrong",100,100,5000,1), "guest"},
  {timeout, fast, "guest"},
  {fast, timeout, "host"},
  {timeout, timeout, "none"},
  {fast, fast, "tie"}
}
return T
