-- Only the two time users. The arena owns clocks, parries, immunity and damage.
local shared = game:GetService("ReplicatedStorage").Stands
local Moves, Flow = require(shared.Moves), require(shared.Flow)
local Links = require(script.Parent.Links)
local V = Vector3.new
local Duels = {}

function Duels.inside(field, actor)
    return field
        and field.center
        and actor ~= field.owner
        and (actor.root.Position - field.center).Magnitude <= Moves.stopRadius[field.id]
end

-- An area check shares a contact ledger with the direct hit. A blocked
-- or dodged contact also consumes that wave, so it cannot hit on re-entry.
local function pulse(arena, a, t, center, radius, seen, dmg, push, stun, id, inner)
    local c = a.cast
    local eye = center + V(0, 1.6, 0)
    for _, b in arena.people do
        if a.cast ~= c then
            return
        end
        if b == a or seen[b] or not (a.user or b.user) then
            continue
        end
        local d = b.root.Position - center
        local r = V(d.X, 0, d.Z).Magnitude
        if
            r <= radius
            and r >= (inner or 0)
            and d.Y >= -1
            and d.Y <= 6
            and not arena.io.wall(eye, b.root.Position - eye)
        then
            seen[b] = true
            arena:hurt(a, b, dmg, t, push, stun, false, false, id, center)
        end
    end
end

-- Release the stored hit before thawing. No second stun, charge or impulse.
function Duels.releaseStar(arena, field, t)
    local a, at = field.owner, field.echo
    for _, b in arena.people do
        local d = b.root.Position - at
        if b.frozen and d.Magnitude <= Moves.echoRadius and not arena.io.wall(at, d) then
            arena:hurt(a, b, 5, t, 0, 0, false, false, "Echo")
        end
    end
    arena.io.fx("rupture", at, a.kind, Moves.echoRadius, a.root.CFrame.LookVector, "echo")
end

-- An opening breath draws the cone inward. The heel sequence instead
-- alternates left and right arcs, with a full turn on its last beat.
function Duels.rush(arena, a, t, dmg, heavy)
    local star = a.kind == "Star Platinum"
    local pattern = Flow.pattern(a.kind)
    local cf, beat = a.root.CFrame, a.hits
    local stagger = heavy and 0.57 or (beat == Flow.rushCount and 0.29 or pattern[1] + 0.056)
    local opening = star and not heavy and beat == 1
    local side = beat % 2 == 1 and 1 or -1
    for _, b in arena.people do
        if b == a or not (a.user or b.user) then
            continue
        end
        local v = cf:PointToObjectSpace(b.root.Position)
        if math.abs(v.Y) > 3.5 then
            continue
        end
        local z, x = -v.Z, math.abs(v.X)
        local near = z > 0 and z <= pattern[2] + (heavy and 0.65 or 0) and x < pattern[3]
        local dist = V(v.X, 0, v.Z).Magnitude
        local extra
        if star then
            local reach = opening and Moves.oraReach or heavy and 12 or 8.7
            extra = z > 0 and dist <= reach and x <= 2 + z * (opening and 0.58 or 0.34)
        else
            extra = if heavy
                then dist <= Moves.heelRadius
                else z > 0 and dist <= 9 and v.X * side > 0 and x < 6.5
        end
        if not (near or extra) or arena.io.wall(cf.Position, b.root.Position - cf.Position) then
            continue
        end
        local power = if near then dmg elseif heavy then 6 else 0.85
        local push = if not heavy then 0 elseif near then 2 else 21
        local hit = arena:hurt(
            a,
            b,
            power,
            t,
            push,
            if opening then 0.27 elseif heavy and not near then 0.26 else stagger,
            false,
            false,
            if heavy and not near then "Sweep" else a.mode
        )
        if hit and opening and dist > 6 then
            Links.reel(arena, a, b, t, 11, true)
        end
        if a.stun or (a.mode ~= "rush" and a.mode ~= "finish") then
            return
        end
    end
end

