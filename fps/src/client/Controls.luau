local UIS=game:GetService("UserInputService")
local gui=game:GetService("GuiService")
local K,I=Enum.KeyCode,Enum.UserInputType
local V,U=Vector2.new,UDim2.new
local zero=Vector2.zero
local white,mint=Color3.fromRGB(245,249,252),Color3.fromRGB(102,255,202)
local function new(class,parent,props)
    local obj=Instance.new(class)
    for k,v in props do obj[k]=v end
    obj.Parent=parent
    return obj
end
local function label(parent,text,pos,w,h,size)
    return new("TextLabel",parent,{
        Text=text,Font=Enum.Font.GothamBold,TextSize=size,TextColor3=white,TextStrokeTransparency=.48,
        Size=UDim2.fromOffset(w,h),Position=pos,AnchorPoint=V(.5,.5),
        BackgroundTransparency=1,BorderSizePixel=0,ZIndex=5,
    })
end
local function circle(parent,pos,diameter,transparency)
    local f=new("Frame",parent,{Size=UDim2.fromOffset(diameter,diameter),Position=pos,
        AnchorPoint=V(.5,.5),BackgroundColor3=Color3.fromRGB(14,21,29),BackgroundTransparency=transparency,ZIndex=4})
    new("UICorner",f,{CornerRadius=UDim.new(.5,0)})
    new("UIStroke",f,{Thickness=1.4,Color=white,Transparency=.47})
    return f
