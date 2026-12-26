local R=game:GetService("ReplicatedStorage").RushIt
local C=require(R.Shared.Config)
local M=require(R.Shared.MovementMath)
local S=require(R.Shared.MovementStates)
local N=require(R.Shared.NetworkDefinitions)
local V={}
local Y=Vector3.yAxis
function V.reset(d)
 local t=os.clock()
 d.q,d.o=M.filters(d.char)
 d.wallSlides=0 d.roll=-100 d.speedDebt=0 d.airBudget=0 d.drop=0 d.activeNormal=nil
 d.state="Idle" d.start=t d.ground=t d.onGround=true d.wall=-100 d.lastNormal=nil
 d.sync=t d.jump=-100 d.slide=-100 d.dash=-100 d.wallJump=-100 d.boost=-100 d.external=-100
 d.airUsed=false d.refreshed=false d.jumps=0 d.runs=0 d.strikes=0 d.bad=0 d.lastRun=-100
 d.lastPos=d.root.Position d.credit=15 d.speed=0 d.maxRecent=0 d.landed=t d.airStart=t
 d.lastSpeed=0 d.upCount=0 d.lastY=0 d.ignore=t+.44 d.climb=-100 d.noGround=false
 d.char.RushUpper.CanCollide=true d.char:SetAttribute("RushMotion",nil)
end
local function floor(d,now)
 local hit=workspace:Blockcast(CFrame.new(d.root.Position-Y*2.18),Vector3.new(1.58,.12,1.58),-Y*1.07,d.q)
 local vel=d.root.AssemblyLinearVelocity
 local rise=hit and -M.flat(vel):Dot(hit.Normal)/math.max(.6,hit.Normal.Y) or 0
 d.onGround=hit~=nil and hit.Normal.Y>=C.Rig.Floor and vel.Y<math.max(12,rise+7)
 if d.onGround then
  d.ground=now
  if d.noGround and now-d.airStart>.045 then
   d.airUsed=false d.refreshed=false d.jumps=0 d.runs=0 d.lastNormal=nil d.landed=now d.upCount=0 d.wallSlides=0 d.airBudget=0 d.activeNormal=nil
  end
  d.noGround=false
 else
  if not d.noGround then d.noGround=true d.airStart=now d.drop=0 end
  d.drop=math.max(d.drop,-vel.Y)
 end
end
local function nearby(d,now)
 local pos=d.root.Position
 local best=3.25
 local normal
 for i=1,8 do
  local a=i*math.pi/4
  local h=workspace:Raycast(pos,Vector3.new(math.cos(a),0,math.sin(a))*best,d.q)
  if M.wall(h) then best=h.Distance normal=h.Normal end
 end
 if normal then d.wall=now d.normal=normal end
 return now-d.wall<C.Net.Grace and d.normal or nil
end
local function edge(d,s)
 local maxH=s=="Vault" and C.Climb.Vault or C.Climb.Mantle
 local pos=d.root.Position-Y*C.Rig.Foot
 for _,origin in ipairs({pos,d.lastPos-Y*C.Rig.Foot}) do
  for i=1,8 do
   local a=i*math.pi/4
   local dir=Vector3.new(math.cos(a),0,math.sin(a))
   local h=workspace:Raycast(origin+Y*.76,dir*(C.Climb.Reach+1.9),d.q)
   if M.wall(h) then
    local top=workspace:Raycast(origin+dir*(h.Distance+.45)+Y*(maxH+.75),-Y*(maxH+.65),d.q)
    if top and top.Normal.Y>.75 and top.Instance==h.Instance then return true end
   end
  end
 end
 return false
