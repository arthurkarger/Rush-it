local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Tween=game:GetService("TweenService")
local Gui=game:GetService("GuiService")
local R=game:GetService("ReplicatedStorage").RushIt
local S=require(R.Shared.MobileSettings)
local C=require(R.Shared.Config)
local Input=require(script.Parent.InputController)
local Camera=require(script.Parent.TouchCamera)
local W=require(script.Parent.TouchWidgets)
local Layout=require(script.Parent.TouchLayout)
local Menu=require(script.Parent.TouchMenu)
local player=Players.LocalPlayer
local prefs=R.Remotes:WaitForChild("Preferences")
local V=Vector2.new
local function point(t) return V(t.Position.X,t.Position.Y) end
local function began(t) return t.UserInputType==Enum.UserInputType.Touch and t.UserInputState==Enum.UserInputState.Begin end
local Mobile={buttons={},hands={},dirty={},pending={},rate=0,ready=false}
function Mobile:flush()
 if not self.ready or not next(self.pending) then return end
 if os.clock()<(self.nextSave or 0) then
  if not self.waiting then
   self.waiting=true
   task.delay(.85,function() self.waiting=false self:flush() end)
  end
  return
 end
 self.nextSave=os.clock()+.75 table.clear(self.pending)
 self.menu.message.Text=self.localOnly and "Ajustes nesta sessão" or "Salvando…"
 prefs:FireServer("Put",S.clean(Input.settings))
end
function Mobile:settings()
 prefs.OnClientEvent:Connect(function(op,data)
  if op=="Load" and not self.ready then
   local values=S.clean(data)
   for k,v in pairs(values) do if not self.dirty[k] then Input.settings[k]=v end end
   self.ready=true self.nextSave=os.clock()+.48
   self.menu.message.Text="Preferências carregadas"
   if self.menu.shade.Visible then self.menu:render(self.menu.page) end
   self:layout() self:flush()
  elseif op=="Local" then
   self.localOnly=true self.menu.message.Text="Ajustes nesta sessão"
  elseif op=="Saved" then
   self.localOnly=false self.menu.message.Text="Salvo"
  end
 end)
 prefs:FireServer("Get")
 task.delay(8,function()
  if not self.ready then
   self.menu.message.Text="Ajustes nesta sessão" prefs:FireServer("Get")
  end
 end)
end
function Mobile:change(k,value)
 self.dirty[k]=true self.pending[k]=true Input.settings[k]=value
 self.menu.message.Text=self.localOnly and "Ajustes nesta sessão" or "Alterações pendentes"
end
function Mobile:adjust(k,d)
 local rule=S.limits[k]
 if type(rule)=="boolean" then self:change(k,not Input.settings[k])
 else self:change(k,math.clamp(Input.settings[k]+rule[3]*d,rule[1],rule[2])) end
 if k=="auto" then Input.manual=false end
 self:layout()
 self.revision=(self.revision or 0)+1
 local version=self.revision
 task.delay(1.5,function() if version==self.revision then self:flush() end end)
end
function Mobile:showControls(show)
 self.group.Visible=show self.top.Visible=show and not self.editing
 self.run.Visible=show and not self.editing and not Input.settings.auto
 self.pad.Visible=show and not self.editing and self.fallback==true
 self.orbit.Visible=show and not self.editing
end
function Mobile:modeChanged()
 local touch=Input.mode=="Touch"
 self.screen.Enabled=touch
 if self.menu.shade.Visible and not touch then self.menu:open(false) end
 if self.editing and not touch then self:edit(false) end
 local desktop=self.ui
 desktop.hud.Visible=not touch and not desktop.hidden
 desktop.help.Visible=desktop.hud.Visible
 if touch then
  desktop.debug.Visible=false desktop.options.Visible=false self:layout()
 end
 if Input.mode=="Gamepad" then
  for i,l in ipairs(self.hints) do l.Text=self.padHints[i] end
 else
  for i,l in ipairs(self.hints) do l.Text=self.pcHints[i] end
 end
 if self.fallback then pcall(function() Gui.TouchControlsEnabled=not touch end) end
end
function Mobile:feedback(k,down)
 local b=self.buttons[k]
 if not b then return end
 if b.tween then b.tween:Cancel() end
 b.tween=Tween:Create(b.scale,TweenInfo.new(.065,Enum.EasingStyle.Quad),{Scale=down and .8 or 1})
 b.tween:Play()
 b.outline.Color=(down or (self.editing and self.selected==k)) and W.white or W.ink
end
function Mobile:signal(s,v)
 if Input.mode~="Touch" or not Input.settings.haptic or not self.haptic then return end
 local strong=s=="Landing" and v>=C.Land.Hard
 if not (strong or s=="Jump" or s=="Dash" or s=="AirDash" or s=="WallJump" or s=="Slide" or s=="Roll" or s=="Vault" or s=="Mantle") then return end
 local now=os.clock()
 if now<(self.nextPulse or 0) then return end
 self.nextPulse=now+.105
 pcall(function() self.haptic:Play() end)
