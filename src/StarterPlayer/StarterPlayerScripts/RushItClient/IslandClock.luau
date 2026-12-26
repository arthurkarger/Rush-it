-- Mesmo relógio para todos, sem mensagens de rede a cada segundo.
local R=game:GetService("ReplicatedStorage").RushIt
local W=require(script.Parent.TouchWidgets)
local Clock={}
local duration,pause=60,3
local at=UDim2.fromOffset

function Clock.sample(now,epoch)
 local phase=math.max(0,now-epoch)%(duration+pause)
 return math.max(0,duration-math.floor(phase)),1-phase%1
end

function Clock.start(ui,mobile)
 local screen=ui.screen
 local anchor=W.make(screen,"Frame","Relógio")
 anchor.AnchorPoint=Vector2.new(.5,0)
 anchor.Position=UDim2.new(.5,0,0,3)
 anchor.Size=at(250,93)
 anchor.Visible=false
 anchor.ZIndex=3
 local fit=Instance.new("UIScale",anchor)
 local function resize()
  local v=screen.AbsoluteSize
  fit.Scale=math.clamp(math.min((v.X-142)/286,v.Y/595),.43,1.12)
 end
 screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
 resize()
 local art=W.make(anchor,"Frame","Impacto")
 art.AnchorPoint=Vector2.new(.5,.5)
 art.Position=at(125,46)
 art.Size=at(250,92)
 local scale=Instance.new("UIScale",art)
 local paper=W.paper
 local red,ink,white=W.red,W.ink,W.white
 local tail=paper(art,12,25,224,42,red,-8,.14,.1,145)
 paper(art,38,13,180,61,white,3,.1,.11,33)
 local face=paper(art,33,12,182,58,ink,-3,.13,.1,30)
 local flash=paper(art,177,57,57,8,red,-12,.12,.08,25)
 local accents=W.place(W.make(art,"Frame","Faíscas"),0,0,250,92)
 for i=0,2 do
  paper(accents,18-i*5,38+i*10,22+i*4,5,i==1 and white or ink,-12,.1,.08)
  paper(accents,213+i*7,16+i*8,8,17-i*3,i==1 and ink or red,21,.09,.04)
 end
 local function title(parent,text,x,y,w,h,n,color,angle)
  local t=W.text(parent,text,x,y,w,h,n,color,true)
  t.Rotation=angle
  t.TextStrokeTransparency=.12
  t.TextStrokeColor3=ink
  return t
 end
 local digits=W.place(W.make(art,"Frame","Tempo"),0,0,250,92)
 local labels={}
 for i,x in ipairs({53,83,108,132,162}) do
  labels[i]=title(digits,"",x,10-(i-3),i==3 and 28 or 34,59,i==3 and 46 or 53,i==3 and red or white,i%2==1 and -5 or -2)
 end
 local finish=W.place(W.make(art,"Frame","Fim"),0,0,250,92)
 paper(finish,20,17,214,48,red,-4,.12,.16,34)
 paper(finish,82,60,88,26,ink,3,.12,.1)
 title(finish,"TIME'S UP!",9,8,232,58,48,white,-5)
 title(finish,"00:00",83,58,84,28,25,white,2)
 local function draw(left)
  local done=left==0
  finish.Visible=done
  digits.Visible=not done
  local stamp=string.format("%02d:%02d",math.floor(left/60),left%60)
  for i,t in ipairs(labels) do
   t.Text=stamp:sub(i,i)
   t.TextColor3=(i==3 or (left<=10 and i>=4)) and red or white
  end
  if left<=10 then
   tail.Size=at(232,54)
   flash.BackgroundColor3=white
  else
   tail.Size=at(224,42)
   flash.BackgroundColor3=red
  end
  local impact=left==duration or done
  if impact then
   W.enter(tail,at(12,25),-1,0)
   W.enter(face,at(33,12),1,2)
   W.enter(done and finish or digits,at(0,0),-1,4)
  end
  if impact or left==30 or left<=10 then
   W.enter(accents,at(0,0),1,1)
   scale.Scale=done and 1.21 or (impact and .78 or (left<=5 and 1.12 or 1.065))
   W.tween(scale,{Scale=1},.21)
  else
   flash.Position=at(184,56)
   W.tween(flash,{Position=at(177,57)},.16)
  end
 end
 local function visibility()
  anchor.Visible=R:GetAttribute("IslandEpoch")~=nil and not (ui.hud.Visible or ui.options.Visible
   or ui.debug.Visible or mobile.editor.Visible or mobile.menu.shade.Visible)
 end
 for _,panel in ipairs({ui.hud,ui.options,ui.debug,mobile.editor,mobile.menu.shade}) do
  panel:GetPropertyChangedSignal("Visible"):Connect(visibility)
 end
 task.spawn(function()
  local epoch=R:GetAttribute("IslandEpoch")
  if not epoch then
   R:GetAttributeChangedSignal("IslandEpoch"):Wait()
   epoch=R:GetAttribute("IslandEpoch")
  end
  visibility()
  local previous
  while anchor.Parent do
   local now=workspace:GetServerTimeNow()
   local left,waitTime=Clock.sample(now,epoch)
   if left~=previous then draw(left) previous=left end
   task.wait(waitTime+math.max(0,epoch-now))
  end
 end)
end
return Clock
