-- The server owns only the collision panels. Shards, dust and cracks stay local.
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local Breakables = {}
Breakables.__index = Breakables

function Breakables.new(world, fx)
    local folder = Instance.new("Folder")
    folder.Name = "PracticeWalls"
    folder.Parent = world
    local self = setmetatable({ folder = folder, fx = fx, missing = {}, sections = {} }, Breakables)
    for lane = -1, 1 do
        for col = -2, 2 do
            local section = {}
            for row = 1, 4 do
                local brick = Instance.new("Part")
                brick.Name = "Slab"
                brick.Size = V(2.21, 1.97, 1.25)
                brick.CFrame = CF(lane * 15 + col * 2.25, row * 2 - 1, -31)
                brick.Color = if row == 4
                    then rgb(179, 188, 206)
                    elseif row == 1 then rgb(70, 76, 96)
                    elseif (col + row) % 2 == 0 then rgb(124, 133, 156)
                    else rgb(113, 122, 144)
                brick.Material = Enum.Material.Concrete
                brick.Anchored, brick.CanTouch = true, false
                brick.Parent = folder
                section[row] = brick
                self.sections[brick] = section
            end
        end
    end
    return self
end

function Breakables:breakAt(hit, t)
    if not hit or not self.sections[hit.Instance] then
        return false
    end
    local center, count = hit.Position, 0
    for brick, section in self.sections do
        -- Remove whole columns to avoid unsupported floating blocks.
        if
            brick == section[1]
            and math.abs(brick.CFrame.Position.X - center.X) < 3.55
            and not self.missing[brick]
        then
            self.missing[brick] = t + 9
            for _, part in section do
                part.CanCollide, part.CanQuery, part.Transparency = false, false, 1
            end
            count += 1
        end
    end
    if count > 0 then
        self.fx("shatter", center, hit.Normal)
    end
    return count > 0
end

-- Only the empty columns of the training walls can be reassembled.
function Breakables:aim(origin, dir)
    local target, rank = nil, math.huge
    for brick in self.missing do
        local p = brick.CFrame.Position + V(0, 2, 0)
        local delta = p - origin
        local along = delta:Dot(dir)
        local offset = (delta - dir * along).Magnitude
        if along > 0 and delta.Magnitude < 24 and offset < 4 and offset < rank then
            target, rank = p, offset
        end
    end
    return target
end
function Breakables:restore(pos, t, people)
    local nearby = {}
    for brick in self.missing do
        if (brick.CFrame.Position - pos).Magnitude <= 4.5 then
            self.missing[brick] = t
            table.insert(nearby, brick)
        end
    end
    self:repair(t, people)
    for _, brick in nearby do
        if not self.missing[brick] then
            self.fx("rebuild", pos)
            return true
        end
    end
    return false
end
function Breakables:repair(t, people)
    for brick, due in self.missing do
        if t < due then
            continue
        end
        local clear = true
        for _, actor in people do
            local d = actor.root.Position - brick.CFrame.Position
            if math.abs(d.X) < 3.2 and math.abs(d.Z) < 2.8 and d.Y < 11 then
                clear = false
                break
            end
        end
        if clear then
            for _, part in self.sections[brick] do
                part.Transparency, part.CanQuery, part.CanCollide = 0, true, true
            end
            self.missing[brick] = nil
        else
            self.missing[brick] = t + 0.5
        end
    end
end
return Breakables
