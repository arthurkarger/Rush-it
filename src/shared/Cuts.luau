-- The city blocks and paint are orthogonal. Clip their oriented boxes in
-- part space so collision and the locally drawn facade lose the same volume.
local V, CF = Vector3.new, CFrame.new
local Cuts = {}
local function trim(out, a, b)
    local size = b - a
    if math.min(size.X, size.Y, size.Z) > 0.012 then
        table.insert(out, { a, b })
    end
end
local function subtract(boxes, lo, hi)
    local out = {}
    for _, pair in boxes do
        local a, b = pair[1], pair[2]
        local l, h = a:Max(lo), b:Min(hi)
        if l.X >= h.X or l.Y >= h.Y or l.Z >= h.Z then
            table.insert(out, pair)
            continue
        end
        -- Full horizontal slabs above and below, then four strips on the rim.
        trim(out, a, V(b.X, l.Y, b.Z))
        trim(out, V(a.X, h.Y, a.Z), b)
        trim(out, V(a.X, l.Y, a.Z), V(l.X, h.Y, b.Z))
        trim(out, V(h.X, l.Y, a.Z), V(b.X, h.Y, b.Z))
        trim(out, V(l.X, l.Y, a.Z), V(h.X, h.Y, l.Z))
        trim(out, V(l.X, l.Y, h.Z), V(h.X, h.Y, b.Z))
    end
    return out
end

function Cuts.pieces(source, openings)
    local extent = source.Size * 0.5
    local boxes = { { -extent, extent } }
    local touched = false
    for _, cut in openings do
        local cf = source.CFrame:ToObjectSpace(cut.CFrame)
        local size = cut.Size
        local function remove(x, z)
            local half = (cf.XVector:Abs() * x + cf.YVector:Abs() * size.Y + cf.ZVector:Abs() * z) * 0.5
            local p = cf.Position
            local d = extent + half - p:Abs()
            if math.min(d.X, d.Y, d.Z) > 0.001 then
                touched = true
                boxes = subtract(boxes, p - half, p + half)
            end
        end
        if cut.Name == "Pit" then
            remove(size.X, size.Z * 0.56)
            remove(size.X * 0.56, size.Z)
        else
            remove(size.X, size.Z)
        end
    end
    if not touched then
        return
    end
    if source.Shape ~= Enum.PartType.Block then
        return {}
    end
    local parts = {}
    for _, pair in boxes do
        local p = source:Clone()
        p.Size = pair[2] - pair[1]
        p.CFrame = source.CFrame * CF((pair[1] + pair[2]) * 0.5)
        table.insert(parts, p)
    end
    return parts
end

-- Server markers live as long as the opening, including for late joiners.
-- Only dispensable ground-floor trim is eligible. Never clip a route or sign.
local trimNames = {
    ["Rodapé"] = true,
    Vitrine = true,
    Vidro = true,
    Bandeira = true,
    Porta = true,
    ["Maçaneta"] = true,
    ["Portão"] = true,
    Persiana = true,
    Ripa = true,
}
local paintNames =
    { Piso = true, Junta = true, Guia = true, Treino = true, Linha = true, Eixo = true, Faixa = true, Pare = true }
function Cuts.watch(scenery, folder)
    local candidates, changes = {}, {}
    for _, p in scenery:GetDescendants() do
        if
            p:IsA("BasePart")
            and p.CFrame.Position.Y < 9.5
            and (
                trimNames[p.Name]
                or paintNames[p.Name] and (p.Parent.Name == "Avenidas" or p.Parent.Name == "Pátio de treino")
            )
        then
            table.insert(candidates, p)
        end
    end
    local function update(marker)
        local active = folder:GetChildren()
        for _, p in candidates do
            local delta = (p.CFrame.Position - marker.CFrame.Position):Abs()
            if delta.X > p.Size.Magnitude * 0.5 + 10 or delta.Z > p.Size.Magnitude * 0.5 + 10 then
                continue
            end
            local pieces = Cuts.pieces(p, active)
            if changes[p] then
                for _, v in changes[p] do
                    v:Destroy()
                end
                changes[p] = nil
                p.LocalTransparencyModifier = 0
            end
            if pieces then
                changes[p] = pieces
                p.LocalTransparencyModifier = 1
                for _, piece in pieces do
                    piece.LocalTransparencyModifier = 0
                    piece.Parent = p.Parent
                end
            end
        end
    end
    folder.ChildAdded:Connect(update)
    folder.ChildRemoved:Connect(update)
    for _, cut in folder:GetChildren() do
        update(cut)
    end
end
return Cuts
