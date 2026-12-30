local models = {"Geometry","PistolGeometry","KnifeGeometry","AKGeometry","AWPGeometry","KarambitGeometry"}
local V=Vector3.new
local CF, angles = CFrame.new,CFrame.Angles
return function(world,slot)
    local geometry=require(script.Parent:WaitForChild(models[slot]))
    local groups = {}
    for _,d in geometry do
        if not groups[d[1]] then
            local model=Instance.new("Model")
            model.Name=d[1]
            model.WorldPivot=CF()
            model.Parent=world
            groups[d[1]]=model
        end
        local p=Instance.new(if d[2]=="W" then "WedgePart" else "Part")
        p.Anchored=true
        p.CanQuery=false
        p.CanTouch=false
        p.CanCollide=false
        p.Material=Enum.Material[d[3]]
        p.Color=Color3.fromHex(string.format("%06x",d[4]))
        if d[2]=="C" then p.Shape=Enum.PartType.Cylinder end
        p.Size=Vector3.new(d[5],d[6],d[7])
        p.CFrame=CF(table.unpack(d,8,19))
        p.Parent=groups[d[1]]
    end
    return groups
end
