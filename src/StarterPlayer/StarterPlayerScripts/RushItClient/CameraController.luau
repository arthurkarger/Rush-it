local RS=game:GetService("RunService")
local UIS=game:GetService("UserInputService")
local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local B=C.Camera
local Input=require(script.Parent.InputController)
local Touch=require(script.Parent.TouchCamera)
local Cam={fov=B.Base,roll=0,kick=0,lag=0,prev=0,dip=0,settings={Shake=B.Shake,Bank=B.Bank,FovScale=B.FovScale,Lines=B.Lines}}
function Cam:event(s,v)
 if s=="AirDash" or s=="Dash" then self.kick=.155
 elseif s=="Landing" or s=="Roll" then self.dip=math.clamp((v-C.Land.Mid)*.0042,0,.29)*(s=="Roll" and .46 or 1) end
end
function Cam:attach(m)
 self.m=m self.fov=B.Base self.pull=0 self.kick=0 self.dip=0 self.prev=0 self.roll=0 self.lag=0
 local cam=workspace.CurrentCamera
 if cam then cam.CameraSubject=m.char.Humanoid cam.CameraType=Enum.CameraType.Custom end
end
function Cam:bind(ui)
 local function restore()
  if Touch.cam and (Input.mode~="Touch" or not self.m) then Touch:release() end
  local cam=workspace.CurrentCamera
  if cam and cam==self.last and cam.CFrame==self.modified then cam.CFrame=self.base end
 end
 UIS.MouseDeltaSensitivity=B.Sensitivity
 RS:BindToRenderStep("RushItRemoveOffset",Enum.RenderPriority.Camera.Value-1,restore)
 RS:BindToRenderStep("RushItFollow",Enum.RenderPriority.Camera.Value+1,function(dt)
  local cam=workspace.CurrentCamera
  local m=self.m
  local touch=Input.mode=="Touch"
  if not cam or not m or not m.root.Parent or (not touch and cam.CameraType==Enum.CameraType.Scriptable) then
   if cam then cam.FieldOfView=B.Base end
   ui:wind(0,dt) return
  end
  if cam.CameraSubject~=m.char.Humanoid then cam.CameraSubject=m.char.Humanoid end
  local base=touch and Touch:base(cam,m,dt) or cam.CFrame
  local prefs=Input.settings
  local speed=M.flat(m.root.AssemblyLinearVelocity).Magnitude
  local s=m.f.state
  local factor=math.clamp((speed-C.Run.Walk)/(C.Run.Sprint-C.Run.Walk),0,1)
  local fast=math.clamp((speed-C.Run.Sprint)/(C.Run.Limit-C.Run.Sprint),0,1)
  local target=B.Base+M.ease(factor)*(B.Sprint-B.Base)+M.ease(fast)*(B.Fast-B.Sprint)
  if s=="Dash" or s=="AirDash" then target=B.Dash end
  self.fov+=(B.Base+(target-B.Base)*(touch and prefs.fov or self.settings.FovScale)-self.fov)*M.alpha(9.4,dt)
  cam.FieldOfView=self.fov
  local tilt=s=="WallRunLeft" and B.Tilt or (s=="WallRunRight" and -B.Tilt or 0)
  self.roll+=(tilt*(touch and prefs.tilt or self.settings.Bank)-self.roll)*M.alpha(10.5,dt)
  self.lag=math.clamp(self.lag*math.exp(-8*dt)+(speed-self.prev)*.007,-.07,.24)
  self.prev=speed
  self.kick*=math.exp(-12*dt) self.dip*=math.exp(-10*dt)
  local shake=touch and prefs.shake or self.settings.Shake
  local scale=touch and prefs.fov or self.settings.FovScale
  local goal=B.Pull*(.56*factor+.44*fast)*scale
  self.pull+=(goal-self.pull)*M.alpha(7,dt)
  local offset=base:VectorToWorldSpace(Vector3.new(0,(self.kick*.31-self.dip)*shake,self.pull+(self.lag+self.kick)*shake))
  -- A câmera padrão já resolveu a oclusão. Varre apenas o deslocamento extra.
  if offset.Magnitude>.001 then
   local hit=workspace:Spherecast(base.Position,.46,offset,m.q)
   if hit then offset=offset.Unit*math.max(0,hit.Distance-.17) end
  end
  self.base=base self.last=cam
  cam.CFrame=(base+offset)*CFrame.Angles(math.rad((self.kick-self.dip)*2*shake),0,math.rad(self.roll))
  self.modified=cam.CFrame
  ui:wind(math.clamp((speed-31)/30,0,1)*(touch and prefs.lines or self.settings.Lines),dt)
 end)
end
return Cam
