local Tween=game:GetService("TweenService")
local W={}
local rgb=Color3.fromRGB
local ink,white,red,deep,coal=rgb(8,8,8),rgb(255,255,255),rgb(255,0,43),rgb(204,0,31),rgb(41,41,41)
W.ink=ink W.white=white W.red=red W.deep=deep W.coal=coal
local center=Vector2.new(.5,.5)
local half=UDim2.fromScale(.5,.5)
local full=UDim2.fromScale(1,1)
local offset=UDim2.fromOffset
function W.make(parent,kind,name,bg,radius)
 local f=Instance.new(kind)
 f.Name=name f.BackgroundColor3=bg or ink f.BackgroundTransparency=bg and 0 or 1
 f.BorderSizePixel=0
 if kind=="TextLabel" or kind=="TextButton" then
  f.Text="" f.Font=Enum.Font.GothamBold f.TextSize=14 f.TextColor3=white
 end
 if radius then Instance.new("UICorner",f).CornerRadius=radius end
 f.Parent=parent
 return f
end
function W.place(f,x,y,w,h)
 f.Position=offset(x,y) f.Size=offset(w,h) return f
end
function W.text(parent,text,x,y,w,h,n,color,display)
 local f=W.place(W.make(parent,"TextLabel","Texto"),x,y,w,h)
 f.Text=text f.TextSize=n or 14 f.TextColor3=color or white
 if display then f.Font=Enum.Font.Bangers end
 return f
end
function W.tween(f,goal,t,delay)
 local tween=Tween:Create(f,TweenInfo.new(t,Enum.EasingStyle.Quad,Enum.EasingDirection.Out,0,false,delay or 0),goal)
 tween:Play()
 return tween
end
function W.enter(f,dest,direction,index)
 f.Position=dest+offset(direction*40,-direction*11)
 W.tween(f,{Position=dest},.145,(index or 0)*.009)
end
-- Máscara binária de recorte. A cor é sólida, sem transição tonal.
local steps={}
local function cut(f,a,b,angle)
 local key=a*10000+b
 local mask=steps[key]
 if not mask then
  local point=NumberSequenceKeypoint.new
  local v={point(0,a>0 and 1 or 0)}
  if a>0 then
   table.insert(v,point(a-.0002,1)) table.insert(v,point(a,0))
  end
  if b>0 then
   table.insert(v,point(1-b,0)) table.insert(v,point(1-b+.0002,1))
  end
  table.insert(v,point(1,b>0 and 1 or 0))
  mask=NumberSequence.new(v) steps[key]=mask
 end
 local edge=Instance.new("UIGradient")
 edge.Transparency=mask edge.Rotation=angle or 45 edge.Parent=f
 return f
end
function W.paper(p,x,y,w,h,bg,tilt,a,b,angle)
 local shape=W.place(W.make(p,"Frame","Recorte",bg),x,y,w,h)
 shape.Rotation=tilt or 0
 return cut(shape,a or .06,b or .04,angle or 25)
end
function W.panel(p,w,h)
 W.paper(p,3,3,w+3,h+3,deep,1,.04,.09,30)
 W.paper(p,-4,-3,w+6,h+6,white,-.7,.036,.081,30)
 W.paper(p,0,0,w,h,ink,-.7,.036,.081,30)
end
function W.heading(p,title,x,y,width)
 local h=W.place(W.make(p,"Frame","Título"),x,y,width,52)
 W.paper(h,3,9,width,43,ink,-5,.03,.11)
 W.paper(h,-5,4,width+3,41,red,-3,.06,.05)
 W.paper(h,0,0,width-8,42,white,-5,.02,.11)
 local t=W.text(h,title,3,-3,width-16,48,36,ink,true)
 t.Rotation=-5
 return h
end
local function hit(parent,name)
 local b=W.make(parent,"TextButton",name)
 b.Active=true b.Selectable=false b.AutoButtonColor=false
 return b
end
-- O retângulo de entrada permanece imóvel. Só o recorte interno se move.
function W.button(p,str,x,y,w,h,fn,bg,n,tilt)
 local b=W.place(hit(p,str),x,y,w,h)
 local art=W.make(b,"Frame","Arte")
 art.AnchorPoint=center art.Position=half art.Size=full
 local scale=Instance.new("UIScale",art)
 local base=bg or coal
 local plate=W.paper(art,1,3,w-2,h-6,base,tilt or -2,.10,.07,36)
 local glyph=W.text(art,str,0,0,w,h,n or 22,white,true)
 glyph.Rotation=tilt or -2
 local pressed=false
 local function paint(on)
  if pressed==on then return end
  pressed=on
  plate.BackgroundColor3=on and (base==white and red or white) or base
  glyph.TextColor3=plate.BackgroundColor3==white and ink or white
  W.tween(scale,{Scale=on and .92 or 1},on and .055 or .085)
  W.tween(art,{Position=on and half+offset(2,-2) or half},.068)
 end
 glyph.TextColor3=base==white and ink or white
 b.InputBegan:Connect(function(input)
  local t=input.UserInputType
  if t==Enum.UserInputType.Touch or t==Enum.UserInputType.MouseButton1 then paint(true) end
 end)
 b.InputEnded:Connect(function(input)
  local t=input.UserInputType
  if t==Enum.UserInputType.Touch or t==Enum.UserInputType.MouseButton1 then paint(false) end
 end)
 b.MouseLeave:Connect(function() paint(false) end)
 b.Activated:Connect(function() paint(false) fn() end)
 return b,function(color,label)
  base=color
  if label then glyph.Text=label end
  if not pressed then plate.BackgroundColor3=base glyph.TextColor3=base==white and ink or white end
 end,glyph,art
