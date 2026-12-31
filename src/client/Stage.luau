-- A short-lived local stage. Reuse the live ribbon/attachment slots across frames.
local ink=require(script.Parent.Ink)
local Geometry = require(script.Parent.Geometry)
local input = game:GetService("UserInputService")
local debris = game:GetService("Debris")
local V,CF,RGB = Vector3.new,CFrame.new,Color3.fromRGB
local sin,cos,pi = math.sin,math.cos,math.pi
local Y,WHITE = Vector3.yAxis,RGB(255,255,255)
local Stage = {}
Stage.__index = Stage
local sprites = {
    smoke = "rbxasset://textures/particles/smoke_main.dds",
    fire = "rbxasset://textures/particles/fire_main.dds",
    glint = "rbxasset://textures/particles/sparkles_main.dds",
    spark = "rbxassetid://6101261905",
    ember = "rbxassetid://17581858560",
    foam = "rbxassetid://17363669906",
    spume = "rbxassetid://17363668312",
}

function Stage.new(cf)
    local self=setmetatable({beams={},blobs={},models={},ticks={},bi=0,si=0,
        lite=input.TouchEnabled and not input.KeyboardEnabled},Stage)
    local root = Geometry.part(nil,"JutsuFX",WHITE)
    root.CFrame,root.Transparency=cf,1
    root.Parent=workspace
    self.root = root
    self.origin = cf.Position
    self.lamp = Instance.new("Attachment")
    self.lamp.Parent=root
    self.light=Instance.new("PointLight")
    self.light.Parent=self.lamp
    return self
end

function Stage:illuminate(p,c,r,b)
    self.lamp.WorldPosition=p
    self.light.Color,self.light.Range,self.light.Brightness=c,r,b
end

function Stage:begin()
    self.bi,self.si=0,0
end

function Stage:finish()
    for i=self.bi+1,#self.beams do self.beams[i].Enabled=false end
    for i=self.si+1,#self.blobs do self.blobs[i].Transparency=1 end
end

function Stage:dispose()
    self.light.Enabled=false
    self:begin()
    self:finish()
    for _,m in self.models do m:Destroy() end
    debris:AddItem(self.root,1.6)
end

function Stage:sculpt(key,kind,frame,scale)
    local m=self.models[key]
    if not m then
        m=Geometry.obtain(kind)
        if not m then return end
        self.models[key]=m
    end
    if scale and math.abs(m:GetScale()-scale)>.02 then m:ScaleTo(math.max(.03,scale)) end
    m:PivotTo(frame)
    m.Parent=self.root
end

function Stage:drop(key)
    if self.models[key] then
        self.models[key]:Destroy()
        self.models[key]=nil
    end
end

function Stage:blob(frame,size,c,alpha)
    self.si+=1
    local p=self.blobs[self.si]
    if not p then
        p=Geometry.part(self.root,"Lustre",c)
        p.Shape=Enum.PartType.Ball
        self.blobs[self.si]=p
    end
    p.CFrame,p.Size,p.Color,p.Transparency=frame,size,c,math.clamp(alpha or 0,0,1)
end

function Stage:orb(p,d,c,alpha)
    self:blob(CF(p),V(d,d,d),c,alpha)
end

local function axis(point,vec)
    local t=vec.Unit
    local n=t:Cross(math.abs(t.Y)>.96 and Vector3.xAxis or Y).Unit
    return CFrame.fromMatrix(point,t,n,t:Cross(n))
end

-- da and db are cubic control offsets, measured in studs from the ends.
function Stage:line(a,b,w0,w1,color,fade,da,db,endColor)
    if (b-a).Magnitude<.001 or fade>=1 then return end
    self.bi+=1
    local beam=self.beams[self.bi]
    if not beam then
        beam=Instance.new("Beam")
        local x,y=Instance.new("Attachment"),Instance.new("Attachment")
        x.Parent,y.Parent=self.root,self.root
        beam.Attachment0,beam.Attachment1=x,y
        beam.FaceCamera=true
        beam.LightEmission=.42
        beam.LightInfluence=0
        beam.Parent=self.root
        self.beams[self.bi]=beam
    end
    beam.Enabled=true
    local ca=da and da.Magnitude>.0001
    local cb=db and db.Magnitude>.0001
    beam.Attachment0.WorldCFrame=ca and axis(a,da) or CF(a)
    beam.Attachment1.WorldCFrame=cb and axis(b,db) or CF(b)
    beam.CurveSize0,beam.CurveSize1=ca and da.Magnitude or 0,cb and db.Magnitude or 0
    beam.Segments=(ca or cb) and (self.lite and 6 or 10) or 1
    beam.Width0,beam.Width1=math.max(0,w0),math.max(0,w1)
    beam.Color=ColorSequence.new(color,endColor or color)
    beam.Transparency=NumberSequence.new(math.clamp(fade,0,1))
