local CAS=game:GetService("ContextActionService")
local UIS=game:GetService("UserInputService")
local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt")
local C=require(R.Shared.Config)
local M=require(R.Shared.MovementMath)
local K=Enum.KeyCode
local Input={held={},pressed={},analog=Vector2.zero,settings={}}
local keys={W="forward",S="back",A="left",D="right",LeftShift="sprint",RightShift="sprint",Space="jump",C="slide",LeftControl="slide",RightControl="slide",Q="dash",
 Backspace="backspace",H="hud",F3="debug",F2="options",One=1,Two=2,Three=3,Four=4,Five=5,Six=6,Seven=7}
function Input:feed(action,down)
 if down and not self.held[action] then self.pressed[action]=true end
 self.held[action]=down
end
function Input:init(ui)
 local codes={}
 for name,action in pairs(keys) do
  if C.Test or (type(action)~="number" and action~="backspace") then table.insert(codes,K[name]) end
 end
 CAS:BindActionAtPriority("RushItInput",function(_,state,obj)
  local a=keys[obj.KeyCode.Name]
  if UIS:GetFocusedTextBox() then
   if a then self.held[a]=false end
   return Enum.ContextActionResult.Pass
  end
  if state==Enum.UserInputState.Begin then
   if type(a)=="number" or a=="backspace" then R.Remotes.Practice:FireServer(a=="backspace" and 0 or a)
   elseif a=="hud" or a=="debug" or a=="options" then ui:toggle(a)
   else self:feed(a,true) end
  elseif state~=Enum.UserInputState.Change then self:feed(a,false) end
  return Enum.ContextActionResult.Sink
 end,false,3500,table.unpack(codes))
 local function release() table.clear(self.held) table.clear(self.pressed) self.analog=Vector2.zero end
 UIS.WindowFocusReleased:Connect(release)
 UIS.TextBoxFocused:Connect(release)
 game:GetService("GuiService").MenuOpened:Connect(release)
end
function Input:read()
 local cam=workspace.CurrentCamera
 local h=self.held
 local axis=self.analog+Vector2.new((h.right and 1 or 0)-(h.left and 1 or 0),(h.forward and 1 or 0)-(h.back and 1 or 0))
 local look=cam and cam.CFrame.LookVector or -Vector3.zAxis
 local f=M.dir(M.flat(look),-Vector3.zAxis)
 local w=M.limit(f*axis.Y+f:Cross(Vector3.yAxis)*axis.X,1)
 local p=self.pressed self.pressed={}
 return w,h.sprint,p,look.Y
end
return Input
