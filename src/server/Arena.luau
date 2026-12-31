-- Skills and basic attacks share a damage path and an interruptible actor clock.
local shared = game:GetService("ReplicatedStorage").Stands
local Flow = require(shared.Flow)
local Moves = require(shared.Moves)
local V, CF = Vector3.new, CFrame.new
local zero = V(0, 0, 0)
local Arena = {}
Arena.__index = Arena
function Arena.new(io)
    return setmetatable({ io = io, people = {}, shots = {}, serial = 0 }, Arena)
end
local function alive(a)
    return a and a.root.Parent and a.h.Health > 0
end
function Arena:add(char, user)
    if self.people[char] then
        return self.people[char]
    end
    local h = char:FindFirstChildOfClass("Humanoid")
    local r = char:FindFirstChild("HumanoidRootPart")
    if not h or not r or h.Health <= 0 then
        return
    end
    local a = Flow.new()
    a.char, a.user, a.h, a.root = char, user, h, r
    a.speed, a.rotate, a.jump, a.height = h.WalkSpeed, h.AutoRotate, h.JumpPower, h.JumpHeight
    a.cd, a.guardHP = {}, Flow.guardMax
    self.people[char] = a
    if self.time and self.time.id ~= "Erase" then
        self:freeze(a, self.io.now())
    end
    return a
end
local function flag(a, name, value)
    if a.char:GetAttribute(name) ~= value then
        a.char:SetAttribute(name, value)
    end
end
local function idle(a, t)
    a.cast = nil
    a.mode, a.start, a.seq, a.hits = "idle", t, a.seq + 1, 0
    a.queued, a.combo = false, 0
    a.strike, a.variant, a.buffered = nil, nil, nil
end
local function roaming(a)
    return a.mode == "empty" or a.mode == "carry" or a.mode == "off" or a.mode == "idle"
end
function Arena:stopDash(a)
    if a.dash then
        self.io.dash(a, nil)
        a.dash = nil
        flag(a, "DashDirection", nil)
    end
end
function Arena:motion(a)
    local h, r = a.h, a.root
    local id = a.cast and a.cast.id
    local fixed = a.frozen
        or a.bound
        or a.caught
        or a.mode == "awakening"
        or id == "Roller"
        or (id == "Beatdown" or id == "Prison") and a.victim
    if fixed or a.stun or a.down or a.guard or not roaming(a) then
        self:stopDash(a)
    end
    if fixed and a.anchor == nil then
        a.anchor = r.Anchored
        a.velocity = r.AssemblyLinearVelocity
        r.Anchored = true
    elseif not fixed and a.anchor ~= nil then
        r.Anchored = a.anchor
        if not a.anchor then
            r.AssemblyLinearVelocity = a.velocity or zero
        end
        a.anchor = nil
    end
    local still = fixed or a.stun or a.down or a.pulling or a.dash or a.swing
    local speed = if still
        then 0
        elseif a.guard then 6
        elseif a.armor then a.speed * 1.6
        elseif a.sprintUntil and roaming(a) then a.speed * 1.5
        else a.speed
    if h.WalkSpeed ~= speed then
        h.WalkSpeed = speed
    end
    h.AutoRotate = not still and not a.cast and a.rotate
    h.JumpPower = still and 0 or a.jump
    h.JumpHeight = still and 0 or a.height
    if a.role then
        flag(a, "AttackType", a.technique)
        flag(a, "AttackAt", a.started)
    end
    flag(a, "Guard", a.guard ~= nil)
    flag(a, "GuardHP", a.guardHP)
    flag(a, "Staggered", a.stun ~= nil)
    flag(a, "LightArmor", a.armor ~= nil)
    flag(a, "Disarmed", a.blade ~= nil)
    flag(a, "Prediction", a.evasion ~= nil)
    flag(a, "Bound", a.bound ~= nil)
    flag(a, "Erased", a.erased ~= nil)
    flag(a, "FrozenAt", a.frozen)
end
function Arena:freeze(a, t)
    if a.frozen then
        return
    end
    a.frozen = t
    self:motion(a)
