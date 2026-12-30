-- Disposable trade parties, rebuilt locally from the two seat numbers.
-- No reference to the live game, save or party enters this adapter.
local Trade={}
Trade.__index=Trade
local function packed(slot)
  local party={}
  for i,species in ipairs({"ONIX","RATTATA"}) do
    party[i]={species=species,level=10*i+slot,ot="LAB"..slot,otId=slot,
      moves={{id="TACKLE",pp=17}}}
  end
  return party
end

function Trade.new(data,slot,other)
  local Protocol=require("src.link.Protocol")
  local party={}
  for i,mon in ipairs(packed(slot)) do
    party[i]=assert(Protocol.unpackMon(data,mon,{strict=true}))
  end
  local session=Protocol.TradeSession.new(data,party,{strict=true,peerName="LAB"..other})
  session:handle({type="party",mons=packed(other)})
  assert(session.stage=="picking")
  return setmetatable({session=session},Trade)
end

function Trade:pick(i)
  local t=self.session
  assert(t.stage=="picking" and t.party[i] and t:canPick(i))
  t:pick(i)
end

function Trade:review(v)
  local t=self.session
  local i,j=v.picks[v.side],v.picks[3-v.side]
  assert(t.myPick==i and t.theirParty[j])
  if not t.theirPick then t:handle({type="pick",index=j}) end
  assert(t.theirPick==j and t.stage=="confirming")
  self.sent,self.expected=t.party[i],t.theirParty[j]
end

function Trade:confirm(ok)
  local t=self.session
  assert(t.stage=="confirming" and t.myConfirm==nil)
  t:confirm(ok)
end

function Trade:finish(v)
  if self.received then return end
  local t=self.session
  self:review(v)
  assert(t.myConfirm==true and v.confirmed[1] and v.confirmed[2])
  t:handle({type="confirm",ok=true})
  assert(t.stage=="done")
  -- The native session owns only the scratch party. Never run LinkState's
  -- autosave, evolution, or animation path against the player's game.
  self.received=t:apply()
  assert(self.received==self.expected and t.party[#t.party]==self.received)
end

return Trade
