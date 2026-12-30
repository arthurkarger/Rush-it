local geometry = require(script.Parent:WaitForChild("Geometry"))
local CF, angles = CFrame.new,CFrame.Angles
local function pose(x,y,z,pitch,yaw,roll)
    return CF(x,y,z)*angles(0,yaw,0)*angles(0,0,roll)*angles(pitch,0,0)
end
local function curve(t,frames)
    for i=2,#frames do
        local a,b = frames[i-1],frames[i]
        if t<=b[1] then
            local u = math.clamp((t-a[1])/(b[1]-a[1]),0,1)
            return a[2]:Lerp(b[2],u*u*(3-2*u))
        end
    end
    return frames[#frames][2]
end
local ready = pose(.70,-.65,-1.62,.10,.156,0)
local inspect = {
    {0,ready},{.18,pose(.62,-.7,-1.68,.02,.25,-.16)},
    {.60,pose(.095,-.255,-2.25,.17,1.16,.19)},
    {1.27,pose(.06,-.22,-2.20,.19,1.24,.09)},
    {1.86,pose(.09,-.32,-2.21,.12,1.1,-.54)},
    {2.54,pose(.14,-.32,-2.08,.15,1.05,-.42)},
    {3,pose(.36,-.28,-1.95,.28,.69,.12)},{3.4,ready},
}
local reload = {
    {0,ready},{.31,pose(.40,-.24,-1.89,.28,.62,.43)},
    {.75,pose(.39,-.25,-1.88,.27,.63,.49)},
    {1,pose(.41,-.19,-1.92,.33,.63,.46)},
    {1.61,pose(.42,-.21,-1.92,.32,.60,.48)},
    {1.78,pose(.40,-.16,-1.89,.37,.61,.46)},
    {2.13,pose(.49,-.38,-1.85,.21,.51,-.44)},
    {2.47,pose(.52,-.40,-1.89,.24,.49,-.54)},
    {2.63,pose(.49,-.33,-1.84,.27,.47,-.4)},{3.10,ready},
}
local out = pose(-.17,-1.25,.02,-.18,.11,-.28)
local mag = {
    {0,CF()},{.55,CF()},{.81,CF(0,-.36,0)},{1.05,out},
    {1.22,pose(-.41,-1.28,.13,.12,-.03,-.1)},{1.55,CF(0,-.34,0)},{1.74,CF()},
}
local reach = CF(-.081,-.47,.70)
local hand = {
    {0,CF()},{.25,CF(-.24,-.19,.28)},{.53,reach},
    {.81,CF(0,-.36,0)*reach},{1.05,out*reach},{1.22,mag[5][2]*reach},
    {1.55,CF(0,-.34,0)*reach},{1.74,reach},{1.84,reach},
    {2,CF(-.45,-.3,1.01)},{2.27,CF(-.13,.26,1.54)},
    {2.48,CF(-.13,.26,1.79)},{2.59,CF(-.29,.3,1.68)},
    {2.79,CF(-.45,.13,.60)},{3.03,CF()},
}
local latch = {{0,CF()},{2.27,CF()},{2.48,CF(0,0,.25)},{2.56,CF()}}
local function make(parent)
    local frame = Instance.new("ViewportFrame")
    frame.Name = "M4A4"
    frame.BackgroundTransparency = 1
    frame.Size = UDim2.fromScale(1,1)
    frame.Ambient = Color3.fromRGB(155,164,181)
    frame.LightColor = Color3.fromRGB(255,242,218)
    frame.LightDirection = Vector3.new(.55,-1,-.35)
    frame.Parent = parent
    local camera = Instance.new("Camera")
    camera.FieldOfView = 67
    camera.Parent = frame
    frame.CurrentCamera = camera
    local world = Instance.new("WorldModel")
    local groups = {}
    for _,d in geometry do
        if not groups[d[1]] then
            local model=Instance.new("Model")
            model.Name=d[1]
            model.WorldPivot=CF()
            model.Parent=world
            groups[d[1]]=model
        end
        local p=Instance.new("Part")
        p.Anchored=true
        p.CanQuery=false
        p.CanTouch=false
        p.CanCollide=false
        p.Material=Enum.Material[d[3]]
        p.Color=Color3.fromHex(string.format("%06x",d[4]))
        if d[2]=="C" then p.Shape=Enum.PartType.Cylinder end
        if d[2]=="S" then
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Parent=p
        end
        p.Size=Vector3.new(d[5],d[6],d[7])
        p.CFrame=CF(table.unpack(d,8,19))
        p.Parent=groups[d[1]]
    end
    local flash = Instance.new("Model")
    flash.Name="Muzzle"
    flash.WorldPivot=CF()
    for i=0,5 do
        local p=Instance.new("Part")
        p.Anchored=true
        p.Material=Enum.Material.Neon
        p.Color=if i==0 then Color3.fromRGB(255,253,214) else Color3.fromRGB(255,175,61)
        p.Size=if i==0 then Vector3.new(.16,.16,.49) else Vector3.new(.052,.065,.36)
        p.CFrame=if i==0 then CF(0,0,-.22) else angles(0,0,i*1.2566)*angles(.78,0,0)*CF(0,0,-.21)
        p.Parent=flash
    end
    world.Parent=frame
    local lastAction, lastShot, bolt, lastPose, transition = "idle",-100,0,ready,nil
    return function(t,gun,move,phase,sway,fall)
        local since=t-gun.last
        local age=t-gun.start
        local base=ready
        if gun.action=="reload" then
            base=curve(age,reload)
            groups.Mag:PivotTo(curve(age,mag))
            groups.Support:PivotTo(curve(age,hand))
            groups.Latch:PivotTo(curve(age,latch))
        elseif gun.action=="inspect" then
            base=curve(age,inspect)
        end
        if lastAction=="reload" and gun.action~="reload" then
            for _,name in {"Mag","Support","Latch"} do groups[name]:PivotTo(CF()) end
        end
        if lastAction=="inspect" and gun.action~="inspect" then transition={t,lastPose} end
        if transition then
            local u=math.clamp((t-transition[1])/.13,0,1)
            base=transition[2]:Lerp(base,1-(1-u)^2)
            if u>=1 then transition=nil end
        end
        lastPose,lastAction=base,gun.action
        local kick=math.exp(-since*24)
        local back=.15*math.max(0,1-since/.082)
        if gun.action=="reload" then back=curve(age,latch).Z end
        if back~=bolt then groups.Bolt:PivotTo(CF(0,0,back)) bolt=back end
        if lastShot~=gun.last or since<.028 then
            flash:PivotTo(CF(0,.021,-2.13)*angles(0,0,gun.index*2.47))
            flash.Parent=world
            frame.Ambient=Color3.fromRGB(228,186,144)
        elseif flash.Parent then
            flash.Parent=nil
            frame.Ambient=Color3.fromRGB(155,164,181)
        end
        lastShot=gun.last
        local bob=pose(.032*move*math.sin(phase)-sway.X,-.027*move*math.cos(2*phase)+sway.Y+.009*math.sin(t*2.9)-fall,
            .092*kick,.044*kick,.004*math.sin(phase)*move,-.015*move*math.sin(phase)-.011*kick)
        local aspect=frame.AbsoluteSize.X/math.max(frame.AbsoluteSize.Y,1)
        local offset=math.max(0,1.46-aspect)
        camera.CFrame=(CF(-.25*offset,0,-offset)*bob*base):Inverse()
    end
end
return make
