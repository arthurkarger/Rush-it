local Paths={}
local sin,cos,pi=math.sin,math.cos,math.pi

-- Make a broad S first, facing back towards the viewer, then bank into a double helix.
-- Each segment samples the same curve at an earlier time, including through release.
function Paths.dragon(t,side,reach,charge,travel)
    local function knot(x,y,z) return Vector3.new(x*side,y,-z) end
    if t<=charge then
        local u=math.clamp(t/charge,0,1)
        local a,b,c,d=knot(3.4,-4,2),knot(7.6,2,14),knot(8.4,6.6,9.5),knot(5.1,4.6,5)
        if u<.74 then
            u/=.74
        else
            u=(u-.74)/.26
            a,b,c,d=d,knot(3.94,3.9,3.42),knot(4.22,4.4-side*.34,4.35),knot(5,4.8,6)
        end
        local s=1-u
        return a*s^3+b*(3*u*s*s)+c*(3*u*u*s)+d*u^3+knot(1,1,1)*math.min(t,0)*5
    end
    local u=math.clamp((t-charge)/travel,0,1)
    local theta=u*pi*2.32
    local k=(1-u^3)
    local x=(5*cos(theta)+1.85*sin(theta))*k
    local h=4.8+2.9*sin(u*pi)+side*3.2*sin(theta)*k
    local z=6+(reach-6)*u^1.23
    return knot(x,h*(1-u^4)-1.25*u^4,z)
end
return Paths