end
function Arena:thaw(a, t)
    if not a.frozen then
        return
    end
    local dt = t - a.frozen
    for _, key in
        {
            "start",
            "last",
            "heldAt",
            "stun",
            "down",
            "guard",
            "guardHeld",
            "bound",
            "armor",
            "blade",
            "evasion",
            "swing",
            "parried",
            "guardRegen",
            "safeUntil",
            "next",
            "started",
            "brainAt",
            "holdGuard",
            "skillAt",
            "dodge",
        }
    do
        if a[key] then
            a[key] += dt
        end
    end
    if a.buffered then
        a.buffered.at += dt
    end
    if a.strike then
        a.strike.untilTime += dt
    end
    if a.web then
        a.web.at += dt
    end
    a.frozen = nil
    if alive(a) then
        self:motion(a)
        if a.user and a.mode ~= "empty" then
            a.seq += 1
            self.io.send(a)
        end
        if a.pendingFall then
            a.pendingFall = nil
            self.io.ragdoll(a, true)
        end
        if a.force then
            self.io.push(a, a.force)
            a.force = nil
        end
    end
end
function Arena:resume(t)
    local time = self.time
    if not time then
        return
    end
    self.time = nil
    time.owner.erased = nil
    for _, a in self.people do
        self:thaw(a, t)
    end
    if alive(time.owner) then
        self:motion(time.owner)
    end
    self.io.fx("resume", time.owner.char, time.id, t)
end
function Arena:release(a, t)
    local victim = a.victim
    if victim then
        a.victim = nil
        victim.caught = nil
        if alive(victim) then
            self:motion(victim)
        end
    end
    if self.pending == a then
        self.pending = nil
    end
    if a.pulling then
        a.pulling = nil
        self.io.server(a, false)
    end
    a.swing, a.started, a.technique, a.holdGuard = nil, nil, nil, nil
    if a.mode == "skill" or a.mode == "rush" or a.mode == "jab" or a.mode == "finish" then
        idle(a, t)
    end
end
function Arena:remove(a, t)
    if not a or not self.people[a.char] then
        return
    end
    self:stopDash(a)
    if self.time and self.time.owner == a then
        self:resume(t)
    end
    local c = a.caught
    if c then
        self:release(c, t)
        self.io.send(c)
        self:motion(c)
    end
    self:release(a, t)
    if a.down then
        self.io.ragdoll(a, false)
    end
    if a.anchor ~= nil and a.root.Parent then
        a.root.Anchored = a.anchor
    end
    if a.web then
        self.io.fx("clearWeb", a.char)
        a.web = nil
    end
    self.people[a.char] = nil
    for i = #self.shots, 1, -1 do
        if self.shots[i].owner == a then
            self.io.fx("endShot", self.shots[i].serial)
            table.remove(self.shots, i)
        end
    end
end
local function locked(a, t)
    return a.frozen or a.caught or a.erased or a.bound or a.down or a.stun and t < a.stun
end
local function canHit(a, b)
    return alive(b)
        and a ~= b
        and not a.erased
        and not b.erased
        and not b.victim
        and (not b.caught or b.caught == a)
        and b.mode ~= "awakening"
end
local function ahead(a, b, reach, width, slam)
    local v = a.root.CFrame:PointToObjectSpace(b.root.Position)
    return v.Z < 0 and v.Z >= -reach and math.abs(v.X) < width and v.Y < 3.5 and v.Y > (slam and -9 or -3.5)
end
function Arena:interrupt(a, t)
    local seq = a.seq
    self:stopDash(a)
    self:release(a, t)
    a.guard, a.perfect, a.buffered, a.strike, a.combo = nil, nil, nil, nil, 0
    if seq ~= a.seq and a.user then
        self.io.send(a)
    end
