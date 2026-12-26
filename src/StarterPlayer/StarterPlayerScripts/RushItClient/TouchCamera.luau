-- Órbita por toque. CameraController continua responsável por FOV, inclinação e impacto.
local M=require(game:GetService("ReplicatedStorage").RushIt.Shared.MovementMath)
local Input=require(script.Parent.InputController)
local Touch={pending=Vector2.zero,distance=12}
local Y=Vector3.yAxis
function Touch:drag(delta,short)
 local scale=math.pi/math.max(260,short)
 local s=Input.settings
 self.pending+=Vector2.new(delta.X*s.sensX,delta.Y*s.sensY)*scale
end
function Touch:clear()
 self.pending=Vector2.zero
end
function Touch:release()
 if self.cam and self.cam.Parent and self.cam.CameraType==Enum.CameraType.Scriptable then
  self.cam.CameraType=Enum.CameraType.Custom
 end
 self.cam=nil self.runner=nil self:clear()
end
function Touch:base(cam,m,dt)
 if self.runner~=m or self.cam~=cam then
  self.cam=cam self.runner=m
  local look=cam.CFrame.LookVector
  if math.abs(look.Y)>.96 or (cam.CFrame.Position-m.root.Position).Magnitude>45 then
   look=m.root.CFrame.LookVector
  end
  self.yaw=math.atan2(-look.X,-look.Z)
  self.pitch=math.clamp(math.asin(math.clamp(look.Y,-1,1)),-.8,-.14)
  self.distance=12 self.eye=1.28
 end
 if cam.CameraType~=Enum.CameraType.Scriptable then cam.CameraType=Enum.CameraType.Scriptable end
 local t=Input.settings.smooth
 local angle=self.pending*(t<=.001 and 1 or M.alpha(1/t,dt))
 self.pending-=angle
 self.yaw-=angle.X self.pitch=math.clamp(self.pitch-angle.Y,-1.21,.94)
 local orbit=CFrame.Angles(0,self.yaw,0)*CFrame.Angles(self.pitch,0,0)
 local desired=m.low and (m.f.state=="Roll" and .62 or -1.25) or 1.28
 self.eye+=(desired-self.eye)*M.alpha(m.low and 34 or 15,dt)
 local focus=m.root.Position+Y*self.eye
 if m.low and self.eye> -1.17 then
  local cap=workspace:Raycast(m.root.Position-Y*1.25,Y*(self.eye+1.68),m.q)
  if cap then self.eye=math.min(self.eye,cap.Distance-1.71) focus=m.root.Position+Y*self.eye end
 end
 local away=-orbit.LookVector
 local target=12.65
 local hit=workspace:Spherecast(focus,.46,away*target,m.q)
 if hit then target=math.max(.15,hit.Distance-.21) end
 self.distance=math.min(target,self.distance+(target-self.distance)*M.alpha(8,dt))
 cam.Focus=CFrame.new(focus)
 return CFrame.new(focus+away*self.distance)*orbit
end
return Touch
