local C=require(game:GetService("ReplicatedStorage").RushIt.Shared.Config)
local CP={}
local center
function CP.init()
 local map=workspace:WaitForChild("RushItTestEnvironment"):WaitForChild("Praca")
 center=map:WaitForChild("Centro",10)
 assert(center and center:IsA("BasePart") and center.Anchored,"Centro de treino ausente")
end
function CP.choose(d,id)
 if id~=1 then return false end
 d.pad=center
 d.player:SetAttribute("RushArea",1)
 return true
end
function CP.spawn(d)
 if d.pad~=center then CP.choose(d,1) end
 return center.CFrame*CFrame.new(0,C.Rig.Foot+.17,0)
end
function CP.update(d)
 return d.root.Position.Y<C.Course.Recovery
end
return CP
