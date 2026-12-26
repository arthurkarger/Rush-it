local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local RS=game:GetService("RunService")
local C=require(game:GetService("ReplicatedStorage").RushIt.Shared.Config)
local Ch=require(script.Parent.CharacterService)
local CP=require(script.Parent.CheckpointService)
local Mod=require(script.Parent.ModifierService)
local V=require(script.Parent.MovementValidator)
local Net=require(script.Parent.NetworkService)
local users={}
Ch.init() CP.init() Net.start(users)
require(script.Parent.PreferenceService).start()
local function retire(d)
 if d.died then d.died:Disconnect() d.died=nil end
 Mod.byPlayer[d.player]=nil
 local c=d.char d.char=nil
 if c then c:Destroy() end
end
local function spawnRunner(d)
 local p=d.player
 if users[p]~=d or not p.Parent or d.busy then return end
 d.busy=true
 retire(d)
 local ok,result=pcall(Ch.make,p)
 if users[p]~=d or not p.Parent then if ok then result:Destroy() end return end
 d.busy=false
 if not ok then
  warn("[RUSH IT!] Carregamento R6 de "..p.Name.." falhou. Nova tentativa em 4 s. "..tostring(result))
  task.delay(4,spawnRunner,d) return
 end
 local char=result
 local previous=p.Character
 if previous and previous~=char then previous:Destroy() end
 d.char=char d.root=char.HumanoidRootPart d.hum=char.Humanoid d.seq=0 d.respawning=false
 Ch.place(p,char,CP.spawn(d))
 V.reset(d) Mod.attach(d)
 local function died()
  if d.respawning or users[p]~=d or d.char~=char then return end
  d.respawning=true task.delay(1.7,spawnRunner,d)
 end
 d.died=d.hum.Died:Connect(died) d.schedule=died
end
local function join(p)
 if users[p] then return end
 local d={player=p} users[p]=d CP.choose(d,1)
 task.spawn(spawnRunner,d)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(function(p)
 local d=users[p] users[p]=nil
 if d then retire(d) end Ch.drop(p)
end)
for _,p in ipairs(Players:GetPlayers()) do join(p) end
local accum=0
RS.Heartbeat:Connect(function(dt)
 accum+=dt if accum<C.Net.Check then return end accum=0
 local now=os.clock()
 for p,d in pairs(users) do
  if d.char and not d.respawning then
   if p.Character~=d.char or not d.root.Parent or not d.char.Parent or d.hum.Health<=0 then d.schedule()
   else
    Mod.refresh(d)
    if V.check(d,now) or CP.update(d) then Net.recover(d) end
   end
  end
 end
end)
print("[RUSH IT!] Servidor "..C.Version.." • R6 / Momentum Foundation")
