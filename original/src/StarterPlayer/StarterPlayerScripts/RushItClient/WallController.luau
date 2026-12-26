local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local S=require(R.MovementStates)
local W=C.Wall
local Wall={}
local function reach(m,dir)
 local hit=workspace:Raycast(m.pos,dir*W.Reach,m.q)
 if M.wall(hit) then
  local n=M.dir(M.flat(hit.Normal))
  local gap=(m.pos-hit.Position):Dot(n)
  if gap>0 and gap<=W.Reach then return {n=n,d=gap,id=hit.Instance} end
 end
end
local function allowed(m,p)
 return p and m.now>=m.freeAt and (not m.lastNormal or m.lastNormal:Dot(p.n)<.8)
end
function Wall.probe(m)
 m.contact=nil m.side=0 m.canRun=false
 if m.grounded or m.low or m.now<m.freeAt then return end
 if S.wall[m.f.state] then
  local p=reach(m,-m.wallNormal)
  if p and p.n:Dot(m.wallNormal)>.91 and m.wish:Dot(p.n)<.53 then
   m.contact=p m.side=m.wallSide
  end
  return
 end
 local dir=M.dir(m.vel,M.dir(m.wish,m.face))
 local right=dir:Cross(Vector3.yAxis)
 local best=-math.huge
 for i=1,3 do
  local side=i==1 and -1 or (i==2 and 1 or 0)
  local p=reach(m,side==0 and M.dir(m.wish,dir) or right*side)
  if allowed(m,p) and m.wish:Dot(p.n)<.53 then
   local tangent=Vector3.yAxis:Cross(p.n)
   local run=side~=0 and math.abs(dir:Dot(tangent))>.7 and m.vel.Magnitude>=W.Min
    and m.wish:Dot(dir)>.34 and math.abs(m.wish:Dot(tangent))>.27 and m.runs<W.Runs
   local score=(run and 6 or 0)-p.d-m.wish:Dot(p.n)*.4
   if score>best then best=score m.contact=p m.side=side m.canRun=run end
  end
 end
end
function Wall.release(m)
 m.lastNormal=m.wallNormal m.freeAt=m.now+W.Detach
 m.contact=nil
end
function Wall.enter(m)
 local p=m.contact
 if not p or S.wall[m.f.state] or m.now<m.wallRest then return end
 local run=m.canRun
 if not run and (m.vy>0 or m.wish:Dot(p.n)>-.18 or m.slides>=W.Runs) then return end
 local t=Vector3.yAxis:Cross(p.n)
 if m.vel:Dot(t)<0 then t=-t end
 if run and workspace:Raycast(m.pos,t*2.5,m.q) then return end
 if m:go(run and (m.side<0 and "WallRunLeft" or "WallRunRight") or "WallSlide") then
  m.wallNormal=p.n m.wallSide=m.side m.tangent=t
  if run then
   m.runs+=1 m.wallSpeed=math.clamp(m.vel:Dot(t),W.Slow,W.Fast)
   m.vy=math.clamp(m.vy,-2,9)
  else m.slides+=1 m.vy=math.max(m.vy,-W.Drop) end
  m.impact=0 m.coyote=0
 end
end
function Wall.jump(m)
 if not m.contact or m.jumpUntil<m.now or m.jumps>=W.Jumps or m.now<m.wallRest then return end
 local p=m.contact
 local run=S.wall[m.f.state] and m.f.state~="WallSlide"
 local refresh=run and m.f.age>=W.Recharge and not m.recharged
 local side=m.side~=0 and m.side or 1
 if not m:go("WallJump",side) then return end
 if refresh then m.airReady=true m.recharged=true end
 m.jumps+=1 m.jumpUntil=0 m.jumped=true m.coyote=0
 m.wallNormal=p.n m.wallRest=m.now+W.Rest
 local along=m.vel-p.n*m.vel:Dot(p.n)
 m.vel=M.limit(along*.82+p.n*W.Out+M.reject(m.wish,p.n)*6,C.Run.Limit)
 m.vy=W.Up m.impact=0 m.leave=m.now+.09
 Wall.release(m)
 return true
end
function Wall.drive(m,dt)
 local p=m.contact
 local run=m.f.state~="WallSlide"
 if not p or (run and (m.wish:Dot(m.tangent)<.16 or m.wallSpeed<W.Min or workspace:Raycast(m.pos,m.tangent*1.7,m.q))) then
  Wall.release(m) m:go("Fall",0,true) return
 end
 local t=Vector3.yAxis:Cross(p.n)
 if t:Dot(m.tangent)<0 then t=-t end
 m.tangent=t
 local pull=math.clamp((W.Gap-p.d)*15,-8,7)
 if run then
  m.wallSpeed-=2.8*dt
  m.vel=t*m.wallSpeed+p.n*pull
  m.vy=math.max(-23,m.vy-workspace.Gravity*W.Gravity*dt)
 else
  m.vel=t*m.wish:Dot(t)*7+p.n*pull
  m.vy=math.max(-W.Drop,m.vy-workspace.Gravity*.28*dt)
 end
 m.impact=math.max(0,-m.vy)
end
return Wall
