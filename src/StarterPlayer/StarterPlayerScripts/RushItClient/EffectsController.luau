local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local Input=require(script.Parent.InputController)
local F={}
local function quality()
 return Input.mode=="Touch" and Input.settings.quality or 3
end
F.__index=F
local Y=Vector3.yAxis
local white=Color3.new(1,1,1)
local storage=Instance.new("Folder")
storage.Name="RushIt_LocalWind" storage.Parent=workspace
local rings,dust={},{}
local function part()
 local p=Instance.new("Part")
 p.Name="Wind" p.Anchored=true p.Size=Vector3.one*.1 p.CastShadow=false
 p.CanTouch=false p.CanQuery=false p.CanCollide=false p.Transparency=1
 p.Color=white p.Material=Enum.Material.SmoothPlastic p.Parent=storage
 return p
end
local function take(pool,limit,maker)
 local oldest=pool[1]
 for _,v in ipairs(pool) do
  if not v.active then return v end
  if v.age>oldest.age then oldest=v end
 end
 if #pool>=limit then return oldest end
 local n=maker() table.insert(pool,n) return n
end
local function makeRing()
 local r={p=part(),points={},arcs={},age=0}
 for i=1,4 do r.points[i]=Instance.new("Attachment",r.p) end
 for i=1,4 do
  local b=Instance.new("Beam")
  b.Attachment0=r.points[i] b.Attachment1=r.points[i%4+1]
  b.Segments=8 b.FaceCamera=true b.LightEmission=.35 b.LightInfluence=0
  b.Color=ColorSequence.new(white) b.Enabled=false b.Parent=r.p r.arcs[i]=b
 end
 return r
end
local function pulse(center,dir,radius)
 local r=take(rings,({4,8,14})[quality()],makeRing)
 r.age=0 r.active=true r.radius=radius
 r.p.CFrame=CFrame.lookAt(center,center+dir,math.abs(dir.Y)>.94 and Vector3.zAxis or Y)
end
local function puff(p,count,scale)
 local tier=quality()
 count=math.floor(count*(tier==1 and .25 or tier==2 and .58 or 1)+.25)
 for i=1,count do
  local d=take(dust,tier==1 and 16 or tier==2 and 38 or 70,function() return {p=part(),age=0} end)
  local angle=math.random()*math.pi*2
  local flat=Vector3.new(math.cos(angle),0,math.sin(angle))
  d.age=0 d.active=true d.life=.145+math.random()*.12 d.size=(.07+math.random()*.17)*scale
  d.start=p+flat*.28 d.v=(flat*(2+math.random()*6)+Y*(1+math.random()*4))*scale
 end
end
function F.update(dt)
 for _,r in ipairs(rings) do
  if not r.active then continue end
  r.age+=dt
  local u=math.min(1,r.age/.20)
  local size=.48+r.radius*(1-(1-u)^3)
  r.active=u<1
  local fade=NumberSequence.new(.31+.69*u)
  for i,b in ipairs(r.arcs) do
   local angle=(i-1)*math.pi*.5+u*.65
   local c,s=math.cos(angle),math.sin(angle)
   r.points[i].CFrame=CFrame.fromMatrix(Vector3.new(c,s,0)*size,Vector3.new(-s,c,0),Vector3.zAxis)
   b.CurveSize0=.55228*size b.CurveSize1=b.CurveSize0
   b.Width0=.135*(1-u) b.Width1=.026*(1-u) b.Transparency=fade b.Enabled=r.active
  end
 end
 for _,d in ipairs(dust) do
  if not d.active then continue end
  d.age+=dt
  local u=math.min(1,d.age/d.life)
  d.p.CFrame=CFrame.new(d.start+d.v*d.age-Y*(6*d.age^2))*CFrame.Angles(u*3,u*4,0)
  d.p.Transparency=.23+.77*u d.p.Size=Vector3.one*math.max(.012,d.size*(1-u))
  d.active=u<1
 end
