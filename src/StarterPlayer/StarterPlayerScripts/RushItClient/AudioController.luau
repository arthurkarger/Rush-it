-- Sons locais instalados com o cliente Roblox. Cada avatar tem canais 3D limitados.
local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local Audio={}
Audio.__index=Audio
local sounds={
 wind={"action_falling.ogg",true}, shoe={"action_footsteps_plastic.mp3",true},
 rub={"action_footsteps_plastic.mp3",true}, air={"action_falling.ogg",false},
 jump={"action_jump.mp3",false}, land={"action_jump_land.mp3",false}, roll={"action_get_up.mp3",false}
}
function Audio.new(char)
 return setmetatable({root=char.HumanoidRootPart,channels={},clock=0,nextHit=0,cut=0},Audio)
end
function Audio:get(name)
 local channel=self.channels[name]
 if channel then return channel end
 local def=sounds[name]
 channel=Instance.new("Sound")
 channel.Name="Rush_"..name channel.SoundId="rbxasset://sounds/"..def[1]
 channel.Volume=0 channel.Looped=def[2] channel.RollOffMinDistance=5 channel.RollOffMaxDistance=48
 channel.Parent=self.root self.channels[name]=channel
 return channel
end
function Audio:hit(name,volume,pitch)
 local s=self:get(name)
 s.PlaybackSpeed=pitch*(.97+.06*math.random()) s.Volume=volume s.TimePosition=0 s:Play()
end
function Audio:event(name,v)
 if name=="Dash" or name=="AirDash" then
  self:hit("air",.39,name=="Dash" and 1.72 or 2.02)
  self.cut=self.clock+(name=="Dash" and C.Dash.Time or C.Dash.AirTime)
 elseif name=="WallJump" or name=="Jump" then
  self:hit("jump",name=="WallJump" and .32 or .18,name=="WallJump" and 1.32 or 1.08)
 elseif name=="Roll" then
  self:hit("roll",.32,.93) self:hit("land",.13,.82)
 elseif name=="Landing" and v>14 and self.clock>=self.nextHit then
  local k=math.clamp(v/100,0,1)
  self:hit("land",.08+.32*k,1.29-.48*k)
  self.nextHit=self.clock+.12
 end
end
function Audio:loop(key,goal,pitch,dt)
 if goal<=0 and not self.channels[key] then return end
 local s=self:get(key)
 if goal<=0 and not s.Playing then return end
 s.Volume+=(goal-s.Volume)*M.alpha(23,dt)
 s.PlaybackSpeed=math.clamp(pitch,.5,2.65)
 if goal>0 and not s.Playing then s:Play()
 elseif goal<=0 and s.Volume<.005 then s:Stop() end
end
function Audio:step(dt,state,speed,vy)
 self.clock+=dt
 local air=self.channels.air
 if air and air.Playing then
  air.Volume=.39*math.clamp((self.cut-self.clock)/.09,0,1)
  if air.Volume==0 then air:Stop() end
 end
 local wall=state=="WallRunLeft" or state=="WallRunRight"
 local step=wall or state=="Walk" or state=="Sprint"
 local slide=state=="Slide" or state=="WallSlide" or state=="Roll"
 local k=math.clamp(speed/C.Run.Sprint,0,1)
 local flow=math.clamp((math.max(speed,-vy*.47)-24)/34,0,1)
 self:loop("wind",flow*.17,.86+flow*.5,dt)
 self:loop("shoe",step and k*(wall and .23 or .17) or 0,.83+1.18*k+(wall and .24 or 0)+.03*math.sin(5*self.clock),dt)
 self:loop("rub",slide and (.08+.09*k) or 0,.55+.28*k,dt)
end
function Audio:stop()
 for _,s in pairs(self.channels) do s:Stop() s.Volume=0 end
end
function Audio:destroy()
 for _,s in pairs(self.channels) do s:Destroy() end
 table.clear(self.channels)
end
return Audio
