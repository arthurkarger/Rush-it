local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt")
local C=require(R.Shared.Config)
local M=require(R.Shared.MovementMath)
local S=require(R.Shared.MovementStates)
local Mods=require(R.Shared.ModifierDefinitions)
local Input=require(script.Parent.InputController)
local P=require(script.Parent.SurfaceProbe)
local L=require(script.Parent.Locomotion)
local Wall=require(script.Parent.WallController)
local T=require(script.Parent.Traversal)
local SM=require(script.Parent.StateMachine)
local Controller={}
Controller.__index=Controller
local Y=Vector3.yAxis
function Controller:go(s,v,exit)
 return SM.change(self,s,v,exit)
end
function Controller:setLow(on)
 self.low=on
 if self.upper.CanCollide==on then self.upper.CanCollide=not on end
end
local function refill(m)
 m.jumps=0 m.runs=0 m.slides=0 m.recharged=false m.airReady=true m.jumped=false
 m.lastNormal=nil m.freeAt=0 m.wallRest=0 m.contact=nil
end
function Controller:reset()
 self.recent={} self.breakAction=false self.contact=nil self.dashDir=nil
 self.f={state="Idle",age=0,prev="Idle",variant=0}
 self.now=os.clock() self.vel=Vector3.zero self.vy=0 self.face=M.dir(M.flat(self.root.CFrame.LookVector),-Vector3.zAxis)
 self.grounded=false self.impact=0 self.airTime=0 self.combo=0 self.comboUntil=0
 self.dashCD=0 self.slideCD=0 self.climbCD=0 self.leave=0 self.coyote=0 self.boostEnd=0
 self.slideUntil=0 self.dashUntil=0 self.jumpUntil=0 self.rollUntil=0 self.approach=0 self.landEnd=0
 self.path=nil self.blocked=false self.impulse=nil self:setLow(false) refill(self)
end
function Controller.new(char,event)
 local m=setmetatable({char=char,root=char.HumanoidRootPart,upper=char.RushUpper,seq=0,event=event,list={}},Controller)
 m.q,m.o=M.filters(char)
 m:reset()
 return m
end
function Controller:control(kind,data)
 if kind=="Reset" then self.root.CFrame=data self:reset() self.root.AssemblyLinearVelocity=Vector3.zero
 elseif kind=="Modifiers" then self.list=data
 elseif kind=="Impulse" then self.impulse=(self.impulse or Vector3.zero)+data
 elseif kind=="Interrupt" then self.breakAction=true end
end
local function settle(m)
 if m.low and m.clear then m:setLow(false) end
 m:go(m.grounded and S.gait(m) or "Fall",m.low and m.grounded and 1 or 0,true)
end
local function expire(m)
 local f=m.f
 local duration=f.state=="Landing" and m.landEnd or S.list[f.state].time
 if not duration or f.age<duration or S.climb[f.state] then return end
 if S.wall[f.state] then Wall.release(m) end
 settle(m)
end
local function process(m,dt)
 local f=m.f
 if m.mods.lock>=0 then
  m.path=nil m:go("Stunned",m.mods.knock and 1 or 0,true)
  m.vel*=math.exp(-(m.grounded and 8 or .8)*dt)
  return
 elseif f.state=="Stunned" or m.breakAction or m.mods.blocked[f.state] then
  settle(m) m.path=nil m.breakAction=false
 end
 if m.path then
  if not T.drive(m,dt) then return end
  if m.grounded then refill(m) end
 end
 expire(m)
 if m.low and f.state~="Slide" and f.state~="Roll" and m.clear then m:setLow(false) end
 if m.grounded then
  if S.wall[f.state] or f.state=="AirDash" or f.state=="WallJump" or f.state=="Jump" or f.state=="Fall" then
   settle(m)
  end
  if f.state=="Roll" then L.glide(m,dt,true) return end
  -- O salto contextual tem preferência. Os outros pedidos conservam seus próprios prazos.
  if T.try(m) then T.drive(m,dt) return end
  if L.jump(m,f.state=="Slide") then return end
  if L.slide(m) or f.state=="Slide" then
   L.glide(m,dt,false)
   if m.vel.Magnitude<C.Slide.Exit then settle(m) end
   return
  end
  if L.dash(m) then return end
  if f.state=="Dash" then L.burst(m,dt) return end
  L.steer(m,dt,false)
  if f.state~="Landing" then
   m:go(S.gait(m),m.low and 1 or 0)
  end
 else
  if S.list[f.state].kind=="ground" then m:go("Fall",0,true) end
  if T.try(m) then T.drive(m,dt) return end
  if Wall.jump(m) or L.jump(m,false) then return end
  local wasWall=S.wall[f.state]
  if L.dash(m) then if wasWall then Wall.release(m) end return end
  if f.state~="WallJump" and (f.state~="AirDash" or f.age>=C.Dash.Connect) then Wall.enter(m) end
  if S.wall[f.state] then Wall.drive(m,dt)
  elseif f.state=="AirDash" then L.burst(m,dt)
  else
   if f.state=="Jump" and m.vy<0 then m:go("Fall") end
   if f.state~="WallJump" then L.steer(m,dt,true) end
  end
 end
