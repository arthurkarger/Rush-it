-- Teste de ambientes. Os marcadores de setor e de checkpoint são apenas referências.
local C=require(game:GetService("ReplicatedStorage").RushIt.Shared.Config)
local Storage=game:GetService("ServerStorage")
local Players=game:GetService("Players")
local CP={}
local starts={}
local assigned={}
local training=false
local grid={}
local cell=96

-- Os volumes são dados do servidor. Não criam paredes para o SurfaceProbe.
local function index(bounds)
 for _,v in ipairs(bounds:GetChildren()) do
  local p,r,h=v.Position,v.CFrame.RightVector,v.CFrame.LookVector
  local x,z=v.Size.X*.5,v.Size.Z*.5
  local dx,dz=math.abs(r.X)*x+math.abs(h.X)*z,math.abs(r.Z)*x+math.abs(h.Z)*z
  local zone={cf=v.CFrame,x=x,z=z,minimum=p.Y}
  for i=math.floor((p.X-dx)/cell),math.floor((p.X+dx)/cell) do
   grid[i]=grid[i] or {}
   for j=math.floor((p.Z-dz)/cell),math.floor((p.Z+dz)/cell) do
    local list=grid[i][j] or {}
    grid[i][j]=list
    table.insert(list,zone)
   end
  end
 end
end

function CP.init()
 local value=Storage.Mapa.Value:lower():gsub("%s+",""):gsub("rush$","")
 local pick=({rooftop="Rooftop",tropical="Tropical",wildwood="Wildwood",treino="Treino"})[value]
 if not pick or not (Storage:FindFirstChild(pick) or workspace:FindFirstChild(pick)) then
  warn("Mapa desconhecido. Abrindo Rooftop.")
  pick="Rooftop"
 end
 local active=workspace:FindFirstChild("Rooftop")
 if active and pick~="Rooftop" then active.Parent=Storage end
 local map=Storage:FindFirstChild(pick) or workspace:FindFirstChild(pick)
 training=pick=="Treino"
 if training then
  for _,obj in ipairs(map:GetChildren()) do obj.Parent=workspace end
  starts[1]=workspace.RushItTestEnvironment.Praca.Centro.CFrame
 else
  for i=1,12 do starts[i]=map.Markers.Starts[string.format("%02d",i)].CFrame end
  index(map["Fall Zone"])
  -- Somente a malha visível e os colisores precisam chegar ao cliente.
  for _,name in ipairs({"Markers","Fall Zone","Out of Bounds"}) do
   local data=map:FindFirstChild(name)
   data.Name=pick.." "..name
   data.Parent=Storage
  end
  map.Parent=workspace
  local light=game:GetService("Lighting")
  light.ClockTime=14.25
  light.Brightness=2.35
  light.OutdoorAmbient=Color3.fromRGB(151,163,183)
  light.Ambient=Color3.fromRGB(111,117,143)
  light.ShadowSoftness=.32
  local haze=light:FindFirstChildOfClass("Atmosphere")
  if haze then
   haze.Density=.253
   haze.Haze=1.22
   haze.Color=Color3.fromRGB(197,225,255)
  end
  local blur=light:FindFirstChildOfClass("DepthOfFieldEffect")
  if blur then blur.Enabled=false end
 end
 Players.PlayerRemoving:Connect(function(p) assigned[p]=nil end)
end

function CP.choose(d,id)
 if id~=1 then return false end
 if not assigned[d.player] then
  local used={}
  for _,i in pairs(assigned) do used[i]=true end
  local i=1
  while used[i] and i<#starts do i=i+1 end
  assigned[d.player]=i
 end
 d.player:SetAttribute("RushArea",1)
 return true
end
function CP.spawn(d)
 if not assigned[d.player] then CP.choose(d,1) end
 return starts[assigned[d.player]]*CFrame.new(0,C.Rig.Foot+.17,0)
end
function CP.update(d)
 local p=d.root.Position
 if training then return p.Y<C.Course.Recovery end
 local column=grid[math.floor(p.X/cell)]
 local zones=column and column[math.floor(p.Z/cell)]
 if zones then
  for _,v in ipairs(zones) do
   if p.Y>v.minimum then
    local q=v.cf:PointToObjectSpace(p)
    if math.abs(q.X)<=v.x and math.abs(q.Z)<=v.z then return false end
   end
  end
 end
 -- Sem apoio no perímetro ou abaixo de todas as saídas de recuperação.
 return true
end
return CP
