-- The server selects the travel distance and holds the same short cast lock as the hotbar.
local Casts = {
    {charge=.57, travel=.24, reach=30, lock=1.20},
    {charge=.55, travel=.58, reach=56, lock=1.45},
    {charge=1.28, travel=1.12, reach=62, lock=2.67},
}
function Casts.valid(index)
    return type(index)=="number" and (index==1 or index==2 or index==3)
end
function Casts.distance(x,z,dx,dz,reach)
    local function edge(p,d)
        if math.abs(d)<1e-6 then return math.huge end
        return (math.sign(d)*506-p)/d
    end
    return math.max(0,math.min(reach,edge(x,dx),edge(z,dz)))
end
return Casts
