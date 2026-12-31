-- The default renderer needs no Roblox asset IDs, uploads or feature switches.
-- Mesh-enabled clients can collapse each sculpt into a single draw object.
local AssetService = game:GetService("AssetService")
local Sculpt = require(script.Parent.Sculpt)
local Geometry = {}
local V, CF = Vector3.new, CFrame.new

function Geometry.part(parent, name, color, kind)
    local p = Instance.new(kind or "Part")
    p.Name = name
    p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true,false,false,false,false
    p.Material, p.Color, p.Size = Enum.Material.Neon, color, V(.05,.05,.05)
    p.Parent = parent
    return p
end

function Geometry.triangle(parent, a,b,c, color, solid)
    local ab, ac, bc = b-a, c-a, c-b
    if ab.Magnitude > math.max(ac.Magnitude,bc.Magnitude) then
        c,a = a,c
    elseif ac.Magnitude > bc.Magnitude then
        a,b = b,a
    end
    ab,ac,bc = b-a,c-a,c-b
    local normal = ac:Cross(ab)
    if normal.Magnitude < 1e-6 then return end
    local x,z = normal.Unit,bc.Unit
    local y = z:Cross(x)
    local h = math.abs(ab:Dot(y))
    local function half(pt, sign)
        local len = math.abs((pt-a):Dot(z))
        if len < .0001 then return end
        local w = Geometry.part(nil,"Facet",color,"WedgePart")
        if solid then w.Material = Enum.Material.SmoothPlastic end
        w.Size = V(.006, h, len)
        w.CFrame = CFrame.fromMatrix((a+pt)*.5,x*sign,y,z*sign)
        w.Parent = parent
    end
    half(b,1)
    half(c,-1)
end

local function mesh(data, palette, points)
    local object = assert(AssetService:CreateEditableMesh())
    local ids, colors = {}, {}
    for i,v in points do ids[i] = object:AddVertex(v) end
    for i,c in palette do colors[i] = object:AddColor(c,1) end
    for _,f in data.f do
        local a,b,c = ids[f[1]],ids[f[2]],ids[f[3]]
        local color = colors[f[4]]
        for _,face in {object:AddTriangle(a,b,c),object:AddTriangle(a,c,b)} do
            object:SetFaceColors(face,{color,color,color})
        end
    end
    local part = AssetService:CreateMeshPartAsync(Content.fromObject(object))
    part.Anchored,part.CanCollide,part.CanTouch,part.CastShadow = true,false,false,false
    part.CanQuery = false
    part.Material = Enum.Material.Neon
    part.Color = Color3.new(1,1,1)
    part.CFrame = CF(object:GetCenter())
    part.Size = object:GetSize()
    return part,object
end
local templates, held = {}, {}
local function prepare(key)
    local data = Sculpt[key]
    local palette, points = {}, {}
    for i,c in data.colors do palette[i] = Color3.fromHex(string.format("%06x",c)) end
    for i,v in data.v do points[i] = V(table.unpack(v)) end
    local model = Instance.new("Model")
    model.Name = key
    local ok, part, obj = pcall(mesh,data,palette,points)
    if ok then
        part.Parent = model
        held[key] = obj
    else
        for i,f in data.f do
            Geometry.triangle(model,points[f[1]],points[f[2]],points[f[3]],palette[f[4]],key=="Tide" and (f[4]==1 or f[4]==6))
            if i%32==0 then task.wait() end
        end
    end
    model.WorldPivot = CF()
    templates[key] = model
end
for key in Sculpt do task.spawn(prepare,key) end

function Geometry.obtain(key)
    if not templates[key] then return nil end
    return templates[key]:Clone()
end
return Geometry
