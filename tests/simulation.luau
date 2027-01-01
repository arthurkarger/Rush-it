local r = require("@lune/roblox")
local fs = require("@lune/fs")
local lua = require("@lune/luau")
local Flow = require("../src/shared/Flow")
local clips = require("../src/client/Clips")
local V, CF = r.Vector3.new, r.CFrame.new
local function loadMod(name, overrides)
    local env = table.clone(r)
    for k, v in overrides do
        env[k] = v
    end
    return lua.load(fs.readFile("src/client/" .. name .. ".luau"), { environment = env, debugName = name })()
end
local Motion = loadMod("Motion", {
    game = {
        GetService = function()
            return { Stands = { Flow = Flow, Moves = require("../src/shared/Moves") } }
        end,
    },
    script = { Parent = { Clips = clips } },
    require = function(m)
        return m
    end,
})
-- Compare successive *joint* poses. World movement, particles and
-- camera shake must not conceal an accidental cut or a locked shoulder.
do
    local moves = require("../src/shared/Moves")
    local target = {
        FindFirstChild = function()
            return { Position = V(0, 3, -6) }
        end,
    }
    local step = 1 / 120
    for id, m in moves.byId do
        local s = {
            mode = m.barrage and "rush" or "skill",
            kind = m.kind,
            move = m,
            cast = not m.barrage and {
                id = id,
                target = target,
                connected = true,
                origin = CF(),
                dir = V(0, 0, -1),
                dest = V(1, 0, -12),
            } or nil,
        }
        local prev, torso, still = nil, nil, 0
        local span = if m.barrage then Flow.wind + Flow.rate(m.kind) * (Flow.rushCount - 1) else m.length
        for i = 0, math.floor(span / step) do
            local pose = Motion.solve(s, i * step, i * step, CF(0, 3, 0), step)
            if prev then
                local shift = (torso.Position - pose.Torso.Position).Magnitude
                local angle = 0
                for j = 1, 6 do
                    local _, a = prev[j]:ToObjectSpace(s.pose[j]):ToAxisAngle()
                    angle = math.max(angle, math.min(a, math.pi * 2 - a))
                end
                assert(shift < 0.72 and angle < math.rad(45), id .. " cut at " .. i * step)
                still = if shift < 0.004 and angle < math.rad(0.12) then still + step else 0
                assert(still < 0.092, id .. " inactive at " .. i * step)
            end
            prev, torso = s.pose, pose.Torso
        end
    end
    print("All 35 base actions sampled at 120 Hz for unscripted holds and cuts")
end
local function nohit()
    error("unexpected contact")
end
local function ready()
    local s = Flow.new()
    Flow.input(s, "punch", 0)
    Flow.input(s, "press", 0)
    assert(s.mode == "empty")
    assert(Flow.take(s, -7))
    assert(Flow.use(s, -6, {
        NextInteger = function()
            return 1
        end,
    }))
    assert(s.kind == "Star Platinum")
    Flow.advance(s, -1.3, nohit)
    Flow.input(s, "toggle", -1.2)
    Flow.advance(s, -0.7, nohit)
    assert(s.mode == "off")
    Flow.input(s, "toggle", 0)
    Flow.input(s, "press", 0.1)
    assert(s.mode == "show")
    Flow.advance(s, 0.6, nohit)
    assert(s.mode == "idle")
    return s
end
for _, fps in { 24, 30, 60, 120 } do
    local s = ready()
    local n, damage, finish = 0, 0, 0
    local function strike(d, heavy)
        n += 1
        damage += d
        if heavy then
            finish += 1
        end
    end
    Flow.input(s, "punch", 1)
    for i = 1, 3 * fps do
        local t = 1 + i / fps
        if s.mode == "jab" and t - s.start > 0.255 then
            Flow.input(s, "punch", t)
        end
        Flow.advance(s, t, strike)
    end
    assert(n == 4 and damage == 27 and finish == 1 and s.mode == "idle")
    Flow.input(s, "punch", 5)
    assert(s.combo == 1)
    Flow.input(s, "toggle", 5.02)
    Flow.advance(s, 6, nohit)
    assert(s.mode == "off")
    s = ready()
    n, damage, finish = 0, 0, 0
    Flow.input(s, "press", 1)
    for i = 1, 3 * fps do
        local t = 1 + i / fps
        Flow.advance(s, t, strike)
        if t >= 2 then
            Flow.input(s, "release", t)
        end
    end
    assert(n == Flow.rushCount + 1 and finish == 1 and s.mode == "idle")
    print("Combo, cancellation, single tap barrage", fps, n, "contacts")
