local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local Starter = game:GetService("StarterPlayer")
local Flow = require(Storage.Stands.Flow)
local Arena = require(script.Parent.Arena)
local remote = Storage.Combat
local relic = workspace.StandArrow
local rng = Random.new()
local requests = {}
local legal = {
    sprint = true,
    walk = true,
    dash = true,
    steer = true,
    wallJump = true,
    use = true,
    eat = true,
    decline = true,
    toggle = true,
    punch = true,
    upper = true,
    press = true,
    sync = true,
    R = true,
    T = true,
    Y = true,
    G = true,
    block = true,
    blocking = true,
    unblock = true,
}
local io = { practice = require(script.Parent.Practice) }
local arena = Arena.new(io)
function io.now()
    return workspace:GetServerTimeNow()
end
function io.send(s, recipient)
    if recipient then
        remote:FireClient(
            recipient,
            "state",
            s.char,
            s.mode,
            s.start,
            s.combo,
            s.seq,
            s.kind,
            s.cast,
            s.variant
        )
    else
        remote:FireAllClients("state", s.char, s.mode, s.start, s.combo, s.seq, s.kind, s.cast, s.variant)
    end
end
function io.fx(...)
    remote:FireAllClients("fx", ...)
end
function io.cool(a, key, stamp)
    remote:FireClient(a.user, "cd", a.char, key, stamp)
end
function io.hint(a, message)
    remote:FireClient(a.user, "hint", a.char, message)
end
function io.hit(a, b, heavy, source, damage)
    remote:FireAllClients("hit", a.char, b.root.Position, heavy, a.kind, source, b.char, damage)
end
local map = require(Storage.Stands.Landscape).build(workspace, false)
local walls =
    require(script.Parent.Breakables).new(workspace, io.fx, workspace.Baseplate, require(Storage.Stands.Cuts))
local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Include
surface.FilterDescendantsInstances = { workspace.Baseplate, walls.folder, map }
function io.wall(pos, delta)
    return workspace:Raycast(pos, delta, surface)
end
function io.rubble(pos, dir)
    local target = walls:aim(pos, dir)
    if target and not io.wall(pos, target - pos) then
        return target
    end
    return nil
end
function io.rebuild(a, target, t, people)
    local step = target - a.root.Position
    return step.Magnitude < 25 and not io.wall(a.root.Position, step) and walls:restore(target, t, people)
end
function io.smash(pos, delta, t)
    walls:breakAt(io.wall(pos, delta), t)
end
function io.crater(floor, kind, heavy, t)
    walls:dent(floor, t, heavy)
    io.fx("crater", floor.Position, kind, heavy, floor.Normal)
end
function io.crash(a, t)
    local flight = a.crash
    local position, velocity = a.root.Position, a.root.AssemblyLinearVelocity
    local delta = position - flight.pos
    -- Predict only the surface clearance of the tumbling torso. Remember
    -- incoming momentum if the solver has already stopped the root.
    local incoming = flight.incoming or velocity
    local flat = Vector3.new(incoming.X, 0, incoming.Z)
    local bounce = false
    if not flight.bounced and not flight.landed and flat.Magnitude > 16 then
        local sweep = delta + flat.Unit * 1.46
        local hit = io.wall(flight.pos, sweep)
        if not hit then
            -- Catch the leading shoulder when the physics solver has already
            -- brought a rotated torso to rest against a facade.
            local side = flat.Unit:Cross(Vector3.yAxis) * 0.78
            for _, offset in { side, -side } do
                hit = io.wall(flight.pos + offset, sweep + flat.Unit * 0.46)
                if hit then
                    break
                end
            end
        end
        if hit and math.abs(hit.Normal.Y) < 0.35 and flat:Dot(hit.Normal) < -13 then
            local normal = hit.Normal
            local vn = flat:Dot(normal)
            local burst = -vn >= 38 and walls:breakAt(hit, t)
            local recoil = math.min(24, -vn * (burst and 0.27 or 0.46))
            a.root.AssemblyLinearVelocity = (flat - normal * vn) * 0.46
                + normal * recoil
                + Vector3.new(0, math.clamp(velocity.Y + 7, 6, 19), 0)
            a.root.AssemblyAngularVelocity = Vector3.new(-normal.Z, 0, normal.X) * 4.5
            flight.bounced = true
            bounce = -vn >= 29
            io.fx("rebound", hit.Position, normal, flight.kind, burst)
        end
    end
    flight.incoming = velocity
    flight.pos = position
    if velocity.Y < -4 or incoming.Y < -4 then
        flight.descending = true
    end
    if not flight.landed and (flight.descending or flight.id == "Slam") then
        local floor = io.wall(position, Vector3.new(0, -3.1, 0))
        if floor and floor.Normal.Y > 0.65 then
            flight.landed = true
            io.crater(floor, flight.kind, flight.id == "Slam" or flight.heavy, t)
        end
    end
    return bounce
