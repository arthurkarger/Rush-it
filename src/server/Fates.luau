-- Secondary contacts use Arena:hurt for guard, interruption, stun limits and damage.
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local V = Vector3.new
local Fates = {}
local function clear(arena, from, to)
    local d = to - from
    return d.Magnitude < 0.01 or not arena.io.wall(from, d)
end
local function candidates(arena, a, center, radius, skip)
    local list = {}
    for _, b in arena.people do
        if
            b == a
            or b == skip
            or b.h.Health <= 0
            or b.caught
            or b.down
            or b.erased
            or b.mode == "awakening"
        then
            continue
        end
        local p = b.root.Position
        if (p - center).Magnitude <= radius and clear(arena, center, p) then
            table.insert(list, b)
        end
    end
    table.sort(list, function(l, r)
        return (l.root.Position - center).Magnitude < (r.root.Position - center).Magnitude
    end)
    return list
end
local function area(arena, a, c, t, center, radius, skip, damage, push, id, seen)
    for _, b in candidates(arena, a, center, radius, skip) do
        if c and a.cast ~= c then
            return
        end
        if seen and seen[b] then
            continue
        end
        if seen then
            seen[b] = true
        end
        arena:hurt(a, b, damage, t, push, 0.26, false, false, id, center)
    end
end

