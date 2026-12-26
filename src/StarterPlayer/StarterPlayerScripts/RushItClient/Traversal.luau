local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local P=require(script.Parent.SurfaceProbe)
local T={}
local Y=Vector3.yAxis
local B=C.Rig
local A=C.Climb
local function down(m,p,len)
 local r=workspace:Raycast(p,-Y*len,m.q)
 if r and r.Normal.Y>.84 then return r end
end
function T.try(m)
 if m.low or m.jumpUntil<m.now or m.now<m.climbCD then return end
 local vault=m.grounded
 local speed=m.vel.Magnitude
 if vault and math.max(speed,m.approach)<A.Min then return end
 local dir=M.dir(m.wish,M.dir(m.vel,m.face))
 if vault and speed>2 and dir:Dot(m.vel.Unit)<.53 then return end
 local foot=m.pos-Y*B.Foot
 local reach=vault and A.Reach or 3.25
 local maxH=vault and A.Vault or A.Mantle
 local front=workspace:Raycast(foot+Y*.78,dir*reach,m.q)
 if not M.wall(front) or front.Normal:Dot(dir)>-.76 then return end
 local dist=front.Distance
 local high=foot+Y*(maxH+.22)
 if workspace:Raycast(high,dir*(dist+.43),m.q) then return end
 local top=down(m,high+dir*(dist+.41),maxH+.2)
 if not top or top.Instance~=front.Instance then return end
 local h=top.Position.Y-foot.Y
 if h<.88 or h>maxH or (not vault and h<1.43) then return end
 local dst
 if vault then
  local beyond
  for i=1,10 do
   local depth=math.min(i*.47,A.Depth)
   local r=workspace:Raycast(foot+Y*(h+.26)+dir*(dist+depth),-Y*.56,m.q)
   if not r then beyond=dist+depth break end
  end
  if not beyond then return end
  local exit=foot+dir*(beyond+1.36)+Y*(h+.5)
  dst=down(m,exit,h+2.65)
  if not dst or dst.Position.Y-foot.Y>h-.42 then return end
 else
  dst=down(m,high+dir*(dist+1.53),maxH+.3)
  if not dst or math.abs(dst.Position.Y-top.Position.Y)>.25 then return end
 end
 local finish=dst.Position+Y*.06
 local a=foot+Y*(h+.28)
 local b=Vector3.new(finish.X,a.Y,finish.Z)
 if not P.volume(m,a) or not P.volume(m,b) or not P.volume(m,finish) then return end
 if not P.clear(m,foot,a) or not P.clear(m,a,b) or not P.clear(m,b,finish) then return end
 local length=(a-foot).Magnitude+(b-a).Magnitude+(finish-b).Magnitude
 local time=vault and math.clamp(length/48,.28,.4) or A.Time
 if length/time>55 or not m:go(vault and "Vault" or "Mantle") then return end
 m.path={foot,a,b,finish,len=length,time=time,dir=dir,speed=math.clamp(math.max(speed,m.approach)*(vault and .94 or .68),vault and 19 or 10,C.Run.Limit)}
 m.jumpUntil=0 m.coyote=0 m.grounded=false m.jumped=true m.impact=0 m.climbCD=m.now+time+.14
 return true
end
function T.drive(m,dt)
 local path=m.path
 local t=math.min(1,(m.f.age+dt)/path.time)
 local s=path.len*t
 local target=path[4]
 for i=1,3 do
  local delta=path[i+1]-path[i]
  if delta.Magnitude>.001 and s<=delta.Magnitude then target=path[i]+delta.Unit*s break end
  s-=delta.Magnitude
 end
 local d=target+Y*B.Foot-m.pos
 if m.f.age>=path.time+.08 or (m.f.age>=path.time and d.Magnitude<.55) or d.Magnitude>math.max(5,dt*85) then
  m.vel=path.dir*path.speed m.vy=0 m.path=nil m:go("Fall",0,true)
  m.airTime=0 m.impact=0 return
 end
 local v=M.limit(d/math.max(dt,1/240),C.Run.Boost)
 m.vel=M.flat(v) m.vy=v.Y+workspace.Gravity*dt*.52
end
return T
