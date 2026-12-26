local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local S=require(R.MovementStates)
local W=C.Wall
local Y=Vector3.yAxis
local Wall={}
local function reach(m,origin,dir,len)
 local hit=workspace:Raycast(origin,dir*len,m.q)
 if not M.wall(hit) then return end
 local n=M.dir(M.flat(hit.Normal))
 local gap=(m.pos-hit.Position):Dot(n)
 if gap>.45 and gap<=W.Reach then return {n=n,d=gap,id=hit.Instance} end
end
local function along(n,dir)
 local t=Y:Cross(n)
 return t:Dot(dir)<0 and -t or t
end
local function continuous(m,p,t)
 local r=workspace:Raycast(m.pos+t*W.Lead+Y*.52,-p.n*(W.Reach+.12),m.q)
 return M.wall(r) and r.Normal:Dot(p.n)>.85
end
local function free(m,t)
 local r=workspace:Raycast(m.pos,t*(C.Rig.Width*.55+math.max(1,m.vel.Magnitude*.04)),m.q)
 return not r or r.Normal:Dot(t)>-.45
end
function Wall.probe(m)
 m.contact=nil m.side=0 m.canRun=false
 if m.grounded or m.low or m.path or m.now<m.freeAt then return end
 if S.wall[m.f.state] then
  local p=reach(m,m.pos,-m.wallNormal,W.Reach)
  if not p and m.now-m.lastGrip<=W.Seam then
   p=reach(m,m.pos+m.tangent*.46,-m.wallNormal,W.Reach)
  elseif p then m.lastGrip=m.now end
  if p and p.n:Dot(m.wallNormal)>.84 then
   m.contact=p m.side=m.wallSide
  end
  return
 end
 local dir=M.dir(m.vel,M.dir(m.wish,m.face))
 local right=dir:Cross(Y)
 local best=-math.huge
 for i=1,3 do
  local side=i==1 and -1 or (i==2 and 1 or 0)
  local p=reach(m,m.pos,side==0 and M.dir(m.wish,dir) or right*side,side==0 and W.Reach or W.Reach*1.52)
  if not p or (m.lastNormal and m.lastNormal:Dot(p.n)>.8) then continue end
  local t=along(p.n,dir)
  local intent=m.wish:Dot(t)
  local run=side~=0 and dir:Dot(t)>W.MinAlong and m.vel.Magnitude>=W.Min and m.wish:Dot(p.n)<W.ExitDot
   and intent>.27 and m.runs<W.Runs and continuous(m,p,t) and free(m,t)
  local score=(run and 6 or 0)-p.d-m.wish:Dot(p.n)*.4
  if score>best then best=score m.contact=p m.side=side m.canRun=run end
 end
end
function Wall.release(m)
 m.lastNormal=m.wallNormal m.freeAt=m.now+W.Detach
 m.contact=nil
end
function Wall.enter(m)
 local p=m.contact
 if not p or S.wall[m.f.state] then return end
 local run=m.canRun
 if not run and (m.f.state=="AirDash" or m.vy>0 or m.wish:Dot(p.n)>-.18 or m.slides>=W.Runs) then return end
 local t=along(p.n,m.vel)
 if m:go(run and (m.side<0 and "WallRunLeft" or "WallRunRight") or "WallSlide") then
  m.wallNormal=p.n m.wallSide=m.side m.tangent=t m.lastGrip=m.now
  if run then
   m.runs+=1
   m.wallSpeed=math.clamp(m.vel:Dot(t)*.72+m.vel.Magnitude*.28,W.Slow,W.Fast)
   m.vy=math.clamp(m.vy,-5,12)
  else m.slides+=1 m.vy=math.max(m.vy,-W.Drop) end
  m.impact=0 m.coyote=0
 end
end
function Wall.jump(m)
 if not m.contact or m.jumpUntil<m.now or m.jumps>=W.Jumps or m.now<m.wallRest then return end
 local p=m.contact
 local run=S.wall[m.f.state] and m.f.state~="WallSlide"
 local refresh=run and m.f.age>=W.Recharge and not m.recharged
 local side=m.side~=0 and m.side or (p.n:Dot(m.face:Cross(Y))>0 and -1 or 1)
 if not m:go("WallJump",side) then return end
 if refresh then m.airReady=true m.recharged=true end
 m.jumps+=1 m.jumpUntil=0 m.jumped=true m.coyote=0
 m.wallNormal=p.n m.wallRest=m.now+W.Rest
 local tangent=m.vel-p.n*m.vel:Dot(p.n)
 local aim=M.reject(m.wish,p.n)*W.Aim
 m.vel=M.limit(tangent*W.Retain+p.n*W.Out+aim,C.Run.Limit)
 m.vy=W.Up m.impact=0 m.leave=m.now+.09
 Wall.release(m)
 return true
end
function Wall.drive(m,dt)
 local p=m.contact
 local run=m.f.state~="WallSlide"
 if not p or m.wish:Dot(p.n)>W.ExitDot or (run and (m.wish:Dot(m.tangent)<.12 or m.wallSpeed<W.Min or not free(m,m.tangent))) then
  if p then m.vel=M.reject(m.vel,p.n) end
  Wall.release(m) m:go("Fall",0,true) return
 end
 local n=M.dir(m.wallNormal:Lerp(p.n,M.alpha(28,dt)),p.n)
 local t=along(n,m.tangent)
 m.wallNormal=n m.tangent=t
 local pull=math.clamp((W.Gap-p.d)*M.alpha(W.Grip,dt)/dt,-W.Pull,W.Pull)
 if run then
  m.wallSpeed=math.min(W.Fast,m.wallSpeed-(W.Loss+4*(1-m.wish:Dot(t)))*dt)
  m.vel=t*m.wallSpeed+n*pull
  m.vy=math.max(-23,m.vy-workspace.Gravity*W.Gravity*dt)
 else
  m.vel=t*m.wish:Dot(t)*7+n*pull
  m.vy=math.max(-W.Drop,m.vy-workspace.Gravity*.28*dt)
 end
end
return Wall
