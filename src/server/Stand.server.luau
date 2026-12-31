local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local Starter = game:GetService("StarterPlayer")
local Flow = require(Storage.Stands.Flow)
local remote = Storage.Combat
local relic = workspace.StandArrow
local rng = Random.new()
local states = {}
local requests = {}
local legal =
    { use = true, toggle = true, punch = true, press = true, held = true, release = true, sync = true }
local function rootOf(char)
    local h = char and char:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then
        return char:FindFirstChild("HumanoidRootPart")
    end
    return nil
end
local function strike(char, amount, heavy, kind)
    local root = rootOf(char)
    if not root then
        return
    end
    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { char }
    local reach = heavy and 7.35 or 6.65
    local cf = root.CFrame
    local hitbox = cf * CFrame.new(0, 0.32, -reach * 0.5)
    local seen = {}
    for _, p in workspace:GetPartBoundsInBox(hitbox, Vector3.new(4.7, 5.1, reach), params) do
        local enemy = p:FindFirstAncestorOfClass("Model")
        if not enemy or seen[enemy] or not Players:GetPlayerFromCharacter(enemy) then
            continue
        end
        seen[enemy] = true
        local rival = rootOf(enemy)
        if not rival then
            continue
        end
        local v = cf:PointToObjectSpace(rival.Position)
        if v.Z >= 0 or v.Z < -reach - 0.85 or math.abs(v.X) > 2.95 or math.abs(v.Y) > 3.35 then
            continue
        end
        local h = enemy:FindFirstChildOfClass("Humanoid")
        local old = h.Health
        h:TakeDamage(amount)
        if h.Health < old then
            remote:FireAllClients("hit", char, rival.Position, heavy, kind)
        end
    end
end
local function send(char, s, recipient)
    if recipient then
        remote:FireClient(recipient, "state", char, s.mode, s.start, s.combo, s.seq, s.kind)
    else
        remote:FireAllClients("state", char, s.mode, s.start, s.combo, s.seq, s.kind)
    end
end
-- Each character has one pickup. Collecting it does not remove another player's copy.
local function stateFor(player)
    local s = states[player]
    if not s or s.char ~= player.Character then
        s = Flow.new()
        s.char = player.Character
        states[player] = s
    end
    return s
end
relic.Pickup.Triggered:Connect(function(player)
    local root = rootOf(player.Character)
    if not root or (root.Position - relic.Position).Magnitude > relic.Pickup.MaxActivationDistance + 1 then
        return
    end
    local s = stateFor(player)
    if Flow.take(s, workspace:GetServerTimeNow()) then
        send(s.char, s)
    end
end)
local function unlock(s)
    if s.lock then
        if s.lock.Parent then
            s.lock.Anchored = s.anchored
        end
        s.lock = nil
    end
end
local function update(player, s, t, command)
    local prior = s.seq
    Flow.advance(s, t, function(amount, heavy)
        strike(player.Character, amount, heavy, s.kind)
    end)
    if s.mode ~= "awakening" then
        unlock(s)
    end
    if command == "use" then
        local root = rootOf(s.char)
        if root and Flow.use(s, t, rng) then
            s.lock, s.anchored = root, root.Anchored
            root.Anchored = true
        end
    elseif command then
        Flow.input(s, command, t)
    end
    if prior ~= s.seq then
        send(s.char, s)
    end
end
remote.OnServerEvent:Connect(function(player, command)
    if type(command) ~= "string" or not legal[command] then
        return
    end
    local t = workspace:GetServerTimeNow()
    local gate = requests[player] or { at = 0, budget = 14, sync = 0 }
    requests[player] = gate
    gate.budget = math.min(14, gate.budget + (t - gate.at) * 14)
    gate.at = t
    if gate.budget < 1 and command ~= "release" then
        return
    end
    gate.budget = math.max(0, gate.budget - 1)
    if command == "sync" then
        if t - gate.sync < 2 then
            return
        end
        gate.sync = t
        for _, state in states do
            if state.mode ~= "empty" then
                send(state.char, state, player)
            end
        end
        return
    end
    if not rootOf(player.Character) then
        return
    end
    local s = stateFor(player)
    update(player, s, t, command)
end)
Run.Heartbeat:Connect(function()
    local t = workspace:GetServerTimeNow()
    for player, s in states do
        if player.Character ~= s.char or not rootOf(s.char) then
            unlock(s)
            states[player] = nil
        elseif s.mode ~= "off" and s.mode ~= "idle" and s.mode ~= "carry" and s.mode ~= "empty" then
            update(player, s, t)
        end
    end
end)
Players.PlayerRemoving:Connect(function(player)
    states[player], requests[player] = nil, nil
end)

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
