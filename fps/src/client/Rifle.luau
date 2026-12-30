-- Times are seconds. Pattern coordinates are offsets on the reference wall.
local Rifle = {period = 0.09, reload = 3.1, inspect = 3.4, capacity = 30, speed = 17.5}
Rifle.__index = Rifle

-- Observed centroids relative to first hit, positive right/up. Overlapping
-- dots and the cropped right turn are estimates. See fps/README.md.
local trace = {
    {0,0},{-1,6},{-1,15},{4,30},{-2,51},{6,73},{10,98},{-5,113},{-15,125},{-36,130},
    {-32,141},{-15,146},{14,142},{37,142},{62,136},{62,141},{53,145},{64,146},{78,143},{76,145},
    {42,145},{32,151},{7,154},{-2,157},{-13,156},{-11,158},{-8,160},{-11,165},{-15,166},{-19,165},
}
local function target(n)
    local v = trace[math.clamp(n,1,#trace)]
    local x, y = v[1]/960, v[2]/960
    return math.atan(x), math.atan(y/math.sqrt(1+x*x))
end
function Rifle.new()
    return setmetatable({
        ammo = Rifle.capacity, index = 0, last = -100, nextShot = 0,
        heat = 0, recovery = 0.339, x = 0, y = 0, tx = 0, ty = 0,
        action = "idle", start = 0, held = false, queued = false,
    }, Rifle)
end
function Rifle:pose(t)
    local dt = math.max(0, t-self.last)
    local u = math.min(1,dt/self.period)
    local f = 1-(1-u)^1.65
    local rest = math.max(0,dt-self.period)
    local decay = math.max(0,1-rest/(self.recovery*1.25))^2
    return (self.x+(self.tx-self.x)*f)*decay, (self.y+(self.ty-self.y)*f)*decay
end
function Rifle:camera(t)
    local x,y = self:pose(t)
    local snap = math.exp(-math.max(0,t-self.last)*23)
    return x*.45 + (self.tx-self.x)*snap*.09, y*.45 + .0048*snap
end
function Rifle:accuracy(t, speed, crouch, air, landing)
    local elapsed = math.max(0,t-self.last)
    local penalty = self.heat * 10^(-elapsed/self.recovery)
    local moving = math.clamp((speed/self.speed-.34)/.61,0,1)
    if not crouch then moving = moving^.25 end
    local base = if crouch then .0041 else .0049
    return base + penalty + moving*.13788 + (if air then .09727 else landing), penalty
end
function Rifle:fire(t,speed,crouch,air,landing,random)
    local x,y = self:pose(t)
    local radius, heat = self:accuracy(t,speed,crouch,air,landing)
    local idle = math.max(0,t-self.last-self.period*1.1)
    local keep = math.max(0,1-idle/(self.recovery*1.25))^2
    local index = math.min(math.floor(self.index*keep+.5)+1,30)
    local a,b = target(index)
    local c,d = target(index+1)
    self.x,self.y = x,y
    self.tx,self.ty = x+c-a,y+d-b
    self.index,self.last,self.nextShot = index,t,t+self.period
    self.heat = heat + .007
    local k = math.clamp((index-2)/3,0,1)
    self.recovery = if crouch then .2421+.090788*k else .338941+.127103*k
    self.ammo -= 1
    -- Independent radial samples for weapon spread and player inaccuracy.
    local r1,r2 = random()*radius,random()*.0006
    local a1,a2 = random()*2*math.pi,random()*2*math.pi
    return x,y,r1*math.cos(a1)+r2*math.cos(a2),r1*math.sin(a1)+r2*math.sin(a2)
end
function Rifle:trigger(t,down)
    if down and not self.held and self.action ~= "reload" then
        self.queued = true
        self.nextShot = math.max(self.nextShot,t)
    end
    self.held = down
end
function Rifle:begin(name,t)
    if self.action=="reload" then return end
    if name=="reload" and self.ammo==self.capacity then return end
    if name=="inspect" and (self.held or self.queued) then return end
    self.action,self.start = name,t
    self.queued = false
end
function Rifle:update(t,speed,crouch,air,landing,random,emit)
    if self.action=="reload" then
        if t < self.start+self.reload then return end
        self.ammo = self.capacity -- unlimited training reserves
        self.nextShot = math.max(self.nextShot,self.start+self.reload)
        self.action = "idle"
    elseif self.action=="inspect" and (self.queued or t>=self.start+self.inspect) then
        self.action = "idle"
    end
    if self.ammo==0 and t>=self.nextShot then self:begin("reload",t) return end
    -- Quantize to the shot clock rather than the number of rendered frames.
    self.nextShot = math.max(self.nextShot,t-.18)
    while self.ammo>0 and (self.held or self.queued) and t+1e-8>=self.nextShot do
        self.queued = false
        local when = self.nextShot
        emit(when,self:fire(when,speed,crouch,air,landing,random))
    end
end
return Rifle
