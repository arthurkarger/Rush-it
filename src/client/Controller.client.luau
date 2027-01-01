local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local remote = Storage:WaitForChild("Combat")
Storage:WaitForChild("Stands"):WaitForChild("Flow")
local Flow = require(Storage.Stands.Flow)
local Moves = require(Storage.Stands:WaitForChild("Moves"))
local Ritual = require(script.Parent.Awakening)
local Locomotion = require(script.Parent.Locomotion)
Locomotion.start()
local Lock = require(script.Parent.ShoulderLock)
require(script.Parent.TravelInput)(remote, Lock, Locomotion.dash)
local Display = require(script.Parent.Display)
local Hotbar = require(script.Parent.Hotbar)
local Battle = require(script.Parent.Battle)
local UIS = game:GetService("UserInputService")
local me = Players.LocalPlayer
local live = {}
local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Include
floorParams.FilterDescendantsInstances = {
    workspace:WaitForChild("Baseplate"),
    workspace:WaitForChild("BaiaDoSol"),
    workspace:WaitForChild("PracticeWalls"),
}
Lock.surfaces = floorParams
local magnitude = 0
local linkedTarget
-- On a phone, the centre ray often hits the floor just behind the avatar.
-- Prefer a visible torso near the reticle. The server rechecks the choice.
local function touchTarget(cam, id)
    local char = me.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end
    if id ~= "Restore" then
        local follow = Lock.target(cam, root)
        if follow then
            local screen, visible = cam:WorldToViewportPoint(follow.Position)
            local radius = math.min(cam.ViewportSize.X, cam.ViewportSize.Y) * 0.275
            if visible and (Vector2.new(screen.X, screen.Y) - cam.ViewportSize * 0.5).Magnitude < radius then
                return follow.Position
            end
        end
    end
    local center = cam.ViewportSize * 0.5
    local limit = math.min(center.X, center.Y) * 0.42
    local maxDistance = limit
    local best
    for _, model in workspace:GetChildren() do
        if
            model == char
            or not model:IsA("Model")
            or not (Players:GetPlayerFromCharacter(model) or model.Name:sub(1, 6) == "Treino")
        then
            continue
        end
        local r = model:FindFirstChild("HumanoidRootPart")
        local h = model:FindFirstChildOfClass("Humanoid")
        if not r or not h or h.Health <= 0 or (id == "Restore" and h.Health >= h.MaxHealth) then
            continue
        end
        local d = r.Position - root.Position
        if d.Magnitude < 0.1 or d.Unit:Dot(root.CFrame.LookVector) < 0.31 then
            continue
        end
        local screen, visible = cam:WorldToViewportPoint(r.Position)
        local distance = (Vector2.new(screen.X, screen.Y) - center).Magnitude
        if
            visible
            and distance < (id == "Restore" and linkedTarget == model and maxDistance or limit)
            and d.Magnitude <= (id == "Restore" and linkedTarget == model and 30 or id == "Web" and Moves.gardenRange or id == "Roller" and Moves.rollerAim or Moves.range[id] or Moves.aim[id])
            and not workspace:Raycast(root.Position, d, floorParams)
        then
            if id == "Restore" and linkedTarget == model then
                return r.Position
            end
            limit, best = distance, r.Position
        end
    end
    return best
end
local mode = "empty"
-- Keep only usable prompts on the phone. Both interactions are still validated on the server.
local prompts = {}
local function usable(fruit)
    return if fruit then mode == "idle" or mode == "off" else mode == "empty"
end
local function setMode(nextMode)
    mode = nextMode
    for prompt, fruit in prompts do
        prompt.Enabled = usable(fruit)
    end
