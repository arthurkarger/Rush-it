local Players=game:GetService("Players")
local Physics=game:GetService("PhysicsService")
local RS=game:GetService("RunService")
local C=require(game:GetService("ReplicatedStorage").RushIt.Shared.Config)
local B=C.Rig
local Ch={}
local descriptions={}
function Ch.init()
 if not Physics:IsCollisionGroupRegistered(C.Group) then Physics:RegisterCollisionGroup(C.Group) end
 Physics:CollisionGroupSetCollidable(C.Group,C.Group,false)
end
local function description(p)
 if descriptions[p] then return descriptions[p]:Clone() end
 local id=p.UserId
 if id<1 and RS:IsStudio() then id=p.CharacterAppearanceId end
 local desc
 if id>0 then desc=Players:GetHumanoidDescriptionFromUserIdAsync(id)
 elseif RS:IsStudio() then
  -- Somente contas sintéticas do teste local, sem perfil Roblox para consultar.
  desc=Instance.new("HumanoidDescription")
 else error("Conta sem identificação de avatar") end
 desc.Head=0 desc.Torso=0 desc.LeftArm=0 desc.RightArm=0 desc.LeftLeg=0 desc.RightLeg=0
 desc:SetAccessories({},false)
 if p.Parent then descriptions[p]=desc:Clone() end
 return desc
end
local function collider(char,root,name,low,high)
 local part=Instance.new("Part")
 part.Name=name part.Size=Vector3.new(B.Width,high-low,B.Width)
 part.Transparency=1 part.CastShadow=false part.Massless=true part.CanTouch=false
 part.CustomPhysicalProperties=PhysicalProperties.new(.7,0,0,100,100)
 part.CollisionGroup=C.Group
 part.CFrame=root.CFrame*CFrame.new(0,(low+high)*.5-B.Foot,0)
 part.Parent=char
 local weld=Instance.new("WeldConstraint") weld.Part0=root weld.Part1=part weld.Parent=part
end
function Ch.make(p)
 local d=description(p)
 local char=Players:CreateHumanoidModelFromDescriptionAsync(d,Enum.HumanoidRigType.R6)
 d:Destroy()
 local root=char:FindFirstChild("HumanoidRootPart")
 local hum=char:FindFirstChildOfClass("Humanoid")
 assert(root and hum and hum.RigType==Enum.HumanoidRigType.R6 and char:FindFirstChild("Torso"),"R6 não disponível")
 char.Name=p.Name char.PrimaryPart=root hum.DisplayName=p.DisplayName
 hum.AutoRotate=false hum.WalkSpeed=0 hum.JumpPower=0 hum.JumpHeight=0
 hum.EvaluateStateMachine=false hum.BreakJointsOnDeath=false
 for _,v in ipairs(char:GetDescendants()) do
  if v:IsA("BasePart") then
   v.Anchored=false v.CanCollide=false v.CanTouch=false v.Massless=v~=root
   v.CollisionGroup=C.Group
  elseif v.Name=="Animate" and v:IsA("BaseScript") then v.Enabled=false end
 end
 root.RootPriority=127
 collider(char,root,"RushBase",0,B.Low)
 collider(char,root,"RushUpper",B.Low,B.Height)
 local att=Instance.new("Attachment",root)
 att.Name="RushAxis"
 local up=Instance.new("AlignOrientation")
 up.Name="RushUpright" up.Mode=Enum.OrientationAlignmentMode.OneAttachment up.Attachment0=att
 up.CFrame=CFrame.identity up.RigidityEnabled=true up.Parent=root
 char:SetAttribute("RushReady",true)
 return char
end
function Ch.place(p,char,cf)
 char:PivotTo(cf) char.Parent=workspace p.Character=char
 local root=char.HumanoidRootPart
 root.AssemblyLinearVelocity=Vector3.zero root.AssemblyAngularVelocity=Vector3.zero
 root:SetNetworkOwner(p)
 p.CameraMaxZoomDistance=22 p.CameraMinZoomDistance=6.5
end
function Ch.drop(p)
 if descriptions[p] then descriptions[p]:Destroy() descriptions[p]=nil end
end
return Ch
