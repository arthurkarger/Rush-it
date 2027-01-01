-- Rapier and masonry techniques. Only a confirmed contact earns a follow-up.
-- Per-victim tables stay on the server (cast data is sent to every client).
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Links = require(script.Parent.Links)
local V, CF = Vector3.new, CFrame.new
local up = Vector3.yAxis
local Chains = {}

local function clear(arena, p, q)
    return (p - q).Magnitude < 0.02 or not arena.io.wall(p, q - p)
end
local function fx(arena, action, cf, r, extra)
    arena.io.fx("chain", action, cf, r, extra)
end
local function ground(arena, at)
    local hit = arena.io.wall(at + up, V(0, -16, 0))
    if hit and hit.Normal.Y >= 0.65 then
        return hit
    end
end
local function disk(arena, a, t, center, radius, skip, dmg, force, tag, pull)
    local cast = a.cast
    for _, b in arena.people do
        if a.cast ~= cast or a.stun then
            return
        end
        if b == a or b.down or b.caught or skip[b] then
            continue
        end
        local v = b.root.Position - center
        if
            math.abs(v.Y) > 4.6
            or V(v.X, 0, v.Z).Magnitude > radius
            or not clear(arena, center, b.root.Position)
        then
            continue
        end
        skip[b] = true
        if arena:hurt(a, b, dmg, t, force, pull and 0.39 or 0.30, false, false, tag, center) and pull then
            Links.reel(arena, a, b, t, 6, true)
        end
    end
end

function Chains.armor(arena, a, c, t)
    a.armor = t + 6
    c.landed = true
    local cf = a.root.CFrame
    -- Shed the plates along two diverging paths. The centre stays open to
    -- a counter at point-blank range. The light form takes extra damage.
    fx(arena, "mirror", cf, 12)
    for _, b in arena.people do
        if a.cast ~= c then
            return
        end
        local v = cf:PointToObjectSpace(b.root.Position)
        local z = -v.Z
        if
            b ~= a
            and z > 0
            and z <= 12
            and math.abs(v.X) > 1.1
            and math.abs(v.Y) < 3.5
            and math.abs(math.abs(v.X) - z * 0.42) < 2.05
            and clear(arena, cf.Position, b.root.Position)
        then
            if arena:hurt(a, b, 6, t, 0, 0.50, false, false, "Armor") then
                Links.reel(arena, a, b, t, 6, true)
            end
        end
    end
end

function Chains.pierce(arena, a, c, t)
    local strike = a.strike
    local reach = a.armor and Moves.armorReach or Moves.lanceReach
    local cf = a.root.CFrame
    if not strike.trace then
        strike.trace = true
        local wall = arena.io.wall(cf.Position, cf.LookVector * reach)
        fx(arena, "needle", cf, wall and (wall.Position - cf.Position).Magnitude or reach)
    end
    local best, score = nil, math.huge
    for _, b in arena.people do
        local v = cf:PointToObjectSpace(b.root.Position)
        local z = -v.Z
        local cost = z + math.abs(v.X) * 1.8
        if
            b ~= a
            and b.h.Health > 0
            and not b.erased
            and not b.caught
            and not strike.seen[b]
            and z > 0
            and z <= reach
            and math.abs(v.Y) < 3.7
            and math.abs(v.X) < (a.armor and 3.15 or 2.65)
            and cost < score
            and clear(arena, cf.Position, b.root.Position)
        then
            best, score = b, cost
        end
    end
    if best and not strike.spent then
        strike.seen[best], strike.spent = true, true
        if arena:hurt(a, best, a.armor and 18 or 16, t, 0, 0.58, false, false, "Pierce") then
            Links.reel(arena, a, best, t, 15, true)
        end
    end
end

