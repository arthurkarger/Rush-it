local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local Input=require(script.Parent.InputController)
local Player=game:GetService("Players").LocalPlayer
local ui={lines={},tick=0}
local W=require(script.Parent.TouchWidgets)
local light=W.white
local offset=UDim2.fromOffset
local half=UDim2.fromScale(.5,.5)
local function panel(screen,title,key,w,h)
 local frame=W.make(screen,"Frame",title)
 local corner=key~="F2"
 frame.Visible=false frame.AnchorPoint=Vector2.new(.5,.5) frame.Position=half
 if corner then frame.AnchorPoint=Vector2.new(0,1) end
 frame.Size=offset(w,h) frame.ZIndex=4
 local scale=Instance.new("UIScale",frame)
 local function fit()
  local v=screen.AbsoluteSize
  scale.Scale=math.max(.1,math.min((v.X-28)/(w+18),(v.Y-24)/(h+38),corner and 1.12 or 1.36))
 end
 screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit) fit()
 W.panel(frame,w,h)
 local heading=W.heading(frame,title,4,-19,212)
 heading.ZIndex=2
 W.paper(frame,w-91,5,75,34,W.deep,3,.08,.1)
 W.text(frame,key,w-90,6,72,32,20,W.white,true).Rotation=3
 return frame
end
function ui:init(settings)
 local screen=Instance.new("ScreenGui")
 screen.Name="RushItPractice" screen.ResetOnSpawn=false screen.DisplayOrder=3
 screen.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets screen.ClipToDeviceSafeArea=true
 screen.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
 screen.Parent=Player:WaitForChild("PlayerGui")
 self.screen=screen
 self.hud=panel(screen,"MOVIMENTO","H",391,254)
 W.paper(self.hud,-6,54,388,51,W.red,-2,.03,.055,20)
 self.speed=W.text(self.hud,"",2,48,156,65,33,W.white,true)
 self.speed.Rotation=-3
 self.state=W.text(self.hud,"",147,51,223,50,25,W.white,true)
 self.state.Rotation=-2
 local line=W.place(W.make(self.hud,"Frame","Momentum",W.coal),21,112,345,5)
 self.fill=W.make(line,"Frame","Reserva",W.white)
 self.status=W.text(self.hud,"",12,125,364,26,15)
 self.controls=W.text(self.hud,"",15,159,361,81,15)
 self.controls.LineHeight=1.35
 self.debug=panel(screen,"DIAGNÓSTICO","F3",372,233)
 self.stats=W.text(self.debug,"",18,45,340,177,16)
 self.stats.TextXAlignment=Enum.TextXAlignment.Left self.stats.Font=Enum.Font.Code
 self.stats.LineHeight=1.2
 self.options=panel(screen,"CÂMERA","F2",371,244)
 self.items={}
 local function focus(active)
  for _,row in ipairs(self.items) do
   row.paint(row==active and W.red or W.coal)
  end
 end
 for i,entry in ipairs({{"Shake","Impacto"},{"Bank","Inclinação"},{"FovScale","FOV dinâmico"},{"Lines","Linhas de velocidade"}}) do
  local key,title=entry[1],entry[2]
  local row={dest=offset(12-(i%2)*6,46+(i-1)*46)}
  self.items[i]=row
  row.frame=W.place(W.make(self.options,"Frame",key),0,0,349,46)
  row.frame.Position=row.dest
  local function update()
   row.value.Text=math.floor(settings[key]*100+.5).."%"
  end
  local button,label,art
  button,row.paint,label,art=W.button(row.frame,title,0,0,349,46,function()
   settings[key]=settings[key]>.5 and .5 or (settings[key]>0 and 0 or 1)
   focus(row) update()
  end,W.coal,22,-1)
  W.place(label,22,1,222,44) label.Font=Enum.Font.GothamBold label.TextSize=17
  label.TextXAlignment=Enum.TextXAlignment.Left label.Rotation=-1
  W.paper(art,247,6,80,32,W.white,3,.09,.05)
  row.value=W.text(art,"",242,4,88,35,22,W.ink,true)
  row.value.Rotation=3
  button.MouseEnter:Connect(function() focus(row) end)
  update()
 end
 focus(self.items[1])
 for i=1,26 do
  local b=Instance.new("Frame") b.AnchorPoint=Vector2.new(.5,.5) b.BorderSizePixel=0
  b.BackgroundColor3=light b.Visible=false b.Parent=screen
  local a=(i+.4*math.random())*2*math.pi/26
  self.lines[i]={bar=b,t=math.random(),x=math.cos(a),y=math.sin(a),k=1+math.random()*1.4}
 end
