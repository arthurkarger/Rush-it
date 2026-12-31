local Paths=require(script.Parent.Paths)
local Elements={}
local V,CF,A,RGB=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local Y=Vector3.yAxis
local sin,cos,pi,max=math.sin,math.cos,math.pi,math.max
local white=RGB(255,255,255)
local ice,blue,storm=RGB(121,245,255),RGB(17,117,255),RGB(43,34,215)
local sea,aqua,foam=RGB(0,89,212),RGB(0,222,255),RGB(199,255,255)
local sun,orange,red=RGB(255,242,101),RGB(255,107,8),RGB(225,30,3)
local smoke=RGB(61,40,47)
local function unit(x) return math.clamp(x,0,1) end
local function flat(p) return CF(p)*A(pi/2,0,0) end
local function floorAt(p) return V(p.X,.13,p.Z) end
local function circle(cf,a) return cf.RightVector*cos(a)+cf.UpVector*sin(a) end
local function jagged(f,a,b,w,rng,branch,fade)
    local d=b-a
    local last=a
    local n=branch and 5 or 3
    for i=1,n do
        local u=i/n
        local step=a+d*u
        if i<n then step+=rng:NextUnitVector()*(d.Magnitude*.16) end
        local size=w*(1-.73*u)
        f:line(last,step,size*2.5,size*2.3,blue,fade+.15)
        f:line(last,step,size,size*.75,white,fade)
        if branch and i==3 then
            jagged(f,step,step+d*.24+rng:NextUnitVector()*d.Magnitude*.31,w*.43,rng,false,fade+.13)
        end
        last=step
    end
end

local function impact(f,i,p,dt)
    if not f.hit then
        f.hit=true
        f:drop("sun")
        f:drop(1)
        f:drop(-1)
        if i==1 then
            f:emit(p,"spark",white,blue,28,2,55,.49)
            f:emit(p,"ember",ice,storm,42,1,61,.72,-Y*52)
        elseif i==2 then
            f:emit(p,"fire",sun,red,28,9,31,.84,Y*14)
            f:emit(p+Y*2,"smoke",RGB(178,88,55),smoke,16,6,17,1.43,Y*8,80)
            f:emit(p,"ember",sun,red,82,1.14,61,1.22,-Y*32)
        else
            f:emit(p,"foam",white,aqua,18,12,31,.88,-Y*40,65)
            f:emit(p,"spume",foam,sea,29,8,45,1.15,-Y*58,93)
            f:emit(p,"ember",white,aqua,74,1.45,44,1.15,-Y*61,90)
        end
    end
    local t=unit(dt/({.52,.9,1.05})[i])
    local main=({blue,orange,aqua})[i]
    local light=({ice,sun,foam})[i]
    local size=({8,14,17})[i]
    local r=size*(1-(1-t)^3)
    local ground=floorAt(p)
    f:illuminate(p,main,27,7*(1-t)^3)
    f:ring(flat(ground),.8+1.25*r,1.3*(1-t)^2,light,t,0)
    f:ring(flat(ground+Y*.12),.5+r,.55*(1-t),main,t,1)
    f:ring(flat(ground+Y*.4)*A(.19,0,0),r*.93,1.9*(1-t),light,t,8*t,4.9)
    if t<.48 then
        local flash=size*(.38+sin(t*6)*.5)
        f:orb(p,flash,white,unit(t*2.5))
        f:orb(p,flash*1.4,main,.47+t)
        f:ring(CF(p),r,.26,light,t*2,1)
    end
    if i==1 then
        if t<.7 then
            local rng=Random.new(249+math.floor(dt*23))
            for j=1,(f.lite and 4 or 7) do
                local goal=p+rng:NextUnitVector()*(r+3)
                jagged(f,p,V(goal.X,max(goal.Y,.2),goal.Z),.27*(1-t),rng,j%2==0,t)
            end
        end
    else
        for j=1,(f.lite and 9 or 15) do
            local d=circle(flat(p),j*2.4)
            local a=ground+d*r*.42
            local h=size*(.7+.26*sin(j*61))*sin(t*pi)^.65
            local b=ground+d*r*(.5+.49*cos(j*7)) + Y*h*(i==2 and 1.07 or 1.35)
            if i==2 then
                local q=a:Lerp(b,.37)
                local w=(3.6+1.9*sin(4*j))*(1-t)
                f:blob(CF(q),V(w*1.6,w*1.97,w*1.6),j%2==0 and red or orange,t^.75)
                f:line(a,b,w*1.63,0,orange,t,d*r*.4,Y*h*.74,red)
                f:line(a,b-Y*.8,w*.91,0,sun,t,d*r*.4,Y*h*.74,orange)
            else
                local v=d*3+Y*h*.9
                local u=d*r*.4-Y*h*.15
                f:line(a,b,3.3*(1-t),.02,sea,t+.06,v,u,aqua)
                f:line(a+Y*.38,b+Y*.6,1.25*(1-t),0,foam,t,v,u,white)
                local q=ground+d*r+Y*(h*.71)
                f:blob(CFrame.lookAt(q,q+d-Y*t),V(.46,.43,1.6)*(1-t),foam,t)
            end
        end
    end
