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
    use = true,
    toggle = true,
    punch = true,
    press = true,
    held = true,
    release = true,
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
local walls = require(script.Parent.Breakables).new(workspace, io.fx)
local surface = RaycastParams.new()
surface.FilterType = Enum.RaycastFilterType.Include
surface.FilterDescendantsInstances = { workspace.Baseplate, walls.folder }
function io.wall(pos, delta)
    return workspace:Raycast(pos, delta, surface)
end
function io.smash(pos, delta, t)
    walls:breakAt(io.wall(pos, delta), t)
end
function io.crash(a, t)
    local flight = a.crash
    local position, velocity = a.root.Position, a.root.AssemblyLinearVelocity
    local delta = position - flight.pos
    local sweep = delta + Vector3.new(velocity.X, 0, velocity.Z) * 0.052
    if not flight.broke and sweep.Magnitude > 0.01 then
        flight.broke = walls:breakAt(io.wall(flight.pos, sweep), t)
    end
    flight.pos = position
    if velocity.Y < -4 then
        flight.descending = true
    end
    if not flight.landed and (flight.descending or flight.id == "Slam") then
        local floor = io.wall(position, Vector3.new(0, -3.1, 0))
        if floor and floor.Normal.Y > 0.65 then
            flight.landed = true
            io.fx("crater", floor.Position, flight.kind, flight.id == "Slam")
        end
    end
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
    a.root.AssemblyLinearVelocity = force
    if a.down then
        local axis = Vector3.new(force.Z, 0, -force.X)
        if axis.Magnitude > 0.1 then
            a.root.AssemblyAngularVelocity = axis.Unit * 7 + Vector3.new(0, 1.8, 0)
        end
    end
end
-- The solver handles collisions and gravity. Never teleport the root, add
-- vertical speed or accept a distance from the client.
function io.dash(a, dir)
    if a.dashMotor then
        a.dashMotor:Destroy()
        a.dashMount:Destroy()
        a.dashMotor, a.dashMount = nil, nil
    end
    if not dir then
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
    motor.PlaneVelocity = Vector2.new(dir.X, dir.Z) * 47
    motor.ForceLimitsEnabled = true
    motor.MaxForce = a.root.AssemblyMass * 1650
    motor.Parent = a.root
    a.dashMotor, a.dashMount = motor, mount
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
            socket.MaxFrictionTorque = 4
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
            a.h:ChangeState(Enum.HumanoidStateType.GettingUp)
            io.server(a, false)
        end
        a.rig = nil
    end
end
local arena = Arena.new(io)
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
    if gate.budget < 1 and cmd ~= "release" and cmd ~= "unblock" and cmd ~= "walk" then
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
            if s.web then
                remote:FireClient(player, "fx", "web", s.char, s.web.center)
            end
        end
        local time = arena.time
        if time then
            remote:FireClient(player, "fx", "time", time.owner.char, time.id, t, time.untilTime - t)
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
    if cmd == "use" then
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
    walls:repair(t, arena.people)
end)
Players.PlayerRemoving:Connect(function(player)
    arena:remove(arena.people[player.Character], io.now())
    requests[player] = nil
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