function Chains.vault(arena, a, c, t, age)
    if not c.opened then
        c.opened = true
        a.strike = { seen = {} }
        local cf = a.root.CFrame
        fx(arena, "wind", cf, 11)
        for _, b in arena.people do
            if a.cast ~= c then
                return
            end
            local v = cf:PointToObjectSpace(b.root.Position)
            if
                b ~= a
                and -v.Z > 0
                and -v.Z <= (a.armor and 14 or 11)
                and math.abs(v.X) < 4.8
                and math.abs(v.Y) < 3.8
                and clear(arena, cf.Position, b.root.Position)
                and arena:hurt(a, b, 6, t, 0, 0.32, false, false, "Fleche")
            then
                a.strike.seen[b] = true
                Links.reel(arena, a, b, t, 10, true)
            end
        end
    end
    if c.finished or age < Moves.vaultHit or a.cast ~= c then
        return
    end
    c.finished = true
    for b in a.strike.seen do
        if a.cast ~= c then
            return
        end
        local d = b.root.Position - a.root.Position
        if
            arena.people[b.char] == b
            and d.Magnitude < 10
            and clear(arena, a.root.Position, b.root.Position)
            and arena:hurt(a, b, a.armor and 11 or 8, t, 5, 0.54, false, false, "Vault")
        then
            fx(arena, "spire", CF(b.root.Position) * a.root.CFrame.Rotation, 4.5)
        end
    end
end

function Chains.petals(arena, a, c, t, age)
    local cf = a.root.CFrame
    if c.air then
        if c.finished then
            return
        end
        c.finished = true
        local seen = {}
        arena:melee(a, t, 18, 10, 4.6, 9, 0.6, true, seen, "Slash")
        if a.cast ~= c then
            return
        end
        local spot = cf * V(0, 0, -5)
        if not clear(arena, cf.Position, spot) then
            return
        end
        local hit = ground(arena, spot)
        if hit then
            fx(arena, "dive", CF(hit.Position) * cf.Rotation, Moves.diveRadius)
            disk(arena, a, t, hit.Position + up * 2.5, Moves.diveRadius, seen, 9, 24, "Petal")
            if arena.io.crater then
                arena.io.crater(hit, a.kind, true, t)
            end
        end
        return
    end
    -- The hilt crosses the centre on every cut. The tip reaches the flanks
    -- on alternating beats. An individual arc cannot strike a model twice.
    while Moves.cuts[a.hits] and age >= Moves.cuts[a.hits] do
        local i = a.hits
        a.hits += 1
        local side = Moves.cutSides[i]
        local final = i == #Moves.cuts
        local reach = a.armor and 13 or 10.5
        for _, b in arena.people do
            if a.cast ~= c then
                return
            end
            if b == a then
                continue
            end
            local v = cf:PointToObjectSpace(b.root.Position)
            if v.Z >= 0 or math.abs(v.Y) > 3.9 or V(v.X, 0, v.Z).Magnitude > reach then
                continue
            end
            local core = math.abs(v.X) < 3.55
            if (core or side * v.X > 0 or final) and clear(arena, cf.Position, b.root.Position) then
                local stagger = final and 0.58 or Moves.cuts[i + 1] - Moves.cuts[i] + 0.075
                if
                    arena:hurt(
                        a,
                        b,
                        final and 7 or core and 2.35 or 1.65,
                        t,
                        final and 3 or 0,
                        stagger,
                        false,
                        false,
                        "Slash"
                    ) and (i == 1 or i == 3 or i == 5)
                then
                    Links.reel(arena, a, b, t, 4.5, true)
                end
            end
        end
    end
end

