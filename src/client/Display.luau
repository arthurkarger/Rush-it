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
-- Play only the wind-up on the local rig. This independent pose never
-- advances a sequence number, spends energy or triggers contact FX.
function Display.preview(s, command, now, move, root, point, airborne, airMove)
    if s.mode ~= "idle" or s.preview then
        return
    end
    local p = {
        kind = s.kind,
        light = s.light,
        start = now,
        base = s.base,
        entry = s.travel,
        handoff = s.pose and { pose = s.pose, offset = s.offset, age = 0, span = 0.068 },
        velocity = s.velocity,
        travel = s.travel,
        combo = 0,
    }
    if move then
        if move.barrage then
            p.mode, p.cap = "rush", Flow.wind * 0.72
        else
            local delta = point and point - root.Position
            local dir = if delta and delta.Magnitude > 0.01 then delta.Unit else root.LookVector
            p.mode, p.move, p.cap = "skill", move, move.hit * 0.72
            p.cast = {
                id = move.id,
                dir = dir,
                origin = root,
                dest = root.Position + dir * 9,
                air = airborne and airMove,
            }
        end
    elseif command == "punch" or command == "upper" then
        p.mode = "jab"
        p.combo = if s.lastJab and now - s.lastJab <= Flow.comboWindow then s.combo % 4 + 1 else 1
        if p.combo == 3 and command == "upper" and not airborne then
            p.variant = "Upper"
        end
        if p.combo == 4 then
            p.variant = airborne and "Slam" or "Launch"
        end
        p.cap = Flow.contact[p.combo] * 0.72
    else
        return
    end
    s.preview = p
    return p
end
local function handoff(s, span)
    local prev = s.preview and s.preview.drawn and s.preview or s
    if prev.pose then
        s.handoff = { pose = prev.pose, offset = prev.offset, age = 0, span = span }
        s.base, s.travel = prev.base, prev.travel
    end
    s.preview = nil
end
function Display.change(s, mode, stamp, combo, seq, cast, move)
    if seq <= s.seq then
        return
    end
    -- Updates like a grab confirmation change targeting, not the animation.
    if
        s.mode == mode
        and s.start == stamp
        and cast
        and s.cast
        and cast.id == s.cast.id
        and cast.reply == s.cast.reply
    then
        s.cast, s.seq = cast, seq
        return
    end
    local p = s.preview
    s.lead = nil
    if p and p.drawn and mode == p.mode and combo == p.combo and move == p.move then
        s.lead = math.clamp(stamp - p.start, 0, p.cap * 0.75)
    end
    handoff(s, p and 0.05 or mode == "idle" and 0.112 or 0.082)
    if mode == "jab" then
        s.lastJab = stamp
    end
    s.cast, s.move = cast, move
    s.entry = s.travel
    s.mode, s.start, s.combo, s.seq = mode, stamp, combo, seq
    s.contact, s.pause, s.variant = 0, nil, nil
    s.confirmed, s.drawAge = nil, 0
    s.burst = mode == "show" or mode == "hide"
end
function Display.impact(s, at, peak, heavy)
    local age = at - s.start
    if age < peak - 0.04 or s.confirmed then
        return
    end
    s.confirmed = true
    -- Late packets can still confirm the hit. Never pull a recovering
    -- shoulder back to the contact key to show it again.
    if age < peak + 0.066 then
        s.pause =
            { at = math.max(at, s.start + peak), pose = math.max(peak, s.drawAge or 0), span = heavy and 0.048
                or 0.03 }
    end
end
function Display.draw(s, root, now, dt)
    local t = math.max(0, now - s.start)
    if s.lead then
        local contact = s.move and s.move.hit or s.mode == "rush" and Flow.wind or Flow.contact[s.combo]
        local u = math.clamp(t / contact, 0, 1)
        t += s.lead * (1 - u * u * (3 - 2 * u))
        if u >= 1 then
            s.lead = nil
        end
    end
    if s.pause and now >= s.pause.at then
        local u = math.clamp((now - s.pause.at - s.pause.span) / 0.08, 0, 1)
        t = s.pause.pose + (t - s.pause.pose) * u * u * (3 - 2 * u)
        if u >= 1 then
            s.pause = nil
        end
    end
    s.drawAge = t
    if s.mode == "awakening" and t < Flow.reveal then
        return 0
    end
    -- Pull the projection back while the physical R6 is tumbling.
    local target = if s.down then 1 elseif s.staggered then 0.32 else 0
    s.recoil = target + ((s.recoil or 0) - target) * math.exp(-dt * 20)
    local poses, visibility
    local p = s.preview
    if p and (now - p.start > Flow.previewLife or s.frozen or s.staggered or s.down or s.guarding) then
        handoff(s, 0.074)
        p = nil
    end
    if p then
        p.drawn, p.velocity = true, s.velocity
        poses, visibility =
            Motion.solve(p, Flow.windup(math.max(0, now - p.start), p.cap), now, root.CFrame, dt)
    else
        poses, visibility = Motion.solve(s, t, now, root.CFrame, dt)
    end
    visibility *= 1 - s.recoil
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
        step = math.min(Flow.rushCount, math.floor((t - Flow.wind) / Flow.rate(s.kind)) + 1)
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
        if s.kind == "The World" and (rapid or s.mode == "finish") then
            arm = poses[step % 2 == 1 and "Right Leg" or "Left Leg"]
        end
        local tip = arm * Vector3.new(0, blade and -3.25 or -1.1, 0)
        -- Wind at the wrist is predictive. Only a server hit creates impact and shake.
        if not rapid or not s.distant and step % 3 == 1 then
            FX.sparks(FX.anchor(CF(tip), 0.24), FX.palette(s.kind), heavy and 6 or 3, 0.31, 0.17, 6)
        end
    end
    return 0
end
return Display
