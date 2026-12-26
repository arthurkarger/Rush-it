-- Deslocamentos no referencial do torso R6. A rotação completa do Roll é só visual.
local C=require(script.Parent.Config)
local M=require(script.Parent.MovementMath)
local S=require(script.Parent.MovementStates)
local A={}
local pi,sin,cos,rad=math.pi,math.sin,math.cos,math.rad
local function rot(x,y,z) return CFrame.Angles(rad(x or 0),rad(y or 0),rad(z or 0)) end
local function off(x,y,z,a,b,c) return CFrame.new(x,y,z)*rot(a,b,c) end
local function pose(...) return {...} end
local function mix(a,b,u)
 for i=1,6 do a[i]=a[i]:Lerp(b[i],u) end
 return a
end
local function idle(t)
 local breath=sin(2.7*t)
 return pose(off(.025*sin(t),.035*breath,0,-3+breath,3,1),rot(3-breath,4*sin(.89*t),-1),
  rot(5+3*breath,2,-7-breath),rot(-7-2*breath,-2,8+breath),rot(5,4,-2),rot(-1,-4,3))
end
local function stride(speed,t,bank,push,wall)
 local k=M.ease((speed-10)/26)
 local amp=(29+30*k)*math.clamp(speed/11,.16,1)
 local a,b=sin(t),cos(t)
 local swing=sin(t-.24)
 local l,r=math.max(0,b),math.max(0,-b)
 local lean=5+17*k+push*7
 local bob=-.055-(.065+.105*k)*cos(2*t+.35)
 local sway=(.05+.055*k)*a
 local arm=amp*(1.04+.19*k)
 local lift=.11+.38*k
 local p=pose(off(sway,bob,-.05*k,-lean,(7+8*k)*a+bank*13,bank*16-4*a),
  rot(lean*.68+2*cos(2*t),-a*(6+6*k)+bank*8,-bank*11+3*a),
  off(0,.13*r*k,.07*swing,lean*.4-swing*arm+13*r*k,7-10*bank,-7-12*k-7*l-11*math.max(0,bank)),
  off(0,.13*l*k,-.07*swing,lean*.4+swing*arm+13*l*k,-7-10*bank,8+11*k+8*r-11*math.min(0,bank)),
  off(0,l*lift,0,lean*.66+a*amp+15*l*k,-7*a,3+6*bank),
  off(0,r*lift,0,lean*.66-a*amp+15*r*k,-7*a,-3+6*bank))
 if wall then
  local near=wall<0 and 3 or 4
  local far=7-near
  local beat=wall*a
  p[1]=off(-wall*.24,bob*.65,0,-19,11*a,-wall*(C.Wall.Tilt+3*b))
  p[2]=rot(13,-9*a,wall*19)
  p[near]=off(-wall*.28,0,0,32+25*beat,wall*11,wall*(15+9*b))
  p[far]=rot(-12-55*beat,-wall*15,-wall*(47-10*beat))
  p[5]=off(0,l*.48,0,19+a*56+13*l,7,-wall*20)
  p[6]=off(0,r*.48,0,19-a*56+13*r,-7,-wall*20)
 end
 return p
end
local function low(t)
 local dip=sin(t*5)
 return pose(off(.08,-1.93,.03,68+2*dip,-9,5),rot(-49,12,-4),
  rot(-47+6*dip,12,-38),rot(-29-5*dip,-6,45),rot(24,-4,-6),rot(13,9,8))
end
local function flight(t,vy,bank)
 local wave=sin(4*t)*5
 local drop=M.ease((-vy+3)/64)
 return pose(off(0,-.055*drop,0,-21-10*drop+wave,8+bank*12,bank*15-6),
  rot(12+9*drop,-7,-bank*10+4),rot(6-39*drop+wave,12,-46-33*drop-wave),
  rot(-14-27*drop-wave,-15,57+29*drop+wave),
  off(0,.22,0,65-31*drop,5,-11),rot(-16+12*drop,0,15))
end
local function tuck()
 return pose(off(0,-.13,0,-25,6,-6),rot(-36,0,0),
  rot(94,16,-19),rot(107,-14,23),off(0,.27,0,112,0,-8),off(0,.17,0,97,0,11))
end
local function brace(h)
 return pose(off(0,-.71*h,.14*h,-46*h,5*h,-4*h),rot(26*h,0,0),
  rot(-17-58*h,5,-16-18*h),rot(-8-45*h,-4,21+11*h),
  off(0,.21*h,0,83*h,0,-13),off(0,.07*h,0,2*h,0,17))