end
local s = ready()
Flow.input(s, "press", 1)
Flow.input(s, "release", 1.005)
local taps = 0
for i = 1, 120 do
    Flow.advance(s, 1 + i / 60, function()
        taps += 1
    end)
end
assert(taps == Flow.rushCount + 1 and s.mode == "idle")
for name, frames in clips do
    for _, frame in frames do
        assert(#frame == 21, name)
    end
end
for combo = 1, 4 do
    local item = { mode = "jab", combo = combo }
    local t = Flow.contact[combo]
    local p = Motion.solve(item, t, t, CF(), 1 / 60)
    local wrist = p[combo % 2 == 1 and "Right Arm" or "Left Arm"] * V(0, -1, 0)
    print("Contact", combo, wrist)
    assert(wrist.Z < -4.7 and wrist.Z > -7 and math.abs(wrist.X) < 2.1 and math.abs(wrist.Y) < 2.8)
end
local idle = Motion.solve({ mode = "idle" }, 2, 2, CF(), 1 / 60)
assert(idle.Torso.Position.X > 1.5 and idle.Torso.Position.Z > 1)
for index, kind in
    { "Star Platinum", "The World", "Hierophant Green", "Silver Chariot", "King Crimson", "Crazy Diamond" }
do
    local state = Flow.new()
    assert(Flow.take(state, 0))
    assert(Flow.use(state, 0.5, {
        NextInteger = function(_, a, b)
            assert(a == 1 and b == 6)
            return index
        end,
    }))
    assert(state.kind == kind)
    assert(not Flow.use(state, 0.6, {}))
end
-- The same forward volume must include the tip on all four thrusts and every barrage beat.
for _, mode in { "jab", "rush", "finish" } do
    for combo = 1, (mode == "rush" and 16 or 4) do
        local t = if mode == "jab"
            then Flow.contact[combo]
            elseif mode == "rush" then Flow.wind + (combo - 1) * Flow.rate("Silver Chariot")
            else Flow.finishHit
        local pose = Motion.solve({ mode = mode, kind = "Silver Chariot", combo = combo }, t, t, CF(), 1 / 60)
        local point = pose["Right Arm"] * V(0, -3.25, 0)
        assert(
            point.Z < -5 and point.Z > -6.65 and math.abs(point.X) < 1.3 and math.abs(point.Y) < 2.3,
            tostring(point)
        )
    end
end
local counts = {}
local function fake(kind)
    counts[kind] = (counts[kind] or 0) + 1
    local o = { ClassName = kind }
    function o:PivotTo(cf)
        self.pivot = cf
    end
    function o:Destroy()
        self.Parent = nil
    end
    function o:Play() end
    function o:Clear() end
    function o:ClearAllChildren() end
    function o:Clone()
        return fake(self.ClassName)
    end
    function o:Emit(n)
        assert(n > 0)
    end
    return o
end
local service = { TouchEnabled = false, AddItem = function() end }
function service:Create(obj, _, props)
    return {
        Play = function()
            for k, v in props do
                obj[k] = v
            end
        end,
    }
end
service.Stands = { Flow = Flow }
local env = {
    Instance = { new = fake },
    game = {
        GetService = function()
            return service
        end,
    },
    workspace = {},
    TweenInfo = { new = function() end },
}
local draw = loadMod("Emblems", env)
draw({}, 1)
draw({}, 2)
assert(counts.Frame >= 138)
local atlas = require("../src/client/Reliefs")
env.script = { Parent = { Reliefs = atlas, Serpent = require("../src/client/Serpent") } }
env.require = function(m)
    return m
end
local Sculpt = loadMod("Sculpt", env)
env.script.Parent.Sculpt = Sculpt
-- Real instance hierarchy (Lune's Roblox reflection database) with R6 part sizes.
local function stock()
    local model = r.Instance.new("Model")
    local hum = r.Instance.new("Humanoid")
    hum.Parent = model
    local function part(name, w, h)
        local o = r.Instance.new("Part")
        o.Name = name
        o.Size = V(w, h, 1)
        o.CFrame = CF()
        o.Parent = model
        return o
    end
    local root = part("HumanoidRootPart", 2, 2)
    local torso = part("Torso", 2, 2)
    local function joint(name, a, b)
        local m = r.Instance.new("Motor6D")
        m.Name = name
        m.Part0, m.Part1, m.C1 = a, b, CF(0.25, 0.5, 0) * r.CFrame.Angles(0.2, -0.6, 0)
        m.Parent = a
    end
    joint("RootJoint", root, torso)
    joint("Neck", torso, part("Head", 2, 1))
    r.Instance.new("Decal").Parent = model.Head
    for _, side in { "Left", "Right" } do
        joint(side .. " Shoulder", torso, part(side .. " Arm", 1, 2))
        joint(side .. " Hip", torso, part(side .. " Leg", 1, 2))
    end
    return model
end
local RigSculpt = loadMod("Sculpt", { script = env.script, require = env.require })
-- Verify client creation and FX origin using a cloned R6 tree. The fixture
-- doesn't simulate physics, so reconstruct the blade tip directly from C0/C1.
do
    local model = stock()
    local function loaded(o)
        return {
            WaitForChild = function(_, name)
                return assert(o:FindFirstChild(name), name)
            end,
            Clone = function()
                return o:Clone()
            end,
        }
    end
    local source = loaded(model)
    source.HumanoidRootPart = loaded(model.HumanoidRootPart)
    source.Torso = loaded(model.Torso)
    local storage = {
        Stands = { Flow = Flow },
        WaitForChild = function(_, key)
            assert(key == "StandRig")
            return source
        end,
    }
    local last
    local function pass() end
    local effects = {
        bind = pass,
        animate = pass,
        summon = pass,
        sparks = pass,
        palette = pass,
        anchor = function(cf)
            last = cf.Position
        end,
    }
    local world = r.Instance.new("Folder")
    local display = loadMod("Display", {
        script = { Parent = { Sculpt = RigSculpt, Effects = effects, Motion = Motion } },
        game = {
            GetService = function()
                return storage
            end,
        },
        require = env.require,
        workspace = world,
    })
    assert(display.new({}, "unknown") == nil)
    local root = { CFrame = CF(7, 2, 5) * r.CFrame.Angles(0, 1.7, 0) }
    for _, kind in Flow.roster do
        local item = display.new({}, kind)
        display.change(item, "awakening", 0, 0, 1)
        display.draw(item, root, 2, 1 / 60)
        assert(not item.model.Parent)
        display.draw(item, root, 3.4, 1 / 60)
        assert(item.model.Parent == world)
        display.change(item, "jab", 6, 2, 2)
        display.change(item, "idle", 5, 1, 1)
        last = nil
        display.draw(item, root, 6 + Flow.contact[2] + 0.001, 1 / 60)
        assert(last and root.CFrame:PointToObjectSpace(last).Z < -4.7)
        if kind == "Silver Chariot" then
            local function follow(a, motor)
                return a * motor.C0 * motor.C1:Inverse()
            end
            local body = follow(item.root.CFrame, item.root.RootJoint)
            local arm = follow(body, item.parts.Torso["Right Shoulder"])
            local tip = 0
            for _, p in item.skin do
                if p.Name == "Cell" and p.Weld.Part0 == item.parts["Right Arm"] then
                    tip = math.min(tip, p.Weld.C0.Position.Y - p.Size.Y * 0.5)
                end
            end
            assert((arm * V(0, tip, 0) - last).Magnitude < 0.002)
        end
        item.model:Destroy()
    end
    for _, light in { true, false } do
        local test = display.new({}, "Silver Chariot", light)
        display.change(test, "idle", 1, 0, 1)
        test.disarmed = true
        display.draw(test, root, 1.1, 1 / 60)
        assert(#test.blade > 0)
        for _, cell in test.blade do
            assert(cell.Transparency == 1)
        end
        test.disarmed = false
        display.draw(test, root, 1.2, 1 / 60)
        for _, cell in test.blade do
            assert(cell.Transparency == 0)
        end
        test.model:Destroy()
    end
    local book = require("../src/shared/Moves")
    for _, kind in Flow.roster do
        local item = display.new({}, kind)
        display.change(item, "idle", 1, 0, 1)
        display.draw(item, root, 2, 1 / 60)
        last = nil
        for _, key in book.keys do
            local move = book.sets[kind][key]
            local p = display.preview(item, key, 3, move, root.CFrame, nil, true, book.air[move.id])
            assert(p and not display.preview(item, key, 3, move, root.CFrame))
            display.draw(item, root, 3.09, 1 / 60)
            assert(p.pose and item.seq == 1 and item.mode == "idle" and not item.cast and not last)
            display.draw(item, root, 3.27, 1 / 60)
            assert(not item.preview and item.handoff and not last)
            display.draw(item, root, 3.33, 0.06)
            assert(not item.handoff and item.contact == 0)
        end
        local wind = display.preview(item, "punch", 4, nil, root.CFrame)
        display.draw(item, root, 4.11, 1 / 60)
        assert(wind.pose and wind.combo == 1 and not last)
        display.change(item, "idle", 4, 0, 1)
        assert(item.preview == wind)
        display.change(item, "jab", 4.07, 1, 2)
        assert(not item.preview and item.handoff)
        display.draw(item, root, 4.125, 1 / 60)
        assert(not last)
        display.draw(item, root, 4.225, 0.1)
        assert(last and item.contact == 1 and item.seq == 2)
        item.model:Destroy()
    end
    print(
        "Local wind-up, stale acknowledgments, rollback and authoritative contact verified on 35 skills and all jabs"
    )
    for _, hz in { 24, 30, 60, 120 } do
        local frame = 1 / hz
        local item = display.new({}, "Star Platinum")
        display.change(item, "idle", 0, 0, 1)
        display.draw(item, root, 0.5, frame)
        local rest = item.offset
        item.guarding = true
        display.draw(item, root, 0.5 + frame, frame)
        assert((item.offset - rest).Magnitude < 1.8)
        for i = 1, hz do
            display.draw(item, root, 0.55 + i * frame, frame)
        end
        assert(item.offset.Z < -2)
        item.guarding = false
        for i = 1, hz do
            display.draw(item, root, 1.6 + i * frame, frame)
        end
        assert(item.offset.Z > 1)
        local seq = 1
        for _, delay in { 0, 0.04, 0.095, 0.175 } do
            seq += 1
            local start = 3 + seq
            display.preview(item, "punch", start, nil, root.CFrame)
            for i = 1, math.floor(delay / frame) do
                display.draw(item, root, start + i * frame, frame)
            end
            local stamp = start + delay * 0.5
            display.change(item, "jab", stamp, 1, seq)
            local prev = 0
            local contacted = false
            for i = 0, math.ceil(0.36 / frame) do
                local now = start + delay + i * frame
                if not contacted and now - stamp >= 0.15 + delay * 0.5 then
                    display.impact(item, now, 0.15, false)
                    contacted = true
                end
                display.draw(item, root, now, frame)
                assert(item.drawAge >= prev - 0.0001, "impact rewound a recovering limb")
                prev = item.drawAge
                if now - stamp >= 0.151 then
                    assert(item.contact == 1)
                end
            end
            seq += 1
            display.change(item, "idle", start + 0.55, 1, seq)
            display.draw(item, root, start + 0.6, 0.14)
        end
        item.model:Destroy()
    end
    print("Guard transitions, prediction, delayed hits and recovery at 24/30/60/120 Hz verified")
    assert(#world:GetChildren() == 0)
    print("Display, stale updates and rapier FX alignment verified")
end
for _, lite in { false, true } do
    for _, kind in Flow.roster do
        service.TouchEnabled = lite
        local FX = loadMod("Effects", env)
        local item = { parts = {}, model = stock(), kind = kind }
        RigSculpt.attach(item)
        assert(
            #item.joints == 6 and item.root.Anchored and item.model.Head:FindFirstChildOfClass("Decal") == nil
        )
        assert(item.parts.Torso.Size == V(2, 2, 1) and item.parts["Right Arm"].Size == V(1, 2, 1))
        local mask = 0
        for _, cell in item.skin do
            assert(not cell.CanCollide and not cell.Anchored and cell.Massless)
            if cell.Name == "Cell" then
                local w = cell:FindFirstChildOfClass("Weld")
                assert(w and w.Part1 == cell and w.Part0)
                if w.Part0.Name == "Head" then
                    mask += 1
                end
            end
        end
        assert(mask == #atlas[kind].Head and mask > 30)
        print(kind, #item.skin, "surfaces")
        item.model = {} -- FX are simulated by the event doubles below
        FX.gather(CF())
        FX.burst(CF(), item.kind)
        FX.bind(item)
        if kind == "King Crimson" then
            assert(#item.epitaph == 2 and not item.epitaph[1].Enabled)
            for _, flash in item.epitaph do
                assert(
                    flash.Attachment0.Parent == item.parts.Head
                        and flash.Attachment1.Parent == item.parts.Head
                )
            end
        else
            assert(item.epitaph == nil)
        end
        FX.summon(CF(), false, item.kind)
        for _, phase in { "awakening", "show", "idle", "jab", "rush", "finish", "hide" } do
            item.mode = phase
            item.entry, item.blend = item.travel, item.pose
            item.combo = 1
            for j = 0, if phase == "awakening" then 279 else 50 do
                local t = j / 60
                local p, a = Motion.solve(item, t, 2 + t, CF(0, 3, -t), 1 / 60)
                assert(a >= 0 and a <= 1)
                for _, c in p do
                    assert(c.Position.Magnitude < 24 and c.LookVector.Magnitude > 0.99)
                end
                RigSculpt.paint(item, p, a, 2 + t)
                if j % 9 == 0 then
                    for _, motor in item.joints do
                        local actual = p[motor.Part0.Name] * motor.C0 * motor.C1:Inverse()
                        local target = p[motor.Part1.Name]
                        assert(
                            (actual.Position - target.Position).Magnitude < 0.001
                                and actual.LookVector:Dot(target.LookVector) > 0.999
                        )
                    end
                    assert(math.abs(item.parts.Head.Transparency - (1 - a)) < 0.001)
                end
                -- Lune has no physics step to propagate the joint transforms.
                for name, part in item.parts do
                    part.CFrame = p[name]
                end
                if phase == "awakening" and t < 2.3 then
                    assert(a == 0)
                end
                if phase == "awakening" and t > 3.3 then
                    assert(a == 1)
                end
                FX.animate(item, t, 2 + t, a)
                if kind == "King Crimson" then
                    local flash = item.epitaph[1]
                    if phase == "awakening" and j == 197 then
                        assert(flash.Enabled and flash.Width0 > 0.08 and item.epitaph[2].Enabled)
                    elseif phase == "idle" or phase == "hide" then
                        assert(not flash.Enabled and not item.epitaph[2].Enabled)
                    end
                end
                for _, ghost in item.copies do
                    if ghost.arm.CFrame then
                        assert(ghost.arm.CFrame.Position.Magnitude < 20)
                    end
                end
            end
        end
        FX.contact(CF(), false, true, kind)
        FX.contact(CF(), true, false, kind)
        FX.hit(V(0, 1, 0), true, kind)
        FX.summon(CF(), true, kind)
        assert(not item.echoing)
        print("Pose and draw loop", #item.copies, "arm echoes")
    end
end
-- Run every client skill and projectile through real motion, emblems and effect code.
do
    local moves = lua.load(fs.readFile("src/shared/Moves.luau"), { environment = table.clone(r) })()
    service.Stands = { Flow = Flow, Moves = moves }
    local root = { CFrame = CF(0, 3, 0), Position = V(0, 3, 0) }
    local attr = {}
    local char = {
        Parent = true,
        FindFirstChild = function(_, name)
            if name == "HumanoidRootPart" then
                return root
            end
        end,
        GetAttribute = function(_, name)
            return attr[name]
        end,
        GetChildren = function()
            return {}
        end,
        GetDescendants = function()
            return {}
        end,
        FindFirstChildOfClass = function()
            return nil
        end,
    }
    service.LocalPlayer = {
        Character = char,
        WaitForChild = function()
            return {}
        end,
    }
    function service:GetPlayers()
        return { self.LocalPlayer }
    end
    function env.workspace:GetChildren()
        return {}
    end
    for _, lite in { true, false } do
        service.TouchEnabled = lite
        env.script.Parent.Effects = loadMod("Effects", env)
        env.script.Parent.Techniques = loadMod("Techniques", env)
        env.script.Parent.DuelEffects = loadMod("DuelEffects", env)
        env.script.Parent.FateEffects = loadMod("FateEffects", env)
        env.script.Parent.ChainEffects = loadMod("ChainEffects", env)
        env.script.Parent.DiscEffects = loadMod("DiscEffects", env)
        local battle = loadMod("Battle", env)
        local cam = {
            CFrame = CF(0, 4, 15),
            FieldOfView = 70,
            ViewportSize = r.Vector2.new(lite and 390 or 1280, 784),
        }
        local item = { model = fake("Model"), char = char, parts = {}, start = 0, combo = 0 }
        item.model.FindFirstChild = char.FindFirstChild
        item.model.GetChildren = char.GetChildren
        local live = { [char] = item }
        local function tick(t)
            battle.render(live, t, 0.05, cam, item.mode)
        end
        local function icon(id)
            local prior = counts.Frame
            draw({}, id, r.Color3.fromRGB(170, 80, 220))
            assert(counts.Frame > prior + 12, id)
        end
        icon("Guard")
        for id, m in moves.byId do
            icon(id)
            item.mode = m.barrage and "rush" or "skill"
            item.kind = m.kind
            item.move = m
            item.cast = {
                id = id,
                dir = V(0, 0, -1),
                origin = root.CFrame,
                dest = V(0, 0, -9),
                target = char,
                connected = true,
                aimed = V(0, 3, -6),
                marked = true,
            }
            if m.barrage then
                item.cast = nil
            end
            for i = 0, math.ceil(m.length * 20) do
                local t = i * 0.05
                local poses = Motion.solve(item, t, t, root.CFrame, 0.05)
                for part, cf in poses do
                    item.parts[part] = { CFrame = cf }
                end
                if id == "Prison" and t >= 2.12 then
                    item.cast.finished = true
                end
                battle.actor(item, root, t)
                tick(t)
            end
            if m.barrage then
                item.mode, item.contact, item.start = "finish", 1, m.length
                battle.actor(item, root, m.length + 0.22)
                item.start = 0
            end
            battle.clear(item)
            item.cast = nil
            item.mode = "idle"
            for i = 1, 10 do
                tick(m.length + i * 0.05)
            end
            assert(cam.FieldOfView == 70, id)
        end
        for id, m in moves.byId do
            battle.confirm(char, V(0, 3, -6), true, m.kind, id, char)
        end
        battle.event("extract", char, char, true)
        battle.event("heal", char, 35)
        for i, id in { "Knives", "Splash", "Blade", "Web", "Recall" } do
            battle.event("shot", i, id, V(0, 3, 0), V(0, 0, -90), 1)
        end
        local motor = { Parent = true, C0 = CF(0, 1, 0) }
        local old = char.FindFirstChild
        char.FindFirstChild = function(self, name)
            if name == "Neck" then
                return motor
            end
            return old(self, name)
        end
        attr.Bound = true
        tick(0.1)
        local created = counts.Part
        for k = 2, 30 do
            tick(0.1 * k)
        end
        assert(counts.Part - created < 12, "coil parts rebuilt per frame")
        assert(motor.C0 ~= CF(0, 1, 0))
        attr.Bound = nil
        tick(3.1)
        assert(motor.C0 == CF(0, 1, 0))
        char.FindFirstChild = old
        for _, id in { "Knives", "Blindside", "Pressure", "Snare", "Shard", "Pierce" } do
            battle.event("link", char, char, id, 8)
            tick(0.1)
            battle.event("burstLink", char, char, "King Crimson")
            battle.event("unlink", char)
        end
        battle.event("blink", char, root.Position, root.Position + V(0, 0, 4), "The World", V(0, 0, 1))
        battle.event("rise", char, char, "The World")
        battle.event("tripwire", char, V(0, 0, -6), 6)
        tick(0.4)
        battle.event("unwire", char)
        local path = { V(0, 3, -3), V(2, 3, -7), V(3, 3, -9) }
        battle.event("seam", path, false, 0.33)
        battle.event("seam", path, true)
        battle.event("bloom", V(0, 0, -4), V(1, 0, 0))
        battle.event("relay", path[1], path[3])
        for _, id in { "cross", "lance", "counter", "garden", "vault", "fall" } do
            battle.event("fracture", path[1], V(0, 0, -1), id, 11)
        end
        attr.Prediction = true
        tick(0.65)
        attr.Prediction = nil
        tick(0.72)
        item.mode, item.kind, item.move = "skill", "King Crimson", moves.byId.Epitaph
        item.cast = {
            id = "Epitaph",
            reply = true,
            aimed = V(0, 3, -5),
            dir = V(0, 0, -1),
            origin = root.CFrame,
            target = char,
        }
        for i = 0, 19 do
            local t = i * 0.05
            local pose = Motion.solve(item, t, t, root.CFrame, 0.05)
            assert(pose.Torso.Position.Magnitude < 30)
            battle.actor(item, root, t)
            tick(t)
        end
        battle.clear(item)
        item.cast, item.mode = nil, "idle"
        battle.event("web", char, root.Position, 0)
        tick(4.55)
        tick(5.04)
        battle.event("clearWeb", char)
        battle.event("rebuild", root.Position)
        battle.event("web", char, root.Position)
        for _, id in { "StarStop", "WorldStop", "Erase" } do
            battle.event("time", char, id, 0, 5)
            if id == "StarStop" then
                battle.event("echo", V(0, 3, -6))
            end
            attr.FrozenAt = 1
            attr.Bound = true
            attr.Erased = id == "Erase"
            tick(0.5)
            table.clear(attr)
            battle.event("resume", char, id, 1)
            tick(1)
        end
        for i = 1, 5 do
            battle.event("endShot", i, V(1, 2, 3))
        end
        battle.event("clearWeb", char)
        battle.event("block", char, true)
        battle.event("wind", char, "Wave")
        battle.event("wave", char)
        battle.event("break", char, char)
        battle.confirm(char, root.Position, true, "Star Platinum", "Slam", char)
        battle.confirm(char, root.Position, true, "Star Platinum", "Launch", char)
        battle.confirm(char, root.Position, true, "Star Platinum", "Upper", char)
        for _, id in { "Blade", "Counter", "Prison", "Dash", "Knives" } do
            battle.confirm(char, root.Position, id == "Counter" or id == "Blade", "King Crimson", id, char)
        end
        for _, mode in { "rift", "fault", "hammer", "dive", "roller", "echo" } do
            local world = mode == "roller" or mode == "rift"
            battle.event(
                "rupture",
                V(0, 0, -8),
                world and "The World" or "Star Platinum",
                mode == "roller" and 22 or 9,
                V(0, 0, -1),
                mode
            )
        end
        for _, style in
            {
                "mirror",
                "needle",
                "wind",
                "spire",
                "prism",
                "bank",
                "dive",
                "mend",
                "vice",
                "fault",
                "fold",
                "cathedral",
            }
        do
            battle.event("chain", style, root.CFrame, 12)
        end
        battle.event("wallCatch", char, char, "Silver Chariot")
        battle.event("rebound", V(0, 3, -22), V(0, 0, 1), "Crazy Diamond", false)
        battle.event("rebound", V(0, 3, -31), V(0, 0, 1), "The World", true)
        for i = 1, 9 do
            battle.event("crater", V(i, 0, 0), "Star Platinum", i % 2 == 0)
            battle.event("shatter", V(0, 3, -31), V(0, 0, 1))
        end
        for i = 1, 54 do
            tick(10 + i * 0.05)
        end
        assert(cam.FieldOfView == 70)
        battle.event("wind", char)
        battle.event("evade", char, root.Position)
        for i = 1, 10 do
            tick(1 + i * 0.05)
        end
        assert(cam.FieldOfView == 70)
        env.workspace.CurrentCamera = cam
        battle.event("wallKick", char, V(2, 3, 0), V(-1, 0, 0))
        attr.DashDirection = V(1, 0, 0)
        tick(2)
        assert(cam.FieldOfView > 70 and cam.FieldOfView < 74)
        attr.DashDirection = nil
        for i = 1, 20 do
            tick(2 + i * 0.05)
        end
        assert(cam.FieldOfView == 70)
        print("35 skill effects, emblems, camera release and projectiles verified", lite)
    end
end

-- A long hold does not silently expire. Release or loss of focus yields one finisher.
for _, disconnect in { true, false } do
    local state = ready()
    local regular, heavy = 0, 0
    Flow.input(state, "press", 1)
    local function contact(_, finisher)
        if finisher then
            heavy += 1
        else
            regular += 1
        end
    end
    for i = 1, 300 do
        local t = 1 + i / 60
        Flow.advance(state, t, contact)
        if i % 30 == 0 then
            Flow.input(state, "held", t)
        end
    end
    assert(state.mode == "idle" and regular == Flow.rushCount and heavy == 1)
    if not disconnect then
        Flow.input(state, "release", 6)
    end
    for i = 1, 180 do
        Flow.advance(state, 6 + i / 60, contact)
    end
    assert(state.mode == "idle" and heavy == 1)
    print("Legacy hold ignored", regular, heavy)
end

-- Camera takeover and recovery, including reset during the first half of a reveal.
local me = { Character = { Parent = true } }
local char = me.Character
local root = { CFrame = CF(0, 3, 0), Size = V(1, 2, 1) }
function char:FindFirstChild(name)
    if name == "HumanoidRootPart" or name == "Right Arm" then
        return root
    end
end
function char:FindFirstChildOfClass()
    return { Health = 100 }
end
local relic = { Pickup = {}, CFrame = CF(1, 0.25, -6) }
function relic:WaitForChild()
    return self.Pickup
end
local cam = {
    CameraType = "Custom",
    FieldOfView = 70,
    CFrame = CF(0, 5, 12),
    Focus = CF(0, 3, 0),
    ViewportSize = r.Vector2.new(960, 540),
}
local scene = {
    CurrentCamera = cam,
    WaitForChild = function()
        return relic
    end,
}
local pre = {}
function pre:Connect(callback)
    self.fire = callback
end
local clock = 0
function scene:GetServerTimeNow()
    return clock
end
env.workspace = scene
service.LocalPlayer = me
service.PreSimulation = pre
service.Stands = { Flow = Flow }
env.script.Parent.Effects = loadMod("Effects", env)
env.Enum = setmetatable({ CameraType = { Scriptable = "Scriptable" } }, {
    __index = function(_, k)
        return r.Enum[k]
    end,
})
local ritual = loadMod("Awakening", env)
ritual.ground(true)
assert(relic.Pickup.Enabled)
for _, limit in { 1, 4.7 } do
    ritual.state(char, "carry", 0)
    assert(not relic.Pickup.Enabled)
    ritual.draw(0)
    ritual.state(char, "awakening", 0, "The World")
    for j = 0, math.floor(limit * 30) do
        clock = j / 30
        pre.fire()
        ritual.draw(clock)
        if clock < Flow.duration then
            assert(cam.CameraType == "Scriptable" and cam.CFrame.LookVector.Magnitude > 0.99)
        end
    end
    ritual.stop(char)
    assert(cam.CameraType == "Custom" and cam.FieldOfView == 70 and cam.CFrame.Position.Z == 12)
end
ritual.state(char, "awakening", 0, "Whitesnake")
for i = 0, 145 do
    clock = i / 30
    pre.fire()
    ritual.draw(clock)
end
ritual.stop(char)
assert(cam.CameraType == "Custom" and cam.FieldOfView == 70)
print("Pickup, DISC reveal, interruption and camera recovery verified")
assert(require("./locomotion"))
