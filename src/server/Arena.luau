-- Skills and basic attacks share a damage path and an interruptible actor clock.
local shared = game:GetService("ReplicatedStorage").Stands
local Flow = require(shared.Flow)
local Moves = require(shared.Moves)
local Links = require(script.Parent.Links)
local Duels = require(script.Parent.Duels)
local Discs = require(script.Parent.Discs)
local Fates = require(script.Parent.Fates)
local Chains = require(script.Parent.Chains)
local Mobility = require(script.Parent.Mobility)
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
    if Duels.inside(self.time, a) then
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
    a.cast, a.followInput, a.discSweep = nil, nil, nil
    a.mode, a.start, a.seq, a.hits = "idle", t, a.seq + 1, 0
    a.queued, a.combo = false, 0
    a.strike, a.variant, a.buffered = nil, nil, nil
end
local function roaming(a)
    return a.mode == "empty" or a.mode == "carry" or a.mode == "off" or a.mode == "idle"
end
function Arena:stopStep(a)
    if a.stepDrive then
        self.io.drive(a, nil)
        a.stepDrive = nil
    end
end
function Arena:stopDash(a)
    if a.dash then
        self.io.dash(a, nil)
        a.dash, a.rushHit, a.dashFollow = nil, nil, nil
        a.steering, a.sideDash = nil, nil
        flag(a, "DashDirection", nil)
        flag(a, "SideDash", nil)
    end
end
function Arena:motion(a)
    local h, r = a.h, a.root
    local id = a.cast and a.cast.id
    local fixed = a.frozen
        or a.bound
        or a.caught
        or a.mode == "awakening"
        or (a.cast and a.cast.reply)
        or id == "Roller"
        or id == "Clutch" and a.victim
        or (id == "Beatdown" or id == "Prison") and a.victim
    if fixed or a.stun or a.down or a.guard or (not roaming(a) and not (a.sideDash and a.mode == "jab")) then
        self:stopDash(a)
    end
    if fixed or a.stun or a.down or a.guard or a.dash or roaming(a) then
        self:stopStep(a)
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
    h.AutoRotate = not still and not a.cast and not a.jumpEnd and a.rotate
    flag(a, "FacingLocked", not h.AutoRotate)
    h.JumpPower = still and 0 or a.jump
    h.JumpHeight = still and 0 or a.height
    if a.role then
        flag(a, "AttackType", a.technique)
        flag(a, "AttackAt", a.started)
    end
    flag(a, "SpecialEnergy", math.floor(a.energy))
    flag(a, "PursueUntil", if a.jumpEnd and not a.pursued then a.followUntil else nil)
    flag(a, "Downed", a.down ~= nil)
    flag(a, "Guard", a.guard ~= nil)
    flag(a, "GuardHP", a.guardHP)
    flag(a, "Staggered", a.stun ~= nil)
    flag(a, "LightArmor", a.armor ~= nil)
    flag(a, "DiscSeal", a.discSeal)
    flag(a, "Disarmed", a.blade ~= nil)
    flag(a, "Prediction", a.evasion ~= nil)
    flag(a, "CaughtPose", a.caught and a.caught.cast and a.caught.cast.id or nil)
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
            "chainStart",
            "stun",
            "down",
            "guard",
            "guardHeld",
            "bound",
            "armor",
            "blade",
            "evasion",
            "discSeal",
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
            "followUntil",
            "popUntil",
            "liftUntil",
            "jumpEnd",
            "wallLock",
        }
    do
        if a[key] then
            a[key] += dt
        end
    end
    if a.crash and a.crash.window then
        a.crash.window += dt
    end
    if a.reel then
        a.reel.at += dt
    end
    if a.buffered then
        a.buffered.at += dt
    end
    if a.followInput then
        a.followInput.at += dt
    end
    if a.strike and a.strike.untilTime then
        a.strike.untilTime += dt
    end
    if a.seam then
        a.seam.at += dt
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
    if time.path and alive(time.owner) then
        Fates.exit(self, time, t)
    end
    if time.echo and alive(time.owner) then
        Duels.releaseStar(self, time, t)
    end
    self.time = nil
    if time.id ~= "Erase" then
        for _, shot in self.shots do
            if shot.paused then
                shot.paused = nil
                shot.stamp = t
                table.clear(shot.previous)
            end
        end
    end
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
    self:stopStep(a)
    a.burstHits = nil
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
    if a.liftUntil or a.jumpEnd then
        self.io.server(a, false)
    end
    if a.anchor ~= nil and a.root.Parent then
        a.root.Anchored = a.anchor
    end
    if a.web then
        self.io.fx("clearWeb", a.char)
        a.web = nil
    end
    Links.cleanup(self, a)
    self.people[a.char] = nil
    for i = #self.shots, 1, -1 do
        if self.shots[i].owner == a then
            self.io.fx("endShot", self.shots[i].serial)
            table.remove(self.shots, i)
        end
    end
end
-- Keep the same R6 character, health, original mobility and monotonic network sequence.
function Arena:forget(a, t)
    self:remove(a, t)
    a.h.WalkSpeed, a.h.AutoRotate, a.h.JumpPower, a.h.JumpHeight = a.speed, a.rotate, a.jump, a.height
    local fresh = self:add(a.char, a.user)
    fresh.seq, fresh.start = a.seq + 1, t
    fresh.nextDash, fresh.nextEscape = a.nextDash, a.nextEscape
    fresh.wallUsed, fresh.nextWall = a.wallUsed, a.nextWall
    self:motion(fresh)
    self.io.send(fresh)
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
local function ahead(a, b, reach, width, slam, heading)
    local frame = a.root.CFrame
    if heading then
        frame = CFrame.lookAt(frame.Position, frame.Position + heading)
    end
    local v = frame:PointToObjectSpace(b.root.Position)
    return v.Z < 0 and v.Z >= -reach and math.abs(v.X) < width and v.Y < 3.5 and v.Y > (slam and -9 or -3.5)
end
function Arena:interrupt(a, t)
    local seq = a.seq
    self:stopDash(a)
    self:release(a, t)
    a.followUntil, a.popUntil, a.finishLanded = nil, nil, nil
    a.guard, a.perfect, a.buffered, a.strike, a.combo = nil, nil, nil, nil, 0
    if seq ~= a.seq and a.user then
        self.io.send(a)
    end
end
local function charge(actor, delta)
    if actor.user and actor.kind then
        actor.energy = math.min(100, actor.energy + delta)
        flag(actor, "SpecialEnergy", math.floor(actor.energy))
    end
