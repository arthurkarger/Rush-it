local R=game:GetService("ReplicatedStorage"):WaitForChild("RushIt").Shared
local C=require(R.Config)
local M=require(R.MovementMath)
local Input=require(script.Parent.InputController)
local Player=game:GetService("Players").LocalPlayer
local ui={lines={},tick=0}
local rgb=Color3.fromRGB
local navy,light,cyan,gold=rgb(19,24,36),rgb(247,250,255),rgb(82,239,221),rgb(255,209,65)
local function box(parent,x,y,w,h,anchor)
 local b=Instance.new("Frame")
 b.BorderSizePixel=0 b.BackgroundColor3=navy b.BackgroundTransparency=.12
 b.Size=UDim2.fromOffset(w,h) b.Position=UDim2.new(anchor or 0,x,1,y)
 b.Parent=parent
 Instance.new("UICorner",b).CornerRadius=UDim.new(0,9)
 local edge=Instance.new("UIStroke",b) edge.Thickness=2 edge.Color=Color3.new(.025,.042,.069)
 return b
end
local function label(p,x,y,w,h,str,size,col,button)
 local l=Instance.new(button and "TextButton" or "TextLabel")
 l.Name=str:sub(1,12) l.Position=UDim2.fromOffset(x,y) l.Size=UDim2.fromOffset(w,h)
 l.BackgroundTransparency=1 l.TextColor3=col or light l.TextSize=size l.Font=Enum.Font.GothamBold
 l.TextXAlignment=Enum.TextXAlignment.Left l.TextStrokeTransparency=.63 l.Text=str l.Parent=p
 return l
end
function ui:init(settings)
 local screen=Instance.new("ScreenGui")
 screen.Name="RushItPractice" screen.ResetOnSpawn=false screen.DisplayOrder=3
 screen.Parent=Player:WaitForChild("PlayerGui")
 self.screen=screen
 self.hud=box(screen,20,-155,270,132)
 self.title=label(self.hud,14,5,236,19,"RUSH IT!   /   01  CORRIDA",13,cyan)
 self.speed=label(self.hud,12,22,76,44,"00",38)
 label(self.hud,86,38,72,20,"studs/s",13)
 self.combo=label(self.hud,174,32,85,26,"",19,gold)
 local rail=box(self.hud,14,-62,242,8) rail.BackgroundColor3=rgb(60,78,96)
 self.fill=Instance.new("Frame",rail) self.fill.BorderSizePixel=0 self.fill.BackgroundColor3=cyan
 self.state=label(self.hud,14,83,242,21,"Idle",18)
 self.dash=label(self.hud,14,106,125,21,"",14,cyan)
 self.air=label(self.hud,142,106,120,21,"",14,cyan)
 self.help=box(screen,-304,-155,284,132,1)
 label(self.help,14,7,252,22,"SHIFT correr    Q impulso    C slide",14)
 label(self.help,14,31,260,22,"ESPAÇO saltar / transpor / subir",14)
 label(self.help,14,55,260,22,"C antes de cair    •    cambalhota",14)
 label(self.help,14,79,264,22,C.Test and "1–7 pistas    BACKSPACE voltar" or "CTRL também ativa o slide",14,gold)
 label(self.help,14,103,260,22,"F2 câmera    F3 debug    H ocultar",14,cyan)
 self.debug=box(screen,20,-350,348,181) self.debug.Visible=false
 self.stats=label(self.debug,12,7,329,166,"",14)
 self.stats.Font=Enum.Font.Code self.stats.TextWrapped=true self.stats.TextSize=13
 self.debugScale=Instance.new("UIScale",self.debug)
 self.options=box(screen,-303,-342,283,173,1) self.options.Visible=false
 label(self.options,14,6,256,25,"CÂMERA   /   clique para ajustar",14,cyan)
 for i,option in ipairs({{"Shake","Impacto"},{"Bank","Inclinação"},{"FovScale","FOV dinâmico"},{"Lines","Linhas de velocidade"}}) do
  local key,title=option[1],option[2]
  local b=label(self.options,14,31+(i-1)*34,251,32,title,15,light,true)
  local function refresh() b.Text=title.."   •   "..math.floor(settings[key]*100+.5).."%" end
  b.Activated:Connect(function()
   settings[key]=settings[key]>.5 and .5 or (settings[key]>0 and 0 or 1) refresh()
  end) refresh()
 end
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
   local r=.425+.165*d.t
   local wx=d.x*self.screen.AbsoluteSize.X
   local wy=d.y*self.screen.AbsoluteSize.Y
   b.Rotation=math.deg(math.atan2(wy,wx))
   b.Position=UDim2.fromScale(.5+d.x*r,.5+d.y*r)
   b.Size=UDim2.fromOffset(8+k*19*d.k,1.24)
   b.BackgroundTransparency=1-.34*k*math.sin(math.pi*d.t)
  end
 end