end
-- Ícones desenhados em coordenadas locais de 0 a 100. O último campo
-- identifica a tinta, para inverter o desenho sem recriar os componentes.
local function mark(b,role,x,y,w,h,rot,a,c,angle)
 local f=W.make(b.art,"Frame",role,white)
 f.AnchorPoint=center f.Position=UDim2.fromScale(x/100,y/100)
 f.Size=UDim2.fromScale(w/100,h/100) f.Rotation=rot
 if a then cut(f,a,c,angle) end
 table.insert(b[role],f)
 return f
end
local function silhouette(b,x,y,w,h,rot,a,c,angle)
 mark(b,"edge",x+1,y+2,w+7,h+6,rot+1,a,c,angle)
 mark(b,"border",x,y,w+3,h+3,rot,a,c,angle)
 mark(b,"base",x,y,w-3,h-3,rot,a,c,angle)
end
local function jump(b)
 mark(b,"accent",22,58,9,61,16,.18,.07)
 mark(b,"edge",76,42,12,60,23,.11,.13)
 silhouette(b,51,49,72,78,-9,.21,.17,39)
 mark(b,"edge",51,73,42,7,-11,.12,.1)
 mark(b,"icon",50,40,14,36,42,.03,.06)
 mark(b,"icon",64,37,13,29,-42,.05,.04)
 mark(b,"icon",52,50,12,36,11,.04,.12)
 mark(b,"icon",39,60,4,13,12)
 mark(b,"icon",63,54,4,11,12)
 mark(b,"icon",50,74,33,4,-11,.09,.06)
end
local function dash(b)
 mark(b,"accent",45,34,79,13,-15,.06,.14)
 mark(b,"edge",48,65,80,12,-6,.13,.06)
 silhouette(b,51,49,82,58,-7,.18,.18,44)
 mark(b,"accent",23,46,30,5,-7,.12,.08)
 mark(b,"accent",24,56,22,4,-7,.12,.08)
 for i=0,1 do
  local x=42+21*i
  mark(b,"icon",x,39,30,11,34,.12,.05)
  mark(b,"icon",x+2,53,32,11,-48,.08,.1)
 end
 local rail=mark(b,"edge",48,69,57,6,-7)
 local fill=W.make(rail,"Frame","Disponibilidade",red)
 fill.Size=full b.fill=fill
end
local function slide(b)
 mark(b,"accent",47,63,86,13,-10,.04,.15)
 silhouette(b,50,50,83,54,3,.16,.19,130)
 mark(b,"accent",28,41,29,5,4,.08,.12)
 mark(b,"icon",37,36,13,13,-15,.09,.12)
 mark(b,"icon",40,51,25,10,41,.17,.06)
 mark(b,"icon",55,53,22,9,-33)
 mark(b,"icon",68,53,21,8,32)
 mark(b,"icon",72,59,18,6,-3)
 mark(b,"accent",47,66,61,4,-2,.1,.06)
end
local function colorize(list,color)
 for _,obj in ipairs(list) do obj.BackgroundColor3=color end
end
local function paint(b)
 local on=b.down or b.selected
 local cold=b.locked and not b.editing
 colorize(b.edge,ink)
 colorize(b.border,on and red or (cold and coal or white))
 colorize(b.base,on and white or (cold and coal or (b.key=="jump" and red or ink)))
 colorize(b.icon,on and ink or white)
 colorize(b.accent,on and ink or (cold and deep or red))
 b.art.GroupTransparency=1-b.opacity*(cold and not on and .68 or 1)
end
function W.action(root,k)
 local button=hit(root,k) button.AnchorPoint=center
 local art=W.make(button,"CanvasGroup","Arte")
 art.AnchorPoint=center art.Position=half art.Size=full
 local b={key=k,button=button,art=art,scale=Instance.new("UIScale",art),opacity=1,
  edge={},border={},base={},icon={},accent={}}
 local draw=({jump=jump,dash=dash,slide=slide})[k]
 draw(b) paint(b)
 return b
end
function W.style(b,opacity,editing,selected)
 b.opacity=opacity b.editing=editing b.selected=selected
 if editing and b.fill then b.fill.Size=full b.fraction=nil end
 paint(b)
end
function W.press(b,down)
 b.down=down paint(b)
 local t=down and .055 or .088
 W.tween(b.scale,{Scale=down and .89 or 1},t)
 W.tween(b.art,{Position=down and UDim2.fromScale(.53,.47) or half},t)
end
function W.availability(b,ok,fraction)
 if b.locked~=(not ok) then
  local returnToReady=b.locked and ok
  b.locked=not ok paint(b)
  if returnToReady and not b.down then
   b.scale.Scale=.935 W.tween(b.scale,{Scale=1},.09)
  end
 end
 if b.fraction~=fraction then
  b.fraction=fraction b.fill.Size=UDim2.fromScale(fraction,1)
 end
end
return W