end
function Mobile:cancel()
 if self.hands then
  for t,h in pairs(self.hands) do
   if h.watch then h.watch:Disconnect() end
   if h.key then self:feedback(h.key,false) end
  end
  table.clear(self.hands)
 end
 self.debugFinger=nil self.cameraTouch=nil self.stickTouch=nil self.dragTouch=nil
 if self.stickBase then self.stickBase.Visible=false end
 Camera:clear()
end
function Mobile:stop(t,cancel)
 local h=self.hands[t]
 if not h then return end
 self.hands[t]=nil
 if h.watch then h.watch:Disconnect() end
 if h.kind=="button" then
  Input:release(t,cancel)
  if not Input.held[h.key] then self:feedback(h.key,false) end
 elseif h.kind=="drag" then self.dragTouch=nil
 elseif h.kind=="view" then self.cameraTouch=nil
 elseif h.kind=="stick" then
  self.stickTouch=nil Input.stick=Vector2.zero self.stickBase.Visible=false
 end
end
function Mobile:track(t,kind,key)
 if not began(t) or self.hands[t] or not self.screen.Enabled then return false end
 local h={kind=kind,key=key,first=point(t),last=point(t)}
 self.hands[t]=h
 h.watch=t:GetPropertyChangedSignal("UserInputState"):Connect(function()
  local state=t.UserInputState
  if state==Enum.UserInputState.Cancel or state==Enum.UserInputState.End then self:stop(t,state==Enum.UserInputState.Cancel) end
 end)
 return h
end
function Mobile:action(t,k)
 if self.cameraTouch==t then self:stop(t,true) end
 if self.editing then
  if self.dragTouch then return end
  local h=self:track(t,"drag",k)
  if not h then return end
  self.dragTouch=t self.selected=k h.origin=self.positions[k].pos
  self:layout()
 elseif not Input.paused then
  local h=self:track(t,"button",k)
  if h and Input:press(k,t) then self:feedback(k,true) end
 end
end
function Mobile:move(t)
 local h=self.hands[t]
 if not h then return end
 local v=point(t)
 local size=self.root.AbsoluteSize
 if h.kind=="view" then Camera:drag(v-h.last,math.min(size.X,size.Y))
 elseif h.kind=="drag" then self:layout(h.key,h.origin+v-h.first)
 elseif h.kind=="stick" then
  local radius=self.stickBase.AbsoluteSize.X*.5
  local d=(v-h.first)/math.max(1,radius)
  if d.Magnitude>1 then d=d.Unit end
  self.stickKnob.Position=UDim2.fromScale(.5+d.X*.5,.5+d.Y*.5)
  Input.stick=V(d.X,-d.Y)
 end
 h.last=v
end
function Mobile:layout(drag,where)
 local v=self.root.AbsoluteSize
 if v.X<130 or v.Y<120 then return end
 local prefsNow=Input.settings
 local positions=Layout.solve(v.X,v.Y,prefsNow,drag,where)
 self.positions=positions
 if drag then
  for key,slot in pairs(positions) do
   self:change(key.."X",slot.pos.X/v.X) self:change(key.."Y",slot.pos.Y/v.Y)
  end
 end
 for key,b in pairs(self.buttons) do
  local entry=positions[key]
  local diameter=entry.r*2
  W.place(b.button,entry.pos.X,entry.pos.Y,diameter,diameter)
  b.button.BackgroundTransparency=1-prefsNow.opacity
  b.outline.Transparency=(1-prefsNow.opacity)*.62
  if self.editing then
   b.outline.Color=self.selected==key and W.white or W.ink
   b.face.Visible=true b.status.Visible=false b.button.BackgroundColor3=b.color
  end
 end
 local compact=v.X<620
 self.info.Visible=not compact
 self.barScale.Scale=math.clamp(v.Y/390,.83,1.28)
 self.editScale.Scale=math.min((v.X*.46-8)/216,(v.Y-14)/245,1.36)
 self.run.Position=UDim2.fromScale(.32,.20)
 local d=math.clamp(v.Y*.25,72,142)
 self.stickBase.Size=UDim2.fromOffset(d,d)
 self.menu:resize()
 self:showControls(not self.menu.shade.Visible)
 if self.editing then
  local names={jump="PULO",slide="SLIDE",dash="DASH"}
  self.selection.Text=names[self.selected].."   "..math.floor(prefsNow[self.selected.."Size"]*100+.5).."%"
 end