end
local function allowed(d,s,t)
 local prev=d.state
 local elapsed=t-d.start
 local spec=S.list[prev]
 if s=="Stunned" then return d.mods.lock>=0 end
 if d.mods.lock>=0 or d.mods.blocked[s] then return false end
 local ground=t-d.ground<C.Net.Grace
 local expired=spec.time~=nil and elapsed>=spec.time-.13
 local normalState=s=="Idle" or s=="Fall" or s=="Walk" or s=="Sprint"
 local finish=normalState or expired or prev=="Stunned"
 if not S.can(prev,s,finish) then return false end
 if normalState then
  if s=="Fall" or ground then return true end
  -- Na chegada à borda, a mensagem de saída pode preceder a última amostra física.
  if S.climb[prev] and elapsed>.15 and elapsed<spec.time+C.Net.Grace then
   local under=workspace:Raycast(d.root.Position,-Y*(C.Rig.Foot+C.Climb.Vault+.8),d.q)
   return under~=nil and under.Normal.Y>=C.Rig.Floor
  end
  return false
 end
 if s=="Dash" then
  if not ground or t-d.dash<C.Dash.Cool-.09 then return false end
  d.dash=t d.boost=t+C.Dash.Time+.16
 elseif s=="Jump" then
  if t-d.ground>C.Jump.Coyote+.19 or t-d.jump<.29 or (d.jump>d.ground and not d.onGround) then return false end
  d.jump=t
 elseif s=="AirDash" then
  if d.airUsed or (d.onGround and t-d.jump>.33 and t-d.landed>.25 and math.abs(d.root.AssemblyLinearVelocity.Y)<1 and prev~="Fall") then return false end
  d.airUsed=true d.boost=t+C.Dash.AirTime+.16
 elseif s=="Slide" then
  if not ground or t-d.slide<C.Slide.Cool-.07 or d.maxRecent<C.Slide.Min-8 then return false end
  d.slide=t
 elseif S.wall[s] or s=="WallJump" then
  local n=nearby(d,t)
  if not n or (d.lastNormal and d.lastNormal:Dot(n)>.88) then return false end
  if d.onGround and t-d.jump>.34 and t-d.wallJump>.32 and t-d.landed>.16 and not S.wall[prev] then return false end
  if s=="WallJump" then
   if t-d.wallJump<C.Wall.Rest-.08 or d.jumps>=C.Wall.Jumps then return false end
   if (prev=="WallRunLeft" or prev=="WallRunRight") and elapsed>=C.Wall.Recharge-.086 and not d.refreshed then
    d.airUsed=false d.refreshed=true
   end
   d.lastNormal=n d.jumps+=1 d.wallJump=t d.activeNormal=nil
  elseif s~="WallSlide" then
   if d.maxRecent<C.Wall.Min-8 or d.runs>=C.Wall.Runs or t-d.lastRun<.125 then return false end
   d.lastRun=t d.runs+=1 d.activeNormal=n
  else
   if d.wallSlides>=C.Wall.Runs then return false end
   d.wallSlides+=1 d.activeNormal=n
  end
 elseif S.climb[s] then
  if t-d.climb<.26 or not edge(d,s) or (s=="Vault" and (not ground or d.maxRecent<C.Climb.Min-9)) then return false end
  d.climb=t d.boost=t+.67
 elseif s=="Landing" or s=="Roll" then
  if not ground and not workspace:Raycast(d.root.Position,-Y*9,d.q) then return false end
  if s=="Roll" then
   if t-d.roll<C.Land.Roll-.06 or (d.drop<C.Land.RollMin-29 and t-d.airStart<.13 and t-d.jump>.65) then return false end
   d.roll=t
  end
 end
 return true
end
function V.action(d,s,v,seq)
 if type(s)~="string" or not S.list[s] or not N.finite(seq) or not N.finite(v) or seq<=d.seq then return end
 d.seq=seq
 local now=os.clock()
 floor(d,now)
 d.maxRecent=math.max(d.maxRecent,M.flat(d.root.AssemblyLinearVelocity).Magnitude)
 if not allowed(d,s,now) then d.bad+=1 return end
 if s=="Stunned" then v=d.mods.knock and 1 or 0 else v=N.variant(s,v) end
 if S.wall[d.state] and not S.wall[s] and s~="WallJump" and not d.onGround then
  d.lastNormal=d.activeNormal d.activeNormal=nil
 end
 d.state=s d.start=now
 local low=s=="Roll" or s=="Slide" or ((s=="Walk" or s=="Idle") and v==1 and not d.char.RushUpper.CanCollide)
 if low then d.char.RushUpper.CanCollide=false end
 d.char:SetAttribute("RushMotion",table.concat({s,tostring(v),tostring(workspace:GetServerTimeNow()),tostring(seq)},"|"))
