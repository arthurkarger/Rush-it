-- Whitesnake. Cast carries only serializable geometry. Contact history stays server-side.
local Moves = require(game:GetService("ReplicatedStorage").Stands.Moves)
local Links = require(script.Parent.Links)
local V = Vector3.new
local Discs = {}
function Discs.prepare(arena, a, c)
    local id, from = c.id, c.origin.Position
    local b = arena.people[c.target]
    if id == "DiscArc" then
        if b then
            local d = b.root.Position - from
            local lead = b.root.AssemblyLinearVelocity * math.min(0.20, d.Magnitude / 150)
            if lead.Magnitude < 4 and (d + lead).Magnitude > 0.5 then
                c.dir = (d + lead).Unit
            else
                c.dir = d.Unit
            end
        end
        local range = Moves.aim[id]
        local wall = arena.io.wall(from, c.dir * range)
        c.range = wall and (wall.Position - from).Magnitude - 0.14 or range
        return c.range > 0.5
    elseif id == "Melt" or id == "TwinDISC" then
        local aim = b and (b.root.Position - from) or c.dir
        local distance = b and aim.Magnitude or (id == "Melt" and 10 or 5)
        local floor = arena:ground(a, aim.Unit, distance)
        if
            not floor
            or math.abs(floor.Y - from.Y) > 9
            or arena.io.wall(from, floor + V(0, 0.45, 0) - from)
        then
            return false
        end
        c.dest = floor
    end
    return true
end
-- Only a confirmed hit can remove access to skills. Guard, M1 and evasion
-- remain available after hitstun. Never rewrite the victim's Stand or cooldowns.
local function seal(arena, a, b, t, twin)
    if b.h.Health <= 0 then
        return
    end
    arena.io.fx("extract", a.char, b.char, twin)
    if not b.kind then
        return
    end
    b.discSeal = math.max(b.discSeal or 0, (b.frozen or t) + (twin and 2.35 or 1.55))
    arena:motion(b)
end
local function sweep(arena, a, c, t, age, canHit)
    local beats = Moves.discs.DiscArc
    local phase = math.clamp((age - beats[1]) / (beats[2] - beats[1]), 0, 2)
    local sweepState = a.discSweep or { phase = 0, seen = { {}, {} } }
    a.discSweep = sweepState
    -- Split a long frame at the turn. A guard consumes its pass too.
    for leg = 1, 2 do
        local left, right = math.max(leg - 1, sweepState.phase), math.min(phase, leg)
        if right <= left then
            continue
        end
        local p, q = Moves.discPoint(c, left), Moves.discPoint(c, right)
        local d = q - p
        local seen = sweepState.seen[leg]
        for _, b in arena.people do
            if a.cast ~= c then
                return
            end
            if seen[b] or not canHit(a, b) then
                continue
            end
            local at = b.root.Position
            local near = p + d * math.clamp((at - p):Dot(d) / math.max(1e-6, d:Dot(d)), 0, 1)
            if (at - near).Magnitude > 2.65 or arena.io.wall(c.origin.Position, at - c.origin.Position) then
                continue
            end
            seen[b] = true
            if
                arena:hurt(a, b, leg == 1 and 5 or 7, t, 0, leg == 1 and 0.42 or 0.62, false, false, c.id)
                and leg == 2
            then
                Links.reel(arena, a, b, t, 26, true)
            end
        end
    end
    sweepState.phase = phase
end
local twinDamage = { 3, 3, 3, 4, 5, 17 }
local function pulse(arena, a, c, t, i, canHit)
    local twin = c.id == "TwinDISC"
    local center = c.dest + V(0, 2.65, 0)
    local radius = (twin and Moves.eclipseRadius or Moves.acidRadius)[i]
    local last = i == #Moves.discs[c.id]
    local damage = twin and twinDamage[i] or (last and 7 or 4)
    local finish = twin and last
    for _, b in arena.people do
        if a.cast ~= c then
            return
        end
        if not canHit(a, b) then
            continue
        end
        local d = b.root.Position - center
        if math.abs(d.Y) > 4.35 or V(d.X, 0, d.Z).Magnitude > radius or arena.io.wall(center, d) then
            continue
        end
        if
            arena:hurt(
                a,
                b,
                damage,
                t,
                finish and 49 or 0,
                last and 0.54 or 0.365,
                finish,
                false,
                c.id,
                finish and center or nil
            )
        then
            if finish then
                seal(arena, a, b, t, true)
            elseif i == 1 and (center - a.root.Position).Magnitude < 10 then
                Links.reel(arena, a, b, t, 6, true)
            end
        end
    end
end
function Discs.step(arena, a, c, t, age, canHit, valid)
    local id = c.id
    if id == "DiscArc" then
        sweep(arena, a, c, t, age, canHit)
        return
    end
    local beats = Moves.discs[id]
    while a.cast == c and not c.miss and beats[a.hits + 1] and age >= beats[a.hits + 1] do
        a.hits += 1
        local i = a.hits
        if id == "Mirage" then
            if i == 1 then
                Links.contact(arena, a, c, t, valid)
            else
                arena:melee(a, t, c.air and 15 or 8, 8, 3.8, c.air and 24 or 3, 0.54, c.air == true, nil, id)
            end
        elseif id == "Extract" then
            arena:melee(a, t, i == 1 and 5 or 8, 8.2, 3.45, 1, i == 1 and 0.32 or 0.55, false, nil, id)
        else
            pulse(arena, a, c, t, i, canHit)
        end
    end
end
Discs.seal = seal
return Discs