end
function F.new(char)
 local self=setmetatable({trails={},root=char.HumanoidRootPart,timer=0},F)
 for i,name in ipairs({"Left Arm","Right Arm","Left Leg","Right Leg"}) do
  local limb=char[name]
  local a,b=Instance.new("Attachment"),Instance.new("Attachment")
  local side=i%2==0 and 1 or -1
  a.Position=Vector3.new(.33*side,-.93,.09) b.Position=Vector3.new(.31*side,-.72,.16)
  a.Parent=limb b.Parent=limb
  local tr=Instance.new("Trail")
  tr.Name="Slipstream" tr.Attachment0=a tr.Attachment1=b tr.Enabled=false
  tr.FaceCamera=true tr.LightEmission=.35 tr.MaxLength=4.1 tr.LightInfluence=0 tr.MinLength=.025
  tr.Color=ColorSequence.new(white)
  tr.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,i>2 and .71 or .39),NumberSequenceKeypoint.new(.58,.78),NumberSequenceKeypoint.new(1,1)})
  tr.WidthScale=NumberSequence.new({NumberSequenceKeypoint.new(0,i>2 and .32 or .62),NumberSequenceKeypoint.new(.56,.43),NumberSequenceKeypoint.new(1,0)})
  tr.Parent=limb self.trails[i]=tr
 end
 return self
end
function F:event(s,v,dir)
 local pos=self.root.Position
 local ground=pos-Y*(C.Rig.Foot-.12)
 if quality()==1 and (s=="Landing" or s=="Roll") then puff(ground,5,.76) return end
 if s=="AirDash" or s=="Dash" or s=="WallJump" or (s=="Jump" and v==1) then
  local f=M.dir(dir,self.root.CFrame.LookVector)
  pulse(pos-f*1.1,f,s=="AirDash" and 1.85 or 1.43)
  if s=="Dash" then puff(ground,4,.75) end
 elseif s=="Landing" or s=="Roll" then
  local k=math.clamp(v/75,.36,1.4)
  if v>C.Land.Mid then pulse(ground,Y,k*1.96) end
  puff(ground,math.floor(7*k),k)
 elseif s=="Slide" then puff(ground,4,.68) end
end
function F:clear()
 for _,tr in ipairs(self.trails) do tr.Enabled=false tr:Clear() end
 self.prev=nil self.timer=0
end
function F:step(dt,state,speed)
 local pos=self.root.Position
 if self.prev and (pos-self.prev).Magnitude>math.max(8,dt*150) then self:clear() end
 self.prev=pos
 local wall=state=="WallRunLeft" or state=="WallRunRight"
 local burst=state=="AirDash" or state=="WallJump" or state=="Dash"
 local level=quality()
 local fast=speed>33 and (state=="Sprint" or state=="Slide" or state=="Jump")
 for i,tr in ipairs(self.trails) do
  local on=(burst or wall or fast) and speed>16 and (i<=2 or (level==3 and burst))
  if on~=tr.Enabled then tr.Enabled=on end
  if on then
   tr.Lifetime=math.clamp(.029+speed*.00085+(burst and .016 or 0),.05,.10)
   tr.MaxLength=burst and 4.1 or (wall and 2.65 or 1.94)
  end
 end
 self.timer-=dt
 if self.timer>0 or speed<9 then return end
 if wall then
  local sign=state=="WallRunLeft" and -1 or 1
  puff(pos+self.root.CFrame.RightVector*sign*1.12-Y*1.48,2,.49)
 elseif state=="Slide" or state=="Roll" then
  puff(pos-Y*2.85,speed>29 and 3 or 2,.52)
 elseif state=="Sprint" and speed>28 then
  puff(pos-Y*2.86,2,.39)
 else return end
 self.timer=(state=="Sprint" and .19 or .08)*(level==1 and 2.2 or level==2 and 1.38 or 1)
end
function F:destroy()
 for _,t in ipairs(self.trails) do
  local a,b=t.Attachment0,t.Attachment1
  if a then a:Destroy() end if b then b:Destroy() end t:Destroy()
 end
end
return F