end

local function chidori(f,s,t,u,hand)
    local cf=s.cf
    local rng=Random.new(103+math.floor(t*27))
    local a=unit(t/s.charge)
    local p=hand or (cf*V(1.25,-.72,-.92))
    local k=(.38+.62*a)*(1+.11*sin(t*65))
    f:orb(p,1.36*k,white,0)
    f:orb(p,1.88*k,ice,.45)
    f:orb(p,2.39*k,blue,.77)
    f:illuminate(p,blue,13,4*k)
    for j=1,(f.lite and 4 or 6) do
        local q=p+rng:NextUnitVector()*rng:NextNumber(2.1,4.9)*k
        if j==1 then q=p+cf.UpVector*1.85+cf.RightVector*.17 end
        jagged(f,p,q,.13*k,rng,j%2==0,0)
    end
    for j=1,3 do
        f:ring(CF(p)*A(t*6,j*2+t*4,t*2),(.81+j*.14)*k,.18*k,ice,.08,t*17+j*2,4.4)
    end
    if f:tick("c",t,16) then f:emit(p,"spark",white,blue,4,.89,14,.26) end
    if t<s.charge then
        f:ring(flat(floorAt(cf.Position)),4-2*a,.16,blue,.15,t*12,4.3)
        for j=1,5 do
            local d=circle(cf,t*6+j*1.257)
            f:line(p+d*(5-3*a),p,.02,.12,blue,.1,cf.LookVector*1.7,-d,white)
        end
    else
        f:trail("bolt",p,.84,ice,storm,.26)
        local start=cf.Position
        f:ring(cf,2+u*5,.4,ice,u,t*4)
        for j=1,4 do
            local d=circle(cf,t*4+j*1.57)
            f:line(start+d*1.4,p,.04,.44,storm,u*.4,cf.LookVector*6+d*4,-d*3,ice)
        end
        jagged(f,start,p,.21,rng,true,.08)
    end
end

local function fire(f,s,t,u,head)
    local cf=s.cf
    local a=unit(t/s.charge)
    local mouth=head or cf*V(0,1.44,-.62)
    local p=mouth+cf.LookVector*(.5+a*1.5)
    if t>=s.charge then
        p=s.launch:Lerp(s.target,u)+Y*(sin(u*pi)*3)
    else
        s.launch=p
    end
    local r=(.13+.82*a^2+2.52*unit(u*5)^.7)*(1+.037*sin(31*t))
    f:illuminate(p,orange,9+5*r,4)
    f:orb(p,1.84*r,sun,.02)
    f:orb(p,2.17*r,orange,.61)
    local view=CF(p)*cf.Rotation
    f:sculpt("sun","Mantle",view*A(.13*sin(15*t),.1*cos(18*t),-7*t),math.floor(r*12+.5)/12)
    for j=1,(f.lite and 9 or 14) do
        local angle=j*2.4+t*(3+(j%3))
        local d=circle(cf,angle)
        local e=circle(cf,angle+1.2)
        local start=p+d*r*.67+cf.LookVector*r*.43
        local tail=1.32+.68*sin(t*17+j)+u
        local goal=p+(e*(1.23+.26*sin(t*28+j))-cf.LookVector*tail+Y*.56)*r
        local rise=(d*1.25+e*.38)*r
        local curl=(cf.LookVector*-.71+Y*.45-d*.5)*r
        f:line(start,goal,r*.93,.01,orange,.04,rise,curl,red)
        f:line(start,goal:Lerp(p,.18),r*.52,0,sun,.09,rise,curl,orange)
    end
    for j=1,3 do
        f:ring(view*A(.4*j,.61*j,t*3),r*(1.28+j*.13),.12*r,j==2 and red or sun,.11,t*9+j*2,4.1)
    end
    if f:tick("c",t,18) then
        f:emit(p,"fire",sun,red,4,r*1.9,r*3,.39,Y*7)
        f:emit(p,"ember",sun,orange,6,.61,max(7,r*5),.52)
        if u>0 then f:emit(p,"smoke",orange,smoke,2,3.6,5,.71,Y*5) end
    end
    if t<s.charge then
        for j=1,6 do
            local d=circle(cf,j*1.047+t*4)
            f:line(p+d*(3.2-2*a),p,.02,.21,red,.1,d*.3,-d+cf.LookVector,sun)
        end
    else
        f:trail("tail",p,r*.73,sun,red,.23)
        f:ring(CF(s.launch)*cf.Rotation,u*8,.59,orange,u,0)
        f:ring(view,r*1.68,.11,sun,.2,t*4)
    end
