-- Execute the real client draw loops using Roblox datatypes and a headless
-- instance sink. This checks math, budgets, fallback geometry and cleanup,
-- not GPU output or Roblox physics.
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local casts=require("../src/shared/Casts")
local V,CF=rb.Vector3.new,rb.CFrame.new
assert(not casts.valid(0) and not casts.valid(0/0) and not casts.valid("1"))
assert(casts.distance(500,0,1,0,30)==6 and casts.distance(-505,4,-1,0,60)==1)
assert(casts.distance(0,0,0,-1,62)==62)
local live,stats={},{}
local function check(v)
    if typeof(v)=="Vector3" then assert(v.Magnitude<1e5,"invalid vector")
    elseif typeof(v)=="CFrame" then assert(v.Position.Magnitude<1e5 and v.LookVector.Magnitude>.95,"invalid frame "..tostring(v))
    elseif type(v)=="number" then assert(math.abs(v)<1e6,"invalid number") end
end
local function instance(kind)
    local data={ClassName=kind,scale=1}
    local obj=setmetatable({},{
        __newindex=function(_,k,v) check(v) data[k]=v end,
        __index=data,
    })
    stats[kind]=(stats[kind] or 0)+1
    function data:Emit(n) assert(n>0) end
    function data:GetScale() return data.scale end
    function data:ScaleTo(n) data.scale=n end
    function data:Clone() return instance(kind) end
    function data:Destroy() live[obj]=nil end
    function data:PivotTo(cf) check(cf) live[obj]=true end
    return obj
end
local svc={}
function svc:AddItem() end
function svc:GetService() return svc end
local loaded={}
local function loadModule(key)
    if loaded[key] then return loaded[key] end
    local env=table.clone(rb)
    env.Instance={new=instance}
    env.require=loadModule
    env.game=svc
    env.workspace={}
    env.task={spawn=function(fn,...) fn(...) end,wait=function() end}
    env.script={Parent=setmetatable({},{__index=function(_,name) return name end})}
    env.Random={new=function()
        return {NextUnitVector=function() return V(1,2,-1).Unit end,NextNumber=function(_,a,b) return (a+b)*.5 end}
    end}
    local code=fs.readFile("src/client/"..key..".luau")
    loaded[key]=luau.load(code,{environment=env,debugName=key})()
    return loaded[key]
end
local draw=loadModule("Glyphs")
assert(stats.WedgePart>300,"missing Blender fallback faces")
for i=1,3 do
    local before=stats.WedgePart
    draw({},i)
    assert(stats.WedgePart-before>45,"missing illustration")
    print("Icon",i,stats.WedgePart-before)
end
local Stage,Elements,Paths=loadModule("Stage"),loadModule("Elements"),loadModule("Paths")
for _,side in {-1,1} do
    local p=Paths.dragon(2.4,side,62,1.28,1.12)
    assert((p-V(0,-1.25,-62)).Magnitude<.01)
end
for _,fps in {24,30,60,120} do
for _,lite in {true,false} do
    svc.TouchEnabled=lite
    for id,spec in ipairs(casts) do
        local cf=CF(12,3,5)*rb.CFrame.Angles(0,.48,0)
        local s=table.clone(spec)
        s.id,s.cf,s.launch,s.target=id,cf,cf*V(0,1,-2),cf*V(0,-1.25,-s.reach)
        local f=Stage.new(cf)
        for j=0,math.ceil((s.charge+s.travel+1.05)*fps) do
            f:begin()
            Elements.play(f,s,j/fps,nil,nil)
            f:finish()
            if id==3 and j==fps then assert(f.models[-1] and f.models[1]) end
        end
        assert(f.hit and #f.beams<165)
        f:dispose()
        assert(next(live)==nil)
        print("Cast",fps,id,lite and "touch" or "desktop",#f.beams,"ribbons",#f.blobs,"volumes")
    end
end
end
