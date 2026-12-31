-- Vector artwork in a 100x100 design grid. Each layer is a closed, concave path.
-- Drawn locally in an unlit viewport, with no dependency on moderated image IDs.
local Geometry=require(script.Parent.Geometry)
local drawings={
    {
        {"1142BD", 14,58,47,18,42,39,82,6,67,33,97,26,66,55,79,57,30,91,44,68,13,77,34,54},
        {"00BBFF", 1,44,28,51,21,44,43,47,35,57,23,55,27,59},
        {"91FFFF", 9,47,32,53,28,49,42,49,35,54},
        {"32DDFF", 61,43,86,33,81,41,100,35,74,47,79,39,65,49},
        {"00DAFF", 72,4,24,52,43,52,22,86,76,39,54,39},
        {"FAFFFF", 68,10,32,49,49,49,29,78,69,43,49,43},
        {"72EEFF", 49,14,40,29,39,23,19,41,37,17,38,23},
        {"47E4FF", 54,65,73,51,69,60,88,51,58,73,65,62},
        {"FFFFFF", 25,27,27,21,29,27,34,29,29,30,27,35,26,30,21,29},
    },
    {
        {"E83908", 17,57,14,38,25,45,31,37,35,25,31,12,47,18,54,27,56,15,52,4,74,22,76,42,86,33,85,55,76,69,61,77,37,76,24,68},
        {"FF7806", 23,58,21,46,31,54,32,43,40,36,41,23,54,36,63,29,62,16,71,32,68,52,79,46,75,61,63,73,44,76,32,71},
        {"FFD22A", 30,63,39,51,46,45,48,33,60,44,63,56,71,51,68,65,60,73,47,76,36,71},
        {"FFFFBF", 40,71,39,63,48,54,51,45,58,56,58,63,62,61,60,71,53,76,46,76},
        {"FFAC12", 11,19,22,29,21,37,14,32},
        {"FFE676", 80,10,85,19,80,26,78,18},
        {"FFFFBE", 88,49,94,41,92,53,88,57},
        {"FF5307", 45,5,49,14,44,10},
    },
    {
        {"0767BC", 19,79,9,64,13,46,20,57,21,42,48,37,39,30,52,29,63,20,89,17,73,29,97,28,81,39,96,44,88,57,78,69,84,80,61,74,52,65,47,52,34,56,19,52,21,64,37,59,30,73},
        {"02DCED", 14,61,15,44,33,39,46,27,41,21,60,24,85,10,75,25,62,31,85,28,67,42,88,39,75,53,88,51,76,66,76,75,57,66,52,52,36,52,21,49},
        {"133761", 22,48,36,43,44,34,68,29,56,43,42,47,36,54},
        {"B9FFFF", 42,38,63,32,52,40,46,41},
        {"E5FFFF", 20,48,25,49,23,58},
        {"DDFFFF", 29,50,35,51,32,57},
        {"1187BC", 54,47,74,38,64,50,79,46,66,57,71,66,59,57},
        {"73FFFF", 34,39,43,28,29,11,52,24,52,19,75,5,63,20,91,14,60,29,44,31},
        {"FFFFFF", 16,44,28,40,21,46},
        {"B2FFFF", 11,64,20,66,36,58,28,71,35,69,24,77,17,75},
        {"D9FFFF", 17,48,8,47,3,39,7,31,6,40,11,45,27,47},
    },
}
local function cross(a,b,c) return (b-a):Cross(c-a).Z end
local function polygon(parent,layer,row)
    local pts={}
    for i=2,#row,2 do table.insert(pts,Vector3.new(row[i]-50,50-row[i+1],layer*.04)) end
    local area=0
    for i,v in pts do area+=v:Cross(pts[i%#pts+1]).Z end
    local sign=math.sign(area)
    while #pts>=3 do
        local clipped=false
        for i,b in pts do
            local a,c=pts[(i-2)%#pts+1],pts[i%#pts+1]
            if cross(a,b,c)*sign<=0 then continue end
            local ear=true
            for _,p in pts do
                if p~=a and p~=b and p~=c and cross(a,b,p)*sign>=0 and cross(b,c,p)*sign>=0 and cross(c,a,p)*sign>=0 then
                    ear=false
                    break
                end
            end
            if ear then
                Geometry.triangle(parent,a,b,c,Color3.fromHex(row[1]),true)
                table.remove(pts,i)
                clipped=true
                break
            end
        end
        if not clipped then break end
    end
end

return function(button,index)
    local v=Instance.new("ViewportFrame")
    v.Name="Illustration"
    v.BackgroundTransparency=1
    v.Size=UDim2.fromScale(.96,.96)
    v.Position=UDim2.fromScale(.02,.01)
    v.Ambient=Color3.new(1,1,1)
    v.LightColor=Color3.new()
    local camera=Instance.new("Camera")
    camera.FieldOfView=10
    camera.CFrame=CFrame.new(0,0,50/math.tan(math.rad(5)))
    camera.Parent=v
    v.CurrentCamera=camera
    for j,row in drawings[index] do polygon(v,j,row) end
    v.Parent=button
end
