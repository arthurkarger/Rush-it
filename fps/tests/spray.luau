local Rifle = require("../src/client/Rifle")
local function zero() return 0 end
local function ignore() end
local function check(rate)
    local r = Rifle.new()
    local n = 0
    local samples = {}
    local function shot(t,x,y,dx,dy)
        n+=1
        assert(math.abs(t-(n-1)*.09)<1e-6 and dx==0 and dy==0)
        local wx,wy = math.tan(x)*960,math.tan(y)/math.cos(x)*960
        samples[n]={wx,wy}
        local cx,cy = r:camera(t+.09)
        assert(cx==cx and cy==cy)
    end
    r:trigger(0,true)
    for i=0,math.ceil(2.62*rate) do r:update(i/rate,0,false,false,0,zero,shot) end
    assert(n==30 and r.ammo==0)
    for _,p in {{1,0,0},{7,10,98},{10,-36,130},{15,62,136},{21,42,145},{27,-8,160},{30,-19,165}} do
        assert(math.abs(samples[p[1]][1]-p[2])<.01 and math.abs(samples[p[1]][2]-p[3])<.01)
    end
    r:trigger(2.7,false)
    r:update(2.71,0,false,false,0,zero,ignore)
    assert(r.action=="reload")
    r:update(5.82,0,false,false,0,zero,ignore)
    assert(r.ammo==30 and r.action=="idle")
    print(rate,"fps OK",n,"shots",r.last,"seconds")
end
for _,rate in {15,30,60,90,120,144,240} do check(rate) end
local s=Rifle.new()
local function acc(t,v,c,a) return s:accuracy(t,v,c,a,0) end
local base=acc(0,0,false,false)
assert(acc(0,0,true,false)<base and acc(0,17,false,false)>base*10 and acc(0,0,false,true)>base*10)
s:begin("inspect",0)
s:trigger(.2,true)
s:trigger(.21,false)
s:update(.22,0,false,false,0,zero,ignore)
assert(s.action=="idle" and s.ammo==29 and acc(.25,0,false,false)>base)
assert(math.abs(acc(2,0,false,false)-base)<1e-6)
local x,y=s:pose(2)
assert(x==0 and y==0)
s:begin("reload",.4)
s:trigger(.5,true)
s:update(.6,0,false,false,0,zero,ignore)
assert(s.ammo==29)
print("Tap, inspection, reload lock, recovery and motion OK")
-- Independent screenshot comparison. Default vertical FOV assumed for a
-- 1600 x 900 capture. Allow for spread, perspective and overlapping marks.
local r=Rifle.new()
local left,right,top=0,0,0
for i=1,30 do
    local x,y=r:fire((i-1)*.09,0,false,false,0,zero)
    local u,v=600*math.tan(x),600*math.tan(y)/math.cos(x)
    left,right,top=math.min(left,u),math.max(right,u),math.max(top,v)
end
print(string.format("Projected %.1f x %.1f px, reference approx 69 x 105 px",right-left,top))
assert(math.abs(top-105)<10 and math.abs(right-left-69)<10)
local function rms(speed,air,crouch)
    local sum=0
    for _=1,2000 do
        local _,_,dx,dy=Rifle.new():fire(0,speed,crouch,air,0,math.random)
        sum+=dx*dx+dy*dy
    end
    return math.sqrt(sum/2000)
end
math.randomseed(1977)
local stand,duck,run,jump=rms(0,false,false),rms(0,false,true),rms(17.5,false,false),rms(0,true,false)
assert(duck<stand and stand*12<jump and jump<run)
print("Dispersion OK: 8000 shots")
for _,hz in {24,60,120} do
    local ak=Rifle.new(4)
    local count=0
    ak:trigger(0,true)
    for frame=0,hz*3-1 do
        ak:update(frame/hz,0,false,false,0,zero,function(t,x,y)
            count+=1
            assert(math.abs(t-(count-1)*.1)<.00001)
            if count==8 then assert(x<-.02) end
            if count==15 then assert(x>.08) end
            if count==20 then assert(x<-.05) end
        end)
    end
    assert(count==30 and ak.ammo==0)
end
local awp=Rifle.new(5)
local base=awp:accuracy(0,0,false,false,0)
awp:alt(.1,true)
local focus=awp:accuracy(.35,0,false,false,0)
assert(awp.zoom==1 and focus<base/30)
assert(awp:accuracy(.35,15,false,false,0)>focus*30)
awp:alt(.4,true)
assert(awp.zoom==2)
awp:trigger(.65,true)
awp:update(.65,0,false,false,0,zero,ignore)
assert(awp.ammo==4 and awp.zoom==0)
awp:trigger(.71,false)
awp:trigger(.92,true)
awp:update(2.13,0,false,false,0,zero,ignore)
assert(awp.zoom==2 and awp.ammo==4)
awp:cancel()
assert(awp.zoom==0)
local kar=Rifle.new(6)
kar:equip(1)
kar:begin("inspect",1.6)
assert(kar.action=="inspect")
kar:trigger(1.74,true)
kar:update(1.75,0,false,false,0,zero,ignore)
assert(kar.action=="slash")
kar:cancel()
assert(kar.contact==nil)
print("AK pattern and cadence, AWP accuracy and bolt, karambit interruption OK")