end
function Mobile:edit(active)
 self.editing=active self.editor.Visible=active self.selected="jump"
 Input:pause("editing",active)
 self:layout()
 for key in pairs(self.buttons) do self:feedback(key,false) end
 if not active then self:flush() end
end
function Mobile:buildEditor()
 local frame=W.make(self.root,"Frame","Editar",W.ink,UDim.new(0,16))
 self.editor=frame frame.Visible=false frame.Active=true frame.ZIndex=6
 frame.Size=UDim2.fromOffset(216,245) frame.AnchorPoint=V(.5,.5) frame.Position=UDim2.fromScale(.25,.5)
 self.editScale=Instance.new("UIScale",frame)
 W.text(frame,"ARRASTE UM BOTÃO",6,11,204,28,16,W.mint)
 self.selection=W.text(frame,"PULO",8,43,200,30,16)
 W.button(frame,"−",15,80,89,42,function() self:adjust(self.selected.."Size",-1) end).TextSize=25
 W.button(frame,"+",111,80,89,42,function() self:adjust(self.selected.."Size",1) end).TextSize=23
 W.button(frame,"RESTAURAR LAYOUT",15,135,185,40,function()
  for _,k in ipairs(S.keys) do
   self:change(k.."X",0) self:change(k.."Y",0) self:change(k.."Size",1)
  end
  self:change("size",1) self:layout()
 end)
 W.button(frame,"PRONTO",15,187,185,42,function() self:edit(false) end,W.mint).TextColor3=W.ink
end
function Mobile:joystick()
 local gui=player:WaitForChild("PlayerGui")
 local function hideJump(b)
  if b.Name~="JumpButton" or not b:IsA("GuiButton") or not b:FindFirstAncestor("TouchGui") then return end
  b.Visible=false
  b:GetPropertyChangedSignal("Visible"):Connect(function() if b.Visible then b.Visible=false end end)
 end
 gui.DescendantAdded:Connect(hideJump)
 local native=gui:FindFirstChild("TouchGui")
 if native then for _,b in ipairs(native:GetDescendants()) do hideJump(b) end end
 task.spawn(function()
  local ok,controls=pcall(function()
   local pm=player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule",6)
   if not pm then return end
   local controller=require(pm):GetControls()
   if typeof(controller:GetMoveVector())=="Vector3" then return controller end
  end)
  if ok and controls then Input.controls=controls
  else
   self.fallback=true
   if Input.mode=="Touch" then pcall(function() Gui.TouchControlsEnabled=false end) end
   self:layout()
  end
 end)