end
function ui:toggle(k)
 if k=="hud" then self.hidden=self.hud.Visible end
 self[k].Visible=not self[k].Visible
 if k=="hud" then self.help.Visible=self.hud.Visible end
end
function ui:step(m,dt)
 if Input.mode=="Touch" and not self.debug.Visible then return end
 self.tick-=dt if self.tick>0 then return end self.tick=.05
 local live=m.root.AssemblyLinearVelocity
 local s=M.flat(live).Magnitude
 local id=Player:GetAttribute("RushArea") or 1
 self.title.Text=string.format("RUSH IT!   /   %02d  %s",id,C.Course.Names[id] or "")
 self.speed.Text=string.format("%02d",math.floor(s+.5))
 self.fill.Size=UDim2.fromScale(math.clamp(s/C.Run.Boost,0,1),1)
 self.fill.BackgroundColor3=s>C.Run.Limit and gold or cyan
 self.combo.Text=m.combo>1 and ("×"..m.combo.."  LINK") or ""
 self.state.Text=m.f.state..(m.low and m.f.state=="Walk" and "  •  baixo" or "")
 local cd=math.max(0,m.dashCD-m.now)
 self.dash.Text=cd>0 and string.format("DASH   %.1fs",cd) or "DASH   OK"
 self.air.Text=m.airReady and "AIR   OK" or "AIR   —"
 self.dash.TextColor3=cd>0 and light or cyan self.air.TextColor3=m.airReady and cyan or light
 if self.debug.Visible then
  local touch=Input.mode=="Touch"
  self.debugScale.Scale=touch and math.clamp(self.screen.AbsoluteSize.Y/620,.52,.85) or 1
  self.debug.Position=touch and UDim2.fromOffset(9,8) or UDim2.new(0,20,1,-350)
  local n=m.contact and m.contact.n or (m.floor and m.floor.Normal or Vector3.zero)
  self.stats.Text=string.format("H %05.1f    V %+06.1f    t %.2f\n%s > %s\nChão %s    parede %s    baixo %s\nN (%.2f, %.2f, %.2f)\nQ %.2f  slide %.2f  borda %.2f\nAr %s   saltos na parede %d/%d\nCoyote %.2f    buffer %.2f\nMomentum %02d/%d  x%.2f\n%s",
   s,live.Y,m.f.age,m.f.prev,m.f.state,m.grounded and "sim" or "não",m.contact and (m.side<0 and "E" or (m.side>0 and "D" or "F")) or "-",m.low and "sim" or "não",n.X,n.Y,n.Z,cd,math.max(0,m.slideCD-m.now),math.max(0,m.climbCD-m.now),m.airReady and "sim" or "não",m.jumps,C.Wall.Jumps,math.max(0,m.coyote-m.now),math.max(0,m.jumpUntil-m.now),math.floor(m.vel.Magnitude+.5),C.Run.Limit,m.mods.speed,table.concat(m.recent," > "))
 end
end
return ui
