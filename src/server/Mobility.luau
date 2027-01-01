-- Only intent crosses the network. Distance, steering limits and contact
-- with the arena are evaluated here, independently of the rendering rate.
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local V = Vector3.new
local Mobility = {}
local function flat(v)
    return V(v.X, 0, v.Z)
end
local function direction(v, fallback)
    if typeof(v) ~= "Vector3" or not (v.Magnitude <= 1.01) then
        return
    end
    local d = flat(v)
    if d.Magnitude < 0.05 and fallback then
        d = flat(fallback)
    end
    return if d.Magnitude > 0.04 then d.Unit else nil
end
function Mobility.available(a)
    return not (a.guard or a.root.Anchored or a.h.Sit or a.h.PlatformStand or a.pulling or a.liftUntil)
end
function Mobility.dash(arena, a, t, point, opening)
    if
        not Mobility.available(a)
        or a.jumpEnd
        or t < (a.nextDash or 0)
        or a.h.FloorMaterial == Enum.Material.Air
    then
        return
    end
    local look = a.root.CFrame.LookVector
    local dir = direction(point, look)
    if not dir then
        return
    end
    local forward = dir:Dot(look)
    local side = math.abs(forward) <= 0.72
    if opening and not side then
        return
    end
    arena:stopStep(a)
    if forward > 0.72 and a.mode == "idle" and not a.blade then
        a.rushHit = t + 0.155
    end
    a.sideDash = side
    a.dash, a.nextDash = t + Flow.dashTime, t + (forward > 0.72 and 2.2 or 1.5)
    a.steering = { origin = dir, heading = dir, target = 0, angle = 0, at = t, samples = 0 }
    a.char:SetAttribute("DashReadyAt", a.nextDash)
    a.char:SetAttribute("DashDirection", dir)
    a.char:SetAttribute("SideDash", side or nil)
    arena.io.dash(a, dir)
    arena:motion(a)
end
function Mobility.steer(a, t, point)
    local s = a.steering
    if not s or t >= a.dash or s.samples >= 4 then
        return
    end
    local nextDir = direction(point)
    if not nextDir then
        return
    end
    s.samples += 1
    local yaw = math.atan2(s.origin:Cross(nextDir).Y, s.origin:Dot(nextDir))
    s.target = math.clamp(yaw, -Flow.dashBend, Flow.dashBend)
end
function Mobility.turn(a, t)
    local s = a.steering
    local maxTurn = math.max(0, math.min(a.dash, t) - s.at) * math.rad(410)
    s.at = t
    local change = math.clamp(s.target - s.angle, -maxTurn, maxTurn)
    if math.abs(change) > 0.0001 then
        s.angle += change
        s.heading = CFrame.Angles(0, s.angle, 0):VectorToWorldSpace(s.origin)
        a.char:SetAttribute("DashDirection", s.heading)
    end
end

-- A launcher earns a single steering impulse, even when normal dash is
-- cooling down. It never renews airtime or interrupts the attacking move.
function Mobility.pursue(arena, a, t, point)
    if not a.jumpEnd or a.pursued or not a.followUntil or t >= a.followUntil or not Mobility.available(a) then
        return
    end
    local pos = a.root.Position
    local best, distance
    for _, b in arena.people do
        if
            b.launcher ~= a
            or not b.liftUntil
            or b.liftUntil <= t
            or not b.root.Parent
            or b.h.Health <= 0
            or b.frozen
            or b.down
        then
            continue
        end
        local delta = b.root.Position - pos
        local xz = flat(delta)
        if
            xz.Magnitude > 0.4
            and delta.Magnitude < 14
            and (not distance or xz.Magnitude < distance)
            and not arena.io.wall(pos, delta)
        then
            best, distance = xz.Unit, xz.Magnitude
        end
    end
    if not best then
        return
    end
    local dir = direction(point, best)
    if not dir then
        return
    end
    local side = V(-best.Z, 0, best.X)
    local speed = math.clamp(5 + (distance - 4.1) * 5, -7, 30)
    local v = best * speed + side * dir:Dot(side) * 8
    if v.Magnitude < 0.2 or arena.io.wall(pos, v.Unit * (1.4 + v.Magnitude * 0.18)) then
        return
    end
    a.pursued = true
    local y = math.clamp(a.root.AssemblyLinearVelocity.Y, -55, 43)
    arena.io.push(a, v + V(0, y, 0))
    arena.io.fx("evade", a.char, pos)
end

function Mobility.wallJump(arena, a, t, point)
    if
        a.dash
        or a.jumpEnd
        or a.wallUsed
        or t < (a.nextWall or 0)
        or not Mobility.available(a)
        or a.h.FloorMaterial ~= Enum.Material.Air
        or not a.airSince
        or t - a.airSince < 0.045
    then
        return
    end
    local r = a.root
    local dir = direction(point, r.CFrame.LookVector)
    if not dir then
        return
    end
    a.nextWall = t + 0.10
    local pos = r.Position
    local hit = arena.io.wall(pos, dir * 3.15)
    if
        not hit
        or math.abs(hit.Normal.Y) > 0.22
        or hit.Normal:Dot(dir) > -0.42
        or (hit.Instance and not hit.Instance.CanCollide)
    then
        return
    end
    local normal = flat(hit.Normal).Unit
    if arena.io.wall(pos, V(0, 3.25, 0)) or arena.io.wall(pos, normal * 2.3 + V(0, 1, 0)) then
        return
    end
    local tangent = V(-normal.Z, 0, normal.X)
    local lane = math.clamp(r.AssemblyLinearVelocity:Dot(tangent) * 0.62 + dir:Dot(tangent) * 9, -16, 16)
    a.wallUsed, a.nextWall = true, t + 0.44
    a.jumpEnd = t + 0.17
    arena.io.server(a, true)
    arena.io.push(a, normal * 29 + tangent * lane + V(0, 47, 0))
    arena.io.fx("wallKick", a.char, hit.Position, normal)
    arena:motion(a)
end
function Mobility.air(a, t)
    if a.h.FloorMaterial == Enum.Material.Air then
        a.airSince = a.airSince or t
    elseif not a.jumpEnd then
        a.airSince, a.wallUsed = nil, nil
    end
end
return Mobility
