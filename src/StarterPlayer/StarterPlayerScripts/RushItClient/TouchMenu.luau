local R=game:GetService("ReplicatedStorage").RushIt
local C=require(R.Shared.Config)
local S=require(R.Shared.MobileSettings)
local W=require(script.Parent.TouchWidgets)
local Input=require(script.Parent.InputController)
local Menu={}
Menu.__index=Menu
local pages={
 {{"Sprint automático","auto"},{"Tamanho","size"},{"Opacidade","opacity"},{"Zona morta","dead"},{"Vibração","haptic"},{"Efeitos","quality"}},
 {{"Horizontal","sensX"},{"Vertical","sensY"},{"Suavização","smooth"},{"Impacto","shake"},{"Inclinação","tilt"},{"FOV dinâmico","fov"},{"Linhas","lines"}}
}
local titles={"TOQUE","CÂMERA","PISTAS"}
local function formatted(k,v)
 if type(v)=="boolean" then return v and "Sim" or "Não" end
 if k=="quality" then return ({"Baixo","Médio","Alto"})[v] end
 if k=="smooth" then return math.floor(v*1000+.5).." ms" end
 return math.floor(v*100+.5).."%"
end
function Menu:resize()
 local v=self.host.root.AbsoluteSize
 self.scale.Scale=math.min((v.X-16)/368,(v.Y-12)/398,1.33)
end
function Menu:render(page)
 self.page=page
 local body=self.body
 body:ClearAllChildren()
 for i,tab in ipairs(self.tabs) do
  tab.TextColor3=i==page and W.ink or W.white tab.BackgroundColor3=i==page and W.mint or W.panel
 end
 if page==3 then
  for i=0,7 do
   local x,y=(i%2)*170,math.floor(i/2)*55
   local title=i==0 and "VOLTAR AO PONTO" or (i.."  "..C.Course.Names[i])
   local b=W.button(body,title,x,y,162,47,function()
    R.Remotes.Practice:FireServer(i) self:open(false)
   end)
   b.TextSize=13
  end
  W.text(body,"Volte ao checkpoint ou escolha uma pista.",0,225,330,34,14,W.mint)
 else
  for i,row in ipairs(pages[page]) do
   local name,key=row[1],row[2]
   local y=(i-1)*38
   W.text(body,name,1,y,168,34,15).TextXAlignment=Enum.TextXAlignment.Left
   local label=W.text(body,formatted(key,Input.settings[key]),211,y,77,34,15,W.gold)
   local function adjust(d)
    self.host:adjust(key,d) label.Text=formatted(key,Input.settings[key])
   end
   W.button(body,"−",171,y,40,34,function() adjust(-1) end).TextSize=22
   W.button(body,"+",290,y,40,34,function() adjust(1) end).TextSize=20
  end
  if page==1 then
   local edit=W.button(body,"EDITAR POSIÇÕES E TAMANHOS",0,229,330,36,function()
    self:open(false) self.host:edit(true)
   end,W.sky)
   edit.TextColor3=W.ink
  end
 end
end
function Menu:open(yes)
 self.shade.Visible=yes
 Input:pause("settings",yes)
 self.host:showControls(not yes)
 if yes then self:render(self.page or 1) self:resize() else self.host:flush() end
end
function Menu.new(host)
 local self=setmetatable({host=host,tabs={}},Menu)
 local shade=W.make(host.root,"Frame","Menu",W.ink)
 shade.Active=true shade.Size=UDim2.fromScale(1,1) shade.Visible=false shade.BackgroundTransparency=.48 shade.ZIndex=8
 self.shade=shade
 local main=W.make(shade,"Frame","Opções",W.ink,UDim.new(0,17))
 main.Size=UDim2.fromOffset(368,398) main.AnchorPoint=Vector2.new(.5,.5) main.Position=UDim2.fromScale(.5,.5)
 self.scale=Instance.new("UIScale",main) W.border(main,W.panel,3)
 W.text(main,"RUSH IT!",17,6,90,36,19,W.mint).TextXAlignment=Enum.TextXAlignment.Left
 W.text(main,C.Version,112,8,55,36,13,W.white)
 W.button(main,"PRONTO",252,7,101,35,function() self:open(false) end)
 local count=C.Test and 3 or 2
 for i=1,count do
  self.tabs[i]=W.button(main,titles[i],18+(i-1)*(336/count),51,336/count-6,36,function() self:render(i) end)
 end
 self.body=W.place(W.make(main,"Frame","Lista"),18,98,332,268)
 self.message=W.text(main,"Carregando preferências…",10,366,348,26,13,W.sky)
 return self
end
return Menu
