local models = {"Geometry","PistolGeometry","KnifeGeometry"}
local V=Vector3.new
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
local pistol=pose(.565,-.51,-1.59,.085,.145,0)
local blade=pose(.745,-.47,-1.54,.35,.96,.28)
local sideInspect={
    {0,pistol},{.23,pose(.61,-.59,-1.53,.07,.37,.21)},
    {.65,pose(.39,-.12,-1.77,.115,1.27,.18)},
    {1.41,pose(.39,-.10,-1.71,.175,1.33,.02)},
    {2.08,pose(.32,-.28,-1.72,.15,1.16,-.87)},
    {2.8,pose(.31,-.33,-1.75,.18,1.07,-.68)},{3.4,pistol},
}
local bladeInspect={
    {0,blade},{.35,pose(.58,-.54,-1.55,.06,1.06,.6)},
    {.76,pose(.15,-.25,-1.49,.32,1.39,.22)},
    {1.47,pose(.19,-.20,-1.44,.30,1.38,-.29)},
    {2.14,pose(.29,-.14,-1.46,.06,1.43,-1.87)},
    {2.56,pose(.34,-.11,-1.48,.15,1.39,-2.66)},
    {2.97,pose(.5,-.41,-1.52,.35,1.03,-1.22)},{3.4,blade},
}
local pistolLoad={
    {0,pistol},{.28,pose(.48,-.12,-1.72,.34,.78,.36)},
    {.71,pose(.49,-.08,-1.73,.39,.80,.38)},
    {.99,pose(.46,-.01,-1.75,.4,.76,.43)},
    {1.38,pose(.43,-.18,-1.67,.29,.61,-.29)},
    {1.64,pose(.47,-.19,-1.71,.23,.58,-.34)},{2.17,pistol},
}
local pistolMag={
    {0,CF()},{.22,CF()},{.6,CF(-.22,-1.34,.32)},{.69,CF(-.31,-1.29,.3)},
    {.88,CF(0,-.22,.045)},{.98,CF()},
}
local canPose=pose(.58,-.37,-1.72,.21,.88,.42)
local attach={{0,pistol},{.37,canPose},{1.29,canPose},{1.65,pistol}}
local canMotion={{0,CF()},{.4,CF()},{.85,CF(0,0,-.06)*angles(0,0,2.75)},
    {1.03,CF(0,0,-.46)*angles(0,0,3.05)},{1.35,CF(-.95,-1.72,-.55)},{1.65,CF(-.95,-1.72,-.55)}}
local thrust={{0,blade},{.105,pose(.72,-.35,-1.18,.17,.36,.31)},
    {.19,pose(.165,-.19,-2.49,.16,.13,.06)},{.29,pose(.14,-.21,-2.44,.13,.17,.1)},
    {.55,pose(.61,-.57,-1.53,.22,.75,.24)},{.96,blade}}
local slash={{0,blade},{.065,pose(1,-.23,-1.31,.48,.37,.56)},
    {.125,pose(.245,-.22,-1.83,.23,.52,.88)},{.22,pose(-.57,-.63,-1.48,.025,1.18,1.38)},
    {.43,blade}}
local backslash={{0,blade},{.075,pose(.07,-.55,-1.67,.21,1.34,-.63)},
    {.135,pose(.24,-.19,-1.92,.27,.71,-.85)},{.21,pose(1.06,-.12,-1.39,.32,-.11,-1.32)},
    {.43,blade}}
