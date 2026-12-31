local Storage = game:GetService("ReplicatedStorage")
local FX = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Flow = require(Storage.Stands.Flow)
local Display = {}
local Sculpt = require(script.Parent.Sculpt)
local CF = CFrame.new
local template = Storage:WaitForChild("StandRig")
for _, name in
    { "Humanoid", "Head", "Torso", "Right Arm", "Left Arm", "Right Leg", "Left Leg", "HumanoidRootPart" }
do
    template:WaitForChild(name)
end
template.HumanoidRootPart:WaitForChild("RootJoint")
for _, name in { "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip", "Neck" } do
    template.Torso:WaitForChild(name)
end
function Display.new(char, kind, light)
    if not table.find(Flow.roster, kind) then
        return nil
    end
    local model = template:Clone()
    model.Name = kind
    local s = { light = light, char = char, model = model, parts = {}, kind = kind, seq = -1, mode = "off" }
    Sculpt.attach(s)
    FX.bind(s)
    return s
end
function Display.change(s, mode, stamp, combo, seq, cast, move)
    if seq <= s.seq then
        return
    end
    s.cast, s.move = cast, move
    s.entry, s.blend = s.travel, s.pose
    s.mode, s.start, s.combo, s.seq = mode, stamp, combo, seq
    s.contact = 0
    s.burst = mode == "show" or mode == "hide"
end
function Display.draw(s, root, now, dt)
    local t = math.max(0, now - s.start)
    if s.mode == "awakening" and t < Flow.reveal then
        return 0
    end
    local poses, visibility = Motion.solve(s, t, now, root.CFrame, dt)
    if s.erased then
        visibility *= 0.27
    end
    s.poses = poses
    Sculpt.paint(s, poses, visibility, now)
    if not s.model.Parent then
        s.model.Parent = workspace
    end
    if s.burst then
        s.burst = false
        FX.summon(root.CFrame * CF(1.84, 0.74, 1.4), s.mode == "hide", s.kind)
    end
    FX.animate(s, t, now, visibility)
    local step = 0
    local heavy = false
    local rapid = s.mode == "rush"
    if rapid then
        step = math.floor((t - Flow.wind) / Flow.beat) + 1
    elseif s.mode == "jab" and t >= Flow.contact[s.combo] then
        step = s.combo
        heavy = step == 4
    elseif s.mode == "finish" and t >= Flow.finishHit then
        step = 1
        heavy = true
    end
    if step > s.contact then
        s.contact = step
        local blade = s.kind == "Silver Chariot"
        local arm = poses[(blade or step % 2 == 1) and "Right Arm" or "Left Arm"]
        local tip = arm * Vector3.new(0, blade and -3.25 or -1.1, 0)
        -- Wind at the wrist is predictive. Only a server hit creates impact and shake.
        if not rapid or not s.distant and step % 3 == 1 then
            FX.sparks(FX.anchor(CF(tip), 0.24), FX.palette(s.kind), heavy and 6 or 3, 0.31, 0.17, 6)
        end
    end
    return 0
end
return Display
