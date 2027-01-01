-- Target-specific follow-ups. Never attach a mark to a hit rejected by Arena:hurt.
local shared = game:GetService("ReplicatedStorage").Stands
local Moves, Flow = require(shared.Moves), require(shared.Flow)
local Fates = require(script.Parent.Fates)
local V, CF = Vector3.new, CFrame.new
local Links = {}
local zero = V(0, 0, 0)
local function flat(v)
    local d = V(v.X, 0, v.Z)
    return if d.Magnitude > 0.001 then d.Unit else V(0, 0, -1)
end

function Links.marked(a, b, id, t)
    local mark = a.link
    return mark and mark.id == id and mark.target == b and t < mark.untilTime
end

function Links.clear(arena, a)
    if a.link then
        arena.io.fx("unlink", a.char)
        a.link = nil
    end
end

local function mark(arena, a, b, id, t, span)
    if Links.marked(a, b, id, t) and id == "Knives" then
        a.link.count = math.min(5, a.link.count + 1)
        return
    end
    a.link = { target = b, id = id, untilTime = t + span, count = 1 }
    arena.io.fx("link", a.char, b.char, id, t + span)
end

-- Each effect applies to the original victim only, never to a replacement
-- standing closer when the follow-up lands.
function Links.modify(a, b, id, t, dmg)
    local pop, consume = false, false
    if id == "Skip" then
        pop = true
        if Links.marked(a, b, "Knives", t) then
            consume = true
            dmg += a.link.count
        end
    elseif id == "Extract" and a.hits == 2 and Links.marked(a, b, "Melt", t) then
        dmg += 4
        consume = true
    elseif id == "Vault" then
        pop = true
        if Links.marked(a, b, "Pierce", t) then
            consume, dmg = true, dmg + 3
        end
    elseif id == "Crusher" and not (a.cast and a.cast.air) and Links.marked(a, b, "Pressure", t) then
        pop, consume, dmg = true, true, 14
    elseif id == "Chop" and Links.marked(a, b, "Blindside", t) then
        pop, consume = true, true
    elseif id == "Breaker" and Links.marked(a, b, "Shard", t) then
        dmg, consume = dmg + 5, true
    elseif id == "Impale" and Links.marked(a, b, "Blindside", t) then
        dmg, consume = dmg + 4, true
    elseif id == "Splash" and Links.marked(a, b, "Snare", t) then
        dmg, consume = dmg + 5, true
    elseif id == "Slash" and a.cast and a.cast.air and Links.marked(a, b, "Pierce", t) then
        consume, dmg = true, dmg + 4
    elseif id == "Blade" and Links.marked(a, b, "Pierce", t) then
        dmg, consume = dmg + 6, true
    elseif id == "Mend" then
        consume = true
    end
    return dmg, pop and not b.frozen and not b.bound and not b.root.Anchored, consume
end

function Links.confirm(arena, a, b, id, t, consume)
    if consume then
        arena.io.fx("burstLink", a.char, b.char, a.kind)
        Links.clear(arena, a)
    elseif id == "Knives" then
        mark(arena, a, b, id, t, 2.6)
    elseif id == "Finger" or (id == "finish" and a.kind == "Star Platinum") then
        -- When the sweep clips a group, keep the most centred contact for
        -- the launcher. Compare at impact, before the pull moves the target.
        local v = a.root.CFrame:PointToObjectSpace(b.root.Position)
        local rank = math.abs(v.X) + 0.045 * math.abs(v.Z)
        if a.link and a.link.seq == a.seq and a.link.rank <= rank then
            return
        end
        mark(arena, a, b, "Pressure", t, 1.55)
        a.link.seq, a.link.rank = a.seq, rank
    elseif
        id == "Recall"
        and a.link
        and a.link.id == "Shard"
        and a.link.target ~= b
        and a.link.untilTime > t
        and (not a.cast or a.cast.id ~= "Recall" or a.cast.target ~= b.char)
    then
        -- The outer shards may hit bystanders, but cannot steal the aimed pull.
        return
    elseif id == "Recall" or id == "Clutch" then
        mark(arena, a, b, "Shard", t, 3.5)
    elseif id == "Melt" or id == "Blindside" or id == "Snare" or id == "Pierce" then
        mark(arena, a, b, id, t, 2.25)
    end
end

