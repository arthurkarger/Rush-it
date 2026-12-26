local R=game:GetService("ReplicatedStorage").RushIt
local C=require(R.Shared.Config)
local Storage=game:GetService("ServerStorage")
local Players=game:GetService("Players")
local CP={}
local starts,assigned,refuges={},{},{}
local training=false
local wild="Wildwood Island"
local frost="Frostpeak Island"

local function daylight(map,snow)
 local light=game:GetService("Lighting")
 local rgb=Color3.fromRGB
 light.ClockTime=snow and 14.7 or 15.2
 light.Brightness=snow and 2.05 or 2.35
 light.OutdoorAmbient=snow and rgb(158,166,185) or rgb(161,167,156)
 light.Ambient=snow and rgb(117,125,148) or rgb(124,118,115)
 light.ShadowSoftness=.48
 local sky=light:FindFirstChildOfClass("Atmosphere")
 if sky then
  sky.Density=snow and .26 or .22
  sky.Haze=.95
  sky.Color=snow and rgb(210,224,239) or rgb(234,235,212)
 end
 local blur=light:FindFirstChildOfClass("DepthOfFieldEffect")
 if blur then blur.Enabled=false end
 for _,stone in ipairs(map.Cavernas.Luzes:GetChildren()) do
  local bulb=Instance.new("PointLight")
  bulb.Range=30
  bulb.Brightness=1.25
  bulb.Color=stone.Color
  bulb.Parent=stone
 end
end

function CP.init()
 local key=Storage.Mapa.Value:lower():gsub("%s+","")
 local pick=({wildwoodisland=wild,frostpeakisland=frost,treino="Treino"})[key]
 if not pick then
  warn("Mapa desconhecido. Abrindo Wildwood Island.")
  pick=wild
 end
 local active=workspace:FindFirstChild(wild)
 if active and pick~=wild then active.Parent=Storage end
 local map=Storage:FindFirstChild(pick) or workspace:FindFirstChild(pick)
 training=pick=="Treino"
 if training then
  for _,obj in ipairs(map:GetChildren()) do obj.Parent=workspace end
  starts[1]=workspace.RushItTestEnvironment.Praca.Centro.CFrame
 else
  local data=Storage.Recuperacao[pick]
  for i=1,12 do starts[i]=data.Vila[string.format("%02d",i)].CFrame end
  for _,v in ipairs(data.Abrigos:GetChildren()) do table.insert(refuges,v.CFrame) end
  map.Parent=workspace
  daylight(map,pick==frost)
 end
 Players.PlayerRemoving:Connect(function(p) assigned[p]=nil end)
end

-- Primeiro controlador R6 pronto. Os clientes tardios usam a mesma época.
function CP.ready()
 if not training and not R:GetAttribute("IslandEpoch") then
  R:SetAttribute("IslandEpoch",workspace:GetServerTimeNow()+.3)
 end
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
 d.refuge=nil
 d.player:SetAttribute("RushArea",1)
 return true
end

function CP.spawn(d)
 if not assigned[d.player] then CP.choose(d,1) end
 return (d.refuge or starts[assigned[d.player]])*CFrame.new(0,C.Rig.Foot+.17,0)
end

function CP.update(d)
 local p=d.root.Position
 if training then return p.Y<C.Course.Recovery end
 -- O mar sem colisão está em Y=0. A mesma cota cobre quedas no vazio.
 if p.Y<1 then return true end
 if d.onGround then
  local nearest=23*23
  for _,cf in ipairs(refuges) do
   local delta=p-cf.Position
   local r=delta.X*delta.X+delta.Z*delta.Z
   if r<nearest and math.abs(delta.Y-C.Rig.Foot)<4 then
    nearest=r
    d.refuge=cf
   end
  end
 end
 return false
end
return CP
