local CAS=game:GetService("ContextActionService")
local UIS=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt")
local C=require(R.Shared.Config)
local M=require(R.Shared.MovementMath)
local Settings=require(R.Shared.MobileSettings)
local K=Enum.KeyCode
local Input={held={},pressed={},owners={},pad=Vector2.zero,stick=Vector2.zero,mode="Keyboard",
 settings=Settings.clean(),reasons={},epoch=0}
local keys={W="forward",S="back",A="left",D="right",LeftShift="sprint",RightShift="sprint",
 Space="jump",C="slide",LeftControl="slide",RightControl="slide",Q="dash",
 Backspace="backspace",H="hud",F3="debug",F2="options",One=1,Two=2,Three=3,Four=4,Five=5,Six=6,Seven=7,
 ButtonA="jump",ButtonX="dash",ButtonB="slide",ButtonL3="sprint",ButtonR2="sprint",DPadDown="backspace"}
local function device()
 local p=UIS.PreferredInput
 if p==Enum.PreferredInput.Touch then return "Touch" end
 if p==Enum.PreferredInput.Gamepad then return "Gamepad" end
 return "Keyboard"
end
function Input:reset()
 self.epoch+=1
 table.clear(self.held) table.clear(self.pressed) table.clear(self.owners)
 self.pad=Vector2.zero self.stick=Vector2.zero self.manual=false self.freshStick=false
 if self.view then self.view:cancel() end
end
function Input:pause(reason,yes)
 self.reasons[reason]=yes and true or nil
 self.paused=next(self.reasons)~=nil
 if yes then self:reset() end
end
function Input:use(mode)
 if mode==self.mode then return end
 self:reset() self.mode=mode
 if self.view then self.view:modeChanged() end
end
function Input:press(action,token)
 if self.paused or self.owners[token] or UIS:GetFocusedTextBox() then return false end
 self.owners[token]=action
 if not self.held[action] and (action=="jump" or action=="dash" or action=="slide") then
  self.pressed[action]=os.clock()
 end
 self.held[action]=true
 return true
end
function Input:release(token,cancel)
 local action=self.owners[token]
 if not action then return end
 self.owners[token]=nil
 for _,a in pairs(self.owners) do if a==action then return end end
 self.held[action]=nil
 if cancel then self.pressed[action]=nil end
end
function Input:init(ui)
 self.mode=device()
 local codes={}
 for name,action in pairs(keys) do
  if C.Test or (type(action)~="number" and action~="backspace") then table.insert(codes,K[name]) end
 end
 CAS:BindActionAtPriority("RushItInput",function(_,state,obj)
  local code=obj.KeyCode
  local a=keys[code.Name]
  if UIS:GetFocusedTextBox() or Gui.MenuIsOpen then return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.Begin then
   self:use(obj.UserInputType==Enum.UserInputType.Keyboard and "Keyboard" or "Gamepad")
   if type(a)=="number" or a=="backspace" then R.Remotes.Practice:FireServer(a=="backspace" and 0 or a)
   elseif a=="hud" or a=="debug" or a=="options" then ui:toggle(a)
   else self:press(a,code) end
  elseif state~=Enum.UserInputState.Change then self:release(code,state==Enum.UserInputState.Cancel) end
  return Enum.ContextActionResult.Sink
 end,false,3500,table.unpack(codes))
 UIS:GetPropertyChangedSignal("PreferredInput"):Connect(function() self:use(device()) end)
 UIS.InputChanged:Connect(function(obj)
  if obj.KeyCode==K.Thumbstick1 and not self.paused then
   local v=Vector2.new(obj.Position.X,obj.Position.Y)
   if v.Magnitude>.2 then self:use("Gamepad") end
   self.pad=v
  end
 end)
 UIS.InputEnded:Connect(function(obj)
  if obj.KeyCode==K.Thumbstick1 then self.pad=Vector2.zero end
 end)
 UIS.GamepadDisconnected:Connect(function() self:reset() self:use(device()) end)
 UIS.WindowFocusReleased:Connect(function() self:pause("focus",true) end)
 UIS.WindowFocused:Connect(function() self:pause("focus",false) end)
 UIS.TextBoxFocused:Connect(function() self:pause("text",true) end)
 UIS.TextBoxFocusReleased:Connect(function() self:pause("text",false) end)
 Gui.MenuOpened:Connect(function() self:pause("menu",true) end)
 Gui.MenuClosed:Connect(function() self:pause("menu",false) end)
end
function Input:read()
 local cam=workspace.CurrentCamera
 local h=self.held
 local axis,sprint=Vector2.zero,false
 if not self.paused then
  if self.mode=="Touch" then
   local raw=self.stick
   if self.controls and self.freshStick then
    local v=self.controls:GetMoveVector()
    raw=Vector2.new(v.X,-v.Z)
   end
   axis,sprint=Settings.shape(raw,self.settings,self.manual,C.Run)
  elseif self.mode=="Gamepad" then
   axis,sprint=Settings.shape(self.pad,self.settings,h.sprint,C.Run)
   if h.sprint and self.settings.auto and self.pad.Magnitude>self.settings.dead then
    axis=self.pad.Unit*math.min(1,(self.pad.Magnitude-self.settings.dead)/(1-self.settings.dead))
    sprint=true
   end
  else
   axis=Vector2.new((h.right and 1 or 0)-(h.left and 1 or 0),(h.forward and 1 or 0)-(h.back and 1 or 0))
   sprint=h.sprint
  end
 end
 local look=cam and cam.CFrame.LookVector or -Vector3.zAxis
 local f=M.dir(M.flat(look),-Vector3.zAxis)
 local w=M.limit(f*axis.Y+f:Cross(Vector3.yAxis)*axis.X,1)
 local p=self.pressed
 if next(p) then
  self.pressed={}
  for key,t in pairs(p) do if os.clock()-t>C.Input.MaxAge then p[key]=nil end end
 end
 return w,sprint,p,look.Y,f
end
return Input