-- Body-width probes for displacements, including the destination and its floor.
-- A blocked landing may fall back to another side, never to the far side of a wall.
function Links.clearPath(arena, from, to)
    local step = to - from
    if step.Magnitude < 0.04 then
        return true
    end
    local side = flat(step):Cross(Vector3.yAxis) * 1.12
    for _, o in { zero, side, -side, V(0, 1.7, 0), V(0, -1.6, 0) } do
        if arena.io.wall(from + o, step + step.Unit * 0.6) then
            return false
        end
    end
    return true
end

local function landing(arena, a, goal, air)
    if (goal - a.root.Position).Magnitude > 23 then
        return
    end
    local floor = arena.io.wall(goal + V(0, 1, 0), V(0, air and -13 or -6, 0))
    if not floor or floor.Normal.Y < 0.68 then
        return
    end
    if not air then
        goal = floor.Position + V(0, 3, 0)
        if math.abs(goal.Y - a.root.Position.Y) > 2 then
            return
        end
    end
    if not Links.clearPath(arena, a.root.Position, goal) or arena.io.wall(goal, V(0, 2.6, 0)) then
        return
    end
    for _, other in arena.people do
        if other ~= a and (other.root.Position - goal).Magnitude < 2.9 then
            return
        end
    end
    return goal
end
local function blink(arena, a, c, b)
    local old = a.root.Position
    local face = flat(c.dir)
    local goal
    if b then
        local center = b.root.Position
        local back = -flat(b.root.CFrame.LookVector)
        local side = back:Cross(Vector3.yAxis)
        local offsets = if c.id == "Blindside" or c.id == "Mirage"
            then { flat(back + side), flat(back - side), back }
            else { back, flat(back + side), flat(back - side) }
        for _, offset in offsets do
            goal = landing(arena, a, center + offset * 4.25, c.air)
            if goal then
                break
            end
        end
        if not goal and (old - center).Magnitude <= 7 and (old - center).Magnitude > 1 then
            goal = old
        end
        if goal then
            face = flat(center - goal)
        end
    else
        for _, distance in { 12, 8, 4 } do
            goal = landing(arena, a, old + face * distance, c.air)
            if goal then
                break
            end
        end
    end
    if not goal then
        return false
    end
    a.root.CFrame = CFrame.lookAt(goal, goal + face)
    a.root.AssemblyLinearVelocity = zero
    arena.io.fx("blink", a.char, old, goal, a.kind, face)
    return true
end

function Links.stopReel(arena, b)
    if not b.reel then
        return
    end
    b.reel = nil
    if not (b.down or b.jumpEnd or b.liftUntil or b.pulling) then
        arena.io.server(b, false)
    end
end
function Links.reel(arena, a, b, t, range, center)
    if b.frozen or b.down or b.caught or b.bound or b.liftUntil or b.root.Anchored or b.h.Health <= 0 then
        return
    end
    local delta = a.root.Position - b.root.Position
    if delta.Magnitude < (center and 4.85 or 6) or math.abs(delta.Y) > 3.1 then
        return
    end
    local goal = b.root.Position + flat(delta) * math.min(range, delta.Magnitude - 4.6)
    if center then
        local relative = a.root.CFrame:PointToObjectSpace(b.root.Position)
        local focus = a.root.CFrame * V(math.clamp(relative.X * 0.34, -2.35, 2.35), relative.Y, -4.8)
        local step = focus - b.root.Position
        goal = b.root.Position + step * math.min(1, range / math.max(step.Magnitude, 0.001))
    end
    if not Links.clearPath(arena, b.root.Position, goal) then
        return
    end
    b.reel = { at = t, from = b.root.Position, goal = goal, owner = a }
    arena.io.server(b, true)
end

function Links.placeTrap(arena, a, c, t)
    local spot = c.dest
    if not spot then
        return
    end
    local axis = a.root.CFrame.RightVector
    a.trap = { pos = spot, axis = axis, armed = t + Moves.tripDelay, expires = t + Moves.tripLife }
    arena.io.fx("tripwire", a.char, spot, t + Moves.tripLife, axis)
end

function Links.cleanup(arena, a)
    Links.clear(arena, a)
    Links.stopReel(arena, a)
    if a.trap then
        arena.io.fx("unwire", a.char)
        a.trap = nil
    end
    for _, b in arena.people do
        if b.link and b.link.target == a then
            Links.clear(arena, b)
        end
        if b.reel and b.reel.owner == a then
            Links.stopReel(arena, b)
        end
    end
end