end
function Mobile:init(ui)
 self.ui=ui self.hints={} self.pcHints={}
 for _,l in ipairs(ui.help:GetChildren()) do
  if l:IsA("TextLabel") then table.insert(self.hints,l) end
 end
 table.sort(self.hints,function(a,b) return a.Position.Y.Offset<b.Position.Y.Offset end)
 for i,l in ipairs(self.hints) do self.pcHints[i]=l.Text end
 self.padHints={"L  mover     R  câmera","A  salto / borda      X  impulso","B  slide / rolamento","RT / L3  sprint",C.Test and "↓  checkpoint" or "RUSH IT!"}
 local screen=Instance.new("ScreenGui")
 screen.Name="RushItTouch" screen.ResetOnSpawn=false screen.DisplayOrder=6
 screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets screen.ClipToDeviceSafeArea=true
 screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling screen.Enabled=false
 screen.Parent=player:WaitForChild("PlayerGui") self.screen=screen
 local root=W.make(screen,"Frame","Área segura")
 root.Size=UDim2.fromScale(1,1) self.root=root
 self.orbit=W.make(root,"Frame","Câmera")
 self.orbit.Active=true self.orbit.Position=UDim2.fromScale(.5,0) self.orbit.Size=UDim2.fromScale(.5,1)
 self.orbit.InputBegan:Connect(function(t)
  if self.cameraTouch or Input.paused or not began(t) then return end
  -- Não capture o mesmo dedo que iniciou um comando sobre a superfície da câmera.
  local at=point(t)
  local function inside(b)
   local d=at-b.AbsolutePosition
   return b.Visible and d.X>=0 and d.Y>=0 and d.X<=b.AbsoluteSize.X and d.Y<=b.AbsoluteSize.Y
  end
  if inside(self.top) then return end
  for _,b in pairs(self.buttons) do if inside(b.button) then return end end
  if self:track(t,"view") then self.cameraTouch=t end
 end)
 self.pad=W.make(root,"Frame","Alternativo")
 self.pad.Active=true self.pad.Visible=false self.pad.Size=UDim2.fromScale(.5,1)
 self.stickBase=W.make(self.pad,"Frame","Base",W.ink,UDim.new(.5,0))
 self.stickBase.AnchorPoint=V(.5,.5) self.stickBase.BackgroundTransparency=.45 self.stickBase.Visible=false
 self.stickKnob=W.make(self.stickBase,"Frame","Direção",W.white,UDim.new(.5,0))
 self.stickKnob.AnchorPoint=V(.5,.5) self.stickKnob.Size=UDim2.fromScale(.43,.43)
 self.pad.InputBegan:Connect(function(t)
  if not self.stickTouch and not Input.paused and self:track(t,"stick") then
   self.stickTouch=t self.stickBase.Visible=true
   local p=point(t)-self.pad.AbsolutePosition
   self.stickBase.Position=UDim2.fromOffset(p.X,p.Y) self.stickKnob.Position=UDim2.fromScale(.5,.5)
  end
 end)
 self.group=W.make(root,"Frame","Ações") self.group.Size=UDim2.fromScale(1,1) self.group.ZIndex=3
 for _,k in ipairs(S.keys) do
  local b=W.action(self.group,k) self.buttons[k]=b
  b.button.InputBegan:Connect(function(t) self:action(t,k) end)
 end
 self.run=W.button(root,"CORRER",0,0,90,40,function()
  Input.manual=not Input.manual
 end)
 self.run.AnchorPoint=V(.5,.5) self.run.ZIndex=4
 self.top=W.place(W.make(root,"Frame","Painel"),-8,6,238,42)
 self.top.AnchorPoint=V(1,0) self.top.Position=UDim2.new(1,-8,0,6) self.top.ZIndex=4
 self.barScale=Instance.new("UIScale",self.top)
 self.info=W.text(self.top,"",0,0,101,38,13,W.mint)
 self.info.BackgroundColor3=W.ink self.info.BackgroundTransparency=.23
 Instance.new("UICorner",self.info).CornerRadius=UDim.new(0,11)
 self.speed=W.text(self.top,"00",106,0,71,38,16,W.white)
 self.speed.Active=true
 self.speed.InputBegan:Connect(function(t)
  if not began(t) or Input.paused then return end
  self.debugFinger=t
  task.delay(.62,function()
   if self.debugFinger==t and not Input.paused and self.screen.Enabled then ui:toggle("debug") end
  end)
 end)
 self.speed.InputEnded:Connect(function(t) if self.debugFinger==t then self.debugFinger=nil end end)
 self.speed.BackgroundColor3=W.ink self.speed.BackgroundTransparency=.2
 Instance.new("UICorner",self.speed).CornerRadius=UDim.new(0,11)
 local options=W.button(self.top,"•••",182,0,55,38,function() self.menu:open(true) end,W.ink)
 options.TextColor3=W.mint options.TextSize=21
 self.menu=Menu.new(self)
 -- O ponteiro do joystick é independente dos botões e do dedo que gira a câmera.
 UIS.TouchStarted:Connect(function(t)
  if Input.mode~="Touch" and UIS.PreferredInput==Enum.PreferredInput.Touch then Input:use("Touch") end
  if Input.mode=="Touch" and not Input.paused and t.Position.X<root.AbsolutePosition.X+root.AbsoluteSize.X*.5 then
   Input.freshStick=true
  end
 end)
 self:buildEditor()
 UIS.TouchMoved:Connect(function(t) self:move(t) end)
 UIS.TouchEnded:Connect(function(t) self:stop(t,false) end)
 root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
  if self.screen.Enabled then self:layout() end
 end)
 Input.view=self
 self:modeChanged()
 if UIS.TouchEnabled then
  self:joystick()
  pcall(function()
   local h=Instance.new("HapticEffect") h.Type=Enum.HapticEffectType.UIClick h.Parent=workspace self.haptic=h
  end)
 end
 self:settings()
end
function Mobile:step(m,dt)
 if not self.screen.Enabled or self.editing or self.menu.shade.Visible then return end
 self.rate-=dt if self.rate>0 then return end self.rate=.04
 self.run.Text=Input.manual and "SPRINT ✓" or "CORRER"
 self.run.TextColor3=Input.manual and W.mint or W.white
 local v=m.root.AssemblyLinearVelocity
 self.speed.Text=string.format("%02d s/s",math.sqrt(v.X^2+v.Z^2)+.5)
 self.info.Text=m.combo>1 and ("×"..m.combo.."  COMBO") or ("PISTA  "..(player:GetAttribute("RushArea") or 1))
 local b=self.buttons.dash
 local cd=m.grounded and math.max(0,m.dashCD-m.now) or 0
 local lock=m.low or m.path or m.mods.lock>=0 or m.mods.blocked[m.grounded and "Dash" or "AirDash"]
 local ok=not lock and cd<=0 and (m.grounded or m.airReady)
 b.face.Visible=ok b.status.Visible=not ok
 b.status.Text=cd>0 and string.format("%.1f",cd) or "—"
 b.button.BackgroundColor3=ok and b.color or W.panel
end
return Mobile
