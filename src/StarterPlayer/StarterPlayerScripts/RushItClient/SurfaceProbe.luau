local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local M=require(R.MovementMath)
local C=require(R.Config)
local B=C.Rig
local Y=Vector3.yAxis
local P={}
function P.ground(m)
 local pad=m.grounded and B.Snap or .155
 local hit=workspace:Blockcast(CFrame.new(m.pos-Y*(B.Foot-.76)),Vector3.new(B.Width-.11,.12,B.Width-.11),-Y*(.7+pad),m.q)
 if hit and hit.Normal.Y>B.Floor then
  local rise=-m.vel:Dot(M.flat(hit.Normal))/hit.Normal.Y
  -- Conserva contato no topo de uma rampa quando a sola ainda encontra piso.
  if m.vy<=math.max(3,rise+5) or (m.grounded and m.vy<=C.Run.Boost*.45) then return hit,rise end
 end
end
function P.head(m)
 local h=B.Height-B.Low+.12
 return #workspace:GetPartBoundsInBox(CFrame.new(m.pos+Y*(B.Low+h*.5-B.Foot)),Vector3.new(B.Width+.19,h,B.Width+.19),m.o)==0
end
function P.volume(m,foot)
 return #workspace:GetPartBoundsInBox(CFrame.new(foot+Y*(B.Height*.5+.09)),Vector3.new(B.Width+.1,B.Height,B.Width+.1),m.o)==0
end
function P.clear(m,a,b)
 if (b-a).Magnitude<.01 then return true end
 return not workspace:Blockcast(CFrame.new(a+Y*(B.Height*.5+.08)),Vector3.new(B.Width-.06,B.Height-.1,B.Width-.06),b-a,m.q)
end
function P.sweep(m,v,dt)
 local h=m.low and B.Low or B.Height
 local planar=M.flat(v)
 local d=planar.Magnitude
 local travel=math.clamp(dt,1/240,.12)
 if d>.02 then
  local hit=workspace:Blockcast(CFrame.new(m.pos+Y*(h*.5+.17-B.Foot)),Vector3.new(B.Width-.04,h-.42,B.Width-.04),planar.Unit*(d*travel+.09),m.q)
  if hit and hit.Normal.Y<B.Floor then
   local n=M.dir(M.flat(hit.Normal))
   local approach=-planar:Dot(n)
   if approach>0 then
    local fraction=math.clamp((hit.Distance-.04)/(d*travel),0,1)
    planar+=n*approach*(1-fraction)
    if approach>d*.56 then m.blocked=true end
   end
  end
 end
 local y=v.Y
 if y>0 then
  local top=workspace:Blockcast(CFrame.new(m.pos+Y*(h-B.Foot-.12)),Vector3.new(B.Width-.04,.16,B.Width-.04),Y*(y*travel+.06),m.q)
  if top and top.Normal.Y<-.35 then y=math.min(y,math.max(0,top.Distance-.05)/travel) end
 end
 return planar+Y*y
end
return P
