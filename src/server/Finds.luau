-- Each neighborhood has its own pair of drops. Rotate only among checked spots.
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local V, CF, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local Finds = {}
Finds.__index = Finds
Finds.areas = {
    -- The four cherry beds and the two walks behind the benches.
    {
        V(-90, 1.155, -86),
        V(-138, 1.155, -90),
        V(-134, 1.155, -138),
        V(-86, 1.155, -134),
        V(-106, 0.32, -139),
        V(-117, 0.32, -85),
    },
    -- Seafront trees, inside the parapet.
    {
        V(-121, 0.32, -162),
        V(5, 0.32, -162),
        V(121, 0.32, -162),
        V(162, 0.32, -57),
        V(-162, 0.32, 69),
        V(57, 0.32, 162),
    },
    -- City planters, away from the streets and doorways.
    {
        V(-115, 0.32, 143),
        V(80, 0.32, -129),
        V(144, 0.32, -89),
        V(-140, 0.32, 26),
        V(86, 0.32, 146),
        V(135, 0.32, 144),
    },
    -- Flat ground on the summit, under the pines and near the lookout bench.
    {
        V(273, 168, -137),
        V(293, 168, -146),
        V(361, 168, -124),
        V(361, 168, -82),
        V(304, 168, -71),
        V(268, 168, -112),
    },
}
local surfaces = { Quadra = true, Topo = true, Canteiro = true, ["Calçadão"] = true }
function Finds.safe(wall, spot)
    for _, delta in { V(0, 0, 0), V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2) } do
        local hit = wall(spot + delta + V(0, 5.4, 0), V(0, -5.65, 0))
        if
            not hit
            or not surfaces[hit.Instance.Name]
            or hit.Normal.Y < 0.95
            or math.abs(hit.Position.Y - spot.Y) > 0.1
        then
            return false
        end
    end
    return true
end
function Finds.model(spot, fruit)
    local model = Instance.new("Model")
    model.Name = fruit and "Rokakaka" or "Flecha"
    local frame = CF(spot + V(0, fruit and 0.88 or 1.33, 0)) * A(0, 0.55, fruit and 0.12 or -0.58)
    local function part(size, offset, color, shape)
        local p = Instance.new("Part")
        p.Size, p.CFrame, p.Color = size, frame * offset, color
        p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
        p.Material = Enum.Material.SmoothPlastic
        if shape then
            p.Shape = shape
        end
        p.Parent = model
        return p
    end
    local core
    local tint = fruit and rgb(255, 74, 111) or rgb(255, 211, 84)
    if fruit then
        core = part(V(1.27, 1.38, 1.27), CF(), rgb(202, 36, 77), Enum.PartType.Ball)
        for i = 1, 6 do
            local spin = A(0, i * math.pi / 3, 0)
            part(
                V(0.3, 0.47, 0.29),
                spin * CF(0, i % 2 * 0.32 - 0.16, -0.58) * A(-0.42, 0, 0),
                tint,
                Enum.PartType.Ball
            )
            part(
                V(0.26, 0.66, 0.15),
                spin * CF(0, 0.76, -0.24) * A(-0.7, 0, 0),
                i % 2 == 0 and rgb(96, 202, 80) or rgb(35, 142, 81)
            )
        end
    else
        core = part(V(0.11, 1.92, 0.11), CF(), rgb(112, 61, 52))
        part(V(0.64, 0.64, 0.18), CF(0, 0.96, 0) * A(0, 0, math.pi / 4), tint).Material = Enum.Material.Metal
        part(V(0.24, 0.24, 0.23), CF(0, 0.96, 0) * A(0, 0, math.pi / 4), rgb(94, 42, 155))
        for _, sign in { -1, 1 } do
            part(V(0.14, 0.47, 0.08), CF(sign * 0.12, -0.72, 0) * A(0, 0, sign * 0.42), tint)
        end
    end
    model.PrimaryPart = core
    local glow = Instance.new("PointLight")
    glow.Color, glow.Brightness, glow.Range, glow.Parent = tint, 1.25, 5, core
    local prompt = Instance.new("ProximityPrompt")
    prompt.ActionText = fruit and "Examinar" or "Pegar"
    prompt.ObjectText = model.Name
    prompt.KeyboardKeyCode = Enum.KeyCode.V
    prompt.HoldDuration, prompt.MaxActivationDistance = 0, 8
    prompt.RequiresLineOfSight = false
    prompt.ClickablePrompt = true
    prompt.Parent = core
    return model, prompt