end
function A.sample(s,v,t,speed,phase,clock,bank,vy,push)
 bank=bank or 0 vy=vy or 0 push=push or 0
 local spin=CFrame.identity
 local p
 if s=="Idle" then p=idle(clock)
 elseif s=="Walk" or s=="Sprint" then p=stride(speed,phase,bank,push)
 elseif s=="Slide" then p=low(t)
 elseif s=="Jump" then
  local lift=pose(off(0,.08,0,-19,17,9),rot(11,-14,-7),
   rot(128,5,-17),rot(-75,-12,24),rot(-21,0,-10),off(0,.4,0,97,0,15))
  if v==1 then
   lift[1]=off(0,-.06,0,-35,-18,21) lift[3]=rot(71,0,-66) lift[4]=rot(-86,0,58)
   lift[5]=rot(105,6,-14) lift[6]=rot(17,-4,13)
  end
  p=mix(v==1 and low(t) or brace(.46),lift,M.ease((t+.014)/.09))
  p=mix(p,flight(t,vy,bank),M.ease((t-.125)/.15))
 elseif s=="Fall" then p=flight(t,vy,bank)
 elseif s=="Dash" or s=="AirDash" then
  local air=s=="AirDash"
  local u=math.clamp(t/(air and C.Dash.AirTime or C.Dash.Time),0,1)
  local stretch=sin(pi*(.14+.86*u))
  p=pose(off(0,air and .04 or -.25,-.21,-36-(air and 34 or 14)*stretch,-14+27*u,(air and -32 or 15)*stretch),
   rot(27+(air and 15 or 5)*stretch,8-17*u,air and 17 or -10),
   rot(-49-27*stretch,9,-31-18*u),rot(89+(air and 74 or 34)*stretch,-7,19+7*u),
   rot(air and 42-28*u or 99-35*u,7,-9),rot(-7-14*stretch,-6,11))
  p=mix(p,air and flight(t,vy,bank) or stride(speed,phase,bank,push),M.ease((u-.63)/.37))
 elseif s=="WallRunLeft" or s=="WallRunRight" then
  p=stride(speed,phase,bank,push,s=="WallRunLeft" and -1 or 1)
 elseif s=="WallJump" then
  local side=v<0 and -1 or 1
  local u=math.clamp(t/C.Wall.Detach,0,1)
  local near=side<0 and 3 or 4
  p=tuck()
  p[1]=off(0,0,-.05,-28,side*(31-45*u),side*(13+24*sin(pi*u)))
  p[2]=rot(19,-side*19,-side*17)
  p[near]=rot(-42-30*u,side*19,side*68)
  p[7-near]=rot(136-35*u,-side*8,-side*36)
  p[near+2]=rot(42-68*u,-side*12,side*21)
  p[9-near]=off(0,.23,0,102-26*u,0,-side*11)
  p=mix(p,flight(t,vy,bank),M.ease((u-.6)/.48))
 elseif s=="WallSlide" then
  p=pose(off(0,-.15,.12,13,0,3),rot(9,0,-2),rot(139+6*sin(8*t),0,-20),rot(115,0,23),
   off(0,.3,0,47,4,-12),rot(9,-4,8))
 elseif s=="Vault" or s=="Mantle" then
  local vault=s=="Vault"
  local h=math.clamp(v*.1/(vault and C.Climb.Vault or C.Climb.Mantle),0,1)
  local u=math.clamp(t/(vault and (.26+.11*h) or (.34+.16*h)),0,1)
  local reach=pose(off(0,-.13,0,-23,-9,-4),rot(19,4,0),rot(98+43*h,0,-15),rot(110+44*h,0,13),rot(25,0,-8),rot(63,0,12))
  local support=pose(off(0,-.25-.18*h,0,-52,19,vault and 32 or 6),rot(34,-10,-12),
   rot(53,0,-30),rot(26,6,23),off(0,.31,0,108+12*h,0,-10),rot(vault and 92 or 30,0,19))
  p=mix(reach,support,M.ease(u/.41))
  p=mix(p,stride(math.max(19,speed),phase,bank,push),M.ease((u-.52)/.48))
 elseif s=="Landing" then
  local u=math.clamp(t/S.landing(v),0,1)
  local strength=math.clamp(v/98,.21,1)
  local recovery=speed>2 and stride(speed,phase,bank,push) or idle(clock)
  p=mix(recovery,brace(strength),1-M.ease((u-.24)/.76))
 elseif s=="Roll" then
  local u=math.clamp(t/C.Land.Roll,0,1)
  p=mix(brace(.84),tuck(),M.ease(u/.2))
  p=mix(p,stride(speed,phase,bank,push),M.ease((u-.72)/.28))
  spin=off(0,-1.42*sin(pi*u),0,-360*M.ease(u),0,0)
 elseif s=="Stunned" then
  p=pose(off(0,-.31,0,-20,0,10*sin(t*8)),rot(-24,9*sin(t*6),0),
   rot(-12,0,-13),rot(18,0,21),rot(45,0,-20),rot(-9,0,22))
  if v==1 then p[1]=off(0,-2.34,0,-90,0,0) end
 else p=flight(t,vy,bank) end
 if (s=="Idle" or s=="Walk") and v==1 then
  p=low(t)
  p[5]=rot(22+8*sin(phase),0,-6) p[6]=rot(22-8*sin(phase),0,6)
 end
 return p,spin
end
return A
