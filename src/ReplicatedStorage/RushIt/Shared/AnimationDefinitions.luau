-- Eixos do corpo em repouso. Cada pose inclui raiz, pescoço, ombros e quadris.
local C=require(script.Parent.Config)
local M=require(script.Parent.MovementMath)
local A={}
local pi,sin,cos,rad=math.pi,math.sin,math.cos,math.rad
local function rot(x,y,z) return CFrame.Angles(rad(x or 0),rad(y or 0),rad(z or 0)) end
local function off(x,y,z,a,b,c) return CFrame.new(x,y,z)*rot(a,b,c) end
local function pose(...) return {...} end
local function mix(a,b,u)
 for i=1,6 do a[i]=a[i]:Lerp(b[i],u) end
 return a
end
local function stride(s,t,wall)
 local k=math.clamp((s-10)/24,0,1)
 local a,b=sin(t),cos(t)
 local amp=24+32*k
 local lift=(.1+.25*k)
 local lean=7+k*17
 local bob=-.055+(.07+k*.095)*cos(2*t)
 local l,r=math.max(0,b),math.max(0,-b)
 local p=pose(off(.065*a,bob,0,-lean,10*a,-4*a),rot(lean*.69,-8*a,3*a),
  rot(-a*amp*1.13+9*k,7,-9-9*k-5*l),rot(a*amp*1.13+9*k,-7,9+10*k+4*r),
  off(0,l*lift,0,lean*.64+a*amp+9*l,-5,2),off(0,r*lift,0,lean*.64-a*amp+9*r,5,-2))
 if wall then
  p[1]=off(-wall*.07,bob*.65,0,-16,a*13,-wall*C.Wall.Tilt)
  p[2]=rot(10,-a*9,wall*17)
  p[wall<0 and 3 or 4]=rot(45+18*b,wall*15,wall*(52+10*a))
  p[wall<0 and 4 or 3]=rot(-48+28*a,-wall*12,-wall*51)
  p[5]=off(0,l*.45,0,20+a*54,7,-wall*15)
  p[6]=off(0,r*.45,0,20-a*54,-7,-wall*15)
 end
 return p
end
local function low(phase)
 return pose(off(0,-1.96,.05,68,-4,3),rot(-49,8,-5),
  rot(-37,0,-36),rot(-48,4,43),rot(25,-4,-5),rot(16,7,6))
end
local function flight(t)
 local wave=sin(4*t)*5
 return pose(off(0,0,0,-26+wave,7,-7),rot(17,-6,4),
  rot(-19+wave,13,-76-wave),rot(-29-wave,-15,87+wave),rot(40,4,-13),rot(-19,0,14))
end
local function tuck()
 return pose(off(0,-.13,0,-23,5,-5),rot(-36,0,0),
  rot(94,16,-19),rot(107,-14,23),off(0,.27,0,112,0,-8),off(0,.17,0,97,0,11))
end
local function brace(h)
 return pose(off(0,-.76*h,.16*h,-44*h,0,0),rot(27*h,0,0),
  rot(-26-54*h,0,-29),rot(-18-45*h,0,31),
  off(0,.17*h,0,78*h,0,-13),off(0,.07*h,0,-6*h,0,17))
end
function A.sample(s,v,t,speed,phase,clock)
 local idle=sin(clock*2.55)
 local spin=CFrame.identity
 local p
 if s=="Idle" then
  p=pose(off(0,.035*idle,0,-2+idle,2,0),rot(2-idle,3*sin(clock*.9),1),
   rot(5+2*idle,0,-6-idle),rot(-5-2*idle,0,7+idle),rot(2,0,-2),rot(-1,0,2))
 elseif s=="Walk" or s=="Sprint" then p=stride(speed,phase)
 elseif s=="Slide" then p=low(phase)
 elseif s=="Jump" then
  local lift=pose(off(0,.08,0,-17,15,8),rot(10,-13,-6),
   rot(126,5,-17),rot(-70,-12,24),rot(-22,0,-10),off(0,.35,0,89,0,15))
  if v==1 then
   lift[1]=off(0,-.1,0,-35,-18,19) lift[3]=rot(66,0,-70) lift[4]=rot(-83,0,59)
  end
  p=mix(v==1 and low(phase) or brace(.51),lift,M.ease(t/.093))
  p=mix(p,flight(t),M.ease((t-.17)/.18))
 elseif s=="Fall" then p=flight(t)
 elseif s=="Dash" then
  p=pose(off(0,-.29,-.17,-43,-13,12),rot(33,8,-12),
   rot(-61,6,-32),rot(101,0,19),rot(83,4,-8),rot(-10,0,7))
 elseif s=="AirDash" then
  local u=M.ease(t/C.Dash.AirTime)
  p=pose(off(0,0,-.12,-67,9,-16),rot(41,-8,6),
   rot(161,-5,-19),rot(-45,-9,46),rot(16,0,-7),rot(-11,5,10))
  p=mix(p,flight(t),M.ease((u-.51)/.49))
  spin=rot(0,0,-360*u)
 elseif s=="WallRunLeft" or s=="WallRunRight" then p=stride(speed,phase,s=="WallRunLeft" and -1 or 1)
 elseif s=="WallJump" then
  p=mix(tuck(),flight(t),M.ease((t-.065)/.205))
  p[3]=rot(114,0,-69) p[4]=rot(-27,0,61)
  spin=rot(0,0,360*v*M.ease(t/.34))
 elseif s=="WallSlide" then
  p=pose(off(0,-.15,.08,11,0,0),rot(9,0,0),rot(138,0,-20),rot(119,0,23),
   off(0,.3,0,47,4,-12),rot(9,-4,8))
 elseif s=="Vault" or s=="Mantle" then
  local vault=s=="Vault"
  local u=math.clamp(t/(vault and .345 or C.Climb.Time),0,1)
  local reach=pose(off(0,-.1,0,-21,-9,-4),rot(19,4,0),rot(133,0,-15),rot(144,0,13),rot(25,0,-8),rot(63,0,12))
  local support=pose(off(0,-.38,0,-51,18,vault and 34 or 6),rot(34,-10,-12),
   rot(58,0,-30),rot(34,6,23),off(0,.3,0,116,0,-10),rot(vault and 99 or 38,0,19))
  p=mix(reach,support,M.ease(u/.45))
  p=mix(p,stride(25,phase),M.ease((u-.56)/.44))
 elseif s=="Landing" then
  local u=math.clamp(t/(v>=C.Land.Hard and C.Land.Heavy or C.Land.Light),0,1)
  local strength=math.clamp(v/93,.23,1)
  p=mix(stride(speed,phase),brace(strength),1-M.ease((u-.22)/.78))
 elseif s=="Roll" then
  local u=t/C.Land.Roll
  p=mix(brace(.84),tuck(),M.ease(u/.2))
  p=mix(p,stride(speed,phase),M.ease((u-.72)/.28))
  spin=off(0,-1.46*sin(pi*math.clamp(u,0,1)),0,-360*M.ease(u),0,0)
 elseif s=="Stunned" then
  p=pose(off(0,-.31,0,-20,0,10*sin(t*8)),rot(-24,9*sin(t*6),0),
   rot(-12,0,-13),rot(18,0,21),rot(45,0,-20),rot(-9,0,22))
  if v==1 then p[1]=off(0,-2.34,0,-90,0,0) end
 else p=flight(t) end
 if (s=="Idle" or s=="Walk") and v==1 then
  p=low(phase)
  p[5]=rot(22+8*sin(phase),0,-6) p[6]=rot(22-8*sin(phase),0,6)
 end
 return p,spin
end
return A