end
function V.check(d,t)
 local pos=d.root.Position
 local vel=d.root.AssemblyLinearVelocity
 if not N.finite(pos.Magnitude) or not N.finite(vel.Magnitude) then return true end
 local dt=math.max(.01,t-d.sync)
 d.sync=t
 floor(d,t)
 if not d.onGround and (S.wall[d.state] or d.speed>C.Wall.Min-5) then nearby(d,t) end
 local age=t-d.start
 local upper=d.char.RushUpper
 if not upper.CanCollide and not (d.state=="Slide" and age<C.Slide.Time+.12 or d.state=="Roll" and age<C.Land.Roll+.1) then
  local space=workspace:GetPartBoundsInBox(CFrame.new(pos+Y*.67),Vector3.new(1.9,2.86,1.9),d.o)
  if #space==0 then upper.CanCollide=true end
 end
 local speed=M.flat(vel).Magnitude
 local moved=pos-d.lastPos
 local distance=M.flat(moved).Magnitude
 local boost=t<d.boost or t<d.external
 local ceiling=boost and C.Run.Boost or C.Run.Limit
 d.credit=math.min(17,d.credit+(ceiling+2)*dt-distance)
 local suspect=0
 -- Observe também o deslocamento acumulado. Um único pico de replicação pode se compensar depois.
 local over=math.max(speed,distance/dt)-C.Run.Limit
 if boost then d.speedDebt=0
 elseif speed>C.Run.Limit+1.5 then d.speedDebt+=math.min(over,15)*dt
 else d.speedDebt=math.max(0,d.speedDebt-dt*8) end
 if d.speedDebt>2.4 then suspect+=1 end
 if d.noGround and S.wall[d.state] then
  d.airBudget+=dt
  if d.airBudget>C.Wall.Time*C.Wall.Runs+C.Wall.Slide*C.Wall.Runs+C.Net.Grace then suspect+=1 end
 end
 if speed>ceiling+7 or d.credit<0 or vel.Y>74 or vel.Y< -158 then suspect+=1 end
 if speed-d.speed>135*dt+20 and not boost and t-d.wallJump>.32 and d.state~="Roll" and not S.wall[d.state] then suspect+=.65 end
 if d.noGround and t-d.airStart>1.05 and not S.wall[d.state] and not boost and t-d.wallJump>.65 and vel.Y>=-2 then suspect+=1 end
 if d.noGround and vel.Y>29 and d.lastY<8 and not boost and t-d.jump>.34 and t-d.wallJump>.34 then d.upCount+=1 end
 if d.upCount>=2 then suspect+=1 end
 if S.wall[d.state] and d.noGround and (age>S.list[d.state].time+C.Net.Grace or t-d.wall>.43)
  and vel.Y> -C.Wall.Drop-7 then suspect+=1 end
 if d.bad>8 then suspect+=1 end
 d.bad=math.max(0,d.bad-dt*5)
 if t>d.ignore then
  if distance>ceiling*dt+27 or math.abs(moved.Y)>170*dt+21 or speed>122 or vel.Y>115 or d.credit< -15 then return true end
  d.strikes=math.max(0,d.strikes+(suspect>0 and suspect or -dt*4))
 else d.credit=17 end
 d.lastPos=pos d.lastY=vel.Y d.speed=speed d.maxRecent=math.max(speed,d.lastSpeed) d.lastSpeed=speed
 return d.strikes>=3.45
end
return V