end
function Controller:step(delta)
 if delta<=0 or not self.root.Parent then return end
 local dt=math.min(delta,.1)
 local m=self
 m.now=os.clock() m.pos=m.root.Position m.f.age+=dt
 local live=m.root.AssemblyLinearVelocity
 local old=m.f.state
 if not (S.wall[old] or old=="AirDash" or m.path) then m.vy=math.max(-C.Jump.Terminal,live.Y) end
 if m.activeList~=m.list or next(m.list) then
  m.mods=Mods.resolve(m.list,workspace:GetServerTimeNow())
  m.activeList=m.list
 end
 if m.epoch~=Input.epoch then
  m.epoch=Input.epoch m.jumpUntil=0 m.slideUntil=0 m.rollUntil=0 m.dashUntil=0
 end
 local w,s,p,pitch,forward=Input:read()
 m.cameraForward=forward
 m.wish=w m.sprint=s m.pitch=pitch
 if p.jump then m.jumpUntil=p.jump+C.Jump.Buffer end
 if p.slide then m.slideUntil=p.slide+C.Input.SlideBuffer m.rollUntil=p.slide+C.Land.Window end
 if p.dash then m.dashUntil=p.dash+C.Input.DashBuffer end
 if m.now>m.comboUntil then m.combo=0 end
 local wasGround=m.grounded
 m.floor=nil
 local rise=0
 if not m.path and m.now>=m.leave then m.floor,rise=P.ground(m) end
 m.grounded=m.floor~=nil
 m.clear=not m.low or P.head(m)
 if m.grounded then
  refill(m) m.coyote=m.now+C.Jump.Coyote
  if not wasGround then m.impact=math.max(m.impact,-live.Y) L.land(m) end
  m.vy=math.clamp((rise or 0)-2,-35,35)
 else
  m.airTime+=dt
  if not m.path then m.impact=math.max(0,-m.vy) end
 end
 if m.blocked and (old=="Dash" or old=="AirDash" or S.wall[old]) then
  if S.wall[old] then Wall.release(m) end
  settle(m)
 end
 m.blocked=false
 Wall.probe(m)
 process(m,dt)
 if m.impulse then
  m.vel+=M.flat(m.impulse) m.vy+=m.impulse.Y m.boostEnd=m.now+.35
  if m.impulse.Y>0 then m.leave=m.now+.11 m.grounded=false end
  m.impulse=nil
 end
 local cap=C.Run.Limit
 if m.path or m.now<m.boostEnd then cap=C.Run.Boost
 elseif m.vel.Magnitude>cap then
  cap=math.clamp(live.Magnitude>0 and M.flat(live).Magnitude-C.Run.Release*dt or cap,cap,C.Run.Boost)
 end
 m.vel=M.limit(m.vel,cap) m.vy=math.clamp(m.vy,-C.Jump.Terminal,C.Run.Boost)
 m.approach=m.vel.Magnitude
 local wanted=m.path and m.path.dir or (m.f.state=="WallSlide" and -m.wallNormal or M.dir(m.vel,m.face))
 m.face=M.turn(m.face,wanted,23,dt)
 m.root.RushUpright.CFrame=CFrame.lookAt(Vector3.zero,m.face)
 local v=P.sweep(m,m.vel+Y*m.vy,delta)
 m.vel=M.flat(v) m.vy=v.Y
 if not m.grounded and not m.path then
  local gravity=(S.wall[m.f.state] and C.Wall.Gravity or m.f.state=="AirDash" and C.Dash.AirGravity or 1)
  m.impact=math.clamp(workspace.Gravity*gravity*dt-v.Y,0,C.Jump.Terminal)
 end
 m:setLow(m.low)
 m.root.AssemblyLinearVelocity=v
end
return Controller