function Links.tick(arena, a, t, canHit)
    local reel = a.reel
    if reel then
        local u = math.clamp((t - reel.at) / 0.22, 0, 1)
        local goal = reel.from:Lerp(reel.goal, 1 - (1 - u) ^ 2)
        local floor = arena.io.wall(goal, V(0, -4.75, 0))
        if
            not a.stun
            or a.down
            or a.root.Anchored
            or not floor
            or floor.Normal.Y < 0.68
            or not Links.clearPath(arena, a.root.Position, goal)
        then
            Links.stopReel(arena, a)
        else
            a.root.AssemblyLinearVelocity = zero
            a.root.CFrame = CF(goal) * a.root.CFrame.Rotation
            if u >= 1 then
                Links.stopReel(arena, a)
            end
        end
    end
    if a.link and (t >= a.link.untilTime or a.link.target.down or a.link.target.h.Health <= 0) then
        Links.clear(arena, a)
    end
    local trap = a.trap
    if not trap or t < trap.armed then
        return
    end
    if t >= trap.expires then
        arena.io.fx("unwire", a.char)
        a.trap = nil
        return
    end
    if a.erased or a.caught or a.down then
        return
    end
    local center = trap.pos + V(0, 2.6, 0)
    local hits = {}
    local rings = Moves.bloom(center, trap.axis)
    for _, b in arena.people do
        if not canHit(a, b) or b.down or b.caught or b.frozen then
            continue
        end
        local d = b.root.Position - center
        if d.Magnitude > 9.2 or arena.io.wall(center, d) then
            continue
        end
        for _, spot in rings do
            if (b.root.Position - spot).Magnitude <= Moves.tripRadius then
                table.insert(hits, b)
                break
            end
        end
    end
    if #hits == 0 then
        return
    end
    table.sort(hits, function(l, r)
        return (l.root.Position - center).Magnitude < (r.root.Position - center).Magnitude
    end)
    a.trap = nil
    arena.io.fx("unwire", a.char)
    arena.io.fx("bloom", trap.pos, trap.axis)
    for i, victim in hits do
        if
            arena:hurt(a, victim, i == 1 and 9 or 5, t, 0, 0.38, false, false, i == 1 and "Snare" or "Root")
            and victim.h.Health > 0
        then
            victim.bound = math.max(victim.bound or 0, t + (i == 1 and 0.98 or 0.58))
            arena:motion(victim)
        end
        if a.stun then
            break
        end
    end
end

function Links.contact(arena, a, c, t, valid)
    local b = arena.people[c.target]
    local id = c.id
    if id == "Snare" then
        Links.placeTrap(arena, a, c, t)
    elseif id == "Skip" or id == "Blindside" or id == "Mirage" then
        if
            c.target
            and (
                not valid(a, b, id, Moves.range[id])
                or arena.io.wall(a.root.Position, b.root.Position - a.root.Position)
            )
        then
            c.miss = true
            return
        end
        if b then
            if (b.root.Position - c.aimed).Magnitude > 5.5 then
                c.miss = true
                return
            end
            -- Resolve a timed frontal parry before changing sides.
            local inbound = a.root.Position - b.root.Position
            if
                b.guard
                and b.perfect
                and t - b.guard <= Flow.perfect
                and b.root.CFrame.LookVector:Dot(flat(inbound)) > 0.1
                and not b.frozen
            then
                arena:hurt(a, b, 0, t, 0, 0, false, false, id)
                return
            end
        end
        if not blink(arena, a, c, b) then
            c.miss = true
            return
        end
        if id == "Mirage" then
            arena:melee(a, t, 5, 7.5, 3.65, 1, 0.32, false, nil, id)
            return
        end
        if b then
            if id == "Blindside" then
                if arena:hurt(a, b, 12, t, 3, 0.53, false, false, id) then
                    Fates.split(arena, a, b, c, t)
                end
                return
            end
            local burst = id == "Skip" and Links.marked(a, b, "Knives", t)
            local origin = b.root.Position
            if arena:hurt(a, b, 10, t, 3, 0.53, false, false, id) and burst then
                c.burst = origin - V(0, 3, 0)
            end
        end
    elseif id == "Clutch" then
        if
            valid(a, b, id, 8)
            and not arena.io.wall(a.root.Position, b.root.Position - a.root.Position)
            and arena:hurt(a, b, 5, t, 0, 0.39, false, false, id)
            and b.h.Health > 0
        then
            a.victim, b.caught = b, a
            b.velocity = zero
            c.connected = true
            arena:motion(b)
            arena:motion(a)
            a.seq += 1
        else
            c.miss = true
        end
    end
end
return Links
