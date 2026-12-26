local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local S=require(R.MovementStates)
local P=require(script.Parent.SurfaceProbe)
local T={}
local Y=Vector3.yAxis
local B=C.Rig
local A=C.Climb
local function down(m,p,len)
 local r=workspace:Raycast(p,-Y*len,m.q)
 if r and r.Normal.Y>.84 then return r end
end
local function detect(m,foot,aim,speed,vault)
 local reach=vault and A.Reach or A.MantleReach
 local maxH=vault and A.Vault or A.Mantle
 local front=workspace:Raycast(foot+Y*.78,aim*reach,m.q)
 if not M.wall(front) or front.Normal:Dot(aim)>-.67 then return end
 -- Um pequeno ajuste normal evita raspar a quina ao chegar em diagonal.
 local dir=M.dir(aim:Lerp(-M.flat(front.Normal),.2),aim)
 local dist=front.Distance*front.Normal:Dot(aim)/front.Normal:Dot(dir)
 local high=foot+Y*(maxH+.22)
 if workspace:Raycast(high,dir*(dist+.4),m.q) then return end
 local top=down(m,high+dir*(dist+.37),maxH+.2)
 if not top or top.Instance~=front.Instance then return end
 local h=top.Position.Y-foot.Y
 if h<.88 or h>maxH or (not vault and h<1.22) then return end
 local exit,finish,dst
 if vault then
  local edge
  for i=1,12 do
   local depth=math.min(i*.4,A.Depth)
   local r=workspace:Raycast(foot+Y*(h+.26)+dir*(dist+depth),-Y*.56,m.q)
   if not r then edge=dist+depth break end
  end
  if not edge then return end
  exit=edge+A.Radius
  finish=exit+math.clamp(.048*speed,.83,2.2)
  dst=down(m,foot+dir*finish+Y*(h+.5),h+2.65)
  if not dst or dst.Position.Y-foot.Y>h-.42 then return end
 else
  exit=dist+A.Radius
  finish=exit+.45
  dst=down(m,high+dir*finish,maxH+.3)
  if not dst or math.abs(dst.Position.Y-top.Position.Y)>.25 then return end
 end
 local dest=dst.Position+Y*.055
 local start=math.max(0,dist-A.Radius)
 local apex=h+A.Clearance
 local a=foot+Y*(apex+.15)
 local b=a+dir*finish
 if not P.volume(m,a) or not P.volume(m,b) or not P.volume(m,dest) then return end
 if not P.clear(m,foot,a) or not P.clear(m,a,b) or not P.clear(m,b,dest) then return end
 -- Três trechos de uma curva contínua. A sola fica acima da caixa em toda a travessia.
 local rise=math.max(apex*1.65,start,1.9)
 local middle=exit-start
 local drop=math.max((b-dest).Magnitude*1.65,finish-exit,1)
 local length=rise+middle+drop
 local time=vault and math.clamp(length/math.clamp(speed+17,39,55),A.MinTime,A.MaxTime) or .34+.16*h/A.Mantle
 if length/time>A.MaxDrive then return end
 if not m:go(vault and "Vault" or "Mantle",math.floor(h*10+.5)) then return end
 m.path={from=foot,dir=dir,rise=rise/length,fall=1-drop/length,top=apex,first=start,last=exit,
  length=finish,dy=dest.Y-foot.Y,time=time,speed=math.clamp(speed*(vault and A.Retain or A.Grip),vault and A.Min or 9,C.Run.Limit)}
 m.jumpUntil=0 m.coyote=0 m.grounded=false m.jumped=true m.impact=0 m.climbCD=m.now+time+.1
 return true
end
function T.try(m)
 if m.low or m.jumpUntil<m.now or m.now<m.climbCD or m.wish.Magnitude<.2 then return end
 local vault=m.grounded
 local speed=math.max(m.vel.Magnitude,m.approach)
 if vault and speed<A.Min then return end
 local dir=m.wish.Unit
 if vault and m.vel.Magnitude>2 and dir:Dot(m.vel.Unit)<.54 then return end
 local foot=m.pos-Y*B.Foot
 return detect(m,foot,dir,speed,vault)
end
local function point(p,t)
 local x,y
 if t<p.rise then
  local u=t/p.rise
  x=p.first*u y=p.top*u*(1.68-.68*u)
 elseif t<p.fall then
  local u=(t-p.rise)/(p.fall-p.rise)
  x=p.first+(p.last-p.first)*u y=p.top+.14*math.sin(math.pi*u)
 else
  local u=(t-p.fall)/(1-p.fall)
  x=p.last+(p.length-p.last)*u y=p.top+(p.dy-p.top)*u*(.36+.64*u)
 end
 return p.from+p.dir*x+Y*(y+B.Foot)
end
function T.drive(m,dt)
 local path=m.path
 local t=math.min(1,(m.f.age+dt)/path.time)
 local d=point(path,t)-m.pos
 if t==1 and m.f.age<path.time then
  -- Completa a fração restante deste passo já na direção de saída.
  local extra=math.min(.44,math.max(0,m.f.age+dt-path.time)*path.speed)
  d+=path.dir*extra
 end
 if m.f.age>=path.time and d.Magnitude<.57 then
  m.path=nil m.vel=path.dir*path.speed m.vy=0
  m.floor=P.ground(m) m.grounded=m.floor~=nil
  m.airTime=0 m.impact=0
  if m.grounded then m.jumped=false m.coyote=m.now+C.Jump.Coyote m.airReady=true end
  m:go(m.grounded and S.gait(m) or "Fall",0,true)
  return true
 elseif m.f.age>=path.time+.09 or d.Magnitude>math.max(4.5,dt*85) then
  m.path=nil m:go("Fall",0,true) m.vy=math.min(m.vy,0)
  return false
 end
 local v=M.limit(d/math.max(dt,1/240),A.MaxDrive)
 m.vel=M.flat(v) m.vy=v.Y+workspace.Gravity*dt*.52
 return false
end
return T
