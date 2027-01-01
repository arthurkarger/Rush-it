-- The server owns only the collision panels. Shards, dust and cracks stay local.
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local Breakables = {}
Breakables.__index = Breakables

function Breakables.new(world, fx, base, cuts)
    local folder = Instance.new("Folder")
    folder.Name = "PracticeWalls"
    folder.Parent = world
    local self = setmetatable({ folder = folder, fx = fx, missing = {}, sections = {} }, Breakables)
    self.cuts, self.base, self.holes, self.patches = cuts, base, {}, {}
    if base then
        self.damage = Instance.new("Folder")
        self.damage.Name = "Damage"
        self.damage.Parent = folder
    end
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

-- Only change impacted solids. A single building can have one open bay,
-- and the original ground slab always retains an unbroken bottom.
function Breakables:refresh(source)
    local openings = {}
    for cut, info in self.holes do
        if info.source == source then
            table.insert(openings, cut)
        end
    end
    local old = self.patches[source]
    if #openings == 0 then
        source.Transparency = 0
        source.CanQuery = true
        source.CanCollide = true
        self.patches[source] = nil
    else
        local parts = self.cuts.pieces(source, openings)
        for _, p in parts do
            p.Name = source == self.base and "Asphalt" or "Lintel"
            p.Transparency = 0
            p.CanQuery = true
            p.CanCollide = true
            p.Parent = self.folder
        end
        self.patches[source] = parts
        source.CanCollide = false
        source.CanQuery = false
        source.Transparency = 1
    end
    if old then
        for _, p in old do
            p:Destroy()
        end
    end
end
function Breakables:open(source, frame, size, focus, t)
    local cut = Instance.new("Part")
    cut.Name = source == self.base and "Pit" or "Breach"
    cut.Size, cut.CFrame, cut.Transparency = size, frame, 1
    cut.Anchored = true
    cut.CanCollide = false
    cut.CanQuery = false
    cut.CanTouch = false
    cut.CastShadow = false
    self.holes[cut] = { source = source, at = focus, due = t + (source == self.base and 8 or 13) }
    self:refresh(source)
    cut.Parent = self.damage
end

function Breakables:dent(hit, t, heavy)
    if not self.base or not hit or not hit.Instance or hit.Normal.Y < 0.98 then
        return false
    end
    if
        hit.Instance ~= self.base
        and not (hit.Instance.Parent == self.folder and hit.Instance.Name == "Asphalt")
    then
        return false
    end
    local p = hit.Position
    if
        math.abs(p.Y) > 0.1
        or math.max(math.abs(p.X), math.abs(p.Z)) > 147
        or (p - V(1, 0, -6)).Magnitude < 7
    then
        return false
    end
    local count = 0
    local size = heavy and 10 or 7
    for cut, info in self.holes do
        if info.source == self.base then
            if (info.at - p).Magnitude < (size + cut.Size.X) * 0.5 + 1 then
                return false
            end
            count += 1
        end
    end
    if count >= 6 then
        return false
    end
    self:open(self.base, CF(p - V(0, 0.2, 0)), V(size, 1.1, size), p, t)
    return true
end
function Breakables:breach(hit, t)
    local part = hit.Instance
    if
        not self.base
        or not part
        or part.Name ~= "Edifício"
        or self.patches[part]
        or math.abs(hit.Normal.Y) > 0.03
    then
        return false
    end
    local base = part.CFrame * CF(0, -part.Size.Y * 0.5, 0)
    local n = base:VectorToObjectSpace(hit.Normal)
    local alongX = math.abs(n.X) > 0.9
    local width = alongX and part.Size.Z or part.Size.X
    local depth = alongX and part.Size.X or part.Size.Z
    local face = CFrame.lookAt(base.Position, base.Position + hit.Normal) * CF(0, 0, -depth / 2)
    local point = face:PointToObjectSpace(hit.Position)
    if point.Y < 0 or point.Y > 8.85 or math.abs(point.X) > width / 2 - 1.4 then
        return false
    end
    local mid = math.clamp(point.X, -width / 2 + 7, width / 2 - 7)
    local frame = face * CF(mid, 4.48, 2.85)
    self:open(part, frame, V(12, 9, 8.7), face * V(mid, 3, 0), t)
    self.fx("shatter", hit.Position, hit.Normal, part.Color)
    return true
end

function Breakables:breakAt(hit, t)
    if not hit then
        return false
    end
    if not self.sections[hit.Instance] then
        return self:breach(hit, t)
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

-- Restoring a missing section is an aimed action, even in the street.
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
    for _, info in self.holes do
        local delta = info.at - origin
        local along = delta:Dot(dir)
        local offset = (delta - dir * along).Magnitude
        if along > 0 and delta.Magnitude < 24 and offset < 5 and offset < rank then
            target, rank = info.at, offset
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
    for cut, info in self.holes do
        if (info.at - pos).Magnitude < 4.5 then
            info.due = t
            table.insert(nearby, cut)
        end
    end
    self:repair(t, people)
    for _, brick in nearby do
        if not self.missing[brick] and not self.holes[brick] then
            self.fx("rebuild", pos)
            return true
        end
    end
    return false
end
function Breakables:repair(t, people)
    local dirty = {}
    for cut, info in self.holes do
        if t < info.due then
            continue
        end
        local clear = true
        local trainers = {}
        for _, a in people do
            local d = cut.CFrame:PointToObjectSpace(a.root.Position):Abs()
            local h = cut.Size * 0.5
            if d.X < h.X + 1.7 and d.Z < h.Z + 1.7 and d.Y < h.Y + 2.8 then
                -- An idle training target at its home pad never walks away.
                -- Set its feet on the new surface only if nobody else is inside.
                if
                    info.source == self.base
                    and a.role
                    and not a.down
                    and not a.stun
                    and not a.root.Anchored
                    and a.root.Position.Y > 1.9
                then
                    table.insert(trainers, a.root)
                else
                    clear = false
                    break
                end
            end
        end
        if clear then
            for _, root in trainers do
                root.CFrame += V(0, math.max(0, 3.04 - root.Position.Y), 0)
            end
            self.holes[cut] = nil
            dirty[info.source] = true
            cut:Destroy()
        else
            info.due = t + 0.5
        end
    end
    for source in dirty do
        self:refresh(source)
    end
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