end
function Arena:hurt(a, b, dmg, t, push, stun, fall, unblockable, source)
    if not canHit(a, b) then
        return false
    end
    local bt = b.frozen or t
    if b.down or (b.safeUntil and bt < b.safeUntil) then
        return false
    end
    local delta = b.root.Position - a.root.Position
    local dir = V(delta.X, 0, delta.Z)
    dir = dir.Magnitude > 0.01 and dir.Unit or a.root.CFrame.LookVector
    if b.evasion and not b.frozen and not b.caught then
        if not b.dodge or bt > b.dodge then
            b.dodge = bt + 0.24
            local pos = b.root.Position
            local side = b.root.CFrame.RightVector * 3.2
            if not self.io.wall(pos, side) then
                b.root.CFrame += side
            end
            self.io.fx("evade", b.char, pos)
        end
        return false
    end
    if b.guard and not unblockable and not b.frozen and b.root.CFrame.LookVector:Dot(-dir) > 0.1 then
        local perfect = b.perfect and bt - b.guard <= Flow.perfect
        if perfect then
            b.perfect = false
            b.guardHP = math.min(Flow.guardMax, b.guardHP + 10)
            self.io.fx("block", b.char, true, a.char)
            if not a.victim and not a.erased and not a.frozen then
                self:interrupt(a, t)
                a.stun = math.max(a.stun or 0, t + 0.86)
                self:motion(a)
            end
        else
            b.guardHP = math.max(0, b.guardHP - (fall and Flow.guardMax or math.ceil(dmg * 1.3)))
            b.guardRegen = bt + 1.45
            if b.guardHP == 0 then
                self:interrupt(b, bt)
                b.stun, b.parried = bt + 0.78, bt + 1.1
                self.io.fx("break", b.char, a.char)
            else
                self.io.fx("block", b.char, false, a.char)
            end
        end
        self:motion(b)
        return false
    end
    local old = b.h.Health
    b.h:TakeDamage(dmg * (b.armor and 1.35 or 1))
    if b.h.Health >= old then
        return false
    end
    local id = source or (a.cast and a.cast.id) or a.variant or a.mode
    self.io.hit(a, b, fall or push >= 30, id, old - math.max(0, b.h.Health))
    if not alive(b) then
        return true
    end
    if stun > 0 then
        self:interrupt(b, bt)
        b.stun = math.max(b.stun or 0, bt + stun)
        if not b.user then
            b.swing = nil
        end
    end
    if fall then
        if not b.down then
            if b.frozen then
                b.pendingFall = true
            else
                self.io.ragdoll(b, true)
            end
        end
        b.down = bt + (id == "Slam" and 1.03 or 0.86)
        b.crash = { pos = b.root.Position, id = id, kind = a.kind }
        b.bound = nil
    end
    self:motion(b)
    if push > 0 and not b.caught then
        local lift = if id == "Slam" then -56 elseif id == "Launch" then 36 elseif fall then 21 else 4
        local force = dir * push + V(0, lift, 0)
        if b.frozen then
            if not b.force or force.Magnitude > b.force.Magnitude then
                b.force = force
            end
        elseif not b.root.Anchored then
            self.io.push(b, force)
        end
    end
    return true
end
function Arena:melee(a, t, dmg, reach, width, push, stun, fall, seen, source)
    for _, b in self.people do
        if
            canHit(a, b)
            and (a.user or b.user)
            and (not seen or not seen[b])
            and ahead(a, b, reach, width, source == "Slam")
            and not self.io.wall(a.root.Position, b.root.Position - a.root.Position)
        then
            if seen then
                seen[b] = true
            end
            self:hurt(a, b, dmg, t, push, stun, fall, false, source)
            if a.stun then
                return
            end
        end
    end
    if fall and not a.stun and self.io.smash and (not a.strike or not a.strike.checkedWall) then
        if a.strike then
            a.strike.checkedWall = true
        end
        self.io.smash(a.root.Position, a.root.CFrame.LookVector * reach, t)
    end
end
local function aimPoint(a, point)
    local cf = a.root.CFrame
    local diff = if typeof(point) == "Vector3" then point - cf.Position else zero
    if not (diff.Magnitude > 0.1 and diff.Magnitude < 1e5) or diff.Unit:Dot(cf.LookVector) < 0.15 then
        return cf.LookVector
    end
    return diff.Unit
end
function Arena:ground(a, dir, range)
    local r = a.root.Position
    local hit = self.io.wall(r, dir * range)
    if hit then
        return if hit.Normal.Y > 0.55 then hit.Position else nil
    end
    local flat = V(dir.X, 0, dir.Z)
    if flat.Magnitude < 0.05 then
        return
    end
    local endPos = r + flat.Unit * range
    local floor = self.io.wall(endPos + V(0, 3, 0), V(0, -45, 0))
    if floor and floor.Normal.Y > 0.55 then
        return floor.Position
    end
    return nil