end
function io.server(a, enable)
    if a.root.Parent and a.root:CanSetNetworkOwnership() then
        if enable or not a.user then
            a.root:SetNetworkOwner(nil)
        else
            a.root:SetNetworkOwnershipAuto()
        end
    end
end
function io.push(a, force)
    if not a.down and force.Y >= 40 then
        a.h:ChangeState(Enum.HumanoidStateType.Freefall)
    end
    a.root.AssemblyLinearVelocity = force
    if a.down then
        local axis = Vector3.new(force.Z, 0, -force.X)
        if axis.Magnitude > 0.1 then
            a.root.AssemblyAngularVelocity = axis.Unit * math.clamp(force.Magnitude * 0.14, 4, 9)
                + Vector3.new(0, 1.8, 0)
        end
    end
end
-- The solver handles collisions and gravity. Never teleport the root, add
-- vertical speed or accept a distance from the client.
function io.drive(a, velocity)
    if velocity and a.dashMotor then
        a.dashMotor.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
        return
    end
    if a.dashMotor then
        a.dashMotor:Destroy()
        a.dashMount:Destroy()
        a.dashMotor, a.dashMount = nil, nil
    end
    if not velocity then
        return
    end
    local mount = Instance.new("Attachment")
    mount.Name = "DashMount"
    mount.Parent = a.root
    local motor = Instance.new("LinearVelocity")
    motor.Name = "GroundDash"
    motor.Attachment0 = mount
    motor.RelativeTo = Enum.ActuatorRelativeTo.World
    motor.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
    motor.PrimaryTangentAxis = Vector3.new(1, 0, 0)
    motor.SecondaryTangentAxis = Vector3.new(0, 0, 1)
    motor.PlaneVelocity = Vector2.new(velocity.X, velocity.Z)
    motor.ForceLimitsEnabled = true
    motor.MaxForce = a.root.AssemblyMass * 1650
    motor.Parent = a.root
    a.dashMotor, a.dashMount = motor, mount
end
function io.dash(a, dir)
    a.dashHeading = dir
    io.drive(a, dir and dir * 33)
end
function io.coast(a, u)
    local dir = a.steering and a.steering.heading or a.dashHeading
    if not dir then
        return
    end
    local speed = 12 + 50 * (1 - math.max(0, (u - 0.37) / 0.63) ^ 2) * (0.43 + 0.57 * math.min(1, u * 6))
    -- Ease back toward the moving character's stride instead of braking to a standstill.
    if a.sprintUntil and u > 0.74 then
        speed += 8 * ((u - 0.74) / 0.26) ^ 2
    end
    if a.rushHit then
        for _, other in arena.people do
            if
                other ~= a
                and not other.erased
                and (not other.down or (other.crash and other.crash.window and other.crash.owner == a))
                and other.root.Parent
            then
                local delta = other.root.Position - a.root.Position
                local along = dir:Dot(delta)
                if along > 0 and along < 9 and (delta - dir * along).Magnitude < 2.8 then
                    speed = math.min(speed, math.max(0, along - 3.5) * 18)
                end
            end
        end
    end
    local hit = io.wall(a.root.Position, dir * (1.35 + speed * 0.06))
    if hit then
        speed = math.min(speed, math.max(0, hit.Distance - 1.32) * 15)
    end
    io.drive(a, dir * speed)
