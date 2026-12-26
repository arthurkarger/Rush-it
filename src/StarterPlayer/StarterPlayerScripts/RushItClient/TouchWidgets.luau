local W={}
local rgb=Color3.fromRGB
W.ink=rgb(18,25,43) W.panel=rgb(35,46,69) W.white=rgb(249,252,255)
W.mint=rgb(85,244,196) W.gold=rgb(255,211,61) W.sky=rgb(102,204,255)
local center=Vector2.new(.5,.5)
function W.make(parent,kind,name,bg,radius)
 local f=Instance.new(kind)
 f.Name=name f.BackgroundColor3=bg or W.ink f.BackgroundTransparency=bg and 0 or 1
 f.BorderSizePixel=0
 if kind=="TextLabel" or kind=="TextButton" then
  f.Text="" f.Font=Enum.Font.GothamBold f.TextSize=14 f.TextColor3=W.white
 end
 if radius then Instance.new("UICorner",f).CornerRadius=radius end
 f.Parent=parent
 return f
end
function W.border(b,c,t)
 local stroke=Instance.new("UIStroke")
 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 stroke.Color=c stroke.Thickness=t stroke.Parent=b
 return stroke
end
function W.place(f,x,y,w,h)
 f.Position=UDim2.fromOffset(x,y) f.Size=UDim2.fromOffset(w,h) return f
end
function W.text(parent,text,x,y,w,h,n,color)
 local f=W.place(W.make(parent,"TextLabel",text),x,y,w,h)
 f.Text=text f.TextSize=n or 14 f.TextColor3=color or W.white
 return f
end
function W.button(parent,text,x,y,w,h,fn,bg)
 local b=W.place(W.make(parent,"TextButton",text,bg or W.panel,UDim.new(0,10)),x,y,w,h)
 b.Text=text b.Active=true b.Selectable=false b.AutoButtonColor=true
 if fn then b.Activated:Connect(fn) end
 return b
end
local function line(f,x,y,len,t,angle)
 local l=W.make(f,"Frame","Traço",W.ink,UDim.new(.5,0))
 l.AnchorPoint=center l.Position=UDim2.fromScale(x,y) l.Size=UDim2.fromScale(len,t) l.Rotation=angle
end
function W.action(root,k)
 local color=({jump=W.mint,dash=W.gold,slide=W.sky})[k]
 local b=W.make(root,"TextButton",k,color,UDim.new(.5,0))
 b.Active=true b.Selectable=false b.AutoButtonColor=false b.AnchorPoint=center
 local outline=W.border(b,W.ink,3)
 local face=W.make(b,"Frame","Ícone")
 face.AnchorPoint=center face.Position=UDim2.fromScale(.5,.5) face.Size=UDim2.fromScale(1,1)
 local scale=Instance.new("UIScale",face)
 if k=="jump" then
  line(face,.5,.45,.43,.095,90) line(face,.41,.32,.33,.094,-44) line(face,.59,.32,.33,.094,44)
  line(face,.5,.73,.41,.062,0)
 elseif k=="dash" then
  for _,x in ipairs({.36,.58}) do
   line(face,x,.389,.36,.10,48) line(face,x,.611,.36,.10,-48)
  end
 else
  line(face,.5,.71,.57,.07,0) line(face,.54,.53,.37,.102,-1)
  line(face,.34,.44,.33,.09,48) line(face,.71,.483,.18,.085,-35)
  line(face,.44,.30,.162,.162,0)
 end
 local status=W.make(b,"TextLabel","Recarga")
 status.TextColor3=W.white status.TextScaled=true status.Size=UDim2.fromScale(.79,.40)
 status.Position=UDim2.fromScale(.105,.3) status.Visible=false
 return {button=b,face=face,scale=scale,color=color,outline=outline,status=status}
end
return W
