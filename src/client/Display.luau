local Storage = game:GetService("ReplicatedStorage")
local FX = require(script.Parent.Effects)
local Motion = require(script.Parent.Motion)
local Flow = require(Storage.Stands.Flow)
local Display = {}
local Sculpt = require(script.Parent.Sculpt)
local CF = CFrame.new
function Display.new(char, kind)
    if kind ~= "Star Platinum" and kind ~= "The World" then
        return nil
    end
    local model = Instance.new("Model")
    model.Name = kind
    local s = { char = char, model = model, parts = {}, kind = kind, seq = -1, mode = "off" }
    Sculpt.attach(s)
    FX.bind(s)
    return s
end
function Display.change(s, mode, stamp, combo, seq)
    if seq <= s.seq then
        return
    end
    s.entry, s.blend = s.travel, s.pose
    s.mode, s.start, s.combo, s.seq = mode, stamp, combo, seq
    s.contact = 0
    s.burst = mode == "show" or mode == "hide"
end
function Display.draw(s, root, now, dt)
    local t = math.max(0, now - s.start)
    local poses, visibility = Motion.solve(s, t, now, root.CFrame, dt)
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
        local arm = poses[step % 2 == 1 and "Right Arm" or "Left Arm"]
        local tip = arm * Vector3.new(0, -1.15, 0)
        FX.contact(CF(tip) * root.CFrame.Rotation, heavy, rapid, s.kind)
        return heavy and 0.18 or (rapid and 0.048 or 0.081)
    end
    return 0
end
return Display