end
function io.ragdoll(a, on)
    if on then
        if a.rig then
            return
        end
        local record = { joints = {}, items = {}, platform = a.h.PlatformStand }
        a.rig = record
        a.h.PlatformStand = true
        io.server(a, true)
        for _, j in a.char:GetDescendants() do
            if
                not j:IsA("Motor6D")
                or not j.Part0
                or not j.Part1
                or j.Part0.Name ~= "Torso"
                or j.Name == "Neck"
            then
                continue
            end
            local x, y = Instance.new("Attachment"), Instance.new("Attachment")
            x.CFrame, y.CFrame = j.C0, j.C1
            x.Parent, y.Parent = j.Part0, j.Part1
            local socket = Instance.new("BallSocketConstraint")
            socket.Attachment0, socket.Attachment1 = x, y
            socket.LimitsEnabled = true
            socket.UpperAngle = j.Name:find("Hip") and 43 or 72
            socket.MaxFrictionTorque = j.Name:find("Hip") and 7 or 4
            socket.Restitution = 0.08
            socket.TwistLimitsEnabled = true
            socket.TwistLowerAngle, socket.TwistUpperAngle = -42, 42
            socket.Parent = j.Part0
            local pair = Instance.new("NoCollisionConstraint")
            pair.Part0, pair.Part1 = j.Part0, j.Part1
            pair.Parent = j.Part0
            for _, v in { x, y, socket, pair } do
                table.insert(record.items, v)
            end
            record.joints[j] = { j.Enabled, j.Part1.CanCollide }
            j.Part1.CanCollide = true
            j.Enabled = false
        end
    elseif a.rig then
        for _, item in a.rig.items do
            item:Destroy()
        end
        for j, was in a.rig.joints do
            if j.Parent and j.Part1 then
                j.Enabled = was[1]
                j.Part1.CanCollide = was[2]
            end
        end
        a.h.PlatformStand = a.rig.platform
        if a.h.Health > 0 then
            local r = a.root
            r.AssemblyAngularVelocity = Vector3.zero
            local f = r.CFrame.LookVector
            local forward = Vector3.new(f.X, 0, f.Z)
            local ground = io.wall(r.Position + Vector3.new(0, 0.1, 0), Vector3.new(0, -3.25, 0))
            if ground and ground.Normal.Y > 0.6 then
                local p = ground.Position + Vector3.new(0, 3.05, 0)
                r.CFrame = CFrame.lookAt(p, p + (forward.Magnitude > 0.05 and forward.Unit or Vector3.zAxis))
                r.AssemblyLinearVelocity = Vector3.zero
            end
            a.char:SetAttribute("RiseAt", io.now())
            a.h:ChangeState(Enum.HumanoidStateType.GettingUp)
            io.server(a, false)
        end
        a.rig = nil
    end
end
local finds = require(script.Parent.Finds).new(arena, remote, Random.new())
task.spawn(function()
    finds:start()
end)
local function actor(player)
    if player.Character then
        return arena:add(player.Character, player)
    end
    return nil
