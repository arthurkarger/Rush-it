local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Flow = require(game:GetService("ReplicatedStorage").Stands.Flow)
local Sculpt = require(script.Parent.Sculpt)
local FX = require(script.Parent.Effects)
local CF, A, V = CFrame.new, CFrame.Angles, Vector3.new
local me = Players.LocalPlayer
local relic = workspace:WaitForChild("StandArrow")
local pickup = relic:WaitForChild("Pickup")
local Ritual = {}
local floor = Sculpt.make("Arrow", "Relic", nil)
local lamp, dust = FX.relic(relic)
local cast = {}
local floorVisible = false
local function smooth(x)
    x = math.clamp(x, 0, 1)
    return x * x * (3 - 2 * x)
end
function Ritual.ground(show)
    floorVisible = show
    pickup.Enabled = show
    lamp.Enabled = show
    dust.Enabled = show
    if show then
        Sculpt.place(floor, relic.CFrame * A(-1.37, 0.26, 0.76), 1)
        floor.model.Parent = workspace
    else
        floor.model.Parent = nil
    end
end
local function restore(r)
    if not r.cam then
        return
    end
    local cam = r.cam
    r.fx:Destroy()
    cam.FieldOfView = r.fov
    cam.CFrame, cam.Focus = r.view, r.focus
    cam.CameraType = r.old
    r.cam = nil
end
function Ritual.stop(char)
    local r = cast[char]
    if not r then
        return
    end
    restore(r)
    if r.arrow then
        r.arrow.model:Destroy()
    end
    for _, joint in r.joints do
        if joint.Parent then
            joint.Transform = CF()
        end
    end
    cast[char] = nil
end
function Ritual.state(char, mode, stamp, kind)
    if char == me.Character then
        Ritual.ground(false)
    end
    if mode ~= "carry" and mode ~= "awakening" then
        Ritual.stop(char)
        return
    end
    local r = cast[char]
    if not r then
        r = { arrow = Sculpt.make(kind == "Whitesnake" and "DISC" or "Arrow", "Relic", nil), joints = {} }
        cast[char] = r
    end
    r.stamp, r.mode, r.kind = stamp, mode, kind
end
-- Apply offsets in torso space after the default avatar animation.
local function joint(r, char, name, rot)
    local j = r.joints[name] or char:FindFirstChild(name, true)
    if j and j:IsA("Motor6D") then
        r.joints[name] = j
        local b = j.C0.Rotation
        j.Transform = b:Inverse() * rot * b
    end
