-- Nenhum pacote de movimento contém posição ou velocidade escolhida pelo cliente.
local N={Actions={"Motion","Practice","Control"}}
function N.finite(x) return type(x)=="number" and x==x and math.abs(x)<1e8 end
function N.variant(s,v)
 if s=="Vault" or s=="Mantle" then return math.clamp(math.floor(v),1,57) end
 if s=="Landing" or s=="Roll" then return math.clamp(math.floor(v),0,160) end
 if s=="WallJump" then return math.sign(v) end
 if s=="Jump" or s=="Walk" or s=="Idle" then return v==1 and 1 or 0 end
 return 0
end
function N.allow(data,now)
 local C=require(script.Parent.Config).Net
 data.tokens=math.min(C.Burst,(data.tokens or C.Burst)+(now-(data.refill or now))*C.Rate)
 data.refill=now
 if data.tokens<1 then return false end
 data.tokens-=1
 return true
end
return N