end
relic.Pickup.Triggered:Connect(function(player)
    local a = actor(player)
    if
        not a
        or a.frozen
        or a.h.Health <= 0
        or (a.root.Position - relic.Position).Magnitude > relic.Pickup.MaxActivationDistance + 1
    then
        return
    end
    if Flow.take(a, io.now()) then
        io.send(a)
    end
end)
remote.OnServerEvent:Connect(function(player, cmd, point)
    if type(cmd) ~= "string" or not legal[cmd] then
        return
    end
    local t = io.now()
    local gate = requests[player] or { at = t, budget = 16, sync = -5 }
    requests[player] = gate
    gate.budget = math.min(16, gate.budget + (t - gate.at) * 15)
    gate.at = t
    if gate.budget < 1 and cmd ~= "unblock" and cmd ~= "walk" then
        return
    end
    gate.budget = math.max(0, gate.budget - 1)
    if cmd == "sync" then
        if t - gate.sync < 2 then
            return
        end
        gate.sync = t
        for _, s in arena.people do
            if s.user and s.mode ~= "empty" then
                io.send(s, player)
            end
            if s.user == player then
                for key, stamp in s.cd do
                    if stamp > t then
                        io.cool(s, key, stamp)
                    end
                end
            end
            if s.link and s.link.untilTime > t then
                remote:FireClient(
                    player,
                    "fx",
                    "link",
                    s.char,
                    s.link.target.char,
                    s.link.id,
                    s.link.untilTime
                )
            end
            if s.trap and s.trap.expires > t then
                remote:FireClient(player, "fx", "tripwire", s.char, s.trap.pos, s.trap.expires, s.trap.axis)
            end
            if s.web then
                remote:FireClient(player, "fx", "web", s.char, s.web.center, s.web.at)
            end
        end
        local time = arena.time
        if time then
            remote:FireClient(
                player,
                "fx",
                "time",
                time.owner.char,
                time.id,
                t,
                time.untilTime - t,
                time.center
            )
            if time.echo then
                remote:FireClient(player, "fx", "echo", time.echo)
            end
        end
        for _, p in arena.shots do
            remote:FireClient(player, "fx", "shot", p.serial, p.id, p.pos, p.vel, p.left)
        end
        return
    end
    local s = actor(player)
    if not s or s.h.Health <= 0 then
        return
    end
    if cmd == "eat" or cmd == "decline" then
        if type(point) == "number" then
            finds:answer(player, point, cmd == "eat")
        end
    elseif cmd == "use" then
        if not s.dash and not s.frozen and Flow.use(s, t, rng) then
            arena:motion(s)
            io.send(s)
        end
    else
        arena:command(s, cmd, t, point)
    end
end)
Run.Heartbeat:Connect(function()
    for _, player in Players:GetPlayers() do
        actor(player)
    end
    local t = io.now()
    arena:step(t)
    -- Catch ring-outs below sea level. Leave time stop and scripted captures
    -- in control until they release their anchors. Keep the player's Stand.
    for _, a in arena.people do
        local r = a.root
        if a.user and r.Position.Y < -9 and not r.Anchored and not a.caught and not a.frozen then
            arena:interrupt(a, t)
            if a.down then
                io.ragdoll(a, false)
                a.down, a.crash = nil, nil
            end
            a.stun = nil
            a.launcher, a.liftUntil, a.jumpEnd, a.followUntil = nil, nil, nil, nil
            r.AssemblyAngularVelocity = Vector3.zero
            r.AssemblyLinearVelocity = Vector3.zero
            r.CFrame = CFrame.new(0, 4, 10)
            io.server(a, false)
            arena:motion(a)
        end
    end
    walls:repair(t, arena.people)
end)
Players.PlayerRemoving:Connect(function(player)
    arena:remove(arena.people[player.Character], io.now())
    requests[player] = nil
    finds.pending[player] = nil
end)
local titles = { Target = "Alvo livre", Guard = "Defesa", Duel = "Duelo" }
local function practice(rig, position, role)
    local bot = rig:Clone()
    bot.Name = "Treino • " .. titles[role]
    bot:SetAttribute("Training", role)
    bot:AddTag("CombatTrainer")
    local body = bot:FindFirstChildOfClass("BodyColors")
    if body then
        body.TorsoColor3 = if role == "Duel"
            then Color3.fromRGB(212, 74, 54)
            elseif role == "Guard" then Color3.fromRGB(49, 141, 205)
            else Color3.fromRGB(85, 104, 136)
        body.LeftLegColor3, body.RightLegColor3 = Color3.fromRGB(41, 44, 61), Color3.fromRGB(41, 44, 61)
    end
    local hum = bot.Humanoid
    hum.WalkSpeed = 10
    hum.MaxHealth = 250
    hum.Health = 250
    hum.BreakJointsOnDeath = false
    hum.DisplayName = bot.Name
    hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
    bot:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.pi, 0))
    bot.Parent = workspace
    local a = arena:add(bot, nil)
    a.role, a.home = role, position
    io.server(a, true)
    task.spawn(function()
        while bot.Parent and hum.Health > 0 do
            task.wait(1)
            if not a.frozen and not a.caught and not a.down and not a.bound and not a.stun then
                if (a.root.Position - position).Magnitude > 40 then
                    bot:PivotTo(CFrame.new(position) * CFrame.Angles(0, math.pi, 0))
                    a.root.AssemblyLinearVelocity = Vector3.zero
                end
                if hum.Health > 0 and hum.Health < hum.MaxHealth then
                    hum.Health = math.min(hum.MaxHealth, hum.Health + 4)
                end
            end
        end
        arena:remove(a, io.now())
        bot:Destroy()
        task.wait(2)
        practice(rig, position, role)
    end)
end
-- Build the stock block rig once through Roblox. No custom model or asset ID.
Players.CharacterAutoLoads = false
local function makeDummy()
    local d = Instance.new("HumanoidDescription")
    for _, limb in { "Head", "Torso", "RightArm", "LeftArm", "RightLeg", "LeftLeg" } do
        d[limb .. "Color"] = Color3.fromRGB(166, 166, 166)
    end
    local rig = Players:CreateHumanoidModelFromDescriptionAsync(
        d,
        Enum.HumanoidRigType.R6,
        Enum.AssetTypeVerification.Always
    )
    d:Destroy()
    rig.Name = "PlayerRig"
    rig.Archivable = true
    return rig
end
local function distribute(rig)
    local template = rig:Clone()
    template.Name = "StarterCharacter"
    template.Parent = Starter
    rig.Name = "StandRig"
    rig.Parent = Storage
    for i, role in { "Guard", "Target", "Duel" } do
        practice(rig, Vector3.new((i - 2) * 15, 3.15, -19), role)
    end
end
local dummy
for attempt = 1, 3 do
    local ok, result = pcall(makeDummy)
    if ok then
        dummy = result
        break
    end
    warn("R6 generation", result)
    task.wait(0.3 * attempt)
end
if dummy then
    distribute(dummy)
else
    -- Allow entry during a temporary avatar-service outage and retry in the background.
    task.spawn(function()
        repeat
            task.wait(3)
            local ok, result = pcall(makeDummy)
            if ok then
                dummy = result
            end
        until dummy
        distribute(dummy)
    end)
end
Players.CharacterAutoLoads = true
for _, p in Players:GetPlayers() do
    if not p.Character then
        task.spawn(function()
            p:LoadCharacterAsync()
        end)
    end
end
