local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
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
  local dot=dir:Dot(w.Unit)
  if speed<2 then dir=w.Unit dot=1 end
  speed*=math.exp(-math.max(0,.76-dot)*(air and .86 or 4.2)*dt)
  if dot<-.5 and not air then
   speed=math.max(0,speed-r.Brake*dt)
   if speed<4 then dir=w.Unit end
  else
   dir=M.turn(dir,w.Unit,air and r.AirTurn or r.Turn,dt)
  end
  local target=(sprint and r.Sprint or r.Walk)*factor*w.Magnitude
  local accel=air and r.AirAccel or (sprint and speed>r.Start*factor and r.Build or r.Accel)
  if speed>target then speed=math.max(target,speed-(air and 2.5 or r.Coast)*dt)
  else speed=math.min(target,speed+accel*dt*factor*(.4+.6*math.min(1,w.Magnitude))) end
 else speed=math.max(0,speed-(air and 4 or r.Brake)*dt) end
 if not air and m.floor then speed=math.max(0,speed+dir:Dot(m.floor.Normal)*r.Slope*dt) end
 m.vel=dir*speed
end
function L.jump(m,slide)
 if m.low and not m.clear then return end
 if m.jumpUntil<m.now or m.jumped or m.now>m.coyote then return end
 if not m:go("Jump",slide and 1 or 0) then return end
 m.jumpUntil=0 m.jumped=true m.grounded=false m.coyote=0
 m.vy=C.Jump.Up
 if slide then m.vel+=M.dir(m.vel,m.face)*C.Jump.SlideBonus m:setLow(false) end
 m.floor=nil m.leave=m.now+.085
 return true
end
function L.slide(m)
 if m.slideUntil<m.now or m.now<m.slideCD or m.vel.Magnitude<C.Slide.Min or m.low then return end
 if m:go("Slide") then
  m.slideUntil=0 m.slideCD=m.now+C.Slide.Cool m:setLow(true)
  m.vel=M.limit(m.vel+M.dir(m.vel)*C.Slide.Push,C.Run.Limit)
  return true
 end
end
function L.glide(m,dt,roll)
 local r=C.Slide
 local d=M.dir(m.vel,m.face)
 if m.wish.Magnitude>.1 then d=M.turn(d,m.wish.Unit,roll and 2.3 or r.Turn,dt) end
 local loss=roll and 7 or r.Friction*(.7+m.f.age)
 local slope=m.floor and d:Dot(m.floor.Normal)*C.Run.Slope or 0
 m.vel=d*math.max(0,m.vel.Magnitude+(slope-loss)*dt)
end
function L.dash(m)
 if m.dashUntil<m.now or m.low then return end
 local air=not m.grounded
 if (air and not m.airReady) or (not air and m.now<m.dashCD) then return end
 if m:go(air and "AirDash" or "Dash") then
  local r=C.Dash
  m.dashUntil=0
  local dir=M.dir(m.wish,m.face)
  m.vel=dir*math.max(m.vel.Magnitude,(air and r.AirSpeed or r.Speed)*math.min(1,m.mods.speed))
  if air then
   m.airReady=false m.coyote=0 m.vy=r.Lift+math.clamp(m.pitch*13,-11,8)
  else m.dashCD=m.now+r.Cool end
  m.boostEnd=m.now+(air and r.AirTime or r.Time)
  return true
 end
end
function L.land(m)
 local l=C.Land
 local impact=math.clamp(math.floor(m.impact+.5),0,160)
 if impact>=l.RollMin and m.rollUntil>=m.now and m.clear and m:go("Roll",impact,true) then
  m.vel=M.dir(m.vel,M.dir(m.wish,m.face))*math.clamp(m.vel.Magnitude*.98+3,22,C.Run.Limit)
  m.slideUntil=0 m.rollUntil=0 m:setLow(true)
 elseif m.airTime>.075 and not m.low and m:go("Landing",impact,true) then
  m.vel*=1-math.clamp((impact-l.Hard)*.007,0,.48)
  m.landEnd=impact>=l.Hard and l.Heavy or l.Light
 end
 m.airTime=0 m.impact=0
end
return L
