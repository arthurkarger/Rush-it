-- Headless integration smoke test. Lune supplies Roblox data types and the
-- deserialized Rojo build. Simulate services, time, input, render loop and planes.
local R=require("@lune/roblox")
local FS=require("@lune/fs")
local compile=require("@lune/luau").load
local model=R.deserializePlace(FS.readFile("FPS.rbxlx"))
local src=model.StarterPlayer.StarterPlayerScripts
local E,V,W=R.Enum,R.Vector2.new,R.Vector3.new
local now,render,hits=0,nil,0
local events={}
local function signal()
    local s={}
    function s:Connect(fn) table.insert(self,fn) end
    function s:emit(...) for _,fn in ipairs(self) do fn(...) end end
    return s
end
local function node(kind)
    local obj={ClassName=kind,AbsoluteSize=V(900,414),AbsolutePosition=V(0,0)}
    function obj:PivotTo(cf) self.WorldPivot=cf end
    function obj:Play() self.played=true end
    function obj:Clone() return table.clone(self) end
    function obj:Destroy() self.Parent=nil end
    function obj:WaitForChild(n) return assert(self[n],n) end
    function obj:SetAttribute(n,v) self[n]=v end
    function obj:GetAttribute(n) return self[n] end
    function obj:Kick() self.kicked=true end
    table.insert(events,obj)
    return obj
end
local player=node("Player")
player.PlayerGui=node("PlayerGui")
local players={LocalPlayer=player,PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {player} end}
local us={TouchEnabled=true,MouseEnabled=true,InputBegan=signal(),InputChanged=signal(),InputEnded=signal(),WindowFocusReleased=signal()}
local services={
    Players=players,UserInputService=us,GuiService={MenuOpened=signal()},SoundService=node("SoundService"),
    StarterGui={},ContentProvider={PreloadAsync=function() end},
    RunService={IsStudio=function() return false end,BindToRenderStep=function(_,_,_,fn) render=fn end},
}
local world=node("Workspace")
world.TestWall=model.Workspace.TestWall
world.Baseplate=model.Workspace.Baseplate
world.CurrentCamera=node("Camera")
function world:Raycast(p,d)
    if d.Z>=0 or p.Z+d.Z> -26 then return end
    local q=p+d*((-26-p.Z)/d.Z)
    if q.Y<0 or q.Y>32 or math.abs(q.X)>50 then return end
    hits+=1
    return {Normal=W(0,0,1),Instance=self.TestWall,Position=q,Distance=(q-p).Magnitude}
end
local env={
    game={GameId=10795145990,PlaceId=77891325947092,GetService=function(_,s) return assert(services[s],s) end},
    script={Parent={WaitForChild=function(_,s) return src[s] end}},workspace=world,
    Instance={new=node},RaycastParams={new=function() return {} end},task={spawn=function(fn) fn() end},
    Random={new=function() return {NextNumber=function(_,a,b) if a then return (a+b)/2 end return .4 end} end},
    os={clock=function() return now end},
}
for _,k in {"Color3","Vector3","Vector2","UDim","UDim2","CFrame","Enum"} do env[k]=R[k] end
local cache={}
local function execute(script)
    if not cache[script.Name] then
        cache[script.Name]=compile(script.Source,{debugName=script.Name,environment=env,injectGlobals=true})()
    end
    return cache[script.Name]
end
env.require=execute
execute(model.ServerScriptService.FPSBootstrap)
assert(player.RangeReady)
local extra=node("Player")
players.PlayerAdded:emit(extra)
assert(extra.kicked)
execute(src.Range)
local function step(n)
    for _=1,n do now+=1/60 render(1/60) end
end
local function named(s)
    for _,e in events do if e.Name==s then return e end end
    error(s)
end
local function press(k)
    local o={KeyCode=k,UserInputType=E.UserInputType.Keyboard}
    us.InputBegan:emit(o,false)
    us.InputEnded:emit(o)
end
step(2)
local fire={UserInputType=E.UserInputType.MouseButton1,KeyCode="Unknown"}
us.InputBegan:emit(fire,false)
step(158)
us.InputEnded:emit(fire)
assert(hits==30,tostring(hits))
step(73)
assert(named("Mag").WorldPivot.Position.Magnitude>.3)
step(130)
assert(named("Mag").WorldPivot.Position.Magnitude==0)
press(E.KeyCode.F)
step(50)
local initial=world.CurrentCamera.CFrame
local function touch(x,y)
    local o={UserInputType=E.UserInputType.Touch,KeyCode="Unknown",Position=W(x,y,0),Delta=W(0,0,0)}
    us.InputBegan:emit(o,false)
    return o
end
for _,e in events do
    if e.ClassName=="Frame" and e.Position and e.Size and e.Size.X.Offset>0 then
        local p=e.Position
        e.AbsoluteSize=V(e.Size.X.Offset,e.Size.Y.Offset)
        e.AbsolutePosition=V(p.X.Scale*900+p.X.Offset,p.Y.Scale*414+p.Y.Offset)-e.AbsoluteSize*.5
    end
end
local joy,aim=touch(111,310),touch(501,204)
joy.Position=W(111,255,0)
aim.Delta=W(10,-20,0)
us.InputChanged:emit(joy)
us.InputChanged:emit(aim)
local shoot=touch(791,295)
step(14)
assert(hits>=32 and (world.CurrentCamera.CFrame.Position-initial.Position).Magnitude>1)
assert((world.CurrentCamera.CFrame.LookVector-initial.LookVector).Magnitude>.02)
us.WindowFocusReleased:emit()
local last=hits
step(20)
assert(hits==last)
press(E.KeyCode.R)
step(90)
assert(named("Mag").WorldPivot.Position.Magnitude>.25)
print("Place OK: boot, single admission, 30 impacts, reload, inspect, three touches, focus loss")
-- Switch away from a partial reload, fire one pistol shot while held,
-- remove and reinstall the suppressor, then draw the knife by touch.
local function active(name)
    local f=named(name)
    assert(f.Visible,name)
end
local function click(button,frames)
    us.InputBegan:emit(button,false)
    step(frames)
    us.InputEnded:emit(button)
end
local alt={UserInputType=E.UserInputType.MouseButton2,KeyCode="Unknown"}
press(E.KeyCode.Two)
step(40)
active("USP-S")
local before=hits
click(fire,33)
assert(hits==before+1,"semi-auto")
click(alt,105)
assert(named("Can").Parent==nil)
click(fire,16)
assert(hits==before+2)
click(alt,105)
assert(named("Can").Parent~=nil)
press(E.KeyCode.R)
step(136)
press(E.KeyCode.F)
step(211)
local knife=touch(845,52)
us.InputEnded:emit(knife)
step(30)
active("Faca")
press(E.KeyCode.F)
step(207)
click(fire,29)
click(alt,61)
assert(hits==before+2,"short reach")
local forward={UserInputType=E.UserInputType.Keyboard,KeyCode=E.KeyCode.W}
us.InputBegan:emit(forward,false)
step(190)
us.InputEnded:emit(forward)
click(fire,14)
step(23)
click(alt,16)
step(46)
assert(named("Cut").Size.X>.1)
press(E.KeyCode.Q)
step(34)
active("USP-S")
press(E.KeyCode.One)
step(38)
active("M4A4")
assert(named("Left Arm").Size==W(.64,1.28,.64))
print("R6 arms, sidearm, suppressor, magazine, knife reach, switching OK")