end
Run.PreSimulation:Connect(function()
    local now = workspace:GetServerTimeNow()
    for char, r in cast do
        local t = r.mode == "carry" and 0
            or math.max(0, ((char.GetAttribute and char:GetAttribute("FrozenAt")) or now) - r.stamp)
        local look = smooth(t / 0.46)
        local raise = smooth((t - 0.5) / 0.52)
        local relax = smooth((t - 1.42) / 0.55)
        local flick = smooth((t - 1.02) / 0.17)
        local k = 1 - relax
        joint(
            r,
            char,
            "Right Shoulder",
            A(
                (0.64 + 0.71 * look + 0.84 * raise - 0.91 * flick) * k,
                0,
                (0.16 - 0.47 * look + 0.39 * raise - 0.46 * flick) * k
            )
        )
        if r.mode == "awakening" then
            joint(r, char, "Neck", A((-0.31 * look + 0.65 * raise - 0.45 * flick) * k, -0.27 * look * k, 0))
            joint(r, char, "Left Shoulder", A(0.41 * look * k, 0, -0.33 * raise * k))
        end
    end
end)
local function camera(r, root, t)
    if not r.cam then
        local c = workspace.CurrentCamera
        r.cam, r.view, r.focus, r.old, r.fov = c, c.CFrame, c.Focus, c.CameraType, c.FieldOfView
        r.fx = Instance.new("ColorCorrectionEffect")
        r.fx.Name = "Awakening"
        r.fx.Parent = Lighting
        c.CameraType = Enum.CameraType.Scriptable
        local at = root:PointToObjectSpace(c.CFrame.Position)
        r.yaw = math.atan2(at.X, -at.Z)
        r.radius = math.max(5, V(at.X, 0, at.Z).Magnitude)
        r.height = at.Y
    end
    local cam = r.cam
    local reveal = smooth((t - 1.85) / 0.86)
    local weight = smooth(t / 0.61) * (1 - smooth((t - 3.96) / 0.68))
    local flash = math.exp(-math.abs(t - Flow.reveal) * 13)
    local dim = smooth((t - 0.62) / 0.95) * (1 - smooth((t - 2.3) / 1.28))
    local aspect = cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
    local radius = (6.3 + reveal * 4.1) * math.max(1, 0.88 / math.max(0.42, aspect))
    local theta = r.yaw * (1 - weight) + (0.85 - 0.72 * reveal) * weight
    radius = radius * weight + r.radius * (1 - weight)
    local target = root * V(0.66 + reveal * 0.48, 1.04 - reveal * 0.64, 0)
    local eye = root
        * V(
            math.sin(theta) * radius,
            math.max(-1.8, r.height * (1 - weight) + weight * (1.96 - 1.65 * reveal)),
            -math.cos(theta) * radius
        )
    local focus = r.focus.Position:Lerp(target, weight)
    cam.CFrame = CFrame.lookAt(eye, focus) * A(0.018 * flash, 0, 0.026 * flash)
    cam.Focus = CF(focus)
    cam.FieldOfView = r.fov * (1 - weight) + (49 + reveal * 6 + flash * 8) * weight
    r.fx.Brightness = -0.24 * dim + 0.54 * flash
    r.fx.Contrast = 0.17 * dim
    r.fx.Saturation = -0.27 * dim
end
function Ritual.draw(now)
    if floorVisible then
        lamp.Brightness = 1.55 + 0.64 * math.sin(now * 4)
    end
    for char, r in cast do
        local root = char:FindFirstChild("HumanoidRootPart")
        local arm = char:FindFirstChild("Right Arm") or char:FindFirstChild("RightHand")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not char.Parent or not hum or hum.Health <= 0 then
            Ritual.stop(char)
            continue
        end
        local t = r.mode == "carry" and 0
            or math.max(0, ((char.GetAttribute and char:GetAttribute("FrozenAt")) or now) - r.stamp)
        if r.arrow then
            if t > 1.31 then
                r.arrow.model:Destroy()
                r.arrow = nil
            elseif arm then
                local hand = arm.CFrame * V(0, -arm.Size.Y * 0.4, 0)
                local cf = CF(hand)
                    * root.CFrame.Rotation
                    * A(0.2, 0.23, 0.44 - smooth((t - 0.42) / 0.56) * 0.83)
                if r.kind == "Whitesnake" then
                    local insert = smooth((t - 0.34) / 0.84)
                    local slot = root.CFrame * V(0, 1.61, -1.25 + insert * 1.22)
                    cf = CF(hand:Lerp(slot, insert) + V(0, math.sin(insert * math.pi) * 0.51, 0))
                        * root.CFrame.Rotation
                        * A(0.94 * (1 - insert), t * 10, 0)
                end
                Sculpt.place(r.arrow, cf, 1 - smooth((t - 1.08) / 0.23))
                r.arrow.model.Parent = workspace
            end
        end
        if r.mode == "awakening" then
            if t >= 1.16 and t < Flow.reveal and not r.gather then
                r.gather = true
                FX.gather(root.CFrame * CF(0, 0.48, 0))
            end
            if t >= Flow.reveal and not r.burst then
                r.burst = true
                if t < Flow.reveal + 0.36 then
                    FX.burst(root.CFrame * CF(0.63, 0.46, 0), r.kind)
                end
            end
            if char == me.Character then
                if t < Flow.duration then
                    camera(r, root.CFrame, t)
                else
                    restore(r)
                end
            end
        end
    end
end
return Ritual