end
-- One close conversion, by the player who caused this particular rebound.
-- Ranged damage, delayed hazards and bystanders cannot hit a grounded victim.
local wallMoves = {
    jab = true,
    Dash = true,
    rush = true,
    Clutch = true,
    Fleche = true,
    Pierce = true,
    Slash = true,
    Breaker = true,
    Chop = true,
    Impale = true,
    Crusher = true,
    Finger = true,
}
local function canCatch(a, b, id, t)
    local f = b.crash
    return f
        and f.owner == a
        and f.window
        and (not t or t < f.window)
        and wallMoves[id]
        and not b.frozen
        and (a.root.Position - b.root.Position).Magnitude <= 11
end
function Arena:hurt(a, b, dmg, t, push, stun, fall, unblockable, source, epicenter)
    if not canHit(a, b) then
        return false
    end
    -- An outsider cannot deal free damage to a player who cannot defend.
    if b.frozen and self.time and self.time.owner ~= a then
        return false
    end
    local bt = b.frozen or t
    local id = source or (a.cast and a.cast.id) or a.variant or a.mode
    local adjusted, pop, consume = Links.modify(a, b, id, t, dmg)
    if pop then
        fall, push, stun = false, 5, 0.54
    end
    dmg = adjusted
    -- Only the launcher can follow up in the air. Grounded ragdolls remain protected.
    local spike = fall and a.cast and a.cast.air and a.cast.id == source
    if
        b.liftUntil
        and bt < b.liftUntil
        and (b.launcher ~= a or (source ~= "Slam" and source ~= "Knives" and not spike))
    then
        return false
    end
    local catching = b.down and canCatch(a, b, id, t)
    if (b.down and not catching) or (b.safeUntil and bt < b.safeUntil) then
        return false
    end
    local delta = b.root.Position - (epicenter or a.root.Position)
    local dir = V(delta.X, 0, delta.Z)
    dir = dir.Magnitude > 0.01 and dir.Unit or a.root.CFrame.LookVector
    if b.evasion and b.evasion > bt and not b.frozen and not b.caught and source ~= "Counter" then
        local direct = b.root.Position - a.root.Position
        if direct.Magnitude <= 11 and not a.victim and not self.io.wall(b.root.Position, -direct) then
            Fates.reverse(self, b, a, t)
            return false
        end
        if not b.dodge or bt > b.dodge then
            b.dodge = bt + 0.24
            local pos = b.root.Position
            local side = b.root.CFrame.RightVector * 3.2
            local check = side.Unit * (side.Magnitude + 1.3)
            if self.io.wall(pos, check) then
                side = -side
                check = -check
            end
            if not self.io.wall(pos, check) then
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
    -- Break continuous hitstun. Captures and time stops have their own finite clocks.
    if stun > 0 and not b.caught and not b.frozen then
        if not b.stun or bt > b.stun + 0.06 or not b.chainStart then
            b.chainStart = bt
        elseif bt - b.chainStart >= 2.85 and not fall then
            b.stun, b.bound, b.chainStart, b.safeUntil = nil, nil, nil, bt + 0.38
            self:motion(b)
            return false
        end
    end
    local old = b.h.Health
    b.h:TakeDamage(dmg * (b.armor and 1.35 or 1))
    if b.h.Health >= old then
        return false
    end
    if catching then
        self.io.ragdoll(b, false)
        b.down, b.crash = nil, nil
        self.io.fx("wallCatch", a.char, b.char, a.kind)
    end
    local actual = old - math.max(0, b.h.Health)
    -- One imprint per stop. Only a confirmed direct contact can set it.
    local field = self.time
    if
        b.frozen
        and field
        and field.id == "StarStop"
        and not field.echo
        and (id == "Finger" or id == "jab" or id == "rush" or id == "finish" or id == "Crusher")
    then
        field.echo = b.root.Position
        self.io.fx("echo", field.echo)
    end
    if
        id ~= "Echo"
        and id ~= "Counter"
        and id ~= "Prism"
        and id ~= "Debris"
        and not (Moves.byId[id] and Moves.byId[id].key == "G")
    then
        charge(a, actual * (b.user and 1.15 or 0.65))
    end
    charge(b, actual * 0.45)
    if
        a.cast
        and (
            a.cast.id == id
            or (id == "Vault" and a.cast.id == "Fleche")
            or (id == "Mend" and a.cast.id == "Restore")
        )
    then
        a.cast.landed = true
    end
    if id == "finish" then
        a.finishLanded = true
    end
    self.io.hit(a, b, fall or id == "Upper" or pop or push >= 30, id, actual)
    if not alive(b) then
        return true
    end
    Links.confirm(self, a, b, id, t, consume)
    if id == "Extract" and a.hits == 2 then
        Discs.seal(self, a, b, t, false)
    end
    if fall or pop or id == "Upper" then
        Links.stopReel(self, b)
    end
    if stun > 0 then
        self:interrupt(b, bt)
        b.stun = math.max(b.stun or 0, bt + stun)
        if not b.user then
            b.swing = nil
        end
    end
    if id == "Knives" and b.launcher == a and b.liftUntil then
        b.liftUntil, b.launcher = nil, nil
        self.io.server(b, false)
    end
    if (id == "Upper" or pop) and not b.frozen and not b.root.Anchored then
        if pop then
            a.popUntil = t + 0.34
            if a.cast then
                a.cast.launch = true
            end
            self.io.fx("rise", a.char, b.char, a.kind)
        end
        b.launcher, b.liftUntil = a, bt + 0.54
        self.io.server(b, true)
        if not a.followUntil or a.followUntil <= t then
            a.followUntil, a.pursued = t + 0.29, nil
            a.jumpEnd = t + 0.49
            self.io.server(a, true)
            self:stopDash(a)
            self:stopStep(a)
            self.io.push(a, dir * 5 + V(0, 43, 0))
        end
    end
    if fall then
        b.liftUntil, b.launcher, b.jumpEnd = nil, nil, nil
        if not b.down then
            if b.frozen then
                b.pendingFall = true
            else
                self.io.ragdoll(b, true)
            end
        end
        b.down = bt + (id == "Slam" and 1.03 or 0.86)
        b.crash = {
            pos = b.root.Position,
            id = id,
            kind = a.kind,
            owner = a,
            seq = a.seq,
            heavy = spike or push >= 52,
        }
        b.bound = nil
    end
    self:motion(b)
    if push > 0 and not b.caught then
        local style = Moves.style[id]
        local rhythm = Flow.pattern(a.kind)
        local lift = if id == "Slam" or spike
            then -68
            elseif id == "Upper" or pop then 45
            elseif id == "Launch" then 36
            elseif id == "finish" then 1
            elseif style then style[2]
            elseif fall then 21
            else 0
        local side = if id == "finish" then rhythm[7] elseif style then style[3] else 0
        local along = epicenter and dir
            or dir * 0.68 + a.root.CFrame.LookVector * 0.32 + a.root.CFrame.RightVector * side
        -- Reel in distant targets without pulling a nearby opponent through the caster.
        if (id == "Finger" or id == "Recall") and delta.Magnitude > 6 then
            along = -dir
            push = math.min(39, (delta.Magnitude - 4.8) * 3.9)
        elseif spike then
            push = 8
        end
        local carry = b.root.AssemblyLinearVelocity or zero
        local horizontal = V(carry.X, 0, carry.Z)
        if horizontal.Magnitude > 24 then
            horizontal = horizontal.Unit * 24
        end
        if not fall and not pop and id ~= "Upper" and b.h.FloorMaterial == Enum.Material.Air then
            lift = math.clamp(carry.Y, -48, 18) + lift
        end
        -- Carry a fraction of the attacker's approach only into close finishers.
        local transfer = 0
        if fall and not epicenter and not spike and id ~= "Slam" and delta.Magnitude < 9 then
            transfer = math.clamp(a.root.AssemblyLinearVelocity:Dot(dir), 0, 26) * 0.21
        end
        local force = along.Unit * math.min(72, push + transfer) + horizontal * (fall and 0.23 or 0.11)
        force = V(force.X, lift, force.Z)
        if b.crash then
            b.crash.incoming = force
        end
        if b.frozen then
            if not b.force or force.Magnitude > b.force.Magnitude then
                b.force = force
            end
        elseif id == "Finger" and delta.Magnitude > 6 then
            Links.reel(self, a, b, t, 21, true)
        elseif not b.root.Anchored then
            self.io.push(b, force)
        end
    end
    return true