-- Erase records server positions. Reject discontinuities (warps/respawns)
-- instead of drawing a damaging shortcut across buildings.
function Fates.record(arena, time, t, last)
    if not time.path or not last and t < time.sample then
        return
    end
    time.sample = t + 0.12
    local path = time.path
    local from = path[#path]
    local pos = time.owner.root.Position
    local d = (pos - from).Magnitude
    if d < 0.65 then
        return
    end
    if d > 8 or not clear(arena, from, pos) then
        time.path = { pos }
        time.distance = 0
        return
    end
    table.insert(path, pos)
    time.distance += d
    if #path > 22 then
        time.distance -= (path[2] - path[1]).Magnitude
        table.remove(path, 1)
    end
end
function Fates.exit(arena, time, t)
    Fates.record(arena, time, t, true)
    if time.distance < 3.5 then
        return
    end
    local a = time.owner
    a.seam = { points = time.path, at = t + Moves.eraseDelay }
    arena.io.fx("seam", time.path, false, Moves.eraseDelay)
end
local function onLine(arena, b, p, q, width)
    local d = q - p
    local pos = b.root.Position
    local closest = p + d * math.clamp((pos - p):Dot(d) / math.max(d:Dot(d), 0.01), 0, 1)
    return (closest - pos).Magnitude <= width and clear(arena, closest, pos)
end
function Fates.seam(arena, a, t)
    local seam = a.seam
    if not seam or t < seam.at then
        return
    end
    a.seam = nil
    local points = seam.points
    arena.io.fx("seam", points, true)
    for _, b in arena.people do
        if b == a then
            continue
        end
        for i = 2, #points do
            if onLine(arena, b, points[i - 1], points[i], Moves.eraseWidth) then
                arena:hurt(a, b, 8, t, 0, 0.21, false, false, "Trail")
                break
            end
        end
    end
end
function Fates.split(arena, a, b, c, t)
    local from, at = c.origin.Position, b.root.Position
    arena.io.fx("seam", { from, at }, true)
    for _, other in candidates(arena, a, from, 19, b) do
        if a.cast ~= c then
            return
        end
        if onLine(arena, other, from, at, 2.35) then
            arena:hurt(a, other, 6, t, 8, 0.23, false, false, "Flank")
        end
    end
end

-- The diagonal return and outward shock share the original contact set.
function Fates.sweep(arena, a, c, t, age)
    local chop = c.id == "Chop"
    local stamp = chop and 0.34 or 0.49
    if age < stamp or c.finished then
        return
    end
    local cf = c.impact
    local seen = a.strike.seen
    if not chop and c.air then
        c.finished = true
        local p = cf.Position + cf.LookVector * 5
        local floor = arena.io.wall(p, V(0, -13, 0))
        if floor and floor.Normal.Y > 0.6 and clear(arena, cf.Position, p) then
            local center = floor.Position + V(0, 2.65, 0)
            arena.io.fx("fracture", center, cf.LookVector, "fall", Moves.spikeRadius)
            area(arena, a, c, t, center, Moves.spikeRadius, nil, 10, 32, "Crack", seen)
        end
        return
    end
    local endZ = chop and Moves.cutRadius or math.min(19, 9 + (age - stamp) * 62)
    c.finished = chop or endZ >= 19
    if not c.swept then
        c.swept = true
        local wall = arena.io.wall(cf.Position, cf.LookVector * 19)
        local reach = wall and (wall.Position - cf.Position).Magnitude or 19
        arena.io.fx(
            "fracture",
            cf.Position,
            cf.LookVector,
            chop and "cross" or "lance",
            chop and Moves.cutRadius or reach
        )
    end
    for _, b in arena.people do
        if a.cast ~= c then
            return
        end
        if b == a or seen[b] then
            continue
        end
        local p = cf:PointToObjectSpace(b.root.Position)
        local z = -p.Z
        local inside = if chop
            then z > 0 and math.abs(p.X) < z + 2.1 and p.Magnitude <= endZ
            else z > 0 and z <= endZ and math.abs(p.X) < 2.35 + z * 0.11
        if inside and math.abs(p.Y) < 3.6 and clear(arena, cf.Position, b.root.Position) then
            seen[b] = true
            arena:hurt(
                a,
                b,
                chop and 8 or 12,
                t,
                chop and 2 or 32,
                chop and 0.39 or 0.34,
                false,
                false,
                chop and "Backcut" or "Crack"
            )
        end
    end
end

-- Epitaph turns a real incoming hit into one interruptible counter sequence.
function Fates.reverse(arena, a, b, t)
    a.evasion = nil
    arena:interrupt(a, t)
    local cf = a.root.CFrame
    local c =
        { id = "Epitaph", reply = true, target = b.char, aimed = b.root.Position, origin = cf, dir = cf.LookVector }
    a.cast, a.mode, a.start, a.hits, a.seq = c, "skill", t, 1, a.seq + 1
    arena.io.fx("evade", a.char, cf.Position)
    arena:hurt(a, b, 8, t, 0, 0.7, false, true, "Counter")
    arena:motion(a)
    arena.io.send(a)
end
function Fates.reversal(arena, a, c, t, age)
    local b = arena.people[c.target]
    if
        age >= Moves.replyEnd
        or not b
        or b.h.Health <= 0
        or (b.root.Position - a.root.Position).Magnitude > 13
        or not clear(arena, a.root.Position, b.root.Position)
    then
        arena:release(a, t)
        return
    end
    if not c.follow and age >= 0.23 then
        c.follow = true
        arena:hurt(a, b, 5, t, 0, 0.44, false, true, "Counter")
        arena.io.fx("fracture", b.root.Position, c.dir, "cross", 5)
    end
    if not c.finished and age >= Moves.replyHit then
        c.finished = true
        local center = b.root.Position
        if arena:hurt(a, b, 28, t, 59, 0.76, true, true, "Counter") then
            arena.io.fx("fracture", center, c.dir, "counter", Moves.replyRadius)
            area(arena, a, c, t, center, Moves.replyRadius, b, 11, 38, "Counter")
        end
    end
end

-- A primed root splits into two visible, individually blockable tethers.
function Fates.relay(arena, a, b, c, t)
    local origin = b.root.Position
    local count = 0
    for _, other in candidates(arena, a, origin, Moves.branchRadius, b) do
        if count >= 2 or a.cast ~= c then
            break
        end
        if other.bound or other.frozen then
            continue
        end
        count += 1
        arena.io.fx("relay", origin, other.root.Position)
        if arena:hurt(a, other, 5, t, 0, 0.25, false, false, "Relay", origin) and other.h.Health > 0 then
            other.bound = t + 0.68
            arena:motion(other)
        end
    end
end
function Fates.vault(arena, a, c, t, target)
    local pos = a.root.Position
    arena.io.fx("fracture", pos, c.dir, "vault", Moves.swingRadius)
    area(arena, a, c, t, pos, Moves.swingRadius, target, 7, 22, "VaultWave")
end
-- Three prisms open in sequence. Launch directions lock once at release.
function Fates.volley(arena, a, c, t, age)
    local cf = CFrame.lookAt(c.impact.Position, c.impact.Position + c.dir)
    local focus = cf.Position + c.dir * math.clamp(c.distance or 32, 4, 68) + V(0, 0.42, 0)
    while (c.volley or 0) < 3 and age >= Moves.byId.Splash.hit + (c.volley or 0) * Moves.shotGap do
        local i = (c.volley or 0) + 1
        c.volley = i
        local origin = cf.Position + c.dir * 1.12
        if not clear(arena, cf.Position, origin) then
            return
        end
        local p = origin + cf:VectorToWorldSpace(Moves.gem(i))
        if not clear(arena, cf.Position, p) then
            p = origin
        end
        for j = -1, 1 do
            local aim = focus + cf.RightVector * j * (i == 1 and 4.7 or 2.9) + V(0, 0.36 * j, 0)
            if (aim - p).Magnitude < 0.1 then
                continue
            end
            arena:launch(a, "Splash", p, (aim - p).Unit * 106, t, 3.5, 0.84)
            arena.shots[#arena.shots].volley = a.burstHits
        end
    end
end

function Fates.garden(arena, a, t)
    local web = a.web
    if not web or a.frozen then
        return
    end
    local age = t - web.at
    if age >= Moves.gardenEnd then
        a.web = nil
        arena.io.fx("clearWeb", a.char)
        arena.io.fx("fracture", web.center, V(0, 0, -1), "garden", Moves.gardenCore)
        area(arena, a, nil, t, web.center, Moves.gardenCore, nil, 12, 39, "Web")
        return
    end
    local i = math.floor((age - 0.38) / 0.48)
    if i <= web.last or i >= 8 or age >= Moves.gardenClose then
        return
    end
    web.last = i
    local list = candidates(arena, a, web.center, Moves.gardenRadius)
    local contacts = {}
    for k = 1, math.min(3, #list) do
        local b = list[1 + (i + k - 1) % #list]
        -- Alternate opposite facets. Covered sockets cannot shoot through a wall.
        for index = 0, 1 do
            local node = (i * 3 + (k - 1) * 2 + index * 4) % 8
            local pos = Moves.node(web.center, node)
            local diff = b.root.Position - pos
            if
                diff.Magnitude < 0.1
                or not clear(arena, web.center, pos)
                or not clear(arena, pos, b.root.Position)
            then
                continue
            end
            local lead = b.root.AssemblyLinearVelocity * math.min(0.18, diff.Magnitude / 99)
            if lead.Magnitude <= 4 and (diff + lead).Magnitude > 0.1 then
                diff += lead
            end
            arena:launch(a, "Web", pos, diff.Unit * 99, t, 4.25, 0.46)
            arena.shots[#arena.shots].volley = contacts
            arena.shots[#arena.shots].garden = web.center
            break
        end
    end
end
return Fates
