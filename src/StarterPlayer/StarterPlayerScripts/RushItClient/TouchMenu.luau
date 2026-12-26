local R=game:GetService("ReplicatedStorage").RushIt
local C=require(R.Shared.Config)
local W=require(script.Parent.TouchWidgets)
local Input=require(script.Parent.InputController)
local Menu={}
Menu.__index=Menu
local pages={
 {{"Sprint automático","auto"},{"Tamanho","size"},{"Opacidade","opacity"},{"Zona morta","dead"},{"Vibração","haptic"},{"Efeitos","quality"}},
 {{"Horizontal","sensX"},{"Vertical","sensY"},{"Suavização","smooth"},{"Impacto","shake"},{"Inclinação","tilt"},{"FOV dinâmico","fov"},{"Linhas","lines"}}
}
local function formatted(k,v)
 if type(v)=="boolean" then return v and "Sim" or "Não" end
 if k=="quality" then return ({"Baixo","Médio","Alto"})[v] end
 if k=="smooth" then return math.floor(v*1000+.5).." ms" end
 return math.floor(v*100+.5).."%"
end
local offset=UDim2.fromOffset
function Menu:resize()
 local v=self.host.root.AbsoluteSize
 local narrow=v.X<v.Y*1.15
 local width,height=narrow and 406 or 600,narrow and 512 or 352
 self.scale.Scale=math.max(.1,math.min((v.X-18)/width,(v.Y-14)/height,1.5))
 self.main.Size=offset(width,height)
 self.title.Position=narrow and offset(16,8) or offset(9,16)
 self.done.Position=narrow and offset(210,14) or offset(17,249)
 self.tabs[1].hit.Position=narrow and offset(18,69) or offset(17,84)
 self.tabs[2].hit.Position=narrow and offset(211,69) or offset(8,139)
 self.home.Position=narrow and offset(15,447) or offset(15,198)
 self.message.Position=narrow and offset(192,457) or offset(9,307)
 self.dest=narrow and offset(19,128) or offset(213,16)
 if self.bodyMotion then self.bodyMotion:Cancel() self.bodyMotion=nil end
 self.panel.Position=self.dest
end
function Menu:select(row)
 if self.selected then
  self.selected.bar.Visible=false
 end
 self.selected=row
 row.bar.Visible=true
 W.enter(row.bar,offset(-7,3),-1)
end
function Menu:render(page,animate)
 self.page=page
 for i,tab in ipairs(self.tabs) do
  tab.paint(i==page and W.red or W.ink)
  tab.stripe.Visible=i==page
 end
 for i,list in ipairs(self.lists) do
  list.Visible=i==page
 end
 for i,row in ipairs(self.rows[page]) do
  row.label.Text=formatted(row.key,Input.settings[row.key])
  if animate then W.enter(row.art,offset(0,0),1,i) end
 end
 if animate then self:select(self.rows[page][1]) end
end
function Menu:open(yes)
 self.shade.Visible=yes
 Input:pause("settings",yes)
 self.host:showControls(not yes)
 if not yes then self.host:flush() return end
 self:resize()
 W.enter(self.main,UDim2.fromScale(.5,.5),-1)
 self.panel.Position=self.dest+offset(70,-22)
 self.bodyMotion=W.tween(self.panel,{Position=self.dest},.155)
 self:render(self.page or 1,true)
end
function Menu:line(list,entry,i)
 local title,k=entry[1],entry[2]
 local frame=W.place(W.make(list,"Frame",k),0,(i-1)*44,356,44)
 local art=W.place(W.make(frame,"Frame","Faixa"),0,0,356,44)
 local row={art=art,key=k}
 row.bar=W.paper(art,-7,3,369,38,W.red,-1.7,.05,.035,31)
 row.bar.Visible=false
 local name=W.text(art,title,10,1,173,42,16)
 name.Font=Enum.Font.GothamBlack name.TextXAlignment=Enum.TextXAlignment.Left name.Rotation=-1
 W.paper(art,228,6,76,32,W.white,2,.055,.045)
 row.label=W.text(art,"",227,4,78,35,16,W.ink)
 row.label.Font=Enum.Font.GothamBlack row.label.Rotation=2
 local function adjust(d)
  self:select(row)
  self.host:adjust(k,d)
  row.label.Text=formatted(k,Input.settings[k])
 end
 W.button(frame,"−",178,0,48,44,function() adjust(-1) end,W.coal,26,-3)
 W.button(frame,"+",306,0,48,44,function() adjust(1) end,W.coal,26,3)
 return row
end
function Menu.new(host)
 local self=setmetatable({host=host,tabs={},lists={},rows={{},{}}},Menu)
 local shade=W.make(host.root,"Frame","Menu",W.ink)
 shade.Active=true shade.Size=UDim2.fromScale(1,1) shade.Visible=false shade.BackgroundTransparency=.39 shade.ZIndex=8
 self.shade=shade
 local main=W.make(shade,"Frame","Opções")
 main.AnchorPoint=Vector2.new(.5,.5) main.Position=UDim2.fromScale(.5,.5)
 self.main=main self.scale=Instance.new("UIScale",main)
 self.title=W.heading(main,"AJUSTES",0,0,177)
 for i,title in ipairs({"TOQUE","CÂMERA"}) do
  local tab=W.make(main,"Frame",title)
  tab.Size=offset(176,50)
  W.paper(tab,1,2,174,46,W.white,i==1 and -4 or 1,.08,.08)
  local stripe=W.paper(tab,-5,12,19,36,W.red,12,.21,.18)
  local _,paint=W.button(tab,title,0,0,176,50,function() self:render(i,true) end,W.ink,26,i==1 and -3 or 1)
  self.tabs[i]={hit=tab,stripe=stripe,paint=paint}
 end
 self.home=W.button(main,"VOLTAR AO CENTRO",0,0,176,46,function()
  R.Remotes.Practice:FireServer(0) self:open(false)
 end,W.ink,19,1)
 self.home.Visible=C.Test
 self.done=W.button(main,"PRONTO",0,0,176,50,function() self:open(false) end,W.white,28,-4)
 self.message=W.text(main,"Carregando ajustes…",0,0,190,29,13,W.white)
 self.message.BackgroundTransparency=0 self.message.BackgroundColor3=W.ink self.message.Rotation=-1
 local panel=W.place(W.make(main,"Frame","Painel"),0,0,371,320)
 self.panel=panel
 W.panel(panel,371,320)
 for page,entries in ipairs(pages) do
  local list=W.place(W.make(panel,"Frame","Lista"),7,6,356,308)
  self.lists[page]=list
  for i,entry in ipairs(entries) do self.rows[page][i]=self:line(list,entry,i) end
 end
 W.button(self.lists[1],"EDITAR POSIÇÕES E TAMANHOS",5,264,344,44,function()
  self:open(false) self.host:edit(true)
 end,W.white,21,-1)
 return self
end
return Menu
