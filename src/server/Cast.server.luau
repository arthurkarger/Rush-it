local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local remote = Storage:WaitForChild("Cast")
local Casts = require(Storage.Jutsu.Casts)
local nextCast = {}
Players.PlayerRemoving:Connect(function(player) nextCast[player]=nil end)

remote.OnServerEvent:Connect(function(player,index,look)
    if not Casts.valid(index) or typeof(look)~="Vector3" then return end
    local direction = Vector3.new(look.X,0,look.Z)
    if not (direction.Magnitude>.01 and direction.Magnitude<1.1) then return end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local now = workspace:GetServerTimeNow()
    if not (hum and root and hum.Health>0) or now<(nextCast[player] or 0) then return end
    local spec = Casts[index]
    local pos = root.Position
    direction = direction.Unit
    local reach = Casts.distance(pos.X,pos.Z,direction.X,direction.Z,spec.reach)
    if reach<4 then return end
    nextCast[player]=now+spec.lock
    local oldWalk,oldRotate,oldJump = hum.WalkSpeed,hum.AutoRotate,hum:GetStateEnabled(Enum.HumanoidStateType.Jumping)
    hum.WalkSpeed,hum.AutoRotate = 0,false
    hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,false)
    -- Keep the dash in one physics simulation for its whole duration.
    local owned = index==1 and root:CanSetNetworkOwnership()
    if owned then root:SetNetworkOwner(nil) end
    local cf = CFrame.lookAt(pos,pos+direction)
    root.CFrame = cf
    remote:FireAllClients(char,index,cf,reach,now)
    if index==1 then
        task.wait(spec.charge)
        if root.Parent and hum.Health>0 then
            local attach = Instance.new("Attachment")
            attach.Parent = root
            local motor = Instance.new("LinearVelocity")
            motor.Attachment0 = attach
            motor.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
            motor.PrimaryTangentAxis = Vector3.xAxis
            motor.SecondaryTangentAxis = Vector3.zAxis
            motor.PlaneVelocity = Vector2.new(direction.X,direction.Z)*(reach/spec.travel)
            motor.ForceLimitsEnabled = false
            motor.Parent = root
            task.wait(spec.travel)
            motor:Destroy()
            attach:Destroy()
            if root.Parent then
                root.AssemblyLinearVelocity = Vector3.zero
                root.CFrame = cf + direction*reach
            end
        end
    else
        task.wait(spec.charge)
    end
    if owned and root.Parent and root:CanSetNetworkOwnership() then root:SetNetworkOwnershipAuto() end
    if hum.Parent then
        hum.AutoRotate,hum.WalkSpeed = oldRotate,oldWalk
        hum:SetStateEnabled(Enum.HumanoidStateType.Jumping,oldJump)
    end
end)
