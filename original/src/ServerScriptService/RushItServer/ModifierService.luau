-- API de servidor: Apply(player, id, kind, value, seconds, priority), Remove(player, id).
-- Mesmo id substitui o efeito. Velocidades da maior prioridade se multiplicam.
local R=game:GetService("ReplicatedStorage").RushIt
local D=require(R.Shared.ModifierDefinitions)
local S=require(R.Shared.MovementStates)
local M=require(R.Shared.MovementMath)
local N=require(R.Shared.NetworkDefinitions)
local Mod={byPlayer={}}
function Mod.sync(d)
 R.Remotes.Control:FireClient(d.player,d.char,"Modifiers",d.effects)
end
function Mod.refresh(d)
 local now=workspace:GetServerTimeNow()
 local dirty=false
 for id,m in pairs(d.effects) do if m.ends<=now then d.effects[id]=nil dirty=true end end
 d.mods=D.resolve(d.effects,now)
 if dirty then Mod.sync(d) end
end
function Mod.attach(d)
 d.effects={} Mod.byPlayer[d.player]=d Mod.refresh(d)
end
function Mod.Remove(p,id)
 local d=Mod.byPlayer[p]
 if not d then return false end
 d.effects[id]=nil Mod.refresh(d) Mod.sync(d) return true
end
function Mod.Apply(p,id,kind,value,seconds,priority)
 local d=Mod.byPlayer[p]
 if not d or not d.char.Parent or not D.kinds[kind] or type(id)~="string" then return false end
 priority=math.clamp(priority or 0,0,999)
 if kind=="Speed" and (not N.finite(value) or value<=0) then return false end
 if kind=="Block" and (not S.list[value] or value=="Idle" or value=="Fall" or value=="Stunned") then return false end
 Mod.refresh(d)
 local harmful=kind~="Immune" and (kind~="Speed" or value<1)
 if harmful and priority<=d.mods.immune then return false end
 if kind=="Interrupt" or kind=="Impulse" then
  if priority<d.mods.lock then return false end
  if kind=="Impulse" then
   if typeof(value)~="Vector3" or not N.finite(value.Magnitude) then return false end
   d.external=os.clock()+.62 value=M.limit(value,65)
  end
  R.Remotes.Control:FireClient(p,d.char,kind,value)
  return true
 end
 d.effects[id]={kind=kind,value=value,ends=workspace:GetServerTimeNow()+math.clamp(seconds or .4,.05,120),
 priority=priority,harmful=harmful}
 Mod.refresh(d) Mod.sync(d)
 return true
end
return Mod