function Chains.blade(arena, p, target, wall, t)
    -- A single bank off a vertical solid. No target acquisition on the return.
    local dir = p.vel.Unit
    if not target and wall and not p.bank and math.abs(wall.Normal.Y) < 0.32 then
        local n = wall.Normal
        local reflected = dir - 2 * dir:Dot(n) * n
        local at = p.pos + n * 0.24
        fx(arena, "bank", CFrame.lookAt(at, at + reflected), 6)
        if arena.io.smash then
            arena.io.smash(p.pos - dir * 0.35, dir * 0.75, t)
        end
        arena:launch(p.owner, p.id, at, reflected * 117, t, 35, 0.47)
        arena.shots[#arena.shots].bank = true
        return
    end
    if not target and not wall then
        return
    end
    local at = wall and not target and p.pos + wall.Normal * 0.21 or p.pos
    fx(arena, "prism", CFrame.lookAt(at, at + dir), Moves.bladeRadius)
    local skip = {}
    if target then
        skip[target] = true
    end
    disk(arena, p.owner, t, at, Moves.bladeRadius, skip, 13, 27, "Prism")
end

-- Three shards share one hit ledger per direction. Moving after the throw
-- changes the returning fan, but a convergence never triples the damage.
function Chains.throw(arena, a, c, t)
    local origin = a.root.Position + up * 0.45
    local flight = { out = {}, back = {} }
    for _, i in { 0, -1, 1 } do
        local dir = CFrame.Angles(0, i * Moves.shardAngle, 0) * c.dir
        local start = origin + dir * 1.5
        if clear(arena, a.root.Position, start) then
            arena:launch(a, "Recall", start, dir * 78, t, 9, 0.46)
            local shot = arena.shots[#arena.shots]
            shot.crossed, shot.batch = flight.out, flight
        end
    end
end
function Chains.vice(arena, a, b, t)
    local cf = CF(b.root.Position) * a.root.CFrame.Rotation
    fx(arena, "vice", cf, Moves.clampRadius)
    disk(arena, a, t, cf.Position, Moves.clampRadius, { [b] = true }, 5, 0, "Clamp", true)
end
function Chains.mend(arena, a, b, t)
    local from, to = b.root.Position, a.root.Position
    local v = to - from
    if v.Magnitude < 0.1 then
        return
    end
    fx(arena, "mend", CFrame.lookAt(from, to), v.Magnitude)
    Links.reel(arena, a, b, t, 25, true)
    for _, other in arena.people do
        local d = other.root.Position - from
        local k = d:Dot(v) / v:Dot(v)
        if
            other ~= a
            and other ~= b
            and k > 0
            and k < 1
            and (d - v * k).Magnitude < 2.7
            and clear(arena, to, other.root.Position)
        then
            arena:hurt(a, other, 6, t, 0, 0.32, false, false, "Stitch")
            if a.stun then
                return
            end
        end
    end
end

function Chains.hammer(arena, a, c, t, age)
    local strike = a.strike
    if not strike or strike.done then
        return
    end
    if not strike.floor then
        local cf = c.impact
        local at = cf * V(0, 0, -5.1)
        if not clear(arena, cf.Position, at) then
            strike.done = true
            return
        end
        strike.floor = ground(arena, at)
        if not strike.floor then
            strike.done = true
            return
        end
        strike.axis = CF(strike.floor.Position) * cf.Rotation
        fx(arena, "fault", strike.axis, Moves.hammerRadius)
    end
    -- Two expanding fronts, then the broken slabs fold back on the centre.
    local beat = age >= 0.69 and 3 or age >= 0.545 and 2 or 1
    if beat == strike.beat then
        return
    end
    strike.beat = beat
    local center = strike.floor.Position + up * 2.5
    if beat < 3 then
        disk(arena, a, t, center, beat == 1 and 5.7 or Moves.hammerRadius, strike.seen, 10, 15, "Fault")
    else
        strike.done = true
        fx(arena, "fold", strike.axis, Moves.hammerRadius)
        if arena.io.crater then
            arena.io.crater(strike.floor, a.kind, true, t)
        end
        if arena.io.smash then
            for _, x in { -0.56, 0, 0.56 } do
                arena.io.smash(center, (strike.axis.LookVector + strike.axis.RightVector * x) * 9, t)
            end
        end
    end
end
function Chains.collapse(arena, a, b, t)
    local cf = CF(b.root.Position) * a.root.CFrame.Rotation
    fx(arena, "cathedral", cf, Moves.prisonRadius)
    disk(arena, a, t, cf.Position, Moves.prisonRadius, { [b] = true }, 17, 39, "Debris")
    local hit = ground(arena, cf.Position)
    if arena.io.crater and hit then
        arena.io.crater(hit, a.kind, true, t)
    end
    if arena.io.smash then
        for i = 1, 8 do
            local angle = i * math.pi / 4
            arena.io.smash(cf.Position, V(math.cos(angle), 0, math.sin(angle)) * 13, t)
        end
    end
end
return Chains
