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
-- Wall trace sampled independently for the AK. Pixel scale is estimated.
local ak={
    {0,0},{3,5},{0,19},{2,42},{3,65},{-7,91},{-13,112},{-23,127},{-10,138},{22,135},
    {39,137},{29,146},{41,150},{61,144},{64,147},{33,149},{18,154},{7,162},{-14,161},{-40,154},
    {-24,152},{-28,155},{-24,162},{-17,165},{-31,162},{-36,166},{-20,166},{4,163},{40,146},{51,147},
}
local function target(self,n)
    if self.slot==4 then
        local v=ak[math.min(n,#ak)]
        local x,y=v[1]/742,v[2]/742
        return math.atan(x),math.atan(y/math.sqrt(1+x*x))
    elseif self.slot==5 then
        return 0,if n==1 then 0 else math.rad(self.zoom>0 and 2.1 or 5.2)
    end
    if self.slot==2 then
        -- Vertical pistol impulse, smaller with the suppressor fitted.
        return 0, math.rad((self.suppressed and 4.2 or 5.3)*(1-math.exp(-(n-1)*.36)))
    end
    local v = trace[math.clamp(n,1,#trace)]
    local x, y = v[1]/960, v[2]/960
    return math.atan(x), math.atan(y/math.sqrt(1+x*x))
end
function Rifle.new(slot)
    local self=setmetatable({
        slot=slot or 1, name="M4A4", equipped=-100, suppressed=false,
        zoom=0, resumeZoom=0, zoomTime=-100, melee=(slot==3 or slot==6),
        ammo = Rifle.capacity, index = 0, last = -100, nextShot = 0,
        heat = 0, recovery = 0.339, x = 0, y = 0, tx = 0, ty = 0,
        action = "idle", start = 0, held = false, queued = false,
    }, Rifle)
    if slot==2 then
        self.name,self.capacity,self.ammo="USP-S",12,12
        self.period,self.reload,self.speed=.17,2.17,18.67
        self.suppressed=true
    elseif slot==4 then
        self.name,self.period,self.reload,self.speed="AK-47",.1,2.43,16.72
    elseif slot==5 then
        self.name,self.capacity,self.ammo="AWP",5,5
        self.period,self.reload,self.speed=1.455,3.667,15.55
    elseif self.melee then
        self.name,self.capacity,self.ammo=if slot==6 then "KARAMBIT" else "FACA",0,0
        self.speed,self.period=19.45,.43
    end
    return self
end
function Rifle:cancel()
    self.held,self.queued,self.secondary,self.contact=false,false,false,nil
    self.zoom,self.resumeZoom=0,0
    self.heavy=false
    self.action="idle"
end
function Rifle:equip(t)
    self:cancel()
    self.equipped=t
    self.drawTime=if self.slot==6 then .51 elseif self.slot==5 then 1.267 elseif self.melee then .32 else .55
    self.nextShot=math.max(t+self.drawTime,self.nextShot)
end
function Rifle:alt(t,down)
    if self.slot==5 and down and self.action=="idle" then
        if self.resumeZoom>0 then
            self.resumeZoom=0
        elseif t>=self.nextShot and t>=self.zoomTime+.12 then
            self.zoom=(self.zoom+1)%3
            self.zoomTime=t
        end
    elseif self.melee then
        if down and not self.secondary then self.heavy=true end
        self.secondary=down
    elseif self.slot==2 and down and self.action~="reload" and self.action~="silencer"
        and t>=self.nextShot and not self.queued then
        self.action,self.start="silencer",t
    end
end
function Rifle:pose(t)
    local dt = math.max(0, t-self.last)
    local impulse=if self.slot==5 then .105 else self.period
    local u = math.min(1,dt/impulse)
    local f = 1-(1-u)^1.65
    local rest = math.max(0,dt-impulse)
    local decay = math.max(0,1-rest/(self.recovery*1.25))^2
    return (self.x+(self.tx-self.x)*f)*decay, (self.y+(self.ty-self.y)*f)*decay
end
function Rifle:camera(t)
    if self.melee then return 0,0 end
    local x,y = self:pose(t)
    local snap = math.exp(-math.max(0,t-self.last)*23)
    return x*.45 + (self.tx-self.x)*snap*.09, y*.45 + .0048*snap
end
function Rifle:accuracy(t, speed, crouch, air, landing)
    local elapsed = math.max(0,t-self.last)
    local penalty = self.heat * 10^(-elapsed/self.recovery)
    local moving = math.clamp((speed/self.speed-.34)/.61,0,1)
    if self.melee then return 0,0 end
    if self.slot==5 then
        local hip=crouch and .0606 or .0808
        local aimed=crouch and .0015 or .002
        local settle=if self.zoom>0 then math.clamp((t-self.zoomTime)/.18,0,1) else 0
        return hip+(aimed-hip)*settle+penalty+moving*.1765+(air and .1338 or landing),penalty
    elseif self.slot==4 then
        return (crouch and .00541 or .00701)+penalty+(crouch and moving or moving^.25)*.18207+(air and .14777 or landing*.7),penalty
    end
    if self.slot==2 then
        local base=if crouch then .00518 else .0064
        if not self.suppressed then base+=.001 end
        return base+penalty+moving*(self.suppressed and .02027 or .02127)+(if air then .101 else landing*.5),penalty
    end
    if not crouch then moving = moving^.25 end
    local base = if crouch then .0041 else .0049
    return base + penalty + moving*.13788 + (if air then .09727 else landing), penalty
end
function Rifle:fire(t,speed,crouch,air,landing,random)
    local x,y = self:pose(t)
    local radius, heat = self:accuracy(t,speed,crouch,air,landing)
    local idle = math.max(0,t-self.last-self.period*1.1)
    local keep = math.max(0,1-idle/(self.recovery*1.25))^2
    local index = math.min(math.floor(self.index*keep+.5)+1,self.capacity)
    local a,b = target(self,index)
    local c,d = target(self,index+1)
    self.x,self.y = x,y
    self.tx,self.ty = x+c-a,y+d-b
    self.index,self.last,self.nextShot = index,t,t+self.period
    self.heat = heat + .007
    local k = math.clamp((index-2)/3,0,1)
    self.recovery = if crouch then .2421+.090788*k else .338941+.127103*k
    local spread=.0006
    if self.slot==4 then
        self.heat=heat+.0078
        self.recovery=if crouch then .31+.094*k else .37+.112*k
    elseif self.slot==5 then
        self.heat=heat+.0539
        self.recovery=crouch and .247 or .345
        spread=.0002
        self.resumeZoom=if self.ammo>1 then self.zoom else 0
        self.zoom=0
    elseif self.slot==2 then
        self.heat=heat+(self.suppressed and .052 or .071)
        self.recovery=crouch and .29 or .35
        spread=self.suppressed and .0015 or .0025
    end
    self.ammo -= 1
    -- Independent radial samples for weapon spread and player inaccuracy.
    local r1,r2 = random()*radius,random()*spread
    local a1,a2 = random()*2*math.pi,random()*2*math.pi
    return x,y,r1*math.cos(a1)+r2*math.cos(a2),r1*math.sin(a1)+r2*math.sin(a2)
end
function Rifle:trigger(t,down)
    if self.slot==5 and down and t<self.nextShot then return end
    if down and not self.held and self.action ~= "reload" and self.action~="silencer" then
        self.queued = true
        self.nextShot = math.max(self.nextShot,t)
    end
    self.held = down
end
function Rifle:begin(name,t)
    if self.action=="reload" or self.action=="silencer" or self.contact or (self.melee and t<self.nextShot) then return end
    if name=="reload" and self.ammo==self.capacity then return end
    if name=="inspect" and (self.held or self.queued) then return end
    if self.slot==5 and t<self.nextShot then return end
    self.zoom,self.resumeZoom=0,0
    self.action,self.start = name,t
    self.queued = false
end
function Rifle:update(t,speed,crouch,air,landing,random,emit)
    if self.melee then
        if self.contact and t>=self.contact then
            self.contact=nil
            emit(t,0,0,0,0)
        end
        if t>=self.nextShot and (self.held or self.queued or self.heavy or self.secondary) then
            local stab=self.heavy or self.secondary
            self.index+=1
            self.action,self.last,self.start=if stab then "stab" else "slash",t,t
            self.contact=t+(stab and .19 or .125)
            self.nextShot=t+(stab and .96 or .43)
            self.queued,self.heavy=false,false
        elseif self.action=="inspect" and t>=self.start+self.inspect then self.action="idle"
        elseif self.action~="inspect" and t>=self.nextShot then self.action="idle" end
        return
    end
    if self.resumeZoom>0 and t>=self.nextShot then
        self.zoom,self.resumeZoom,self.zoomTime=self.resumeZoom,0,t-.18
    end
    if self.action=="silencer" then
        if t<self.start+1.65 then return end
        self.suppressed=not self.suppressed
        self.action="idle"
        self.nextShot=t
    end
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
    while self.ammo>0 and ((self.held and (self.slot==1 or self.slot==4)) or self.queued) and t+1e-8>=self.nextShot do
        self.queued = false
        local when = self.nextShot
        emit(when,self:fire(when,speed,crouch,air,landing,random))
    end
end
return Rifle
