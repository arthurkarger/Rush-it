-- Sparring is local to the marked lane. Never chase a visitor to spawn.
local V = Vector3.new
local function face(a, other)
    local p, q = a.root.Position, other.root.Position
    local flat = V(q.X, p.Y, q.Z)
    if (flat - p).Magnitude > 0.1 then
        a.root.CFrame = CFrame.lookAt(p, flat)
    end
end
local function nearby(arena, a)
    local best, range = nil, 11
    for _, b in arena.people do
        if
            not b.user
            or b.h.Health <= 0
            or not b.root.Parent
            or b.erased
            or b.down
            or b.caught
            or (a.role == "Duel" and not (b.mode == "idle" or b.mode == "jab" or b.mode == "rush" or b.mode == "finish" or b.mode == "skill"))
            or b.mode == "awakening"
            or (b.root.Position - a.home).Magnitude > 12
        then
            continue
        end
        local d = b.root.Position - a.root.Position
        if d.Magnitude < range and not arena.io.wall(a.root.Position, d) then
            best, range = b, d.Magnitude
        end
    end
    return best, range
end
local function defend(a, t, duration)
    -- Regular practice blocks have no automatic perfect window.
    a.guard, a.guardHeld, a.perfect, a.holdGuard = t, t, false, t + duration
end
local function practice(arena, a, t)
    if a.swing then
        if t >= a.swing then
            local wave = a.technique == "Wave"
            a.swing, a.started, a.technique = nil, nil, nil
            if wave then
                arena.io.fx("wave", a.char)
                arena:melee(a, t, 12, 10, 3.5, 33, 0.38, true, nil, "Wave")
            else
                arena:melee(a, t, 5, 5.1, 2.5, 5, 0.16, false, nil, "Spar")
            end
        end
        return
    end
    if t < (a.brainAt or 0) then
        return
    end
    a.brainAt = t + 0.1
    local dist = (a.root.Position - a.home).Magnitude
    if a.guard and t >= a.holdGuard then
        a.guard, a.holdGuard = nil, nil
    end
    local target, range
    if a.role ~= "Target" and dist < 10 then
        target, range = nearby(arena, a)
    end
    if not target then
        a.guard, a.holdGuard = nil, nil
        if dist > 1.7 or a.pursuing then
            a.h:MoveTo(a.home)
            a.pursuing = nil
        end
        return
    end
    face(a, target)
    if a.guard or t < (a.next or 0) then
        return
    end
    if a.role == "Guard" then
        if a.guardHP >= 12 then
            defend(a, t, 1.38)
            a.next = t + 2.26
        end
        return
    end
    local phase = (a.turn or 0) % 4
    local wave = phase == 3 and t >= (a.skillAt or 0)
    if range > (wave and 9 or 4.4) then
        a.pursuing = true
        a.h:MoveTo(target.root.Position)
        return
    end
    a.h:MoveTo(a.root.Position)
    a.turn = phase + 1
    if phase == 1 and a.guardHP > 0 then
        defend(a, t, 0.79)
        a.next = t + 1.09
        return
    end
    -- Lock the direction during the tell. Sidestepping and interrupting both work.
    a.technique = wave and "Wave" or (phase == 0 and "Right" or "Left")
    a.started, a.swing = t, t + (wave and 0.75 or 0.42)
    a.next = t + (wave and 2.55 or 1.23)
    if wave then
        a.skillAt = t + 5.2
    end
    arena.io.fx("wind", a.char, a.technique)
end
return practice
