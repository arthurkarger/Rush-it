local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local A=require(R.AnimationDefinitions)
local M=require(R.MovementMath)
local Anim={}
Anim.__index=Anim
local names={"RootJoint","Neck","Left Shoulder","Right Shoulder","Left Hip","Right Hip"}
function Anim.new(char)
 local self=setmetatable({bones={},phase=0,speed=0,bank=0,push=0,char=char,clock=0},Anim)
 local torso=char:FindFirstChild("Torso")
 if not torso or not char:FindFirstChild("HumanoidRootPart") then return end
 for i,name in ipairs(names) do
  local j=(i==1 and char.HumanoidRootPart or torso):FindFirstChild(name)
  if not j or not j:IsA("Motor6D") then return end
  local rot=j.C0.Rotation
  self.bones[i]={joint=j,base=j.Transform,r=rot,inv=rot:Inverse(),pose=CFrame.identity}
 end
 local function disable(a)
  if a.Name=="Animate" and a:IsA("BaseScript") then a.Enabled=false end
 end
 for _,a in ipairs(char:GetChildren()) do disable(a) end
 self.hook=char.ChildAdded:Connect(disable)
 local animator=char.Humanoid:FindFirstChildOfClass("Animator")
 if animator then
  for _,track in ipairs(animator:GetPlayingAnimationTracks()) do track:Stop(0) end
  self.play=animator.AnimationPlayed:Connect(function(track) track:Stop(0) end)
 end
 return self
end
function Anim:step(dt,f,speed)
 local root=self.char.HumanoidRootPart
 local look=M.dir(M.flat(root.CFrame.LookVector),-Vector3.zAxis)
 local delta=(self.look or look):Cross(look).Y/math.max(dt,.004)
 self.look=look
 local turn=math.clamp(delta*.18,-1,1)*math.clamp(speed/18,0,1)
 self.bank+=(turn-self.bank)*M.alpha(14,dt)
 self.push+=(math.clamp((speed-self.speed)*.14,-1,1)-self.push)*M.alpha(13,dt)
 self.speed+=(speed-self.speed)*M.alpha(19,dt)
 self.clock+=dt
 self.phase=(self.phase+dt*math.clamp(5+self.speed*.34,5,21))%(2*math.pi)
 local poses,spin=A.sample(f.state,f.variant,f.age,self.speed,self.phase,self.clock,self.bank,root.AssemblyLinearVelocity.Y,self.push)
 local fast=f.state=="Slide" or f.state=="Landing" or f.state=="Roll" or f.state=="WallJump"
 local alpha=M.alpha(fast and 38 or 27,dt)
 for i,b in ipairs(self.bones) do
  b.pose=b.pose:Lerp(poses[i],alpha)
  local pose=i==1 and spin*b.pose or b.pose
  b.joint.Transform=b.inv*pose*b.r
 end
end
function Anim:destroy()
 self.hook:Disconnect()
 if self.play then self.play:Disconnect() end
 for _,b in ipairs(self.bones) do if b.joint.Parent then b.joint.Transform=b.base end end
end
return Anim
