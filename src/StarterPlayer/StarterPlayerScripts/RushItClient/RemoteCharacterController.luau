local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt")
local S=require(R.Shared.MovementStates)
local C=require(R.Shared.Config)
local M=require(R.Shared.MovementMath)
local Anim=require(script.Parent.AnimationController)
local Fx=require(script.Parent.EffectsController)
local Audio=require(script.Parent.AudioController)
local View={}
View.__index=View
function View.new(char)
 local a=Anim.new(char)
 if not a then return end
 return setmetatable({char=char,anim=a,fx=Fx.new(char),audio=Audio.new(char),f={state="Idle",age=0,variant=0}},View)
end
function View:pause()
 self.fx:clear() self.audio:stop() self.culled=true
end
function View:event(s,v,dir)
 self.fx:event(s,v,dir)
 self.audio:event(s,v)
end
function View:step(dt,m)
 self.culled=false
 local root=self.char.HumanoidRootPart
 local v=root.AssemblyLinearVelocity
 local speed=M.flat(v).Magnitude
 local f=m and m.f or self.f
 if not m then
  local stamp=self.char:GetAttribute("RushMotion")
  if not stamp and self.stamp then
   self.stamp=nil f.state="Idle" f.age=0 f.variant=0 self.fx:clear() self.audio:stop()
  elseif stamp and stamp~=self.stamp then
   self.stamp=stamp
   local fields=string.split(stamp,"|")
   local name=fields[1]
   if S.list[name] then
    f.state=name f.variant=tonumber(fields[2]) or 0
    local age=math.max(0,workspace:GetServerTimeNow()-tonumber(fields[3]))
    f.age=age>.52 and age or math.min(age,.054)
    if age<.34 then self:event(name,f.variant,v) end
   end
  else f.age+=dt end
  local ttl=S.list[f.state].time
  if ttl and f.age>ttl+.13 then
   f.state=math.abs(v.Y)>5 and "Fall" or (speed>2 and "Walk" or "Idle") f.variant=0 f.age=0
  end
 end
 self.anim:step(dt,f,speed)
 self.fx:step(dt,f.state,speed)
 self.audio:step(dt,f.state,speed,v.Y)
end
function View:destroy()
 self.anim:destroy() self.fx:destroy() self.audio:destroy()
end
return View
