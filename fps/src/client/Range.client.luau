local player=game:GetService("Players").LocalPlayer
local run=game:GetService("RunService")
local gui=player:WaitForChild("PlayerGui")
if not run:IsStudio() and (game.PlaceId~=77891325947092 or game.GameId~=10795145990) then return end
while not player:GetAttribute("RangeReady") do player:GetAttributeChangedSignal("RangeReady"):Wait() end
local function module(name) return require(script.Parent:WaitForChild(name)) end
local Weapon=module("Rifle")
local slots={}
for i=1,6 do slots[i]=Weapon.new(i) end
local gun=slots[1]
local fx=module("Effects")
local screen=Instance.new("ScreenGui")
screen.Name="WeaponTest"
screen.ResetOnSpawn=false
screen.IgnoreGuiInset=true
screen.ScreenInsets=Enum.ScreenInsets.None
screen.DisplayOrder=5
screen.Parent=gui
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local draw=module("Viewmodel")(screen)
local controls=module("Controls")(screen,gun,function(slot)
    gun:cancel()
    gun=slots[slot]
    gun:equip(os.clock())
    return gun
end)
local V=Vector3.new
local CF,A=CFrame.new,CFrame.Angles
local pos,vel=V(0,0,19),Vector3.zero
local yaw,pitch,height,phase,lift,vy,land=0,0,5,0,0,0,0
local sway=Vector2.zero
local random=Random.new()
local function sample() return random:NextNumber() end
local function advance(dt,dir)
    local pace=if controls.crouch then .34 elseif controls.walk then .48 else 1
    local wish=dir*gun.speed*pace*(if gun.zoom>0 then .5 else 1)
    if lift==0 then
        local speed=vel.Magnitude
        if speed>0 then vel*=math.max(0,1-5.4*dt*math.max(6,speed)/speed) end
        if controls.jump then vy=23 end
    end
    controls.jump=false
    if wish.Magnitude>.01 then
        local maxGain=if lift>0 then 2.2 else wish.Magnitude
        local gain=math.min(maxGain-vel:Dot(wish.Unit),wish.Magnitude*dt*5.6)
        if gain>0 then vel+=wish.Unit*gain end
    end
    if vel.Magnitude>gun.speed*1.04 then vel=vel.Unit*gun.speed*1.04 end
    local goal=pos+vel*dt
    pos=V(math.clamp(goal.X,-49,49),0,math.clamp(goal.Z,-24.9,62))
    vel=V(if pos.X==goal.X then vel.X else 0,0,if pos.Z==goal.Z then vel.Z else 0)
    land*=math.exp(-dt*14)
    if lift>0 or vy>0 then
        vy-=64*dt
        lift=math.max(0,lift+vy*dt)
        if lift==0 then vy,land=0,.047 end
    end
    height+=((if controls.crouch then 3.45 else 5)-height)*(1-math.exp(-dt*17))
    if lift==0 then phase+=vel.Magnitude*.59*dt end
end
local function aim(x,y)
    return CF(pos+V(0,height+lift,0))*A(0,yaw-x,0)*A(pitch+y,0,0)
end
local function shoot(_,x,y,dx,dy) fx.shot(os.clock(),aim(x,y),dx,dy,gun) end
run:BindToRenderStep("WeaponTest",Enum.RenderPriority.Camera.Value+2,function(dt)
    local cam=workspace.CurrentCamera
    if not cam then return end
    local t=os.clock()
    dt=math.min(.1,dt)
    controls:read()
    local delta=controls.delta*({1,.364,.0875})[gun.zoom+1]
    controls.delta=Vector2.zero
    yaw=(yaw-delta.X)%(2*math.pi)
    pitch=math.clamp(pitch-delta.Y,-1.51,1.36)
    sway=(sway+delta*.24)*math.exp(-dt*11)
    if sway.Magnitude>.056 then sway=sway.Unit*.056 end
    local dir=A(0,yaw,0):VectorToWorldSpace(V(controls.axis.X,0,controls.axis.Y))
    local steps=math.max(1,math.ceil(dt*128))
    for _=1,steps do advance(dt/steps,dir) end
    local speed=vel.Magnitude
    gun:update(t,speed,controls.crouch,lift>0,land,sample,shoot)
    cam.CameraType=Enum.CameraType.Scriptable
    -- Convert the 4:3 horizontal zoom angles into Roblox vertical FOV.
    local vertical=({73.74,30.54,7.51})[gun.zoom+1]
    cam.FieldOfView+=(vertical-cam.FieldOfView)*(1-math.exp(-dt*48))
    cam.CFrame=aim(gun:camera(t))
    cam.Focus=cam.CFrame*CF(0,0,-32)
    draw(t,gun,if lift==0 then speed/gun.speed else 0,phase,sway,vy*.002+land)
    controls:draw(t,gun:accuracy(t,speed,controls.crouch,lift>0,land))
    fx.update(t,gun)
end)