function Duels.pincer(arena, a, c, t)
    local cf = a.root.CFrame
    local age = t - a.start - Moves.byId.Finger.hit
    -- Sweep from two separated fingertips to a common centreline.
    local ratio = math.clamp(1 - age / 0.11, 0, 1)
    local old = c.fork or 1
    c.fork = ratio
    for _, b in arena.people do
        if a.cast ~= c then
            return
        end
        if b == a or a.strike.seen[b] or not (a.user or b.user) then
            continue
        end
        local v = cf:PointToObjectSpace(b.root.Position)
        local z, x = -v.Z, math.abs(v.X)
        local spread = Moves.fork * z / Moves.fingerReach
        if
            z > 0
            and z <= Moves.fingerReach
            and math.abs(v.Y) < 3.5
            and (x < 2.4 or (x >= spread * ratio - 1.35 and x <= spread * old + 1.35))
            and not arena.io.wall(cf.Position, b.root.Position - cf.Position)
        then
            a.strike.seen[b] = true
            arena:hurt(a, b, 13, t, 3, 0.58, false, false, "Finger")
        end
    end
end

function Duels.rupture(arena, a, c, t, age)
    local cf = c.impact
    if not cf or c.spent or c.launch then
        return
    end
    local pos = cf.Position
    if c.air then
        c.spent = true
        local at = pos + cf.LookVector * 5
        if arena.io.wall(pos, at - pos) then
            return
        end
        local floor = arena.io.wall(at, V(0, -13, 0))
        if floor and floor.Normal.Y > 0.6 then
            arena.io.fx("rupture", floor.Position, a.kind, Moves.crashRadius, cf.LookVector, "dive")
            pulse(arena, a, t, floor.Position, Moves.crashRadius, a.strike.seen, 10, 31, 0.32, "Quake")
        end
        return
    end
    while a.cast == c do
        local index = (c.ridge or 0) + 1
        local segment = Moves.fissure[index]
        if not segment or age < segment[1] then
            break
        end
        c.ridge = index
        local at = pos + cf.LookVector * segment[2]
        local floor = arena.io.wall(at, V(0, -6, 0))
        if not floor or floor.Normal.Y < 0.6 or arena.io.wall(pos, at - pos) then
            c.spent = true
            break
        end
        arena.io.fx("rupture", floor.Position, a.kind, segment[3], cf.LookVector, "fault")
        pulse(arena, a, t, floor.Position, segment[3], a.strike.seen, 11, 28, 0.31, "Quake")
    end
end

function Duels.knives(arena, a, c, t)
    local cf = a.root.CFrame
    local base = cf.Position + c.dir * 0.95
    local line = CFrame.lookAt(base, base + c.dir, Vector3.yAxis)
    local focus = cf.Position + c.dir * (c.distance or 38) + V(0, 0.42, 0)
    for i = -2, 2 do
        local offset = Moves.knifeOffset(i, c.stopped)
        local spawn = base + line.RightVector * offset.X + V(0, offset.Y, 0)
        -- Fold in a wing when beside a wall rather than spawn through it.
        if arena.io.wall(cf.Position, spawn - cf.Position) then
            spawn = base + line.RightVector * i * 0.24 + V(0, 0.42, 0)
            if arena.io.wall(cf.Position, spawn - cf.Position) then
                continue
            end
        end
        local aim = focus - spawn
        local dir = if aim.Magnitude > 0.1 and aim:Dot(c.dir) > 0 then aim.Unit else c.dir
        arena:launch(a, "Knives", spawn, dir * (116 - 4 * math.abs(i)), t, 4.5, 1.15)
    end
end

function Duels.rift(arena, a, c, t)
    if not c.burst or c.spent then
        return
    end
    c.spent = true
    local target = arena.people[c.target]
    local at = c.burst
    local skip = {}
    if target then
        skip[target] = true
    end
    arena.io.fx("rupture", at, a.kind, Moves.knifeBurst, c.dir, "rift")
    pulse(arena, a, t, at, Moves.knifeBurst, skip, 8, 22, 0.24, "Rift")
end

function Duels.collapse(arena, a, b, t)
    local hit = arena.io.wall(b.root.Position, V(0, -7, 0))
    if not hit or hit.Normal.Y < 0.6 then
        return
    end
    arena.io.fx("rupture", hit.Position, a.kind, Moves.crashRadius, a.root.CFrame.LookVector, "hammer")
    pulse(arena, a, t, hit.Position, Moves.crashRadius, { [b] = true }, 13, 45, 0.41, "Beatdown")
end

function Duels.aftershock(arena, a, c, t, age)
    local last = c.front or 12
    local r = Moves.rollerFront(age)
    if r <= last then
        return
    end
    c.front = r
    pulse(arena, a, t, c.dest, r, a.strike.seen, 12, 37, 0.34, "Roller", last)
end
return Duels
