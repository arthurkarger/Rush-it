-- Short one-shots. M4A4 fire uses the audio asset supplied by the creator; synthesized fallback remains.
local soundService=game:GetService("SoundService")
local preload=game:GetService("ContentProvider")
local rng=Random.new()
local templates={}
local function voice(name,id,rate,level,low,mid,high,drive)
    local s=Instance.new("Sound")
    s.Name=name
    s.SoundId=id
    s.PlaybackSpeed=rate
    s.Volume=level
    local eq=Instance.new("EqualizerSoundEffect")
    eq.LowGain,eq.MidGain,eq.HighGain=low,mid,high
    eq.Parent=s
    if drive then
        local fx=Instance.new("DistortionSoundEffect")
        fx.Level=drive
        fx.Parent=s
    end
    templates[name]=s
end
local metal="rbxassetid://9116669896"
local thud="rbxasset://sounds/action_jump.mp3"
local grit="rbxasset://sounds/impact_water.mp3"
voice("body","rbxassetid://55224766",2.12,.42,5,0,-2,.19)
voice("snap",metal,3.22,.23,-10,4,6,.24)
voice("bottom",thud,.74,.48,6,-4,-12,.3)
voice("dust",grit,3.76,.16,-15,2,3)
voice("slide",metal,1.43,.24,-5,-1,3)
voice("palm",thud,1.62,.30,2,0,-7)
voice("brush","rbxasset://sounds/action_footsteps_plastic.mp3",1.48,.16,-3,-2,1)
-- Keep the supplied sample intact: no random pitch or synthetic firing layers.
local fire=Instance.new("Sound")
fire.Name="M4A4Fire"
fire.SoundId="rbxassetid://128377509563291"
fire.Volume=.85
fire.PlaybackSpeed=1
templates.fire=fire
local sounds={}
for _,s in templates do table.insert(sounds,s) end
task.spawn(function() pcall(function() preload:PreloadAsync(sounds) end) end)
local live={}
local function play(name,t,length,volume,pitch)
    local s=templates[name]:Clone()
    s.Volume*=volume or 1
    s.PlaybackSpeed*=(pitch or 1)*rng:NextNumber(.973,1.027)
    s.Parent=soundService
    s:Play()
    table.insert(live,{sound=s,start=t,duration=length,volume=s.Volume,rate=s.PlaybackSpeed})
end
local cues={
    reload={{.12,"brush",.28},{.50,"snap",.09},{.65,"slide",.23},{.85,"palm",.16},
        {1.25,"brush",.31},{1.54,"slide",.18},{1.73,"palm",.18},{1.75,"snap",.125},
        {2.27,"slide",.21},{2.50,"snap",.15},{2.54,"palm",.12},{2.8,"brush",.27}},
    inspect={{.09,"brush",.29},{1.42,"brush",.22},{2.71,"brush",.27}},
}
local lastStart,nextCue=-100,1
local fx={}
local marks,chips={},{}
local slot=0
local function part(name,size,color)
    local p=Instance.new("Part")
    p.Name=name
    p.Anchored=true
    p.CanCollide=false
    p.CanQuery=false
    p.CanTouch=false
    p.CastShadow=false
    p.Size=size
    p.Color=color
    p.Parent=workspace
    return p
end
local function impact(hit,t)
    slot=slot%150+1
    if not marks[slot] then
        local rim=part("Spall",Vector3.new(.009,.204,.204),Color3.fromRGB(117,111,103))
        local hole=part("Strike",Vector3.new(.013,.125,.125),Color3.fromRGB(24,23,22))
        rim.Shape,hole.Shape=Enum.PartType.Cylinder,Enum.PartType.Cylinder
        marks[slot]={rim,hole}
    end
    local n=hit.Normal
    local base=CFrame.lookAt(hit.Position,hit.Position+n)*CFrame.Angles(0,math.pi/2,0)
    local bias=(slot%11)*.0004
    marks[slot][1].CFrame=base*CFrame.new(.004+bias,0,0)
    marks[slot][2].CFrame=base*CFrame.new(.014+bias,0,0)
    for i=1,6 do
        local size=rng:NextNumber(.018,.069)
        local debris=part("Chip",Vector3.new(size,size,.08),if i%2==0 then hit.Instance.Color else Color3.fromRGB(94,93,87))
        local v=Vector3.new(rng:NextNumber(-7,7),rng:NextNumber(1,9),rng:NextNumber(-6,6))
        local velocity=v+n*(5+math.abs(n:Dot(v)))
        debris.Position=hit.Position
        table.insert(chips,{p=debris,x=hit.Position,v=velocity,t=t})
    end
end
local query=RaycastParams.new()
query.FilterType=Enum.RaycastFilterType.Include
query.FilterDescendantsInstances={workspace:WaitForChild("TestWall"),workspace:WaitForChild("Baseplate")}
function fx.shot(t,cf,dx,dy)
    if fire.IsLoaded then
        local sound=fire:Clone()
        sound.Parent=soundService
        sound:Play()
        table.insert(live,{sound=sound,start=t,duration=math.clamp(fire.TimeLength+.04,.12,1.5),raw=true})
    else
        -- Temporary fallback while private audio loads or lacks permission.
        play("body",t,.30)
        play("bottom",t,.15)
        play("snap",t,.085)
        play("dust",t,.075,.86,1.12)
    end
    local direction=cf:VectorToWorldSpace(Vector3.new(dx,dy,-1)).Unit
    local hit=workspace:Raycast(cf.Position,direction*220,query)
    if hit then
        impact(hit,t)
        play("dust",t,.16,math.clamp(17/hit.Distance,.18,.86),.7)
    end
end
function fx.update(t,gun)
    if gun.start~=lastStart then nextCue,lastStart=1,gun.start end
    local list=cues[gun.action]
    while list and list[nextCue] and list[nextCue][1]<=t-gun.start do
        local c=list[nextCue]
        play(c[2],t,c[3])
        nextCue+=1
    end
    for i=#live,1,-1 do
        local v=live[i]
        local u=math.clamp((t-v.start)/v.duration,0,1)
        if u>=1 then v.sound:Destroy() table.remove(live,i)
        elseif not v.raw then
            v.sound.Volume=v.volume*(1-u)^1.8
            v.sound.PlaybackSpeed=v.rate*(1-.24*u)
        end
    end
    for i=#chips,1,-1 do
        local c=chips[i]
        local a=t-c.t
        if a>.32 then c.p:Destroy() table.remove(chips,i)
        else
            c.p.CFrame=CFrame.new(c.x+c.v*a-Vector3.yAxis*(38*a*a))*CFrame.Angles(a*17,i,a*42)
            c.p.Transparency=math.min(1,a*3.1)
        end
    end
end
return fx
