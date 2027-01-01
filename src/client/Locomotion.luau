-- Animate players and sparring partners locally. Never reposition the physical root.
local trainers = game:GetService("CollectionService")
local shared = game:GetService("ReplicatedStorage").Stands
local Flow = require(shared.Flow)
local Moves = require(shared.Moves)
local Stride = require(script.Parent.Stride)
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local localPlayer = Players.LocalPlayer
local identity = CFrame.new()
local Locomotion = {}
local rigs, modes, actions = {}, {}, {}
local names = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local function bind(char)
    local torso = char:FindFirstChild("Torso")
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not (torso and root and hum) then
        return
    end
    local rig = { root = root, hum = hum, motors = {}, pose = Stride.new(), inputs = {}, dt = 0 }
    for i, name in names do
        local parent = if i == 1 then root else torso
        local m = parent:FindFirstChild(name)
        if not (m and m:IsA("Motor6D") and m.Part0 == parent and m.Part1) then
            return
        end
        rig.motors[i] = { joint = m, offset = m.C0:Inverse(), grip = m.C1 }
    end
    rigs[char] = rig
    return rig
end
local function clear(rig)
    if rig.suspended then
        return
    end
    rig.suspended = true
    for _, motor in rig.motors do
        if motor.joint.Parent then
            motor.joint.Transform = identity
        end
        motor.last = nil
    end
    rig.facing = nil
end
local jabs = { { 1, 16, 0.52 }, { -1, 27, 0.75 }, { 1, 33, 0.8 }, { -1, 36, 1.08 } }
function Locomotion.state(char, mode, start, combo, cast, variant, kind)
    modes[char] = mode
    actions[char] = nil
    local at, span, side, turn, weight, beat
    if mode == "jab" then
        at, span = Flow.contact[combo], Flow.gap[combo]
        side, turn, weight = table.unpack(jabs[combo])
    elseif mode == "rush" or mode == "finish" then
        at, span = Flow.finishHit, Flow.finish
        local p = Flow.pattern(kind)
        side, turn, weight = 1, 27 + p[7] * 28, 0.78
        if mode == "rush" then
            beat = Flow.rate(kind)
            span = Flow.wind + beat * Flow.rushCount
        end
    elseif cast then
        local m, s = Moves.byId[cast.id], Moves.style[cast.id]
        if not s then
            return
        end
        at, span, side, turn, weight = m.hit, m.length, s[4], s[5], s[6]
        if cast.air then
            variant = "Slam"
        end
        if cast.reply then
            at, span, turn, weight = Moves.replyHit, Moves.replyEnd, 56, 1.1
        elseif cast.id == "Splash" then
            beat = Moves.shotGap
        elseif cast.id == "Skip" then
            variant = "Upper"
        elseif cast.id == "Clutch" then
            beat = 0.34
        elseif cast.id == "Fleche" then
            beat = 0.21
        elseif cast.id == "Slash" and not cast.air then
            beat = Moves.cutPhase
        end
    else
        return
    end
    actions[char] = {
        stamp = start,
        at = at,
        span = span,
        side = side,
        turn = turn,
        weight = weight,
        beat = beat,
        variant = variant,
    }
end
function Locomotion.dodge(char)
    if char and rigs[char] then
        rigs[char].pose.dodge = 0
    end
end
function Locomotion.hit(char, heavy, from)
    local rig = char and rigs[char]
    if rig then
        local root = from and from:FindFirstChild("HumanoidRootPart")
        local localDir = root and rig.root.CFrame:PointToObjectSpace(root.Position)
        Stride.hit(rig.pose, heavy, localDir)
    end
end
local function apply(rig, mode, pose)
    for i, m in rig.motors do
        -- Awakening owns the lifted hand during carry, and both arms and
        -- neck during the ritual. Preserve its PreSimulation transforms.
        if (mode == "carry" and i == 3) or (mode == "awakening" and i >= 2 and i <= 4) then
            continue
        end
        if pose then
            m.last = m.offset * pose[i] * m.grip
        end
        if m.last then
            m.joint.Transform = m.last
        end
    end
end
local function update(char, dt, cam)
    local rig = rigs[char] or bind(char)
    if not rig then
        return
    end
    local r, h = rig.root, rig.hum
    if not h.Parent or not r.Parent then
        rigs[char] = nil
        return
    end
    local range = cam and (cam.CFrame.Position - r.Position).Magnitude or 0
    local state = h:GetState()
    if
        h.Health <= 0
        or h.PlatformStand
        or h.Sit
        or range > 175
        or state == Enum.HumanoidStateType.Swimming
        or state == Enum.HumanoidStateType.Climbing
        or state == Enum.HumanoidStateType.Ragdoll
        or state == Enum.HumanoidStateType.Physics
    then
        clear(rig)
        return
    end
    if rig.suspended then
        rig.pose = Stride.new()
        rig.suspended = false
    end
    local mode = modes[char]
    if char:GetAttribute("FrozenAt") then
        apply(rig, mode, nil)
        return
    end
    rig.dt += dt
    if range > 60 and char ~= localPlayer.Character and rig.dt < 1 / 24 then
        apply(rig, mode, nil)
        return
    end
    dt = math.max(rig.dt, 1 / 300)
    rig.dt = 0
    local v = rig.inputs
    local frame = r.CFrame
    local last = rig.facing or frame.LookVector
    rig.facing = frame.LookVector
    local velocity = frame:VectorToObjectSpace(r.AssemblyLinearVelocity)
    v.turn = math.atan2(last:Cross(rig.facing).Y, last:Dot(rig.facing)) / (dt * 6)
    v.x, v.f, v.y = velocity.X, -velocity.Z, velocity.Y
    v.ground = state ~= Enum.HumanoidStateType.Jumping and state ~= Enum.HumanoidStateType.Freefall
    v.guard = char:GetAttribute("Guard")
    v.attack = mode == "skill" or mode == "jab" or mode == "rush" or mode == "finish"
    v.stand = v.attack or mode == "show" or mode == "idle" or char:GetAttribute("Training") == "Duel"
    v.action = actions[char]
    local rise = char:GetAttribute("RiseAt")
    if v.action or rise then
        local now = workspace:GetServerTimeNow()
        v.actionAge = v.action and math.max(0, now - v.action.stamp)
        v.rise = rise and math.max(0, now - rise)
    else
        v.rise = nil
    end
    local started = char:GetAttribute("AttackAt")
    v.swing = started and char:GetAttribute("AttackType")
    v.age = started and workspace:GetServerTimeNow() - started
    v.stagger = char:GetAttribute("Staggered")
    local dash = char:GetAttribute("DashDirection")
    v.dash = dash ~= nil
    if dash then
        local dir = frame:VectorToObjectSpace(dash)
        v.dx, v.df = dir.X, -dir.Z
    end
    v.locked = r.Anchored or (h.WalkSpeed == 0 and not dash)
    apply(rig, mode, Stride.solve(rig.pose, v, dt))
end
function Locomotion.start()
    Run.PreSimulation:Connect(function(dt)
        local cam = workspace.CurrentCamera
        for _, player in Players:GetPlayers() do
            local char = player.Character
            if char and char.Parent then
                update(char, dt, cam)
            end
        end
        for _, char in trainers:GetTagged("CombatTrainer") do
            if char.Parent then
                update(char, dt, cam)
            end
        end
        for char in rigs do
            if not char.Parent then
                rigs[char] = nil
            end
        end
        for char in modes do
            if not char.Parent then
                modes[char] = nil
                actions[char] = nil
            end
        end
    end)
end
return Locomotion
