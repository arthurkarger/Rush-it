local Storage=game:GetService("ReplicatedStorage")
local Players=game:GetService("Players")
local Run=game:GetService("RunService")
local Lighting=game:GetService("Lighting")
local player=Players.LocalPlayer
local remote=Storage:WaitForChild("Cast")
local casts=require(Storage:WaitForChild("Jutsu"):WaitForChild("Casts"))
local Stage=require(script.Parent.Stage)
local Elements=require(script.Parent.Elements)
local hotbar=require(script.Parent.Hotbar)
local CF,A=CFrame.new,CFrame.Angles
local V=Vector3.new
local active={}
local nextSend=0
local filter=Instance.new("ColorCorrectionEffect")
filter.Name="Impact"
filter.Enabled=false
filter.Parent=Lighting

local function joint(char,a,b)
    return char:FindFirstChild(a,true) or char:FindFirstChild(b,true)
end
local function release(s)
    if s.restored then return end
    s.restored=true
    for _,j in s.joints do
        if j:IsA("Motor6D") and j.Parent then j.Transform=CF() end
    end
end

-- Layer a short pose over the avatar's own animation. Use the joint's parent
-- basis so R6 and R15 shoulders can share the same rotations.
local function pose(s,t)
    local charge=math.clamp(t/s.charge,0,1)
    local fade=1-math.clamp((t-s.charge-(s.id==1 and s.travel or .08))/.18,0,1)
    if fade<=0 then
        release(s)
        return
    end
    local k=math.sin(math.min(charge*2,1)*math.pi/2)*fade
    local right,left,body
    if s.id==1 then
        local thrust=math.clamp((charge-.78)*5,0,1)
        right=A(-.35+thrust*2.1,0,.54-.3*thrust)
        left=A(.98-thrust*1.53,.3,-.57)
        body=A(-.31-.34*thrust,.48-.66*thrust,0)
    elseif s.id==2 then
        right=A(1.33,.51,-.36)
        left=A(1.33,-.51,.36)
        body=A(.21-.49*charge^4,0,0)
    else
        local sweep=math.sin(charge*math.pi)
        right=A(1.52*charge,0,.14+1.4*sweep)
        left=A(1.52*charge,0,-.14-1.4*sweep)
        body=A(.21-.41*charge,0,0)
    end
    for name,j in s.joints do
        if not j:IsA("Motor6D") then continue end
        local basis=j.C0.Rotation
        local target=name=="R" and right or (name=="L" and left or body)
        j.Transform=CF():Lerp(basis:Inverse()*target*basis,k)
    end
end

remote.OnClientEvent:Connect(function(char,id,cf,reach,stamp)
    if not char or not char.Parent or not casts.valid(id) then return end
    if char~=player.Character and (workspace.CurrentCamera.CFrame.Position-cf.Position).Magnitude>190 then return end
    local spec=casts[id]
    local finish=cf*V(0,-1.25,-reach)
    if id==1 then finish=cf*V(0,-.3,-reach-3.7) end
    local s={id=id,cf=cf,reach=reach,charge=spec.charge,travel=spec.travel,target=finish,launch=cf*V(0,1.4,-2.6),
        char=char,hand=char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"),head=char:FindFirstChild("Head"),
        joints={R=joint(char,"RightShoulder","Right Shoulder"),L=joint(char,"LeftShoulder","Left Shoulder"),B=joint(char,"Waist","RootJoint")},
        start=stamp,fx=Stage.new(cf)}
    if char==player.Character then nextSend=stamp+spec.lock+.02 end
    table.insert(active,s)
end)
Run.PreSimulation:Connect(function()
    for _,s in active do
        if not s.restored and s.char.Parent then pose(s,workspace:GetServerTimeNow()-s.start) end
    end
end)
local function frame(s,t)
    local hand=s.hand and s.hand.CFrame*V(0,-s.hand.Size.Y*.39,0)
    local mouth=s.head and s.head.Position+s.cf.LookVector*.56-V(0,.21,0)
    s.fx:begin()
    Elements.play(s.fx,s,t,hand,mouth)
    s.fx:finish()
end

Run:BindToRenderStep("JutsuFX",Enum.RenderPriority.Camera.Value+1,function()
    local now=workspace:GetServerTimeNow()
    local shake,flash=0,0
    for index=#active,1,-1 do
        local s=active[index]
        local t=math.max(0,now-s.start)
        local dt=t-s.charge-s.travel
        local stop=dt>({.52,.9,1.05})[s.id] or not s.char.Parent
        if not stop then
            local ok,reason=pcall(frame,s,t)
            if not ok then
                warn("Jutsu FX",reason)
                stop=true
            end
        end
        if stop then
            release(s)
            s.fx:dispose()
            table.remove(active,index)
        elseif s.char==player.Character then
            local impulse=dt>=0 and math.exp(-dt*10) or 0
            local kick=t>=s.charge and math.exp(-(t-s.charge)*13) or 0
            shake=math.max(shake,impulse+.38*kick)
            flash=math.max(flash,impulse^3+.32*kick^3)
        end
    end
    filter.Enabled=flash>.01
    if filter.Enabled then
        filter.Brightness=.19*flash
        filter.Contrast=.31*flash
    end
    if shake>.008 then
        local cam=workspace.CurrentCamera
        cam.CFrame*=CF(math.noise(now*37,3)*.48*shake,math.noise(now*43,9)*.46*shake,0)*A(0,0,math.noise(1,now*27)*.024*shake)
    end
end)

hotbar(function(id)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local now=workspace:GetServerTimeNow()
    if not root or now<nextSend then return false end
    local look=workspace.CurrentCamera.CFrame.LookVector
    local flat=V(look.X,0,look.Z)
    if flat.Magnitude<.03 then flat=root.CFrame.LookVector end
    if casts.distance(root.Position.X,root.Position.Z,flat.Unit.X,flat.Unit.Z,casts[id].reach)<4 then return false end
    nextSend=now+.35
    remote:FireServer(id,flat.Unit)
    return true
end)
