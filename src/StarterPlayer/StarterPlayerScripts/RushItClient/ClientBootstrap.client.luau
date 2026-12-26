local Players=game:GetService("Players")
local RS=game:GetService("RunService")
local player=Players.LocalPlayer
local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt")
local C=require(R:WaitForChild("Shared"):WaitForChild("Config"))
local remotes=R:WaitForChild("Remotes")
local control=remotes:WaitForChild("Control")
remotes:WaitForChild("Motion") remotes:WaitForChild("Practice")
local base=script.Parent
local Cam=require(base.CameraController)
local Fx=require(base.EffectsController)
local View=require(base.RemoteCharacterController)
local Controller=require(base.MovementController)
local Input=require(base.InputController)
local UI=require(base.UIController)
UI:init(Cam.settings) Input:init(UI) Cam:bind(UI)
local Mobile=require(base.MobileController)
Mobile:init(UI)
local views={}
local mine
local function clear(p)
 local view=views[p]
 if view then view:destroy() views[p]=nil end
 if p==player then Input:reset() mine=nil Cam.m=nil end
end
local requiredParts={"Humanoid","Torso","HumanoidRootPart","Left Leg","Right Leg","Left Arm","Right Arm","Head","RushUpper","RushBase"}
local function ready(char)
 if not char or not char.Parent or not char:GetAttribute("RushReady") then return false end
 for _,n in ipairs(requiredParts) do
  if not char:FindFirstChild(n) then return false end
 end
 return char.Humanoid.Health>0 and char.HumanoidRootPart:FindFirstChild("RushUpright")
end
local function register(p)
 local char=p.Character
 if views[p] and (views[p].char~=char or not ready(char)) then clear(p) end
 if views[p] or not ready(char) then return end
 local view=View.new(char)
 if not view then return end
 views[p]=view
 if p==player then
  local hum=char.Humanoid
  hum.EvaluateStateMachine=false hum.AutoRotate=false hum.WalkSpeed=0
  mine=Controller.new(char,function(s,v)
   Cam:event(s,v) Mobile:signal(s,v)
   local dir=mine.wish
   if s=="Dash" or s=="AirDash" then dir=mine.dashDir
   elseif s=="WallJump" and mine.contact then dir=mine.contact.n+Vector3.yAxis
   elseif dir.Magnitude<.05 then dir=mine.face end
   view:event(s,v,dir)
  end)
  Input:reset() Cam:attach(mine)
  control:FireServer(char,"Ready")
 end
end
Players.PlayerRemoving:Connect(clear)
control.OnClientEvent:Connect(function(char,kind,data)
 if mine and mine.char==char then
  if kind=="Reset" then Input:reset() views[player]:pause() Cam:attach(mine) end
  mine:control(kind,data)
 end
end)
local scan=0
local distances={78,136,C.Net.Distance}
RS.PreSimulation:Connect(function(dt)
 scan-=dt
 if scan<=0 then
  scan=.15
  for _,p in ipairs(Players:GetPlayers()) do register(p) end
 end
 if mine and mine.char==player.Character and ready(mine.char) then
  mine:step(dt) UI:step(mine,dt) Mobile:step(mine,dt)
 end
 for p,view in pairs(views) do
  local char=view.char
  if p.Character~=char or not ready(char) then clear(p)
  elseif p==player then view:step(dt,mine)
  elseif not mine or (mine.root.Position-char.HumanoidRootPart.Position).Magnitude<(Input.mode=="Touch" and distances[Input.settings.quality] or C.Net.Distance) then
   view:step(dt,nil)
  else
   if not view.culled then view:pause() end
  end
 end
 Fx.update(dt)
end)