end
return function(root,gun)
    gui.TouchControlsEnabled=false
    local hud=new("Frame",root,{Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ZIndex=3})
    local input={axis=zero,delta=zero,jump=false,crouch=false,walk=false}
    local touch=UIS.TouchEnabled
    local buttons,keys,roles={},{},{}
    local joy,start,look,trigger
    local axis=zero
    local sensitivity=1
    local showUntil=0
    local crouched,walking=false,false
    local reticle={}
    for i=1,4 do
        reticle[i]=new("Frame",hud,{AnchorPoint=V(.5,.5),BackgroundColor3=mint,
            Size=if i<=2 then UDim2.fromOffset(6,2) else UDim2.fromOffset(2,6),
            BorderSizePixel=0,ZIndex=6})
        new("UIStroke",reticle[i],{Thickness=1,Color=Color3.new(),Transparency=.28})
    end
    local ammo=label(hud,"30",U(.5,0,1,-35),80,36,29)
    local reload=label(hud,"",U(.5,0,1,-62),120,16,11)
    local sens=label(hud,"",U(.5,0,0,56),152,30,14)
    local function adjust(step)
        sensitivity=math.clamp(math.round((sensitivity+step)*10)/10,.2,3)
        sens.Text=string.format("SENS    %.1f×",sensitivity)
        showUntil=os.clock()+1.6
    end
    local stick=circle(hud,U(0,104,1,-101),108,.76)
    local puck=circle(stick,U(.5,0,.5,0),44,.43)
    stick.Visible=touch
    local function button(id,text,pos,size)
        local b=circle(hud,pos,size,.57)
        local l=label(b,text,U(.5,0,.5,0),size,size,#text>3 and 10 or 15)
        buttons[id]=b
        if id=="fire" then l.TextColor3=mint end
    end
    if touch then
        button("fire","TIRO",U(1,-109,1,-119),80)
        button("jump","PULAR",U(1,-45,1,-184),55)
        button("duck","ABAIXAR",U(1,-49,1,-54),61)
        button("reload","RECAR.",U(1,-126,1,-44),56)
        button("inspect","VER",U(1,-186,1,-79),48)
        button("walk","ANDAR",U(0,102,1,-203),50)
        button("minus","−",U(.5,-76,0,57),38)
        button("plus","+",U(.5,76,0,57),38)
    end
    local function placeStick()
        stick.Position=U(0,104,1,-101)
        puck.Position=U(.5,0,.5,0)
        joy,axis=nil,zero
    end
    local function reset()
        table.clear(keys)
        table.clear(roles)
        placeStick()
        trigger,look=nil,nil
        input.delta,input.jump=zero,false
        gun:trigger(os.clock(),false)
        gun.queued=false
    end
    local function beginTouch(o)
        local p=V(o.Position.X,o.Position.Y)
        local id
        for name,b in buttons do
            if (p-b.AbsolutePosition-b.AbsoluteSize*.5).Magnitude<=b.AbsoluteSize.X*.53 then id=name break end
        end
        if id then
            roles[o]=id
            if id=="fire" and not trigger then trigger=o gun:trigger(os.clock(),true)
            elseif id=="reload" or id=="inspect" then gun:begin(id,os.clock())
            elseif id=="jump" then input.jump=true
            elseif id=="duck" then crouched=not crouched
            elseif id=="walk" then walking=not walking
            elseif id=="minus" then adjust(-.1)
            elseif id=="plus" then adjust(.1) end
        elseif p.X<hud.AbsoluteSize.X*.41 and not joy then
            joy,start=o,p
            stick.Position=UDim2.fromOffset(p.X,p.Y)
        elseif not look then look=o end
    end
    UIS.InputBegan:Connect(function(o,processed)
        if processed or gui.MenuIsOpen then return end
        if o.UserInputType==I.Touch then beginTouch(o)
        elseif o.UserInputType==I.MouseButton1 then gun:trigger(os.clock(),true)
        elseif o.UserInputType==I.Keyboard then
            local k=o.KeyCode
            keys[k]=true
            if k==K.Space then input.jump=true
            elseif k==K.R then gun:begin("reload",os.clock())
            elseif k==K.F then gun:begin("inspect",os.clock())
            elseif k==K.Minus or k==K.LeftBracket then adjust(-.1)
            elseif k==K.Equals or k==K.RightBracket then adjust(.1) end
        end
    end)
    UIS.InputChanged:Connect(function(o)
        if gui.MenuIsOpen then return end
        local dx=V(o.Delta.X,o.Delta.Y)
        if o==joy then
            local d=V(o.Position.X,o.Position.Y)-start
            axis=d/math.max(46,d.Magnitude)
            puck.Position=U(.5,axis.X*35,.5,axis.Y*35)
        elseif o==look or (o==trigger and not look) then
            input.delta+=dx*(1.50*sensitivity/math.max(300,hud.AbsoluteSize.Y))
        elseif o.UserInputType==I.MouseMovement then
            input.delta+=dx*(.00105*sensitivity)
        end
    end)
    UIS.InputEnded:Connect(function(o)
        keys[o.KeyCode]=nil
        roles[o]=nil
        if o==trigger or o.UserInputType==I.MouseButton1 then
            gun:trigger(os.clock(),false)
            trigger=nil
        end
        if o==joy then placeStick() end
        if o==look then look=nil end
    end)
    UIS.WindowFocusReleased:Connect(reset)
    gui.MenuOpened:Connect(reset)
    local function key(k) return if keys[k] then 1 else 0 end
    function input:read()
        if UIS.MouseEnabled and not gui.MenuIsOpen then
            UIS.MouseBehavior=Enum.MouseBehavior.LockCenter
            UIS.MouseIconEnabled=false
        end
        local a=V(key(K.D)-key(K.A),key(K.S)-key(K.W))+axis
        self.axis=a/math.max(1,a.Magnitude)
        self.crouch=crouched or keys[K.LeftControl] or keys[K.C] or false
        self.walk=walking or keys[K.LeftShift] or false
    end
    function input:draw(t,radius)
        local gap=math.floor(5+math.min(17,radius*hud.AbsoluteSize.Y*.32))
        reticle[1].Position=U(.5,gap,.5,0)
        reticle[2].Position=U(.5,-gap,.5,0)
        reticle[3].Position=U(.5,0,.5,gap)
        reticle[4].Position=U(.5,0,.5,-gap)
        ammo.Text=string.format("%02d",gun.ammo)
        ammo.TextColor3=if gun.ammo<=6 then Color3.fromRGB(255,168,103) else white
        reload.Text=if gun.action=="reload" then string.format("RECARGA   %.1f",math.max(0,gun.reload-t+gun.start)) else ""
        sens.Visible=t<showUntil
        if touch then
            buttons.duck.BackgroundTransparency=if crouched then .12 else .57
            buttons.walk.BackgroundTransparency=if walking then .12 else .57
            buttons.fire.BackgroundTransparency=if trigger then .12 else .57
        end
    end
    return input
end