end
task.spawn(function()
    local drops = workspace:WaitForChild("Achados")
    local function register(p)
        if p:IsA("ProximityPrompt") and p.Parent and p.Parent.Parent then
            local fruit = p.Parent.Parent.Name == "Rokakaka"
            prompts[p] = fruit
            p.Enabled = usable(fruit)
        end
    end
    drops.DescendantAdded:Connect(register)
    drops.DescendantRemoving:Connect(function(p)
        prompts[p] = nil
    end)
    for _, p in drops:GetDescendants() do
        register(p)
    end
end)
local hud, updateBar, cooldowns, hint, confirm, suspend, indicate = Hotbar.new(function(command)
    if mode == "carry" then
        if command == "toggle" or command == "punch" then
            remote:FireServer("use")
        end
        return
    end
    if mode == "empty" or mode == "awakening" then
        return
    end
    if
        (command == "punch" or command == "upper")
        and mode ~= "idle"
        and mode ~= "jab"
        and mode ~= "skill"
        and mode ~= "finish"
    then
        return
    end
    local point
    if command == "press" or command == "R" or command == "Y" or command == "T" or command == "G" then
        local cam = workspace.CurrentCamera
        if cam then
            local touch = UIS.TouchEnabled and UIS:GetLastInputType() == Enum.UserInputType.Touch
            local cursor = if touch or Lock.active then cam.ViewportSize * 0.5 else UIS:GetMouseLocation()
            local ray = cam:ViewportPointToRay(cursor.X, cursor.Y)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = { me.Character }
            local result = workspace:Raycast(ray.Origin, ray.Direction * 180, params)
            point = result and result.Position or ray.Origin + ray.Direction * 95
            local stand = live[me.Character]
            local m = stand and Moves.sets[stand.kind][command == "press" and "E" or command]
            if
                (touch or Lock.active)
                and m
                and (Moves.range[m.id] or Moves.aim[m.id] or m.id == "Web" or m.id == "Roller")
            then
                point = touchTarget(cam, m.id) or point
            end
        end
    end
    remote:FireServer(command, point)
    local char = me.Character
    local s = live[char]
    if
        s
        and mode == "idle"
        and not char:GetAttribute("Guard")
        and not char:GetAttribute("FrozenAt")
        and not char:GetAttribute("Downed")
        and not char:GetAttribute("Staggered")
        and not char:GetAttribute("Bound")
        and not char:GetAttribute("Disarmed")
        and (not char:GetAttribute("DashDirection") or char:GetAttribute("SideDash"))
    then
        local move = Moves.sets[s.kind][command == "press" and "E" or command]
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if root and hum and (command == "punch" or command == "upper" or move) then
            local p = Display.preview(
                s,
                command,
                workspace:GetServerTimeNow(),
                move,
                root.CFrame,
                point,
                hum.FloorMaterial == Enum.Material.Air,
                move and Moves.air[move.id]
            )
            if p then
                Locomotion.preview(char, p)
            end
        end
    end
end)
local askFruit = require(script.Parent:WaitForChild("FruitDialog"))(remote, Lock, suspend)
task.spawn(require(script.Parent:WaitForChild("WitnessDialog")), Lock, suspend)
local function clear(char)
    local s = live[char]
    if s then
        s.model:Destroy()
    end
    live[char] = nil
end
local function reset()
    linkedTarget = nil
    magnitude = 0
    setMode("empty")
    Ritual.ground(true)
    hud(mode)