end
function Arena:melee(a, t, dmg, reach, width, push, stun, fall, seen, source)
    local landed = false
    for _, b in self.people do
        if
            canHit(a, b)
            and (a.user or b.user)
            and (not seen or not seen[b])
            and ahead(
                a,
                b,
                reach,
                width,
                source == "Slam" or (a.cast and a.cast.air),
                source == "Dash" and a.steering and a.steering.heading
            )
            and not self.io.wall(a.root.Position, b.root.Position - a.root.Position)
        then
            if seen then
                seen[b] = true
            end
            if self:hurt(a, b, dmg, t, push, stun, fall, false, source) then
                landed = true
                if a.strike then
                    a.strike.landed = true
                    if a.mode == "jab" then
                        a.confirmed = a.seq
                    end
                end
            end
            if a.stun then
                return
            end
        end
    end
    if
        fall
        and not landed
        and not a.stun
        and self.io.smash
        and (not a.strike or not a.strike.checkedWall and not a.strike.landed)
    then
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
    local previous = {}
    for _, b in self.people do
        if b ~= a then
            previous[b] = b.root.Position
        end
    end
    local p = {
        previous = previous,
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
        local travelTime = Moves.flight(self.time, p.pos, p.vel, dt)
        if travelTime < dt then
            p.paused = true
            dt = travelTime
        end
        if dt <= 0 then
            continue
        end
        local step = p.vel * dt
        local wall = self.io.wall(p.pos, step)
        local dist = if wall then (wall.Position - p.pos).Magnitude else step.Magnitude
        local target
        for _, b in self.people do
            if
                not canHit(p.owner, b)
                or (p.garden and (b.root.Position - p.garden).Magnitude > Moves.gardenRadius)
            then
                continue
            end
            -- Closest approach in relative motion also catches a player crossing
            -- between heartbeats. Ignore teleports and recheck cover at impact.
            local now = b.root.Position
            local last = p.previous[b] or now
            p.previous[b] = now
            local travel = now - last
            if travel.Magnitude > math.max(6, 90 * dt) then
                last, travel = now, zero
            end
            local d = last - p.pos
            local relative = step - travel
            local alpha = math.clamp(d:Dot(relative) / math.max(1e-6, relative:Dot(relative)), 0, 1)
            local along = alpha * step.Magnitude
            local offset = d - relative * alpha
            if
                along <= dist
                and V(offset.X, offset.Y * 0.68, offset.Z).Magnitude < 1.85
                and not self.io.wall(p.pos, now - p.pos)
            then
                if p.crossed then
                    if not p.crossed[b] then
                        p.crossed[b] = true
                        self:hurt(p.owner, b, p.dmg, t, 0, p.returning and 0.38 or 0.69, false, false, p.id)
                    end
                else
                    target, dist = b, along
                end
            end
        end
        p.pos += step.Unit * dist
        p.left -= dt
        if target or wall or p.left <= 0 or p.owner.erased then
            local counts = p.volley
            if target and (not counts or (counts[target] or 0) < (p.id == "Web" and 1 or 5)) then
                if counts then
                    counts[target] = (counts[target] or 0) + 1
                end
                local blade = p.id == "Blade"
                self:hurt(
                    p.owner,
                    target,
                    p.dmg,
                    t,
                    blade and 58 or 0,
                    blade and 0.65 or (p.id == "Knives" and 0.36 or 0.16),
                    blade,
                    false,
                    p.id
                )
            end
            if p.id == "Blade" and not p.owner.stun and not p.owner.erased then
                Chains.blade(self, p, target, wall, t)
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
                    local backShot = self.shots[#self.shots]
                    backShot.returning = true
                    if p.batch then
                        backShot.crossed = p.batch.back
                    end
                end
            end
        end
    end
end
-- Aim assistance for the centre-screen mobile ray. Acquire once at cast start.
-- The server checks the same victim again at contact, never redirecting a miss.
local function validTarget(a, b, id, reach)
    if
        not canHit(a, b)
        or b.caught
        or (b.down and not canCatch(a, b, id))
        or (
            (b.frozen or b.bound)
            and not Moves.aim[id]
            and id ~= "Skip"
            and id ~= "Snare"
            and not (b.bound and (id == "Grapple" or id == "Bind"))
        )
    then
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
        if not validTarget(a, b, c.id, ranges[c.id] or Moves.aim[c.id]) then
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
local temporal = { StarStop = 2.4, WorldStop = 3, Erase = 2.6 }
function Arena:begin(a, key, t, point)
    local m = Moves.sets[a.kind][key]
    if not m or t < (a.cd[key] or 0) or a.mode ~= "idle" or a.guard then
        return
    end
    if (a.discSeal and t < a.discSeal) or a.blade or (key == "G" and a.energy < 100) then
        return
    end
    local id = m.id
    if temporal[id] and (self.pending or self.time) then
        return
    end
    local dir = aimPoint(a, point)
    local c = { id = id, dir = dir, origin = a.root.CFrame }
    c.air = Moves.air[id]
            and (a.h.FloorMaterial == Enum.Material.Air or (a.followUntil and a.followUntil > t))
        or nil
    if ranges[id] or Moves.aim[id] then
        c.target = self:acquire(a, c, point)
    end
    if (id == "Grapple" or id == "Bind") and c.target then
        local b = self.people[c.target]
        c.aimed = b.root.Position
        c.primed = Links.marked(a, b, "Snare", t)
            or (a.web and (c.aimed - a.web.center).Magnitude <= Moves.gardenRadius)
    end
    if Moves.discs[id] and not Discs.prepare(self, a, c) then
        return
    end
    if (id == "Skip" or id == "Blindside" or id == "Mirage") and c.target then
        c.aimed = self.people[c.target].root.Position
        if id == "Skip" then
            c.marked = Links.marked(a, self.people[c.target], "Knives", t)
        end
    end
    if a.link and a.link.untilTime > t and not c.air then
        local target = a.link.target
        c.rising = (
            id == "Crusher"
            and a.link.id == "Pressure"
            and not target.frozen
            and (target.reel or ahead(a, target, 10, 4.3))
            and true
        ) or (id == "Chop" and a.link.id == "Blindside")
    end
    if id == "Snare" then
        local target = self.people[c.target]
        local to = typeof(point) == "Vector3" and (point - a.root.Position)
        local distance = if to
                and to.Magnitude > 0.1
                and to.Magnitude <= 32
                and to.Unit:Dot(dir) > 0.9
            then to.Magnitude
            else 10
        local goal = target and target.root.Position or a.root.Position + dir * distance
        local ground = self.io.wall(goal + V(0, 2.8, 0), V(0, -11, 0))
        if
            not ground
            or ground.Normal.Y < 0.68
            or (ground.Position - a.root.Position).Magnitude > 33
            or self.io.wall(a.root.Position, ground.Position + V(0, 0.5, 0) - a.root.Position)
        then
            return
        end
        c.dest = ground.Position
    elseif id == "Restore" then
        local linked = a.link and a.link.target
        if
            linked
            and Links.marked(a, linked, "Shard", t)
            and validTarget(a, linked, id, 30)
            and not self.io.wall(a.root.Position, linked.root.Position - a.root.Position)
            and (linked.root.Position - a.root.Position).Unit:Dot(dir) > 0.8
            and (
                not c.target
                or c.target == linked.char
                or (typeof(point) == "Vector3" and (linked.root.Position - point).Magnitude < 2.4)
            )
        then
            c.target, c.recall = linked.char, true
        elseif not c.target and self.io.rubble then
            c.rubble = self.io.rubble(a.root.Position, dir)
        end
    end
    if id == "Restore" and not c.target and not c.rubble then
        self.io.hint(a, "Mire em um ferido, em estilhaços ou numa parede quebrada")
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
    elseif id == "Web" then
        -- A free aim at the horizon deploys around the caster. Ground and
        -- target taps anchor it in front, only on visible nearby surfaces.
        c.dest = a.root.Position
        if typeof(point) == "Vector3" then
            local d = point - a.root.Position
            local flat = V(d.X, 0, d.Z)
            if
                flat.Magnitude > 1
                and flat.Magnitude <= Moves.gardenRange + 1
                and flat.Unit:Dot(dir) > 0.35
            then
                local at = self:ground(a, flat.Unit, math.min(flat.Magnitude, Moves.gardenRange))
                if
                    at
                    and math.abs(at.Y + 3 - a.root.Position.Y) < 6
                    and not self.io.wall(a.root.Position, at + V(0, 3, 0) - a.root.Position)
                then
                    c.dest = at + V(0, 3, 0)
                end
            end
        end
    elseif id == "Roller" then
        -- Commit the reticle at cast time. Dodging it must always work.
        local aim = V(dir.X, 0, dir.Z)
        if aim.Magnitude < 0.15 then
            return
        end
        local distance = 9
        if typeof(point) == "Vector3" then
            local d = point - a.root.Position
            if d:Dot(aim.Unit) > 0 then
                distance = math.clamp(d:Dot(aim.Unit), 6, Moves.rollerAim)
            end
        end
        c.dest = self:ground(a, aim.Unit, distance) or self:ground(a, aim.Unit, math.min(distance, 9))
        if not c.dest then
            return
        end
    end
    if id == "Knives" then
        c.stopped = self.time
                and self.time.id == "WorldStop"
                and (self.time.center - a.root.Position).Magnitude < Moves.stopRadius.WorldStop
            or false
    end
    if key == "G" then
        a.energy = 0
        flag(a, "SpecialEnergy", 0)
    end
    a.cd[key] = t + m.cd
    self.io.cool(a, key, a.cd[key])
    a.popUntil = nil
    if m.barrage then
        Flow.input(a, "press", t)
        return
    end
    if temporal[id] then
        self.pending = a
    end
    a.mode, a.cast, a.start, a.seq, a.hits = "skill", c, t, a.seq + 1, 0
    a.combo = 0
end
-- Damage, reach, half-width, impulse, stagger, knockdown, active time.
local arcs = {
    Breaker = { 22, 8.2, 3.2, 53, 0.54, true, 0.087 },
    Pierce = { 16, 8.6, 2.7, 4, 0.49, false, 0.061 },
    Crusher = { 20, 8.4, 3.9, 57, 0.68, true, 0.089 },
    Finger = { 13, Moves.fingerReach, 2.55, 3, 0.58, false, 0.145 },
    Chop = { 14, 7.2, 3.8, 4, 0.54, false, 0.076 },
    Impale = { 24, 7.7, 2.8, 42, 0.82, true, 0.058 },
}
function Arena:arc(a, c, t)
    local data = arcs[c.id]
    if c.id == "Finger" then
        Duels.pincer(self, a, c, t)
        return
    end
    if c.id == "Pierce" then
        Chains.pierce(self, a, c, t)
        return
    end
    self:melee(a, t, data[1], data[2], data[3], data[4], data[5], data[6], a.strike.seen, c.id)
end
function Arena:connect(a, c, t)
    local id = c.id
    local cf = a.root.CFrame
    local pos = cf.Position
    if Moves.aim[id] then
        local b = self.people[c.target]
        if validTarget(a, b, id, Moves.aim[id]) then
            local delta = b.root.Position - pos
            local velocity = b.root.AssemblyLinearVelocity
            local lead = V(velocity.X, 0, velocity.Z) * math.min(0.32, delta.Magnitude / 105)
            if b.frozen or lead.Magnitude > 6 then
                lead = zero
            end
            local aim = delta + lead - V(0, 0.42, 0)
            if aim.Magnitude > 0.1 and aim.Unit:Dot(c.dir) > 0.88 and not self.io.wall(pos, delta) then
                c.dir = aim.Unit
                c.distance = aim.Magnitude
            end
        end
    end
    if temporal[id] then
        self.pending = nil
        self.time = { owner = a, id = id, untilTime = t + temporal[id] }
        if id == "Erase" then
            self.time.path = { pos }
            self.time.distance, self.time.sample = 0, t
            a.erased = true
            a.evasion = nil
        else
            self.time.center = pos
            for _, b in self.people do
                if Duels.inside(self.time, b) then
                    self:freeze(b, t)
                end
            end
        end
        self.io.fx("time", a.char, id, t, temporal[id], self.time.center)
    elseif id == "Skip" or id == "Blindside" or id == "Clutch" or id == "Snare" then
        Links.contact(self, a, c, t, validTarget)
    elseif id == "Restore" and c.rubble then
        c.landed = self.io.rebuild(a, c.rubble, t, self.people)
    elseif id == "Restore" and c.recall then
        local b = self.people[c.target]
        if
            validTarget(a, b, id, 30)
            and Links.marked(a, b, "Shard", t)
            and not self.io.wall(pos, b.root.Position - pos)
            and self:hurt(a, b, 8, t, 0, 0.78, false, false, "Mend")
        then
            Chains.mend(self, a, b, t)
        else
            c.miss = true
        end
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
                local primed = Links.marked(a, b, "Snare", t)
                b.bound = t + (primed and 1.26 or 1.6)
                if primed or a.web and (b.root.Position - a.web.center).Magnitude <= Moves.gardenRadius then
                    Fates.relay(self, a, b, c, t)
                end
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
        -- Cash out our own time stop at the grab frame, even if its final
        -- fraction of a second would otherwise invalidate the entire special.
        if self.time and self.time.id == "StarStop" and self.time.owner == a then
            self:resume(t)
        end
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
    elseif arcs[id] then
        if id == "Crusher" or id == "Impale" or id == "Chop" or id == "Breaker" then
            c.impact = cf
        end
        a.strike = { seen = {}, untilTime = a.start + Moves.byId[id].hit + arcs[id][7] }
        self:arc(a, c, t)
    elseif id == "Recall" then
        Chains.throw(self, a, c, t)
    elseif id == "Knives" then
        Duels.knives(self, a, c, t)
    elseif id == "Splash" then
        c.impact = cf
        a.burstHits = {}
    elseif id == "Blade" then
        local start = pos + c.dir * 0.95 + V(0, 0.42, 0)
        if self.io.wall(pos, start - pos) then
            return
        end
        self:launch(a, id, start, c.dir * 124, t, 42, 1.15)
        a.blade = t + 1.62
    elseif id == "Armor" then
        Chains.armor(self, a, c, t)
    elseif id == "Epitaph" then
        a.evasion = t + 1.55
    elseif id == "Web" then
        a.web = { center = c.dest, at = t, last = -1 }
        self.io.fx("web", a.char, c.dest, t)
    elseif id == "Grapple" then
        if c.target then
            local b = self.people[c.target]
            if not validTarget(a, b, id, ranges[id]) or self.io.wall(pos, b.root.Position - pos) then
                self:release(a, t)
                return
            end
            local delta = b.root.Position - pos
            local goal = pos + delta.Unit * math.max(0, delta.Magnitude - 3.5)
            local floor = self.io.wall(goal + V(0, 1, 0), V(0, -6, 0))
            if
                not floor
                or floor.Normal.Y < 0.65
                or math.abs(floor.Position.Y + 3 - goal.Y) > 1.9
                or self.io.wall(floor.Position + V(0, 0.1, 0), V(0, 5.35, 0))
            then
                self:release(a, t)
                return
            end
            c.dest = floor.Position
            a.seq += 1
        end
        a.pulling = pos
        local stride = c.dest + V(0, 3, 0) - pos
        local side = cf.RightVector * math.min(5.6, stride.Magnitude * 0.21)
        local apex = pos + stride * 0.5 + V(0, 4, 0)
        c.arc = zero
        for _, offset in { side, -side } do
            if
                Links.clearPath(self, pos, apex + offset)
                and Links.clearPath(self, apex + offset, pos + stride)
            then
                c.arc = offset
                break
            end
        end
        self.io.server(a, true)
    end
end
local function recovery(c)
    if c.recall and c.landed then
        return 0.715
    end
    if c.launch then
        return Moves.recovery[c.id] or Moves.byId[c.id].length
    end
    if c.id == "Crusher" then
        return Moves.byId[c.id].length
    end
    return (c.landed and Moves.recovery[c.id]) or Moves.byId[c.id].length
end
function Arena:skill(a, t)
    local c = a.cast
    local id = c.id
    local m = Moves.byId[id]
    local u = t - a.start
    if c.reply then
        Fates.reversal(self, a, c, t, u)
        return
    end
    if u < m.hit then
        return
    end
    if Moves.discs[id] then
        Discs.step(self, a, c, t, u, canHit, validTarget)
    elseif a.hits == 0 then
        a.hits = 1
        self:connect(a, c, t)
    elseif arcs[id] and a.strike then
        if t <= a.strike.untilTime then
            self:arc(a, c, t)
        elseif id ~= "Crusher" and id ~= "Impale" and id ~= "Chop" and id ~= "Breaker" then
            a.strike = nil
        end
    end
    if a.cast ~= c then
        return
    end
    if id == "Crusher" then
        Duels.rupture(self, a, c, t, u)
    elseif id == "Breaker" then
        Chains.hammer(self, a, c, t, u)
    elseif id == "Chop" or id == "Impale" then
        Fates.sweep(self, a, c, t, u)
    elseif id == "Splash" then
        Fates.volley(self, a, c, t, u)
    elseif id == "Skip" and u >= 0.31 then
        Duels.rift(self, a, c, t)
    elseif id == "Grapple" then
        local k = math.clamp((u - m.hit) / 0.67, 0, 1)
        a.root.AssemblyLinearVelocity = zero
        local nextFrame = CF(
            a.pulling:Lerp(c.dest + V(0, 3, 0), k * k * (3 - 2 * k))
                + (V(0, 4, 0) + c.arc) * math.sin(math.pi * k)
        ) * c.origin.Rotation
        if not Links.clearPath(self, a.root.Position, nextFrame.Position) then
            self:release(a, t)
            return
        end
        a.root.CFrame = nextFrame
        if k >= 1 and not c.finished then
            c.finished = true
            local b = self.people[c.target]
            if
                b
                and validTarget(a, b, id, 7)
                and not self.io.wall(nextFrame.Position, b.root.Position - nextFrame.Position)
            then
                self:hurt(a, b, 9, t, 3, 0.5, false, false, id)
            end
            if a.cast == c then
                Fates.vault(self, a, c, t, b)
            end
        end
    elseif id == "Clutch" and a.victim and u >= Moves.gripHit then
        local b = a.victim
        self:releaseVictim(a)
        c.finished = true
        a.seq += 1
        self:motion(a)
        if alive(b) then
            if self:hurt(a, b, 9, t, 1, 0.68, false, true, "Clutch") then
                Chains.vice(self, a, b, t)
            end
        end
    elseif id == "Fleche" then
        Chains.vault(self, a, c, t, u)
    elseif id == "Prison" and a.victim then
        if u >= Moves.prisonEnd then
            local b = a.victim
            self:releaseVictim(a)
            c.finished = true
            a.seq += 1
            if self:hurt(a, b, 20, t, 66, 0.85, true, true) then
                Chains.collapse(self, a, b, t)
            end
        elseif Flow.restoreBeats[a.hits] and u >= Flow.restoreBeats[a.hits] then
            a.hits += 1
            self:hurt(a, a.victim, 5, t, 0, 0.18, false, true)
        end
    elseif id == "Beatdown" and a.victim then
        local b = a.victim
        if not alive(b) then
            self:release(a, t)
            return
        end
        if u >= Moves.collapse and not c.finished then
            c.finished = true
            self:releaseVictim(a)
            self:hurt(a, b, 15, t, 74, 0.95, true, true)
            Duels.collapse(self, a, b, t)
        elseif Moves.oraBeats[a.hits] and u >= Moves.oraBeats[a.hits] then
            local strong = a.hits <= 3 or a.hits == #Moves.oraBeats
            a.hits += 1
            self:hurt(a, b, strong and 2.8 or 1, t, 0, 0.16, false, true)
        end
    elseif id == "Roller" then
        local final = u >= Moves.rollerEnd
        if c.finished then
            Duels.aftershock(self, a, c, t, u)
        end
        if not c.finished and (final or u >= m.hit + (a.hits - 1) * 0.22) then
            a.hits += 1
            c.finished = final
            if final then
                a.strike = { seen = {} }
            end
            for _, b in self.people do
                if
                    canHit(a, b)
                    and math.abs(b.root.Position.Y - c.dest.Y - 3) < 5
                    and (V(b.root.Position.X, c.dest.Y, b.root.Position.Z) - c.dest).Magnitude <= (final and 12 or 8.3)
                    and not self.io.wall(c.dest + V(0, 1, 0), b.root.Position - c.dest - V(0, 1, 0))
                then
                    if final then
                        a.strike.seen[b] = true
                    end
                    self:hurt(
                        a,
                        b,
                        final and 22 or 2.38,
                        t,
                        final and 65 or 0,
                        0.28,
                        final,
                        final,
                        "Roller",
                        c.dest
                    )
                    if not a.cast then
                        return
                    end
                end
            end
            if final then
                self.io.fx("rupture", c.dest, a.kind, Moves.rollerRadius, c.dir, "roller")
                local center = c.dest + V(0, 1.2, 0)
                local floor = self.io.wall(center, V(0, -2, 0))
                if floor and floor.Normal.Y > 0.55 then
                    if self.io.crater then
                        self.io.crater(floor, a.kind, true, t)
                    else
                        self.io.fx("crater", floor.Position, a.kind, true, floor.Normal)
                    end
                end
                if self.io.smash then
                    for i = 1, 8 do
                        local theta = i * math.pi / 4
                        self.io.smash(center, V(math.cos(theta), 0, math.sin(theta)) * 10, t)
                    end
                end
            end
        end
    elseif id == "Slash" then
        Chains.petals(self, a, c, t, u)
    end
    if
        a.cast == c
        and (u >= m.length or (a.followInput and u >= recovery(c)) or c.miss and id ~= "Bind" and u > 0.8)
    then
        local follow = a.followInput
        self:release(a, t)
        if follow and t - follow.at < 0.26 and not a.blade and not locked(a, t) then
            a.airborne = a.h.FloorMaterial == Enum.Material.Air
            if follow.key == "dash" then
                self:command(a, "dash", t, follow.point)
            elseif follow.key == "punch" or follow.key == "upper" then
                Flow.input(a, follow.key, t)
            else
                self:begin(a, follow.key, t, follow.point)
            end
        end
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
    local slam, upper = a.variant == "Slam", a.variant == "Upper"
    self:melee(
        a,
        t,
        Flow.damage[i],
        i == 4 and 8.1 or 7.15,
        i == 3 and 3.35 or 2.72,
        if slam then 9 elseif upper then 5 elseif i == 4 then 44 else ({ 4, 5, 7 })[i],
        upper and 0.54
            or ((a.kind == "Whitesnake" or a.kind == "Silver Chariot" or a.kind == "Crazy Diamond") and i < 4 and 0.46)
            or ({ 0.30, 0.32, 0.35, 0.53 })[i],
        i == 4,
        a.strike.seen,
        a.variant or "jab"
    )
end
-- A short, tapered velocity envelope. Stop at contact distance, keep
-- gravity and never teleport a thrust across the opponent or a panel.
function Arena:footwork(a, t)
    if not self.io.drive or a.dash then
        return
    end
    local age = t - a.start
    local target, dist
    if a.mode == "jab" and a.variant ~= "Slam" then
        target, dist = Flow.contact[a.combo], ({ 0.84, 1.1, 1.27, 1.54 })[a.combo]
    elseif a.cast and Moves.style[a.cast.id] then
        target, dist = Moves.byId[a.cast.id].hit, Moves.style[a.cast.id][1]
    elseif a.mode == "rush" then
        target, dist = Flow.wind, Flow.pattern(a.kind)[6]
    elseif a.mode == "finish" then
        target, dist = Flow.finishHit, 0.87
    end
    if
        not target
        or dist == 0
        or age >= target
        or a.root.Anchored
        or a.h.FloorMaterial == Enum.Material.Air
    then
        self:stopStep(a)
        return
    end
    local duration = math.min(0.21, target * 0.86)
    local u = 1 - (target - age) / duration
    if u <= 0 then
        self:stopStep(a)
        return
    end
    if a.stepDrive ~= a.start then
        self:stopStep(a)
        a.stepDrive = a.start
        local v = a.root.AssemblyLinearVelocity
        local carry = V(v.X, 0, v.Z)
        a.entryVelocity = if carry.Magnitude > 24 then carry.Unit * 24 else carry
    end
    local speed = math.min(30, dist * 6 * u * (1 - u) / duration)
    local pos, dir = a.root.Position, a.root.CFrame.LookVector
    if a.mode == "jab" or a.mode == "rush" then
        local velocity = dir * speed + a.entryVelocity * (1 - u) * 0.62
        if velocity.Magnitude > 0.05 then
            speed, dir = math.min(30, velocity.Magnitude), velocity.Unit
        end
    end
    local hit = self.io.wall(pos, dir * (1.6 + speed * 0.05))
    if hit then
        speed = math.min(speed, math.max(0, (hit.Position - pos).Magnitude - 1.55) * 16)
    end
    for _, b in self.people do
        if canHit(a, b) and ahead(a, b, 6, 2.6) then
            speed = math.min(speed, math.max(0, (b.root.Position - pos):Dot(dir) - 3.75) * 16)
        end
    end
    if speed < 0.4 then
        self:stopStep(a)
    else
        self.io.drive(a, dir * speed)
    end
end
function Arena:advance(a, t)
    if a.discSeal and not a.frozen and t >= a.discSeal then
        a.discSeal = nil
    end
    if a.sprintUntil and t >= a.sprintUntil then
        a.sprintUntil = nil
    end
    if a.user and not a.frozen then
        Mobility.air(a, t)
        if a.steering then
            Mobility.turn(a, t)
        end
    end
    if a.rushHit and t >= a.rushHit and not a.frozen and alive(a) then
        a.rushHit = nil
        self:melee(a, t, 5, 6.75, 2.95, 3, 0.39, false, nil, "Dash")
    end
    if a.dash and t >= a.dash then
        local follow = a.dashFollow
        self:stopDash(a)
        if follow and not locked(a, t) and alive(a) and t - follow.at < Flow.dashTime + 0.06 then
            self:command(a, follow.key, t, follow.point)
        end
    elseif a.dash and self.io.coast then
        self.io.coast(a, 1 - (a.dash - t) / Flow.dashTime)
    end
    if a.frozen or not alive(a) then
        return
    end
    if a.erased and self.time and self.time.path then
        Fates.record(self, self.time, t, false)
    end
    Fates.seam(self, a, t)
    Links.tick(self, a, t, canHit)
    if a.followUntil and t >= a.followUntil then
        a.followUntil = nil
    end
    if a.jumpEnd and t >= a.jumpEnd then
        a.jumpEnd = nil
        if not a.down and not a.pulling and not a.liftUntil then
            self.io.server(a, false)
        end
    end
    if a.liftUntil and t >= a.liftUntil then
        a.liftUntil, a.launcher = nil, nil
        if not a.down and not a.pulling then
            self.io.server(a, false)
        end
    end
    if a.user then
        self:footwork(a, t)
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
            local f = a.crash
            local owner = f.owner
            if
                self.io.crash(a, t)
                and owner
                and owner.user
                and not owner.blade
                and self.people[owner.char] == owner
                and t >= (a.wallLock or 0)
                and (not a.chainStart or t - a.chainStart < 2.3)
            then
                f.window = t + 0.59
                a.down = math.max(a.down, f.window)
                a.wallLock = t + 5
                -- A confirmed impact lets the attacker leave recovery. Do not
                -- cancel a new action, an ultimate, an interruption or a miss.
                if
                    owner.seq == f.seq
                    and not locked(owner, t)
                    and (
                        owner.mode == "jab"
                        or (owner.cast and owner.cast.id == f.id and Moves.byId[f.id].key ~= "G")
                    )
                then
                    self:release(owner, t)
                    self:motion(owner)
                    self.io.send(owner)
                end
                self.io.fx("wallOpen", owner.char, a.char, owner.kind)
            end
        end
        if t >= a.down then
            self.io.ragdoll(a, false)
            a.down, a.crash = nil, nil
            a.safeUntil = t + 0.26
            a.chainStart = nil
        end
    end
    local seq = a.seq
    if a.cast then
        self:skill(a, t)
    elseif a.user then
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
        -- An early dash can spend recovery only on contact. Going airborne
        -- before handoff must not turn a rejected dash into a free cancel.
        if
            a.buffered
            and a.buffered.key == "dash"
            and (a.airborne or not Mobility.available(a) or a.jumpEnd)
        then
            a.buffered = nil
        end
        -- A confirmed jab can hand control to a buffered skill after its active frames.
        if
            a.buffered
            and a.mode == "jab"
            and a.confirmed == a.seq
            and t - a.start >= Flow.contact[a.combo] + Flow.active
        then
            local pending, chain = a.buffered, a.combo
            idle(a, t)
            if pending.key == "dash" then
                a.combo = chain
                self:command(a, "dash", t, pending.point)
            else
                a.buffered = pending
            end
        end
        Flow.advance(a, t, function(amount, heavy)
            if a.mode == "jab" then
                a.strike = { untilTime = a.start + Flow.contact[a.combo] + Flow.active, seen = {} }
                self:jab(a, t)
            elseif a.kind == "Star Platinum" or a.kind == "The World" then
                Duels.rush(self, a, t, amount, heavy)
            else
                local pattern = Flow.pattern(a.kind)
                self:melee(
                    a,
                    t,
                    amount,
                    pattern[2] + (heavy and 0.65 or 0),
                    pattern[3],
                    heavy and 2 or 0,
                    heavy and 0.57 or (a.hits == Flow.rushCount and 0.29 or pattern[1] + 0.056),
                    false,
                    nil,
                    a.mode
                )
            end
        end)
        if a.mode == "idle" then
            a.followInput = nil
        end
        if
            a.mode == "finish"
            and a.finishLanded
            and a.followInput
            and t - a.start >= Moves.finish[Moves.sets[a.kind].E.id]
        then
            local follow = a.followInput
            idle(a, t)
            if t - follow.at <= 0.27 and not locked(a, t) then
                if follow.key == "punch" or follow.key == "upper" then
                    Flow.input(a, follow.key, t)
                elseif follow.key == "dash" then
                    self:command(a, "dash", t, follow.point)
                else
                    self:begin(a, follow.key, t, follow.point)
                end
            end
        end
        if a.buffered and a.mode == "idle" then
            local buffer = a.buffered
            a.buffered = nil
            if buffer.key ~= "dash" and not locked(a, t) and t - buffer.at < 0.38 then
                self:begin(a, buffer.key, t, buffer.point)
            end
        end
    elseif a.role and not locked(a, t) then
        self.io.practice(self, a, t)
    end
    Fates.garden(self, a, t)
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
    if
        key == "dash"
        and a.down
        and not a.frozen
        and not a.caught
        and not a.bound
        and alive(a)
        and t >= (a.nextEscape or 0)
        and typeof(point) == "Vector3"
        and point.Magnitude <= 1.01
    then
        local dir = V(point.X, 0, point.Z)
        if dir.Magnitude < 0.05 then
            dir = -a.root.CFrame.LookVector
        end
        if self.io.wall(a.root.Position, dir.Unit * 2) then
            return
        end
        a.down, a.crash, a.stun, a.chainStart = nil, nil, nil, nil
        self.io.ragdoll(a, false)
        a.safeUntil, a.nextEscape = t + 0.32, t + 13
        flag(a, "EscapeReadyAt", a.nextEscape)
        self.io.push(a, dir.Unit * 37 + V(0, 12, 0))
        self.io.fx("evade", a.char, a.root.Position)
        self:motion(a)
        return
    end
    if key == "steer" then
        if a.dash and not locked(a, t) then
            Mobility.steer(a, t, point)
        end
        return
    end
    if key == "wallJump" then
        if roaming(a) and alive(a) and not locked(a, t) then
            Mobility.wallJump(self, a, t, point)
        end
        return
    end
    if
        a.discSeal
        and t < a.discSeal
        and (key == "press" or key == "E" or key == "R" or key == "T" or key == "Y" or key == "G")
    then
        return
    end
    local slidingPunch = a.sideDash and (key == "punch" or key == "upper")
    if
        a.dash
        and not slidingPunch
        and a.mode == "idle"
        and not a.dashFollow
        and (
            key == "punch"
            or key == "upper"
            or key == "press"
            or key == "R"
            or key == "T"
            or key == "Y"
            or key == "G"
        )
    then
        a.dashFollow = { key = key, point = typeof(point) == "Vector3" and point or nil, at = t }
        return
    end
    if
        a.erased
        and self.time
        and self.time.owner == a
        and a.mode == "idle"
        and (key == "punch" or key == "upper" or key == "press" or key == "R" or key == "Y")
    then
        self:resume(t)
    end
    if (a.dash and not slidingPunch) or locked(a, t) or not alive(a) then
        return
    end
    if key == "dash" and a.jumpEnd and a.followUntil and a.followUntil > t then
        Mobility.pursue(self, a, t, point)
        self:motion(a)
        return
    end
    if a.mode == "finish" and key ~= "toggle" then
        local slot = key == "press" and "E" or key
        local move = Moves.sets[a.kind][slot]
        if
            not a.followInput
            and t - a.start >= 0.115
            and (
                key == "punch"
                or key == "upper"
                or key == "dash"
                or (move and (a.cd[slot] or 0) <= t and (slot ~= "G" or a.energy >= 100))
            )
        then
            a.followInput = { key = slot, at = t, point = typeof(point) == "Vector3" and point or nil }
        end
        return
    end
    if a.cast and a.cast.reply then
        return
    end
    if a.cast and not a.guard then
        local slot = key == "press" and "E" or key
        local strike = slot == "punch" or slot == "upper"
        local move = Moves.sets[a.kind][slot]
        local valid = move and (a.cd[slot] or 0) <= t and (slot ~= "G" or a.energy >= 100)
        local left = recovery(a.cast) - (t - a.start)
        local quick = a.kind == "Whitesnake" or a.kind == "Silver Chariot" or a.kind == "Crazy Diamond"
        if
            (strike or (a.cast.landed and Moves.recovery[a.cast.id] and (valid or slot == "dash")))
            and not a.blade
            and not a.cast.miss
            and (not a.victim or a.cast.id == "Clutch")
            and left <= (quick and 0.20 or Flow.buffer)
            and not a.followInput
        then
            a.followInput = { key = slot, at = t, point = typeof(point) == "Vector3" and point or nil }
        end
        return
    end
    if key == "dash" then
        local opening = a.mode == "jab" and a.combo < 4 and t - a.start < 0.09 and a.variant ~= "Upper"
        if roaming(a) or opening then
            Mobility.dash(self, a, t, point, opening)
        elseif
            a.mode == "jab"
            and a.combo < 4
            and not a.variant
            and not a.buffered
            and t - a.start >= Flow.contact[a.combo] - Flow.preContact
            and t >= (a.nextDash or 0)
            and Mobility.available(a)
            and a.h.FloorMaterial ~= Enum.Material.Air
            and typeof(point) == "Vector3"
            and point.Magnitude <= 1.01
        then
            -- A miss keeps the original recovery. A hit can spend its recovery on movement.
            a.queued = nil
            a.buffered = { key = "dash", point = point, at = t }
        end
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
                if
                    a.mode == "jab"
                    and a.combo < 4
                    and (a.variant ~= "Upper" or Moves.sets[a.kind][slot].id == "Knives" or Moves.air[Moves.sets[a.kind][slot].id])
                    and t >= (a.cd[slot] or 0)
                    and (slot ~= "G" or a.energy >= 100)
                    and t - a.start >= Flow.contact[a.combo] - Flow.preContact
                then
                    a.buffered = { key = slot, point = typeof(point) == "Vector3" and point or nil, at = t }
                    a.queued = nil
                else
                    self:begin(a, slot, t, point)
                end
            end
        elseif not (a.blade and (key == "punch" or key == "upper")) then
            a.airborne = a.h.FloorMaterial == Enum.Material.Air
            if key == "toggle" then
                a.buffered, a.followInput, a.popUntil = nil, nil, nil
            end
            if not (a.buffered and (key == "punch" or key == "upper")) then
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
            if not a.frozen and Duels.inside(self.time, a) then
                self:freeze(a, t)
            end
            self:advance(a, t)
        end
    end
    self:projectiles(t)
end
return Arena