end
function Arena:launch(a, id, pos, vel, t, damage, life)
    self.serial += 1
    local p = {
        serial = self.serial,
        owner = a,
        id = id,
        pos = pos,
        vel = vel,
        left = life,
        dmg = damage,
        stamp = t,
        crossed = id == "Recall" and {} or nil,
    }
    table.insert(self.shots, p)
    self.io.fx("shot", p.serial, id, pos, vel, life)
end
function Arena:projectiles(t)
    for i = #self.shots, 1, -1 do
        local p = self.shots[i]
        local dt = math.min(t - p.stamp, p.left)
        p.stamp = t
        if self.time and self.time.id ~= "Erase" then
            continue
        end
        if dt <= 0 then
            continue
        end
        local step = p.vel * dt
        local wall = self.io.wall(p.pos, step)
        local dist = if wall then (wall.Position - p.pos).Magnitude else step.Magnitude
        local target
        for _, b in self.people do
            if not canHit(p.owner, b) then
                continue
            end
            local d = b.root.Position - p.pos
            local along = math.clamp(d:Dot(step.Unit), 0, step.Magnitude)
            local offset = d - step.Unit * along
            if along <= dist and V(offset.X, offset.Y * 0.68, offset.Z).Magnitude < 1.85 then
                if p.crossed then
                    if not p.crossed[b] then
                        p.crossed[b] = true
                        self:hurt(p.owner, b, p.dmg, t, p.returning and 26 or 0, 0.18, false, false, p.id)
                    end
                else
                    target, dist = b, along
                end
            end
        end
        p.pos += step.Unit * dist
        p.left -= dt
        if target or wall or p.left <= 0 or p.owner.erased then
            if target then
                local blade = p.id == "Blade"
                self:hurt(
                    p.owner,
                    target,
                    p.dmg,
                    t,
                    blade and 36 or 0,
                    blade and 0.48 or 0.12,
                    blade,
                    false,
                    p.id
                )
            end
            self.io.fx("endShot", p.serial, p.pos, p.id)
            table.remove(self.shots, i)
            if p.crossed and not p.returning and alive(p.owner) and not p.owner.erased then
                local back = p.owner.root.Position + V(0, 0.45, 0) - p.pos
                if back.Magnitude > 0.1 then
                    self:launch(
                        p.owner,
                        p.id,
                        p.pos + back.Unit * 0.05,
                        back.Unit * 96,
                        t,
                        13,
                        math.min(back.Magnitude / 96, 0.84)
                    )
                    self.shots[#self.shots].returning = true
                end
            end
        end
    end
end
function Arena:field(a, t)
    local web = a.web
    if not web or a.frozen then
        return
    end
    local j = math.floor((t - web.at) / 0.52)
    if j >= 10 then
        a.web = nil
        self.io.fx("clearWeb", a.char)
        return
    end
    if j <= web.last then
        return
    end
    web.last = j
    for _, b in self.people do
        if canHit(a, b) and (b.root.Position - web.center).Magnitude <= 20 then
            local pos = Moves.node(web.center, j % 8)
            local diff = b.root.Position - pos
            if diff.Magnitude > 0.05 then
                self:launch(a, "Web", pos, diff.Unit * 84, t, 4, 0.51)
            end
        end
    end
end
-- Aim assistance for the centre-screen mobile ray. Acquire once at cast start.
-- The server checks the same victim again at contact, never redirecting a miss.
local function validTarget(a, b, id, reach)
    if not canHit(a, b) or b.frozen or b.caught or b.bound or b.down then
        return false
    end
    local d = b.root.Position - a.root.Position
    if d.Magnitude < 0.1 or d.Magnitude > reach or d.Unit:Dot(a.root.CFrame.LookVector) < 0.28 then
        return false
    end
    return id ~= "Restore" or b.h.Health < b.h.MaxHealth
end
local ranges = Moves.range
function Arena:acquire(a, c, point)
    local best, score = nil, math.huge
    for _, b in self.people do
        if not validTarget(a, b, c.id, ranges[c.id]) then
            continue
        end
        local d = b.root.Position - a.root.Position
        local side = d - c.dir * math.max(0, d:Dot(c.dir))
        local miss = V(side.X, side.Y * 0.5, side.Z).Magnitude
        local limit = 2.9 + d.Magnitude * 0.065
        local rank = miss + d.Magnitude * 0.044
        if c.id == "Grapple" then
            if typeof(point) ~= "Vector3" or not ((b.root.Position - point).Magnitude < 2.9) then
                continue
            end
        end
        if miss < limit and rank < score and not self.io.wall(a.root.Position, d) then
            best, score = b, rank
        end
    end
    return best and best.char
end
local temporal = { StarStop = 4, WorldStop = 6, Erase = 5 }
function Arena:begin(a, key, t, point)
    local m = Moves.sets[a.kind][key]
    if not m or t < (a.cd[key] or 0) or a.mode ~= "idle" or a.guard then
        return
    end
    if a.blade and key ~= "G" then
        return
    end
    local id = m.id
    if temporal[id] and (self.pending or self.time) then
        return
    end
    local dir = aimPoint(a, point)
    local c = { id = id, dir = dir, origin = a.root.CFrame }
    if ranges[id] then
        c.target = self:acquire(a, c, point)
    end
    if id == "Restore" and not c.target then
        self.io.hint(a, "Mire em outro personagem ferido")
        return
    elseif id == "Grapple" and c.target then
        if (self.people[c.target].root.Position - a.root.Position).Magnitude < 4.5 then
            self.io.hint(a, "Alvo próximo demais para o gancho")
            return
        end
    elseif id == "Grapple" then
        c.dest = self:ground(a, dir, 58)
        if not c.dest or (c.dest - a.root.Position).Magnitude < 6 then
            return
        end
    elseif id == "Roller" then
        c.dest = self:ground(a, a.root.CFrame.LookVector, 9)
        if not c.dest then
            return
        end
    end
    a.cd[key] = t + m.cd
    self.io.cool(a, key, a.cd[key])
    if key == "E" then
        Flow.input(a, "press", t)
        return
    end
    if temporal[id] then
        self.pending = a
    end
    a.mode, a.cast, a.start, a.seq, a.hits = "skill", c, t, a.seq + 1, 0
    a.combo = 0
end
function Arena:connect(a, c, t)
    local id = c.id
    local cf = a.root.CFrame
    local pos = cf.Position
    if temporal[id] then
        self.pending = nil
        self.time = { owner = a, id = id, untilTime = t + temporal[id] }
        if id == "Erase" then
            a.erased = true
            a.evasion = nil
        else
            for _, b in self.people do
                if a ~= b then
                    self:freeze(b, t)
                end
            end
        end
        self.io.fx("time", a.char, id, t, temporal[id])
    elseif id == "Restore" or id == "Prison" or id == "Bind" then
        local b = self.people[c.target]
        if not validTarget(a, b, id, ranges[id]) or self.io.wall(pos, b.root.Position - pos) then
            c.miss = true
        elseif id == "Restore" then
            local hp = b.h.Health
            b.h.Health = math.min(b.h.MaxHealth, hp + 35)
            self.io.fx("heal", b.char, b.h.Health - hp)
        elseif self:hurt(a, b, id == "Bind" and 7 or 10, t, 0, 0.3, false) and alive(b) then
            if id == "Bind" then
                b.bound = t + 2.4
            else
                a.victim, b.caught = b, a
                b.velocity = zero
                self:motion(a)
            end
            self:motion(b)
            c.connected = true
        else
            c.miss = true
        end
        a.seq += 1
    elseif id == "Beatdown" then
        local best, near = nil, 8
        for _, b in self.people do
            local d = b.root.Position - pos
            local valid = ahead(a, b, 8, 3.2)
            if
                valid
                and canHit(a, b)
                and d.Magnitude <= near
                and not b.frozen
                and not b.down
                and not self.io.wall(pos, d)
            then
                best, near = b, d.Magnitude
            end
        end
        if
            best
            and not self.io.wall(pos, cf.LookVector * 5.45)
            and self:hurt(a, best, 4, t, 0, 0.3, false)
            and alive(best)
        then
            c.target = best.char
            a.victim, best.caught = best, a
            best.root.CFrame = cf * CF(0, 0, -5.45) * CFrame.Angles(0, math.pi, 0)
            best.velocity = zero
            self:motion(a)
            self:motion(best)
            a.seq += 1
        elseif id == "Beatdown" and a.cast == c then
            c.miss = true
            a.seq += 1
        end
    elseif id == "Breaker" then
        self:melee(a, t, 22, 8.2, 3.2, 53, 0.54, true)
    elseif id == "Recall" then
        local from = pos + c.dir * 2 + V(0, 0.45, 0)
        if not self.io.wall(pos, from - pos) then
            self:launch(a, id, from, c.dir * 78, t, 9, 0.46)
        end
    elseif id == "Knives" or id == "Splash" or id == "Blade" then
        local start = pos + c.dir * 3 + V(0, 0.5, 0)
        if self.io.wall(pos, start - pos) then
            return
        end
        local n = if id == "Blade" then 0 elseif id == "Knives" then 2 else 4
        for i = -n, n do
            local pitch = id == "Splash" and ((i % 3) - 1) * 0.045 or 0
            local direction = (c.dir + cf.RightVector * i * (id == "Knives" and 0.061 or 0.08) + V(
                0,
                pitch,
                0
            )).Unit
            self:launch(
                a,
                id,
                start + cf.RightVector * i * 0.26,
                direction * (id == "Blade" and 118 or 81),
                t,
                if id == "Blade" then 21 elseif id == "Knives" then 5 else 3.5,
                1.15
            )
        end
        if id == "Blade" then
            a.blade = t + 1.62
        end
    elseif id == "Armor" then
        a.armor = t + 15
    elseif id == "Epitaph" then
        a.evasion = t + 3
    elseif id == "Web" then
        a.web = { center = pos, at = t, last = -1 }
        self.io.fx("web", a.char, pos)
    elseif id == "Grapple" then
        if c.target then
            local b = self.people[c.target]
            if not validTarget(a, b, id, ranges[id]) or self.io.wall(pos, b.root.Position - pos) then
                self:release(a, t)
                return
            end
            local delta = b.root.Position - pos
            c.dest = pos + delta.Unit * math.max(0, delta.Magnitude - 3.5) - V(0, 3, 0)
            a.seq += 1
        end
        a.pulling = pos
        self.io.server(a, true)
    elseif id == "Pierce" then
        if not self.io.wall(pos, cf.LookVector * 5.25) then
            local shift = 4
            for _, b in self.people do
                if canHit(a, b) and ahead(a, b, 7, 2.5) then
                    shift = math.min(shift, math.max(0, (b.root.Position - pos).Magnitude - 3))
                end
            end
            a.root.CFrame += cf.LookVector * shift
        end
        self:melee(a, t, 19, 8, 2.6, 37, 0.49, false)
    elseif id == "Crusher" then
        self:melee(a, t, 20, 8.4, 3.9, 57, 0.68, true)
    elseif id == "Finger" then
        self:melee(a, t, 15, 22, 2.35, 14, 0.44, false)
    elseif id == "Chop" then
        self:melee(a, t, 14, 7.2, 3.8, 17, 0.54, false)
    elseif id == "Impale" then
        self:melee(a, t, 24, 7.7, 2.8, 42, 0.82, true)
    end
end
function Arena:skill(a, t)
    local c = a.cast
    local id = c.id
    local m = Moves.byId[id]
    local u = t - a.start
    if u < m.hit then
        return
    end
    if a.hits == 0 then
        a.hits = 1
        self:connect(a, c, t)
    end
    if a.cast ~= c then
        return
    end
    if id == "Grapple" then
        local k = math.clamp((u - m.hit) / 0.67, 0, 1)
        a.root.AssemblyLinearVelocity = zero
        a.root.CFrame = CF(
            a.pulling:Lerp(c.dest + V(0, 3, 0), k * k * (3 - 2 * k)) + V(0, 4 * math.sin(math.pi * k), 0)
        ) * c.origin.Rotation
    elseif id == "Prison" and a.victim then
        if u >= 2.12 then
            local b = a.victim
            self:releaseVictim(a)
            c.finished = true
            a.seq += 1
            self:hurt(a, b, 30, t, 66, 0.85, true, true)
        end
    elseif id == "Beatdown" and a.victim then
        local b = a.victim
        if not alive(b) then
            self:release(a, t)
            return
        end
        if u >= 4.59 and not c.finished then
            c.finished = true
            self:releaseVictim(a)
            self:hurt(a, b, 15, t, 74, 0.95, true, true)
        elseif u >= 0.79 and u < 4.36 and u >= 0.79 + (a.hits - 1) * 0.14 then
            a.hits += 1
            self:hurt(a, b, 1.12, t, 0, 0.16, false, true)
        end
    elseif id == "Roller" then
        local final = u >= 3.06
        if not c.finished and (final or u >= m.hit + (a.hits - 1) * 0.22) then
            a.hits += 1
            c.finished = final
            for _, b in self.people do
                if
                    canHit(a, b)
                    and (b.root.Position - c.dest).Magnitude < (final and 12 or 8.3)
                    and not self.io.wall(c.dest + V(0, 1, 0), b.root.Position - c.dest - V(0, 1, 0))
                then
                    self:hurt(a, b, final and 22 or 2.38, t, final and 65 or 0, 0.28, final, final)
                    if not a.cast then
                        return
                    end
                end
            end
        end
    elseif id == "Kick" or id == "Slash" then
        local kick = id == "Kick"
        local due = math.floor((u - m.hit) / (kick and 0.128 or 0.16)) + 1
        local last = kick and 10 or 6
        if a.hits <= last and due >= a.hits then
            local final = due >= last
            a.hits = math.min(due, last) + 1
            self:melee(
                a,
                t,
                final and 9 or (kick and 1.9 or 3.2),
                kick and 8 or 8.6,
                kick and 3.2 or 4,
                final and 44 or 0,
                0.18,
                final
            )
        end
    end
    if a.cast == c and (u >= m.length or c.miss and id ~= "Bind" and u > 0.8) then
        self:release(a, t)
    end
end
function Arena:releaseVictim(a)
    local b = a.victim
    a.victim = nil
    b.caught = nil
    self:motion(b)
end
function Arena:jab(a, t)
    local i = a.combo
    local slam = a.variant == "Slam"
    self:melee(
        a,
        t,
        Flow.damage[i],
        i == 4 and 8.1 or 7.15,
        i == 3 and 3.35 or 2.72,
        if slam then 9 elseif i == 4 then 44 else 0,
        ({ 0.24, 0.25, 0.29, 0.53 })[i],
        i == 4,
        a.strike.seen,
        a.variant or "jab"
    )
end
function Arena:advance(a, t)
    if a.sprintUntil and t >= a.sprintUntil then
        a.sprintUntil = nil
    end
    if a.dash and t >= a.dash then
        self:stopDash(a)
    end
    if a.frozen or not alive(a) then
        return
    end
    for _, key in { "stun", "bound", "armor", "blade", "evasion" } do
        if a[key] and a[key] <= t then
            a[key] = nil
        end
    end
    if not a.guard and a.guardHP < Flow.guardMax and t >= (a.guardRegen or 0) then
        a.guardHP = math.min(Flow.guardMax, a.guardHP + 4)
        a.guardRegen = t + 0.15
    end
    if a.guard and t - a.guardHeld > 1.6 then
        a.guard = nil
    end
    if a.down then
        if a.crash and self.io.crash then
            self.io.crash(a, t)
        end
        if t >= a.down then
            self.io.ragdoll(a, false)
            a.down, a.crash = nil, nil
            a.safeUntil = t + 0.26
        end
    end
    local seq = a.seq
    if a.cast then
        self:skill(a, t)
    elseif a.user then
        if a.mode == "rush" and t - a.start >= 2.5 then
            a.released = true
        end
        -- Recheck the short active arc across heartbeats. Each target consumes
        -- one contact, including misses due to guard or evasion.
        a.airborne = a.h.FloorMaterial == Enum.Material.Air
        if a.strike then
            if t <= a.strike.untilTime then
                self:jab(a, t)
            else
                a.strike = nil
            end
        end
        Flow.advance(a, t, function(amount, heavy)
            if a.mode == "jab" then
                a.strike = { untilTime = a.start + Flow.contact[a.combo] + Flow.active, seen = {} }
                self:jab(a, t)
            else
                self:melee(
                    a,
                    t,
                    amount,
                    heavy and 8.2 or 7.5,
                    2.95,
                    heavy and 42 or 0,
                    heavy and 0.48 or 0.115,
                    heavy
                )
            end
        end)
        if a.buffered and a.mode == "idle" then
            local buffer = a.buffered
            a.buffered = nil
            if not locked(a, t) and t - buffer.at < 0.38 then
                self:begin(a, buffer.key, t, buffer.point)
                if buffer.released then
                    a.released = true
                end
            end
        end
    elseif a.role and not locked(a, t) then
        self.io.practice(self, a, t)
    end
    self:field(a, t)
    self:motion(a)
    if seq ~= a.seq and a.user then
        self.io.send(a)
    end
end
function Arena:command(a, key, t, point)
    -- Sprint intent has a short lease. A dropped release never leaves the
    -- character running after focus loss, respawn or a controller disconnect.
    if key == "sprint" or key == "walk" then
        a.sprintUntil = key == "sprint" and t + 1.6 or nil
        self:motion(a)
        return
    end
    if key == "unblock" then
        a.guard = nil
        self:motion(a)
        return
    end
    if key == "release" then
        if a.buffered and a.buffered.key == "E" then
            a.buffered.released = true
        end
        a.released = true
        return
    end
    if a.dash or locked(a, t) or not alive(a) then
        return
    end
    if key == "dash" then
        if
            not roaming(a)
            or a.guard
            or a.root.Anchored
            or t < (a.nextDash or 0)
            or a.h.FloorMaterial == Enum.Material.Air
            or a.h.Sit
            or a.h.PlatformStand
        then
            return
        end
        if typeof(point) ~= "Vector3" or not (point.Magnitude <= 1.01) then
            return
        end
        local flat = V(point.X, 0, point.Z)
        if flat.Magnitude < 0.05 then
            local f = a.root.CFrame.LookVector
            flat = V(f.X, 0, f.Z)
        end
        if flat.Magnitude < 0.05 then
            return
        end
        a.dash, a.nextDash = t + 0.205, t + 1.65
        flag(a, "DashReadyAt", a.nextDash)
        flag(a, "DashDirection", flat.Unit)
        self.io.dash(a, flat.Unit)
        self:motion(a)
        return
    end
    local seq = a.seq
    if key == "block" and a.mode == "idle" and not a.guard and a.guardHP > 0 then
        a.perfect = t >= (a.parried or 0)
        a.combo = 0
        a.guard = t
        a.guardHeld = t
        a.parried = t + 0.85
    elseif key == "blocking" and a.guard then
        a.guardHeld = t
    elseif not a.guard then
        if key == "press" or key == "R" or key == "T" or key == "Y" or key == "G" then
            if a.kind then
                local slot = key == "press" and "E" or key
                if a.mode == "jab" and a.combo < 4 and t - a.start >= Flow.contact[a.combo] then
                    a.buffered = { key = slot, point = typeof(point) == "Vector3" and point or nil, at = t }
                    a.queued = nil
                else
                    self:begin(a, slot, t, point)
                end
            end
        elseif not (a.blade and key == "punch") then
            a.airborne = a.h.FloorMaterial == Enum.Material.Air
            if key == "toggle" then
                a.buffered = nil
            end
            if not (a.buffered and key == "punch") then
                Flow.input(a, key, t)
            end
        end
    end
    if a.seq ~= seq then
        self.io.send(a)
    end
    self:motion(a)
end
function Arena:step(t)
    if self.time and (not alive(self.time.owner) or t >= self.time.untilTime) then
        self:resume(t)
    end
    for _, a in self.people do
        if not alive(a) or a.user and a.user.Character ~= a.char then
            self:remove(a, t)
        else
            self:advance(a, t)
        end
    end
    self:projectiles(t)
end
return Arena