end
me.CharacterRemoving:Connect(function(char)
    clear(char)
    Ritual.stop(char)
    reset()
end)
me.CharacterAdded:Connect(reset)
reset()
remote.OnClientEvent:Connect(function(action, char, a, b, c, d, kind, cast, variant)
    if action == "fruit" then
        askFruit(char, a, b, c)
        return
    end
    if action == "fx" then
        if char == "block" or char == "break" then
            local source = char == "break" and "Break" or b and "Parry" or "Guard"
            Locomotion.hit(a, char == "break", char == "break" and b or c, source)
            if live[a] then
                live[a].blockAt = workspace:GetServerTimeNow()
            end
        end
        if char == "block" and b and a == me.Character then
            hint("Defesa perfeita!")
        elseif char == "break" then
            if a == me.Character then
                hint("Sua guarda quebrou")
            elseif b == me.Character then
                hint("Guarda rompida!")
            end
        end
        if a == me.Character then
            if char == "link" then
                linkedTarget = c == "Shard" and b or nil
                indicate(c, d)
            elseif char == "unlink" then
                linkedTarget = nil
                indicate(nil)
            end
        end
        if char == "blink" and a == me.Character and kind and (Lock.active or UIS.TouchEnabled) then
            local cam = workspace.CurrentCamera
            if cam and cam.CameraType ~= Enum.CameraType.Scriptable then
                local old = cam.CFrame.LookVector
                local heading = Vector3.new(old.X, 0, old.Z)
                if heading.Magnitude > 0.001 then
                    local yaw = math.atan2(heading:Cross(kind).Y, heading:Dot(kind))
                    local turn = CFrame.Angles(0, yaw, 0)
                    local focus = c + Vector3.new(0, 1.4, 0)
                    local distance = math.clamp((cam.Focus.Position - cam.CFrame.Position).Magnitude, 6, 40)
                    local rotation = turn * cam.CFrame.Rotation
                    local wall = workspace:Raycast(focus, -rotation.LookVector * distance, floorParams)
                    if wall then
                        distance = math.max(0.5, wall.Distance - 0.35)
                    end
                    cam.Focus = CFrame.new(focus)
                    cam.CFrame = CFrame.new(focus - rotation.LookVector * distance) * rotation
                end
            end
        end
        if char == "wallOpen" and a == me.Character then
            hint(UIS.TouchEnabled and "Rebote • Soco" or "Rebote • M1", 0.48)
        end
        if char == "rise" and a == me.Character then
            hint(UIS.TouchEnabled and "Soco ↓" or "M1 ↓", 0.38)
        end
        if char == "wallKick" then
            Locomotion.kickOff(a, c)
        elseif char == "evade" then
            Locomotion.dodge(a)
        end
        Battle.event(char, a, b, c, d, kind)
        return
    end
    if action == "hint" and char == me.Character then
        hint(a)
        return
    end
    if action == "cd" then
        if char == me.Character then
            cooldowns[a] = b
        end
        return
    end
    if not char or not char.Parent then
        return
    end
    if action == "hit" then
        -- Hit packets end with attack ID, victim model and actual health lost.
        local victim, damage = kind, cast
        Locomotion.hit(victim, b, char, d)
        if char == me.Character and damage then
            confirm(victim, damage, b)
            if damage > 0 then
                Lock.contact(victim)
            end
        end
        local attacker = live[char]
        if
            attacker
            and (
                attacker.mode == "jab" and (d == "jab" or d == "Slam" or d == "Launch" or d == "Upper")
                or attacker.mode == "finish" and d == "finish"
                or attacker.cast and d == attacker.cast.id and b
            )
        then
            local at = workspace:GetServerTimeNow()
            local peak = attacker.cast and attacker.move.hit
                or attacker.mode == "finish" and Flow.finishHit
                or Flow.contact[attacker.combo]
            Display.impact(attacker, at, peak, b)
        end
        if workspace.CurrentCamera and (a - workspace.CurrentCamera.CFrame.Position).Magnitude < 150 then
            Battle.confirm(char, a, b, c, d, victim)
        end
        return
    end
    local s = live[char]
    if s and d <= s.seq then
        return
    end
    Locomotion.state(char, a, b, c, cast, variant, kind)
    Ritual.state(char, a, b, kind)
    if char == me.Character then
        setMode(a)
        hud(mode, kind, cast)
    end
    if a == "empty" and char == me.Character then
        Ritual.ground(true)
    end
    if a == "empty" or a == "off" or a == "carry" then
        clear(char)
        return
    end
    if not s then
        s = Display.new(char, kind, char:GetAttribute("LightArmor") == true)
        if not s then
            return
        end
        live[char] = s
    end
    Display.change(s, a, b, c, d, cast, cast and Moves.byId[cast.id])
    s.variant = variant
end)
Run:BindToRenderStep("StandDisplay", Enum.RenderPriority.Camera.Value + 1, function(dt)
    local now = workspace:GetServerTimeNow()
    local cam = workspace.CurrentCamera
    if not cam then
        return
    end
    Ritual.draw(now)
    Lock.update(cam, dt, mode, live[me.Character])
    updateBar(now)
    for char, s in live do
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not char.Parent or not root or not hum or hum.Health <= 0 then
            clear(char)
            if char == me.Character then
                reset()
            end
        elseif (cam.CFrame.Position - root.Position).Magnitude > 155 then
            s.model.Parent = nil
        else
            -- Distant rigs need fewer joint updates. Always use the server clock
            -- for contacts and draw the local player's Stand at render rate.
            local far = char ~= me.Character and (cam.CFrame.Position - root.Position).Magnitude > 52
            s.elapsed = (s.elapsed or 0) + dt
            if far and s.elapsed < 1 / 24 then
                continue
            end
            s.distant = far
            local light = char:GetAttribute("LightArmor") == true
            if s.light ~= light then
                local swap = Display.new(char, s.kind, light)
                Display.change(swap, s.mode, s.start, s.combo, s.seq, s.cast, s.move)
                swap.action, swap.variant = s.action, s.variant
                swap.pose, swap.offset, swap.base, swap.travel = s.pose, s.offset, s.base, s.travel
                swap.contact, swap.confirmed, swap.pause = s.contact, s.confirmed, s.pause
                if s.action then
                    s.action.folder.Parent = swap.model
                end
                swap.elapsed = s.elapsed
                s.model:Destroy()
                s = swap
                live[char] = s
            end
            local dash = char:GetAttribute("DashDirection")
            if
                dash
                and not s.dashing
                and not char:GetAttribute("SideDash")
                and dash:Dot(root.CFrame.LookVector) > 0.72
            then
                s.dashAt = now
            end
            s.dashing = dash
            s.velocity = root.CFrame:VectorToObjectSpace(root.AssemblyLinearVelocity)
            s.guarding = char:GetAttribute("Guard")
            s.down = hum.PlatformStand
            s.staggered = char:GetAttribute("Staggered")
            s.erased = char:GetAttribute("Erased")
            s.disarmed = char:GetAttribute("Disarmed")
            s.predicting = char:GetAttribute("Prediction")
            local frozen = char:GetAttribute("FrozenAt")
            if frozen and s.frozen == frozen and s.model.Parent then
                s.elapsed = 0
                continue
            end
            s.frozen = frozen
            -- Measure the local drop on the island, rooftops and sloping path.
            if
                s.variant == "Slam"
                or s.cast
                    and (s.cast.id == "Crusher" or s.cast.id == "Impale" or s.cast.id == "Slash" or s.cast.id == "Breaker")
                    and s.cast.air
            then
                local floor = workspace:Raycast(root.Position, Vector3.new(0, -11, 0), floorParams)
                s.airGap = floor and root.Position.Y - floor.Position.Y - 3 or 5.5
            end
            local shake = Display.draw(s, root, frozen or now, s.elapsed)
            if s.model.Parent then
                Battle.actor(s, root, frozen or now)
            end
            s.elapsed = 0
            if char == me.Character then
                magnitude = math.max(magnitude, shake)
            end
        end
    end
    Battle.render(live, now, dt, cam, mode)
    if magnitude > 0.001 then
        cam.CFrame *= CFrame.new(math.sin(now * 92) * magnitude, math.cos(now * 107) * magnitude * 0.7, 0) * CFrame.Angles(
            0,
            0,
            math.sin(now * 86) * magnitude * 0.042
        )
        magnitude *= math.exp(-dt * 21)
    end
end)
remote:FireServer("sync")
