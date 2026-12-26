local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local S=require(R.MovementStates)
local M=require(R.MovementMath)
local L={}
function L.steer(m,dt,air)
 local r=C.Run
 local speed=m.vel.Magnitude
 local dir=M.dir(m.vel,m.face)
 local w=m.wish
 local sprint=m.sprint and not m.mods.blocked.Sprint
 local factor=m.mods.speed
 if m.low then factor*=.43 sprint=false end
 if w.Magnitude>.05 and not m.mods.blocked.Walk then
  local aim=w.Unit
  local dot=math.clamp(dir:Dot(aim),-1,1)
  if speed<2 then dir=aim dot=1 end
  local target=(sprint and r.Sprint or r.Walk)*factor*w.Magnitude
  if dot<-.72 then
   -- Frenagem vetorial: atravessa zero sem escolher um lado arbitrário para o giro.
   m.vel+=M.limit(aim*target-m.vel,(air and r.AirAccel or r.Reverse)*dt)
   return
  end
  speed*=math.exp(-math.max(0,.87-dot)*(air and .77 or r.Corner)*dt)
  dir=M.turn(dir,aim,air and r.AirTurn or r.Turn,dt)
  local accel=air and r.AirAccel or (sprint and speed>=r.Start*factor and r.Build or r.Accel)
  local drag=air and r.AirDrag or (sprint and r.Coast or r.Brake*.56)
  if speed>target then speed=math.max(target,speed-drag*dt)
  else speed=math.min(target,speed+accel*dt*factor*(.4+.6*w.Magnitude)) end
  if not air and m.floor then speed=math.max(0,speed+dir:Dot(m.floor.Normal)*r.Slope*dt) end
 else speed=math.max(0,speed-(air and r.AirDrag or r.Brake)*dt) end
 m.vel=dir*speed
end
function L.jump(m,slide)
 if m.low and not m.clear then return end
 if m.jumpUntil<m.now or m.jumped or m.now>m.coyote then return end
 if not m:go("Jump",slide and 1 or 0) then return end
 m.jumpUntil=0 m.jumped=true m.grounded=false m.coyote=0
 m.vy=C.Jump.Up
 if slide then
  local lift=math.clamp((m.vel.Magnitude-C.Slide.Min)*C.Jump.Transfer,0,C.Jump.SlideBonus)
  m.vy+=lift m.vel-=M.dir(m.vel)*lift*.45
 end
 if m.low then m:setLow(false) end
 m.floor=nil m.leave=m.now+.085
 return true
end
function L.slide(m)
 if m.slideUntil<m.now or m.now<m.slideCD or m.vel.Magnitude<C.Slide.Min or m.low then return end
 if m:go("Slide") then
  m.slideUntil=0 m.rollUntil=0 m.slideCD=m.now+C.Slide.Cool m:setLow(true)
  local push=math.clamp(C.Run.Limit-m.vel.Magnitude,0,C.Slide.Push)
  m.vel+=M.dir(m.vel)*push
  return true
 end
end
function L.glide(m,dt,roll)
 local r=C.Slide
 local d=M.dir(m.vel,m.face)
 if m.wish.Magnitude>.1 then d=M.turn(d,m.wish.Unit,roll and 3.1 or r.Turn,dt) end
 local loss=roll and C.Land.RollFriction or r.Friction*(.49+1.04*m.f.age/r.Time)
 local slope=m.floor and d:Dot(m.floor.Normal)*(roll and C.Run.Slope or r.Slope) or 0
 m.vel=d*math.max(0,m.vel.Magnitude+(slope-loss)*dt)
end
function L.dash(m)
 if m.dashUntil<m.now or m.low then return end
 local air=not m.grounded
 if (air and not m.airReady) or (not air and m.now<m.dashCD) then return end
 local dir=m.wish.Magnitude>.05 and m.wish.Unit or m.cameraForward or m.face
 m.dashDir=dir
 if m:go(air and "AirDash" or "Dash") then
  local r=C.Dash
  m.dashUntil=0
  local keep=math.max(0,m.vel:Dot(dir))
  m.peak=math.min(C.Run.Boost,math.max(keep,(air and r.AirSpeed or r.Speed)*math.min(1,m.mods.speed)+r.Carry*math.max(0,keep-C.Run.Start)))
  m.exitSpeed=math.min(m.peak,math.max(math.min(keep,C.Run.Limit),air and r.AirExit or r.Exit))
  m.vel=dir*m.peak
  if air then
   m.airReady=false m.coyote=0 m.impact=0
   m.vy=r.Lift+math.clamp(m.pitch*13,-11,8)+math.clamp(m.vy*.08,-4,4)
  else m.dashCD=m.now+r.Cool end
  m.boostEnd=m.now+(air and r.AirTime or r.Time)
  return true
 end
end
function L.burst(m,dt)
 local r=C.Dash
 local air=m.f.state=="AirDash"
 local u=m.f.age/(air and r.AirTime or r.Time)
 local speed=m.peak+(m.exitSpeed-m.peak)*M.ease((u-r.Fade)/(1-r.Fade))
 m.vel=m.dashDir*speed
 if air then m.vy-=workspace.Gravity*r.AirGravity*dt end
end
function L.land(m)
 local l=C.Land
 local impact=math.clamp(math.floor(m.impact+.5),0,160)
 if impact>=l.RollMin and m.rollUntil>=m.now and m.clear and m:go("Roll",impact,true) then
  m.vel=M.dir(m.vel,M.dir(m.wish,m.face))*math.clamp(m.vel.Magnitude*.98+2,18,C.Run.Limit)
  m.slideUntil=0 m.rollUntil=0 m:setLow(true)
 elseif m.airTime>.055 and not m.low and m:go("Landing",impact,true) then
  m.vel*=1-math.clamp((impact-l.Mid)*l.Loss,0,l.MaxLoss)
  m.landEnd=S.landing(impact)
 end
 m.airTime=0 m.impact=0
end
return L