end

-- Circular arcs through four exact Bezier tangents, with the seam hidden in the taper.
function Stage:ring(frame,r,width,c,alpha,phase,span)
    local arc=span or 2*pi
    local n=math.ceil(arc/(pi*.5))
    local step=arc/n
    local k=4/3*math.tan(step/4)*r
    local x,y=frame.RightVector,frame.UpVector
    local function at(a) return frame.Position+(cos(a)*x+sin(a)*y)*r,(cos(a)*y-sin(a)*x)*k end
    local function w(i) return span and width*(1-i/n) or width end
    for i=1,n do
        local p,u=at(phase+step*(i-1))
        local q,v=at(phase+step*i)
        self:line(p,q,w(i-1),w(i),c,alpha,u,v)
    end
end

function Stage:trail(key,p,r,c,to,lifetime)
    local data=self[key]
    if not data then
        local x,y=Instance.new("Attachment"),Instance.new("Attachment")
        x.Parent,y.Parent=self.root,self.root
        x.WorldPosition,y.WorldPosition=p+Y*r,p-Y*r
        local t=Instance.new("Trail")
        t.Attachment0,t.Attachment1=x,y
        t.FaceCamera,t.LightEmission,t.LightInfluence=true,.68,0
        t.Lifetime,t.MinLength=lifetime,.06
        local mask=ink[string.match(key,"^%a+")]
        if mask then pcall(function() t.TextureContent=mask end) end
        t.Color=ColorSequence.new(c,to)
        t.Transparency=NumberSequence.new(.12,1)
        t.WidthScale=NumberSequence.new(1,0)
        t.Parent=self.root
        data={x,y}
        self[key]=data
    end
    data[1].WorldPosition,data[2].WorldPosition=p+Y*r,p-Y*r
end

function Stage:tick(key,time,rate)
    local frame=math.floor(time*rate)
    if self.ticks[key]==frame then return false end
    self.ticks[key]=frame
    return true
end

-- Use single-shot animated foam atlases for splash silhouettes and short bursts for trails.
function Stage:emit(p,sprite,c,to,count,size,speed,life,accel,spread)
    local a=Instance.new("Attachment")
    a.Parent=self.root
    a.WorldPosition=p
    local e=Instance.new("ParticleEmitter")
    e.Enabled=false
    e.Texture=sprites[sprite]
    if sprite=="foam" or sprite=="spume" then
        e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid8x8
        e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
    end
    local smoke=sprite=="smoke"
    local streak=sprite=="ember"
    e.LightInfluence=0
    e.LightEmission=smoke and .07 or .62
    e.Orientation=streak and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
    e.Color=ColorSequence.new(c,to)
    e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size*.47),NumberSequenceKeypoint.new(.24,size),NumberSequenceKeypoint.new(1,smoke and size*1.6 or 0)})
    e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(.5,smoke and .64 or .18),NumberSequenceKeypoint.new(1,1)})
    e.Speed=NumberRange.new(speed*.43,speed)
    e.Lifetime=NumberRange.new(life*.63,life)
    e.Drag=1.75
    e.Acceleration=accel or Y*3
    e.SpreadAngle=Vector2.new(spread or 180,spread or 180)
    e.Rotation=streak and NumberRange.new(0) or NumberRange.new(-180,180)
    e.RotSpeed=streak and NumberRange.new(0) or NumberRange.new(-135,135)
    e.Parent=a
    e:Emit(math.max(1,math.floor(count*(self.lite and .62 or 1))))
    debris:AddItem(a,life+.1)
end

return Stage
