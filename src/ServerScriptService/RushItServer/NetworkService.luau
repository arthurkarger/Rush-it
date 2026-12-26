local R=game:GetService("ReplicatedStorage").RushIt
local C=require(R.Shared.Config)
local N=require(R.Shared.NetworkDefinitions)
local V=require(script.Parent.MovementValidator)
local CP=require(script.Parent.CheckpointService)
local Mod=require(script.Parent.ModifierService)
local Net={}
function Net.recover(d)
 local cf=CP.spawn(d)
 d.char:PivotTo(cf) d.root.AssemblyLinearVelocity=Vector3.zero d.root.AssemblyAngularVelocity=Vector3.zero
 V.reset(d) R.Remotes.Control:FireClient(d.player,d.char,"Reset",cf)
end
function Net.start(users)
 local function find(p)
  local d=users[p]
  if d and d.char and p.Character==d.char and d.char.Parent and d.root.Parent and d.hum.Health>0 and N.allow(d,os.clock()) then return d end
 end
 R.Remotes.Motion.OnServerEvent:Connect(function(p,char,key,v,seq)
  local d=find(p)
  if d and char==d.char then V.action(d,key,v,seq) end
 end)
 R.Remotes.Control.OnServerEvent:Connect(function(p,char,k)
  local d=find(p)
  if d and char==d.char and k=="Ready" and os.clock()-(d.ready or -1)>.3 then
   d.ready=os.clock() CP.ready() Mod.sync(d)
  end
 end)
 R.Remotes.Practice.OnServerEvent:Connect(function(p,id)
  if not C.Test or not N.finite(id) or id%1~=0 or id<0 or id>7 then return end
  local d=find(p)
  if not d or os.clock()-(d.practice or -1)<.55 then return end
  if not CP.choose(d,math.max(1,id)) then return end
  d.practice=os.clock() Net.recover(d)
 end)
end
return Net
