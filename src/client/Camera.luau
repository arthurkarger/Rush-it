-- Native orbit and zoom retain pinch, touch drag and Roblox's PopperCam.

local camera = {}
local V = Vector3.new
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
function camera.update(dt, root, state)
	local c = workspace.CurrentCamera
	local factor = 1 - math.exp(-7 * dt)
	local h = root.Parent:FindFirstChildOfClass("Humanoid")
	if not h then
		return
	end
	local fishing = state.rod and state.phase ~= "Ready"
	local aim = state.cast and fishing and state.phase ~= "Charge"
	h.CameraOffset =
		h.CameraOffset:Lerp(V(if state.rod then 1.34 else 0.47, if fishing then 1.15 else 0.42, 0), factor)
	c.FieldOfView += ((if fishing then 58 elseif h.WalkSpeed > 16 then 73 else 67) - c.FieldOfView) * factor
	if aim and (state.phase == "Flight" or state.phase == "Wait" and state.age < 0.85) then
		local target = (state.cast + V(0, 2.5, 0) - c.CFrame.Position).Unit
		if c.CFrame.LookVector:Dot(target) > 0.25 then
			c.CFrame =
				c.CFrame:Lerp(CFrame.lookAt(c.CFrame.Position, c.CFrame.Position + target), factor * 0.34)
		end
	end
	local focus = root.Position + V(0, 1.56, 0)
	params.FilterDescendantsInstances = { root.Parent }
	params.IgnoreWater = true
	params.RespectCanCollide = true
	local hit = workspace:Spherecast(focus, 0.34, c.CFrame.Position - focus, params)
	if hit then
		c.CFrame = c.CFrame.Rotation + (
				focus + (c.CFrame.Position - focus).Unit * math.max(0.4, hit.Distance - 0.13)
			)
	end
end
return camera