end
function Finds.new(arena, remote, rng)
    return setmetatable(
        { arena = arena, remote = remote, rng = rng, active = {}, pending = {}, serial = 0 },
        Finds
    )
end
function Finds:eligible(drop, player)
    local a = self.arena.people[player.Character]
    if
        not a
        or a.user ~= player
        or a.h.Health <= 0
        or not a.root.Parent
        or self.active[drop.spot] ~= drop
        or a.frozen
        or a.bound
        or a.caught
        or a.down
        or a.stun
        or a.guard
        or a.dash
        or a.erased
        or (self.arena.time and self.arena.time.owner == a)
    then
        return
    end
    local to = drop.spot + V(0, 1, 0) - a.root.Position
    if to.Magnitude > 8.6 or self.arena.io.wall(a.root.Position, to) then
        return
    end
    if drop.fruit then
        if a.kind and (a.mode == "idle" or a.mode == "off") then
            return a
        end
    elseif a.mode == "empty" then
        return a
    end
    return nil
end
function Finds:collect(drop, player)
    local a = self:eligible(drop, player)
    if not a then
        return
    end
    local io = self.arena.io
    if drop.fruit then
        local prior = self.pending[player]
        if
            prior
            and prior.actor == a
            and prior.expires > io.now()
            and self.active[prior.drop.spot] == prior.drop
        then
            return
        end
        self.serial += 1
        self.pending[player] = { actor = a, drop = drop, token = self.serial, expires = io.now() + 10 }
        self.remote:FireClient(player, "fruit", a.char, self.serial, a.kind, drop.spot)
    elseif Flow.take(a, io.now()) then
        self:consume(drop)
        io.send(a)
    end
end
function Finds:answer(player, token, yes)
    local pending = self.pending[player]
    if not pending or pending.token ~= token then
        return
    end
    self.pending[player] = nil
    local t = self.arena.io.now()
    if not yes or t >= pending.expires then
        return
    end
    local a = self:eligible(pending.drop, player)
    if a ~= pending.actor then
        return
    end
    self:consume(pending.drop)
    self.arena:forget(a, t)
end
function Finds:consume(drop)
    self.active[drop.spot] = nil
    for player, offer in self.pending do
        if offer.drop == drop then
            self.pending[player] = nil
        end
    end
    drop.model:Destroy()
    task.delay(self.rng:NextInteger(45, 75), function()
        self:spawn(drop.area, drop.fruit, drop.spot)
    end)
end
function Finds:spawn(area, fruit, old)
    local pool = {}
    for _, spot in area do
        if spot ~= old and not self.active[spot] and Finds.safe(self.arena.io.wall, spot) then
            table.insert(pool, spot)
        end
    end
    if #pool == 0 then
        task.delay(20, function()
            self:spawn(area, fruit)
        end)
        return
    end
    local spot = pool[self.rng:NextInteger(1, #pool)]
    local model, prompt = Finds.model(spot, fruit)
    local drop = { area = area, spot = spot, fruit = fruit, model = model }
    self.active[spot] = drop
    prompt.Triggered:Connect(function(player)
        self:collect(drop, player)
    end)
    model.Parent = self.folder
end
function Finds:start()
    self.folder = Instance.new("Folder")
    self.folder.Name, self.folder.Parent = "Achados", workspace
    for _, area in Finds.areas do
        self:spawn(area, true)
        self:spawn(area, false)
    end
end
return Finds
