-- Procedural alpha masks. Only computed once, off the cast path. If writable images
-- are unavailable the layered beams and particle textures render independently.
local assets=game:GetService("AssetService")
local ink={}
local keep={}
local sin,abs,pi=math.sin,math.abs,math.pi
local function trace(x,w)
    return math.clamp(1-abs(x)/w,0,1)
end
local function draw(name,mask)
    local size=128
    local image=assert(assets:CreateEditableImage({Size=Vector2.new(size,size)}))
    local pixels=buffer.create(4*size*size)
    for y=0,size-1 do
        for x=0,size-1 do
            local i=(y*size+x)*4
            local alpha=math.clamp(mask(x/size,(y-63.5)/64),0,1)
            buffer.writeu32(pixels,i,0xFFFFFF+math.floor(255*alpha)*16777216)
        end
        if y%32==0 then task.wait() end
    end
    image:WritePixelsBuffer(Vector2.zero,Vector2.new(size,size),pixels)
    keep[name]=image
    ink[name]=Content.fromObject(image)
end
local function paint()
    draw("wake",function(u,v)
        local t=u*pi*2
        local a=.53*sin(2*t+.47*sin(t))
        local b=.71*sin(t+.42)
        return .37*(1-v*v)+trace(v-a,.17)+trace(v-b,.12)+.4*trace(v+.28*sin(4*t),.32)
    end)
    draw("tail",function(u,v)
        local x=7*u+2.1
        local d=abs(v)+.45*math.noise(x,v*3,1)
        return (1-d)^2+.75*trace(d-.53,.15)+trace(d-.15,.42)
    end)
    draw("bolt",function(u,v)
        local x=11*u
        local z=math.floor(x)
        local a=math.noise(z*.41,2.1)*.9
        local b=math.noise((z+1)*.41,2.1)*.9
        local center=a+(b-a)*(x-z)
        return .3*(1-v*v)+trace(v-center,.24)+.7*trace(v+center*.77,.08)
    end)
end
task.spawn(function() pcall(paint) end)
return ink
