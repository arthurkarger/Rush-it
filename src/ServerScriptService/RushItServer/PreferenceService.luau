-- Um registro por usuário. Uma leitura que falha nunca é substituída por defaults.
local Players=game:GetService("Players")
local DataStoreService=game:GetService("DataStoreService")
local R=game:GetService("ReplicatedStorage").RushIt
local S=require(R.Shared.MobileSettings)
local remote=R.Remotes.Preferences
local service={}
local sessions={}
local function tell(p,key,data)
 if p.Parent and sessions[p] then remote:FireClient(p,key,data) end
end
local function write(p,r)
 if r.saving or not r.dirty or not r.store then return end
 r.saving=true
 local copy,serial=r.data,r.serial
 local ok=pcall(function()
  r.store:UpdateAsync(r.key,function() return copy end)
 end)
 r.saving=false
 if ok and serial==r.serial then r.dirty=false tell(p,"Saved")
 elseif not ok then tell(p,"Local") end
 return ok
end
local function schedule(p,r,seconds)
 if r.pending or r.closing or not r.store then return end
 r.pending=true
 task.delay(seconds,function()
  r.pending=false
  if sessions[p]~=r or r.closing then return end
  local ok=write(p,r)
  if r.dirty then schedule(p,r,ok and 7 or 35) end
 end)
end
local function load(p,r)
 local ok,data=pcall(function()
  if p.UserId<=0 then error("Studio") end
  local store=DataStoreService:GetDataStore("RushIt_Input_v1")
  local value=store:GetAsync(r.key)
  r.store=store
  return value
 end)
 if sessions[p]~=r then return end
 r.loaded=true r.data=S.clean(ok and data or nil)
 tell(p,"Load",r.data)
 if not ok then tell(p,"Local") end
end
local function finish(p)
 local r=sessions[p]
 if not r then return end
 if r.closing then
  local deadline=os.clock()+12
  while sessions[p] and os.clock()<deadline do task.wait(.1) end
  return
 end
 r.closing=true
 local deadline=os.clock()+9
 while r.saving and os.clock()<deadline do task.wait(.1) end
 write(p,r) sessions[p]=nil
end
function service.start()
 remote.OnServerEvent:Connect(function(p,op,data)
  local r=sessions[p]
  if not r then
   if op~="Get" then return end
   r={key="u"..p.UserId,serial=0,nextAt=0}
   sessions[p]=r task.spawn(load,p,r)
   return
  end
  if r.closing or os.clock()<r.nextAt then return end
  r.nextAt=os.clock()+.4
  if not r.loaded then return end
  if op=="Get" then tell(p,"Load",r.data) if not r.store then tell(p,"Local") end return end
  if op~="Put" or type(data)~="table" then return end
  r.data=S.clean(data) r.serial+=1 r.dirty=true
  if r.store then schedule(p,r,5) else tell(p,"Local") end
 end)
 Players.PlayerRemoving:Connect(finish)
 game:BindToClose(function()
  for p in pairs(sessions) do task.spawn(finish,p) end
  local deadline=os.clock()+18
  while next(sessions) and os.clock()<deadline do task.wait(.1) end
 end)
end
return service