end

local function heading(p,q,cf)
    local delta=q-p
    if delta.Magnitude<.001 then return CF(p)*cf.Rotation end
    local up=math.abs(delta.Unit.Y)>.995 and -cf.LookVector or Y
    return CFrame.lookAt(p,q,up)
end

local function water(f,s,t,u)
    local cf=s.cf
    f:illuminate(cf*Paths.dragon(t,1,s.reach,s.charge,s.travel),aqua,16,2)
    for _,side in {-1,1} do
        local function at(time)
            return cf*Paths.dragon(time,side,s.reach,s.charge,s.travel)
        end
        local p=at(t)
        local facing=heading(p,at(t+.028),cf)*A(0,0,.28*sin(t*6)*side)
        local width=unit(t*3.4)
        local n=f.lite and 12 or 17
        local length=.82-.28*u
        local previous,previousFrame,prevRadius=p,facing,1.24*width
        -- Sweeping crest and two offset streams follow the changing spine.
        for j=1,n do
            local k=j/n
            local tau=t-k*length
            if tau<-.07 then break end
            local q=at(tau)
            local basis=heading(q,previous,cf)
            local radius=width*(1.28+.18*sin(8*k-10*t))*(1-k^1.65)
            local center=q:Lerp(previous,.5)
            local size=radius+prevRadius
            f:blob(CF(center)*basis.Rotation,V(size,size,(q-previous).Magnitude+size*.82),sea,.23)
            f:line(previous,q,prevRadius*2.2,radius*2.2,aqua,.39)
            for _,sign in {-1,1} do
                local a=sign*1.57+t*5
                local base=previous+circle(previousFrame,a+(j-1)*.57)*prevRadius*.88
                local tip=q+circle(basis,a+j*.57)*radius*.88
                f:line(base,tip,prevRadius*.39,radius*.39,sign==1 and aqua or foam,.11)
            end
            if j%2==1 then
                local spike=center+Y*size-basis.LookVector*size
                f:line(previous,spike,size*.64,0,sea,.14,Y*size*.7,-basis.LookVector*size*.52,foam)
            end
            previous,previousFrame,prevRadius=q,basis,radius
        end
        f:sculpt(side,"Tide",facing)
        for _,sign in {-1,1} do
            local muzzle=facing*V(.56*sign,.11,-2.28)
            local fin=facing*V(2.83*sign,.7+sin(t*8+sign),3.26)
            f:line(muzzle,fin,.15,.02,white,.02,facing.RightVector*sign*4,Y*3-facing.LookVector*3,aqua)
            f:line(facing*V(.92*sign,.7,-1),facing*V(1.95*sign,1.85,4),.41,0,foam,.1,Y*1.7,-facing.LookVector*3,sea)
        end
        local well=cf*V(3.4*side,0,-2)
        if t<1.3 then
            f:ring(flat(floorAt(well)),1+t*4,.58*(1-t/1.3),aqua,t/1.3,t*5)
            f:ring(flat(floorAt(well)+Y*.17),1.4+t*3,.36,foam,t/1.3,t*6,4.2)
        end
        if f:tick("water"..side,t,11) then
            f:emit(p,"spume",foam,aqua,3,2.5,8,.46,-Y*11)
            if t<.78 then f:emit(floorAt(well),"foam",foam,sea,5,4.3,21,.67,-Y*38,38) end
        end
        f:trail("wake"..side,p,.87,foam,sea,.23)
    end
end

function Elements.play(f,s,t,hand,mouth)
    local u=unit((t-s.charge)/s.travel)
    if u>=.99998 then
        impact(f,s.id,s.target,t-s.charge-s.travel)
    elseif s.id==1 then
        chidori(f,s,t,u,hand)
    elseif s.id==2 then
        fire(f,s,t,u,mouth)
    else
        water(f,s,t,u)
    end
end
return Elements
