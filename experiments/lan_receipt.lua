-- Compact receipt for trusted loopback tests only. The native fingerprint
-- detects accidental mismatches, it does not authenticate a sender.
local digest=require("src.link.Fingerprint").digest
local phases={absent=true,prepared=true,applied=true,released=true,cancelled=true}
local R={}

function R.encode(receipt)
  assert(phases[receipt.phase])
  return table.concat({"PQR1",receipt.side,digest(receipt.terms),receipt.phase}," ")
end

function R.decode(localReceipt,wire)
  local side,id,phase=wire:match("^PQR1 ([12]) (%x+) (%a+)$")
  if tonumber(side)~=3-localReceipt.side or not phases[phase] or
     digest(localReceipt.terms)~=id then return end
  return {side=tonumber(side),terms=localReceipt.terms,phase=phase}
end
return R