local function make(parent,slot)
    local geometry=require(script.Parent:WaitForChild(models[slot]))
    local frame = Instance.new("ViewportFrame")
    frame.Name = ({"M4A4","USP-S","Faca"})[slot]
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
        local p=Instance.new(if d[2]=="W" then "WedgePart" else "Part")
        p.Anchored=true
        p.CanQuery=false
        p.CanTouch=false
        p.CanCollide=false
        p.Material=Enum.Material[d[3]]
        p.Color=Color3.fromHex(string.format("%06x",d[4]))
        if d[2]=="C" then p.Shape=Enum.PartType.Cylinder end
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
    -- Classic R6 block proportions, anchored directly to the grip. Arms
    -- point back to the shoulders even while the weapon rolls for inspection.
    local player=game:GetService("Players").LocalPlayer
    local function arm(side)
        local part=Instance.new("Part")
        part.Name=side.." Arm"
        part.Anchored=true
        part.CanCollide=false
        part.CanTouch=false
        part.CanQuery=false
        part.Size=V(.64,1.28,.64)
        part.Material=Enum.Material.SmoothPlastic
        part.Parent=world
        return part
    end
    local left,right=arm("Left"),arm("Right")
    local function reachArm(part,view,grip,sign)
        local endPoint=view:PointToWorldSpace(grip)
        local shoulder=if slot==1 and sign==-1 then V(-1.05,-2.54,.14) else V(sign*.74,-1.56,.34)
        local direction=shoulder-endPoint
        local from=direction.Unit
        part.CFrame=view:Inverse()*CFrame.lookAt(endPoint+from*.56,endPoint)*angles(-math.pi/2,0,0)
        part.Color=player:GetAttribute(sign==1 and "RightArmColor" or "LeftArmColor") or Color3.fromRGB(236,188,136)
    end
    local rest=({ready,pistol,blade})[slot]
    local lastAction,lastShot,bolt,lastPose,transition,wasEquipped="idle",-100,0,rest,nil,-100
    local function update(t,gun,move,phase,sway,fall)
        local since=t-gun.last
        local age=t-gun.start
        local base=rest
        local hold=V(.04,-.41,.356)
        local support=V(-.105,-.363,-.95)
        local back=.15*math.max(0,1-since/.082)
        if wasEquipped~=gun.equipped then
            wasEquipped=gun.equipped
            transition,lastShot,lastAction=nil,gun.last,"idle"
            if groups.Mag then groups.Mag:PivotTo(CF()) end
            if groups.Latch then groups.Latch:PivotTo(CF()) end
        end
        if slot==2 then
            hold=V(.055,-.41,.40)
            support=V(-.258,-.48,.27)
            back=.176*math.max(0,1-since/.126)
            if gun.ammo==0 then back=.176 end
            local can=groups.Can
            if gun.action=="reload" then
                base=curve(age,pistolLoad)
                local slide=curve(age,pistolMag)
                groups.Mag:PivotTo(slide)
                local weight=math.clamp(math.min(age/.23,(1.29-age)/.23),0,1)
                support=support:Lerp(slide:PointToWorldSpace(V(-.113,-.851,.46)),weight)
                local pull=math.clamp(math.min((age-1.16)/.19,(1.82-age)/.2),0,1)
                back=if age<1.58 and gun.ammo==0 then .176 else .176*math.clamp(math.min((age-1.36)/.21,(1.643-age)/.065),0,1)
                support=support:Lerp(V(-.21,.13,.42+back),pull)
            elseif gun.action=="silencer" then
                base=curve(age,attach)
                local motion=curve(if gun.suppressed then age else 1.65-age,canMotion)
                can.Parent=world
                can:PivotTo(motion)
                local reachWeight=math.clamp(math.min(age,1.65-age)/.32,0,1)
                support=support:Lerp(motion:PointToWorldSpace(V(-.1,-.08,-1.01)),reachWeight)
            end
            if gun.action~="silencer" then
                can.Parent=if gun.suppressed then world else nil
                if lastAction=="silencer" or t-gun.equipped<.1 then can:PivotTo(CF()) end
            end
        elseif slot==3 then
            hold=V(.02,-.095,.39)
            if gun.action=="slash" then base=curve(age,if gun.index%2==1 then slash else backslash)
            elseif gun.action=="stab" then base=curve(age,thrust) end
        elseif gun.action=="reload" then
            base=curve(age,reload)
            groups.Mag:PivotTo(curve(age,mag))
            support=curve(age,hand):PointToWorldSpace(support:Lerp(V(-.065,-.185,-1.04),math.clamp(math.min(age,3.1-age)/.30,0,1)))
            groups.Latch:PivotTo(curve(age,latch))
            back=curve(age,latch).Z
        end
        if gun.action=="inspect" then
            base=curve(age,if slot==1 then inspect elseif slot==2 then sideInspect else bladeInspect)
            if slot~=3 then
                local f=math.clamp(math.min(age,3.4-age)/.4,0,1)
                support=support:Lerp(base:PointToObjectSpace(V(-.63,-1.46,-1.19)),f)
            end
        end
        if lastAction=="reload" and gun.action~="reload" then
            groups.Mag:PivotTo(CF())
            if groups.Latch then groups.Latch:PivotTo(CF()) end
        end
        if lastAction=="inspect" and gun.action~="inspect" then transition={t,lastPose} end
        if transition then
            local u=math.clamp((t-transition[1])/.115,0,1)
            base=transition[2]:Lerp(base,1-(1-u)^2)
            if u>=1 then transition=nil end
        end
        lastPose,lastAction=base,gun.action
        local kick=if slot==3 then 0 else math.exp(-since*(slot==2 and 16 or 24))
        if groups.Bolt and back~=bolt then groups.Bolt:PivotTo(CF(0,0,back)) bolt=back end
        if slot~=3 and (lastShot~=gun.last or since<.028) and not gun.suppressed then
            flash:PivotTo((if slot==1 then CF(0,.021,-2.13) else CF(0,.054,-.61))*angles(0,0,gun.index*2.47))
            flash.Parent=world
            frame.Ambient=Color3.fromRGB(228,186,144)
        elseif flash.Parent then
            flash.Parent=nil
            frame.Ambient=Color3.fromRGB(155,164,181)
        end
        lastShot=gun.last
        local lift=1-math.clamp((t-gun.equipped)/(slot==3 and .32 or .55),0,1)
        local drawIn=pose(.16*lift,-1.38*lift^2,0,-.61*lift,.12*lift,-.38*lift)
        local bob=pose(.032*move*math.sin(phase)-sway.X,-.027*move*math.cos(2*phase)+sway.Y+.009*math.sin(t*2.9)-fall,
            .092*kick,(slot==2 and .147 or .044)*kick,.004*math.sin(phase)*move,-.015*move*math.sin(phase)-.011*kick)
        local aspect=frame.AbsoluteSize.X/math.max(frame.AbsoluteSize.Y,1)
        local offset=math.max(0,1.46-aspect)
        local view=CF(-.25*offset,0,-offset)*drawIn*bob*base
        camera.CFrame=view:Inverse()
        if slot==3 then support=view:PointToObjectSpace(V(-.77,-.846+.014*math.sin(phase),-1.52)) end
        reachArm(left,view,support,-1)
        reachArm(right,view,hold,1)
    end
    return {frame=frame,update=update}
end
return function(parent)
    local rigs,active={},nil
    return function(t,gun,...)
        if active~=gun.slot then
            if active then rigs[active].frame.Visible=false end
            active=gun.slot
            rigs[active]=rigs[active] or make(parent,active)
            rigs[active].frame.Visible=true
        end
        rigs[active].update(t,gun,...)
    end
end
