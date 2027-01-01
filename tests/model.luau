local fs = require("@lune/fs")
local r = require("@lune/roblox")
local path = require("@lune/process").args[1]
local place = r.deserializePlace(fs.readFile(path))
local world = place:GetService("Workspace")
assert(#world:GetChildren() == 3 and world.Baseplate.Anchored)
assert(world.Baseplate.CFrame.Position.Y + world.Baseplate.Size.Y * 0.5 == 0)
assert(world.StandArrow.Pickup.ClassName == "ProximityPrompt" and world.StandArrow.Anchored)
local spawn = world:FindFirstChild("Origin")
assert(spawn.ClassName == "SpawnLocation" and spawn.Transparency == 1)
local storage = place:GetService("ReplicatedStorage")
assert(storage.Combat.ClassName == "RemoteEvent" and storage.Stands.Flow.ClassName == "ModuleScript")
assert(
    storage.Stands.Moves.ClassName == "ModuleScript"
        and place:GetService("ServerScriptService").Stands.Arena.ClassName == "ModuleScript"
)
for _, name in { "Practice", "Breakables", "Links", "Duels", "Fates", "Mobility", "Discs" } do
    assert(place:GetService("ServerScriptService").Stands:FindFirstChild(name).ClassName == "ModuleScript")
end
assert(place:GetService("StarterPlayer").EnableMouseLockOption == false)
local app = place:GetService("StarterPlayer").StarterPlayerScripts.Stands
assert(not app.Controller.Disabled and not place:GetService("ServerScriptService").Stands.Stand.Disabled)
for _, name in
    {
        "Sculpt",
        "Serpent",
        "DiscEffects",
        "Reliefs",
        "Awakening",
        "Clips",
        "Display",
        "Effects",
        "Hotbar",
        "Emblems",
        "Motion",
        "Battle",
        "DuelEffects",
        "FateEffects",
        "Techniques",
        "Locomotion",
        "Stride",
        "StrideClips",
        "ActingClips",
        "TravelInput",
        "ShoulderLock",
        "WitnessDialog",
        "FruitDialog",
    }
do
    assert(app:FindFirstChild(name).ClassName == "ModuleScript")
end
print("Place verified", #place:GetDescendants())

-- Exercise the actual modules that were bundled into the place. Build
-- physics and decoration separately, as on a server with one client.
assert(not app.Scenery.Disabled)
local luau = require("@lune/luau")
local modules = {}
local env = table.clone(r)
env.require = function(m)
    return m
end
env.script = {
    Parent = {
        WaitForChild = function(_, name)
            return assert(modules[name])
        end,
    },
}
for _, name in { "District", "Cuts", "Hideout", "Heights", "Landscape" } do
    modules[name] = luau.load(storage.Stands[name].Source, { debugName = name, environment = env })()
end
local solids = modules.Landscape.build(world, false)
local scenery = modules.Landscape.build(world, true)
local V = r.Vector3.new
local blocks = {}
local counts = {}
local function obstacle(p)
    local cf, half = p.CFrame, p.Size * 0.5
    local span = cf.XVector:Abs() * half.X + cf.YVector:Abs() * half.Y + cf.ZVector:Abs() * half.Z
    table.insert(
        blocks,
        { name = p:GetFullName(), cf = cf, half = half, min = cf.Position - span, max = cf.Position + span }
    )
end
obstacle(world.Baseplate)
local skin
local details = 0
for _, folder in { solids, scenery } do
    for _, part in folder:GetDescendants() do
        if part:IsA("BasePart") then
            assert(part.Anchored and not part.CanTouch)
            if part.Name == "Ardósia" then
                assert(not skin and folder == solids and not part.CanCollide and not part.CanQuery)
                skin = part
            elseif folder == solids then
                assert(part.CanCollide and part.CanQuery)
                obstacle(part)
                counts[part.Name] = (counts[part.Name] or 0) + 1
            else
                assert(not part.CanCollide and not part.CanQuery)
                details += 1
            end
        end
    end
end
assert(
    counts["Edifício"] == 13
        and counts["Fonte"] == 1
        and counts["Trilha"] == 4
        and counts["Acesso ao terraço"] == 3
)
assert(#blocks < 500 and details < 3000)

-- Test support below the foot and clearance to head height in three lanes.
-- Using the outer box of a cylinder is conservative off the fountain path.
local function contains(b, point)
    local d = b.cf:PointToObjectSpace(point):Abs()
    return d.X <= b.half.X and d.Y <= b.half.Y and d.Z <= b.half.Z
end
env.game = {
    GetService = function()
        return { Stands = modules }
    end,
}
local finds = luau.load(
    place:GetService("ServerScriptService").Stands.Finds.Source,
    { environment = table.clone(env) }
)()
local checked = 0
for _, area in finds.areas do
    for _, spot in area do
        for _, offset in { V(0, 0, 0), V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2) } do
            local foot = spot + offset
            local support = false
            for _, b in blocks do
                if contains(b, foot - V(0, 0.05, 0)) then
                    assert(math.abs(b.max.Y - spot.Y) < 0.08, `Bad floor {b.name} at {foot}`)
                    support = true
                end
                for _, y in { 0.2, 1, 2, 3, 4, 5.4 } do
                    assert(not contains(b, foot + V(0, y, 0)), `Obstacle {b.name} on item {foot}`)
                end
            end
            assert(support, `Unsupported drop {foot}`)
        end
        checked += 1
    end
end
for _, fruit in { true, false } do
    local item, prompt = finds.model(finds.areas[1][1], fruit)
    assert(item.PrimaryPart and prompt.ClickablePrompt and prompt.HoldDuration == 0)
    for _, p in item:GetChildren() do
        assert(p.Anchored and not p.CanCollide and not p.CanQuery)
    end
    item:Destroy()
end
print("Pickup models, prompts and clear terrain verified", checked)
local samples = 0
local function route(points, width)
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        local side = (b - a):Cross(V(0, 1, 0)).Unit * width
        local steps = math.ceil((b - a).Magnitude * 2)
        for j = 0, steps do
            for _, d in { -1, 0, 1 } do
                local foot = a:Lerp(b, j / steps) + side * d
                local supported = false
                for _, block in blocks do
                    if
                        foot.X < block.min.X
                        or foot.X > block.max.X
                        or foot.Z < block.min.Z
                        or foot.Z > block.max.Z
                        or foot.Y - 0.55 > block.max.Y
                        or foot.Y + 5.5 < block.min.Y
                    then
                        continue
                    end
                    if contains(block, foot - V(0, 0.45, 0)) then
                        supported = true
                    end
                    for _, height in { 0.6, 1.8, 3, 4.2, 5.4 } do
                        assert(not contains(block, foot + V(0, height, 0)), `{block.name} in route at {foot}`)
                    end
                end
                assert(supported, `No surface at {foot}`)
                samples += 1
            end
        end
    end
end
-- Walk in and out on the upper pine ledge. The outer face must be one
-- uninterrupted sheet of the original slate, including across the doorway.
do
    local CF, A = r.CFrame.new, r.CFrame.Angles
    local room = CF(405, 0, -87) * A(0, -0.24, 0) * CF(1.25, 44, -14.9) * A(0, math.pi / 2, 0)
    local function at(x, y, z)
        return room * V(x, y, z)
    end
    assert(skin and skin.Parent == solids.Serra and skin.Transparency == 0)
    assert(skin.Material == r.Enum.Material.Slate and skin.Color == r.Color3.fromRGB(117, 128, 131))
    assert(skin.Size.Z == 51 and skin.Size.Y == 105)
    assert((skin.CFrame * V(skin.Size.X / 2, 1.5, -14.9) - at(0, 0, 15.25)).Magnitude < 0.005)
    route({ at(0, 0.07, 19.3), at(0, 0.07, -5.4), at(0, 0.07, 19.3) }, 2.07)
    local function blocked(x, y, z)
        local point = at(x, y, z)
        for _, b in blocks do
            if contains(b, point) then
                return true
            end
        end
        return false
    end
    local spot = modules.Hideout.disc
    local cd, prompt = finds.model(spot, false, true)
    local center = cd.PrimaryPart.CFrame.Position
    local approach = at(0, 3.07, -5.4)
    assert(modules.Hideout.inside(center) and blocked(0, 2.8, -8.35))
    assert((center - approach).Magnitude < prompt.MaxActivationDistance)
    assert(
        prompt.ClickablePrompt
            and prompt.ActionText == "Usar CD"
            and prompt.HoldDuration == 0
            and prompt.KeyboardKeyCode == r.Enum.KeyCode.V
    )
    for i = 1, 16 do
        local p = approach:Lerp(center, i / 16)
        for _, b in blocks do
            assert(not contains(b, p), "Obstructed CD prompt")
        end
    end
    cd:Destroy()
    for _, z in { 11.5, 13.5, 15.1 } do
        for _, x in { -4, -3.3, -3, 0, 3, 3.3, 4 } do
            for _, y in { 0.3, 3, 5.6, 8.3, 8.6 } do
                local open = math.abs(x) <= 3.1 and y <= 8.4
                assert(blocked(x, y, z) ~= open, `Door clearance at {x}, {y}, {z}`)
                assert(modules.Hideout.inside(at(x, y, z)) == open)
            end
        end
    end
    for _, z in { -10, 0, 10 } do
        assert(blocked(-7.6, 3, z) and blocked(7.6, 3, z))
        assert(blocked(0, -0.2, z) and blocked(0, 13.1, z))
    end
    assert(blocked(0, 3, -11.15))
    for _, area in { solids.Serra, scenery.Serra } do
        for _, obj in area:GetDescendants() do
            assert(
                not obj:IsA("ProximityPrompt") and not obj:IsA("ClickDetector") and not obj:IsA("TextLabel")
            )
        end
    end

    -- Run the actual local camera handler with two independent viewers.
    local function waitable(t)
        function t:WaitForChild(name)
            return assert(self[name], name)
        end
        return t
    end
    local function viewer()
        local draw
        local face = { LocalTransparencyModifier = 0 }
        local root, cam = {}, {}
        local player = {
            Character = {
                FindFirstChild = function(_, key)
                    if key == "HumanoidRootPart" then
                        return root
                    end
                end,
            },
        }
        local services = {
            ReplicatedStorage = waitable({
                Stands = waitable({
                    Cuts = { watch = function() end },
                    Landscape = { build = function() end },
                    Hideout = modules.Hideout,
                }),
            }),
            Players = { LocalPlayer = player },
            RunService = {
                PreRender = {
                    Connect = function(_, fn)
                        draw = fn
                    end,
                },
            },
        }
        local client = table.clone(env)
        client.game = {
            GetService = function(_, key)
                return assert(services[key])
            end,
        }
        client.workspace = waitable({
            BaiaDoSol = waitable({ Serra = waitable({ ["Ardósia"] = face }) }),
            PracticeWalls = waitable({ Damage = {} }),
            CurrentCamera = cam,
        })
        luau.load(app.Scenery.Source, { environment = client })()
        return function(z, cz)
            root.Position = at(0, 3, z)
            cam.CFrame = CF(at(0, 5, cz))
            draw()
            return face.LocalTransparencyModifier
        end
    end
    local enter, watch = viewer(), viewer()
    assert(enter(15.3, 26) == 0 and enter(14, 25) == 1 and watch(18, 28) == 0)
    assert(enter(0, 8) == 1 and enter(16, 7) == 1 and enter(19, 28) == 0)
    assert(skin.Transparency == 0)
    print("Hideout verified: ledge, doorway, interior, return and local visibility")
end
route({ V(0, 0, 0), V(-56, 0, 0), V(-56, 0, -112), V(-96, 0.32, -112) }, 3)
route({
    V(0, 0, 0),
    V(0, 0, 56),
    V(154, 0, 56),
    V(172, 0.32, 56),
    V(260, 0.32, 56),
    V(378, 44, 56),
    V(390, 44, 56),
    V(390, 44, 22),
    V(378, 44, 22),
    V(275, 86, 22),
    V(263, 86, 22),
    V(263, 86, -10),
    V(275, 86, -10),
    V(357, 127, -10),
    V(369, 127, -10),
    V(369, 127, -43),
    V(357, 127, -43),
    V(284, 168, -43),
    V(272, 168, -43),
    V(272, 168, -104),
    V(316, 168, -104),
}, 3)
route(
    { V(-87, 0.32, 2.5), V(-93, 0.32, 2.5), V(-128, 29.32, 2.5), V(-131, 29.32, 2.5), V(-131, 29.32, 14) },
    1.8
)
route({
    V(-1, 0.32, -86),
    V(-1, 0.32, -91.5),
    V(-1, 29.32, -131.5),
    V(-1, 29.32, -134.5),
    V(-15, 29.32, -134.5),
}, 1.8)
route(
    { V(-111, 0.32, 85), V(-111, 0.32, 91), V(-111, 20.32, 130), V(-111, 20.32, 133), V(-95, 20.32, 133) },
    1.8
)
print("Baía do Sol verified", #blocks - 1, "solids", details, "local details", samples, "route samples")

-- Verify placement on the *side* shelf, the avatar fallback, and a later
-- successful appearance lookup without calling Roblox from CI.
local witness = place:GetService("ServerScriptService").Stands.Witness
assert(not witness.Disabled)
-- Lune does not simulate PVInstance pivots. The fixture is a one-part rig.
r.implementMethod("Model", "GetPivot", function(self)
    return self.PrimaryPart.CFrame
end)
r.implementMethod("Model", "PivotTo", function(self, cf)
    self.PrimaryPart.CFrame = cf
end)
local function checkWitness(available)
    local scene = r.Instance.new("Folder")
    local players = {}
    local calls = 0
    function players:GetUserIdFromNameAsync(name)
        assert(name == "Hindraa3")
        calls += 1
        if not available or calls == 1 then
            error("offline")
        end
        return 123
    end
    function players:CreateHumanoidModelFromUserIdAsync(id)
        assert(id == 123)
        local m = r.Instance.new("Model")
        local body = r.Instance.new("Humanoid")
        body.HipHeight = 2
        body.Parent = m
        local root = r.Instance.new("Part")
        root.Name, root.Size, root.CFrame = "HumanoidRootPart", V(2, 2, 1), r.CFrame.new()
        root.Parent = m
        m.PrimaryPart = root
        return m
    end
    local sandbox = table.clone(r)
    sandbox.workspace = scene
    sandbox.game = {
        GetService = function()
            return players
        end,
    }
    sandbox.task = { wait = function() end }
    sandbox.warn = function() end
    luau.load(witness.Source, { environment = sandbox })()
    local folder = scene.CliffWitness
    local target = folder.TalkPoint
    assert(#folder:GetChildren() == 2 and target.Speak.KeyboardKeyCode == r.Enum.KeyCode.V)
    local avatar = folder.Hindraa3
    for _, obj in avatar:GetDescendants() do
        if obj:IsA("BasePart") then
            assert(not obj.CanCollide and not obj.CanTouch and not obj.CanQuery)
        end
    end
    if available then
        assert(calls == 2 and avatar:GetAttribute("AvatarUserId") == 123)
        assert(avatar.HumanoidRootPart.Anchored and math.abs(avatar.HumanoidRootPart.CFrame.Y - 36) < 0.001)
    else
        assert(calls == 3 and avatar.Head.Anchored)
    end
    local foot = target.CFrame.Position - V(0, 3.8, 0)
    local onShelf, wall = false, false
    for _, b in blocks do
        if contains(b, foot - V(0, 0.2, 0)) and b.name:find("Serra.Cume", 1, true) then
            onShelf = true
        end
        if contains(b, foot + V(-2, 3, 0)) and b.name:find("Serra.Escarpa", 1, true) then
            wall = true
        end
        assert(not contains(b, foot + V(0, 3, 0)))
    end
    assert(onShelf and wall)
    scene:Destroy()
end
checkWitness(false)
checkWitness(true)
print("Witness shelf, cliff clearance and avatar fallback verified")

-- Clip real tower geometry and cosmetic panels from the built place.
do
    local Breakables =
        luau.load(place:GetService("ServerScriptService").Stands.Breakables.Source, { environment = env })()
    local base = world.Baseplate
    local kit = Breakables.new(world, function() end, base, modules.Cuts)
    local function filled(source, pos)
        for _, p in kit.patches[source] or { source } do
            if p.CanCollide and contains({ cf = p.CFrame, half = p.Size / 2 }, pos) then
                return p
            end
        end
    end
    local function floor(x, z)
        local p = V(x, 0, z)
        return { Instance = filled(base, p - V(0, 0.01, 0)), Position = p, Normal = V(0, 1, 0) }
    end
    assert(not kit:dent(floor(1, -6), 0, true))
    -- Simulate a client joining in the middle of the fight. Child events
    -- then remove the masks in a different order from their creation.
    local function signal()
        return {
            Connect = function(self, f)
                self.fire = f
            end,
        }
    end
    local masks = { ChildAdded = signal(), ChildRemoved = signal(), active = {} }
    function masks:GetChildren()
        return self.active
    end
    local positions = { { 0, -19 }, { -20, -6 }, { 23, 14 }, { 55, 29 }, { -56, -47 }, { 40, -69 } }
    for i, point in positions do
        local x, z = table.unpack(point)
        assert(kit:dent(floor(x, z), i, true))
        assert(not filled(base, V(x, -0.24, z)) and filled(base, V(x, -0.8, z)))
        assert(filled(base, V(x + 4, -0.4, z + 4)) and not filled(base, V(x, -0.25, z + 4)))
        assert(not kit:dent(floor(x, z), i, true))
    end
    assert(#kit.patches[base] < 100 and not kit:dent(floor(22, 34), 6, true))
    local originals = #scenery:GetDescendants()
    local court = scenery["Pátio de treino"].Piso
    masks.active = kit.damage:GetChildren()
    modules.Cuts.watch(scenery, masks)
    assert(court.LocalTransparencyModifier == 1 and #scenery:GetDescendants() > originals)
    while #masks.active > 0 do
        masks.ChildRemoved.fire(table.remove(masks.active, 1))
    end
    assert(court.LocalTransparencyModifier == 0 and #scenery:GetDescendants() == originals)
    kit:repair(14.2, { { root = { Position = V(0, 2.35, -19) } } })
    assert(not filled(base, V(0, -0.4, -19)) and filled(base, V(-20, -0.4, -6)))
    kit:repair(15, {})
    assert(not next(kit.holes) and base.CanCollide and base.CanQuery and base.Transparency == 0)
    local towers = 0
    for _, part in solids:GetDescendants() do
        if part.Name ~= "Edifício" then
            continue
        end
        towers += 1
        for _, normal in
            {
                part.CFrame.LookVector,
                part.CFrame.RightVector,
                -part.CFrame.LookVector,
                -part.CFrame.RightVector,
            }
        do
            local half = math.abs(normal:Dot(part.CFrame.LookVector)) > 0.9 and part.Size.Z / 2
                or part.Size.X / 2
            local pos = part.CFrame.Position + normal * half + V(0, 3 - part.Size.Y / 2, 0)
            local hit = { Instance = part, Position = pos, Normal = normal }
            assert(kit:breakAt(hit, 16) and not kit:breakAt(hit, 16))
            assert(not part.CanCollide and not part.CanQuery and not filled(part, pos - normal * 5))
            assert(filled(part, pos - normal * 8) and filled(part, pos - normal + V(0, 7, 0)))
            local target = kit:aim(pos + normal * 12, -normal)
            assert(target and not kit:restore(target, 17, { { root = { Position = pos - normal * 5 } } }))
            local cut = next(kit.holes)
            if normal == part.CFrame.LookVector then
                masks.active = { cut }
                masks.ChildAdded.fire(cut)
                assert(scenery[part.Parent.Name]["Rodapé"].LocalTransparencyModifier == 1)
                masks.active = {}
                masks.ChildRemoved.fire(cut)
                assert(#scenery:GetDescendants() == originals)
            end
            for _, p in scenery[part.Parent.Name]:GetChildren() do
                if p.Name == "Vitrine" or p.Name == "Vidro" or p.Name == "Rodapé" then
                    local pieces = modules.Cuts.pieces(p, { cut })
                    if pieces then
                        for _, piece in pieces do
                            assert(not modules.Cuts.pieces(piece, { cut }), "Decoration in breach")
                            piece:Destroy()
                        end
                    end
                end
            end
            assert(kit:restore(target, 18, {}) and part.CanCollide and part.Transparency == 0)
        end
    end
    assert(towers == 13 and #kit.damage:GetChildren() == 0 and not next(kit.patches))
    assert(
        not kit:breakAt(
            { Instance = skin, Position = skin.CFrame.Position, Normal = skin.CFrame.RightVector },
            19
        )
    )
    print("52 city faces, openings, cover, concurrent road craters and occupancy-safe repair verified")
end