end
function ui:wind(k,dt)
 local budget=Input.mode=="Touch" and Input.settings.quality*8 or 26
 if budget==24 then budget=26 end
 for i,d in ipairs(self.lines) do
  local b=d.bar
  b.Visible=k>.035 and i<=budget
  if b.Visible then
   d.t=(d.t+dt*d.k*(1+k))%1
   local r=.38+.23*d.t
   local wx=d.x*self.screen.AbsoluteSize.X
   local wy=d.y*self.screen.AbsoluteSize.Y
   b.Rotation=math.deg(math.atan2(wy,wx))
   b.Position=UDim2.fromScale(.5+d.x*r,.5+d.y*r)
   b.Size=UDim2.fromOffset(14+k*49*d.k,1.5)
   b.BackgroundTransparency=1-.57*k*math.sin(math.pi*d.t)
  end
 end
end
function ui:modeChanged(touch)
 if touch then self.debug.Visible=false self.options.Visible=false self.hud.Visible=false end
end
function ui:toggle(k)
 local target=self[k]
 local show=not target.Visible
 self.debug.Visible=false self.options.Visible=false self.hud.Visible=false
 if not show then return end
 target.Visible=true
 W.enter(target,k=="options" and half or UDim2.new(0,16,1,-15),-1)
 if k=="options" then
  for i,row in ipairs(self.items) do W.enter(row.frame,row.dest,1,i) end
 end
 self.tick=0
end
function ui:step(m,dt)
 if Input.mode=="Touch" or not (self.hud.Visible or self.debug.Visible) then return end
 self.tick-=dt if self.tick>0 then return end self.tick=.05
 local live=m.root.AssemblyLinearVelocity
 local s=M.flat(live).Magnitude
 local cd=math.max(0,m.dashCD-m.now)
 if self.hud.Visible then
  self.speed.Text=string.format("%02d studs/s",math.floor(s+.5))
  self.state.Text=m.f.state..(m.low and m.f.state=="Walk" and " • baixo" or "")
  self.fill.Size=UDim2.fromScale(math.clamp(s/C.Run.Boost,0,1),1)
  self.fill.BackgroundColor3=s>C.Run.Limit and W.red or W.white
  self.status.Text=string.format("Dash  %s     Ar  %s     Combo  ×%d",cd>0 and string.format("%.1fs",cd) or "OK",m.airReady and "OK" or "—",m.combo)
  local pad=Input.mode=="Gamepad"
  local commands=pad and "L / R   mover e olhar     RT ou L3   correr\nA   saltar     X   impulso     B   slide / rolar" or "WASD   mover     Shift   correr     Espaço   saltar\nQ   impulso     C ou Ctrl   slide / rolar"
  self.controls.Text=commands.."\n"..(C.Test and (pad and "↓   centro" or "Backspace   centro     ") or "")..(pad and "" or "F2   câmera     F3   dados")
 end
 if self.debug.Visible then
  local n=m.contact and m.contact.n or (m.floor and m.floor.Normal or Vector3.zero)
  self.stats.Text=string.format("H %05.1f    V %+06.1f    t %.2f\n%s > %s\nChão %s    parede %s    baixo %s\nN (%.2f, %.2f, %.2f)\nQ %.2f  slide %.2f  borda %.2f\nAr %s   saltos na parede %d/%d\nCoyote %.2f    buffer %.2f\nMultiplicador %.2f    combo %d",
   s,live.Y,m.f.age,m.f.prev,m.f.state,m.grounded and "sim" or "não",m.contact and (m.side<0 and "E" or (m.side>0 and "D" or "F")) or "-",m.low and "sim" or "não",n.X,n.Y,n.Z,cd,math.max(0,m.slideCD-m.now),math.max(0,m.climbCD-m.now),m.airReady and "sim" or "não",m.jumps,C.Wall.Jumps,math.max(0,m.coyote-m.now),math.max(0,m.jumpUntil-m.now),m.mods.speed,m.combo)
 end
end
return ui
