-- The cards reuse the same Blender export as the playable viewmodel.
local build=require(script.Parent:WaitForChild("Mesh"))
local U,V,C=UDim2.new,Vector2.new,Color3.fromRGB
local white,mint,dim=C(241,247,253),C(102,255,202),C(157,175,196)
local function create(kind,parent,attrs)
    local obj=Instance.new(kind)
    for k,v in attrs do obj[k]=v end
    obj.Parent=parent
    return obj
end
local function rect(parent,name,z,color)
    return create("Frame",parent,{Name=name,ZIndex=z,BorderSizePixel=0,BackgroundColor3=color})
end
local function label(parent,str,size,color)
    return create("TextLabel",parent,{Text=str,TextColor3=color,TextSize=size,TextXAlignment=Enum.TextXAlignment.Left,
        Font=Enum.Font.GothamBold,BackgroundTransparency=1,ZIndex=24,BorderSizePixel=0})
end
local function round(parent,r)
    create("UICorner",parent,{CornerRadius=UDim.new(0,r)})
end
local entries={
    {"M4A4","AUTOMÁTICA   /   30",4.1,.23,-.25},
    {"USP-S","SEMIAUTO   /   12",2.4,.56,-.23},
    {"Faca","CORTE  +  ESTOCADA",2.23,.21,0},
    {"AK-47","AUTOMÁTICA   /   30",4.1,.26,-.24},
    {"AWP","PRECISÃO   /   05",4.95,.49,.01},
    {"Karambit","LÂMINA CURVA",1.61,.09,-.11},
}
local function inside(obj,p)
    local a,s=obj.AbsolutePosition,obj.AbsoluteSize
    return p.X>=a.X and p.X<=a.X+s.X and p.Y>=a.Y and p.Y<=a.Y+s.Y
end
local function card(panel,i)
    local entry=entries[i]
    local box=rect(panel,"Slot"..i,22,C(33,43,56))
    round(box,9)
    local outline=create("UIStroke",box,{Color=dim,Transparency=.82,Thickness=1.3})
    local title=label(box,entry[1],19,white)
    local desc=label(box,entry[2],10,dim)
    local number=label(box,"0"..i,12,mint)
    local flag=label(box,"EM USO",10,mint)
    local stage=create("ViewportFrame",box,{Name="Preview",BackgroundTransparency=1,ZIndex=23,
        LightDirection=Vector3.new(.9,-1,.35),LightColor=C(255,241,211),Ambient=C(182,200,221)})
    local camera=Instance.new("Camera")
    camera.FieldOfView=30
    camera.Parent=stage
    stage.CurrentCamera=camera
    local model=Instance.new("WorldModel")
    build(model,i)
    model.Parent=stage
    return function(x,y,w,h,selected)
        local small=h<139
        box.Size=UDim2.fromOffset(w,h)
        box.Position=UDim2.fromOffset(x,y)
        box.BackgroundColor3=if selected then C(23,56,58) else C(35,45,60)
        outline.Color=if selected then mint else dim
        outline.Transparency=if selected then .12 else .79
        number.Position=U(0,12,0,6)
        number.Size=U(0,30,0,16)
        flag.Position=U(1,-57,0,6)
        flag.Size=U(0,54,0,16)
        flag.Visible=selected
        title.TextSize=if small then 15 else 20
        title.Position=U(0,12,1,if small then -28 else -51)
        title.Size=U(1,-16,0,23)
        desc.Position=U(0,12,1,-27)
        desc.Size=U(1,-16,0,18)
        desc.Visible=not small
        local vh=math.max(26,h-(if small then 37 else 63))
        stage.Size=U(1,-8,0,vh)
        stage.Position=U(0,4,0,16)
        local depth=math.max(entry[3]*vh/(w-8),entry[3]*(i==2 and .54 or i==6 and .57 or .36))/.536
        local focus=Vector3.new(0,entry[5],-entry[4])
        camera.CFrame=CFrame.lookAt(focus+Vector3.new(-depth*1.09,.13*depth,.18*depth),focus)
    end,box
end
local function buildMenu(root)
    local dark=rect(root,"WeaponMenu",20,C(5,10,18))
    dark.Size=UDim2.fromScale(1,1)
    dark.BackgroundTransparency=.19
    dark.Visible=false
    local panel=rect(dark,"Arsenal",21,C(17,25,36))
    panel.AnchorPoint=V(.5,.5)
    panel.Position=U(.5,0,.52,0)
    round(panel,14)
    local title=label(panel,"Armas",25,white)
    local close=rect(panel,"Close",22,C(43,56,72))
    round(close,7)
    local cross=label(close,"×",27,white)
    cross.Size=UDim2.fromScale(1,1)
    cross.TextXAlignment=Enum.TextXAlignment.Center
    local layouts,cards={},{}
    local lastSize,selected
    local function draw(slot)
        local screen=dark.AbsoluteSize
        if screen==lastSize and selected==slot then return end
        lastSize,selected=screen,slot
        local cols=if screen.X<screen.Y then 2 else 3
        local w=math.min(966,screen.X*.92)
        local h=math.min(594,screen.Y*.855)
        local margin=if h<390 then 10 else 18
        local gap=if h<390 then 8 else 13
        local header=if h<390 then 46 else 64
        panel.Size=UDim2.fromOffset(w,h)
        title.Size=U(1,-90,0,header)
        title.Position=U(0,margin,0,0)
        title.TextSize=if h<390 then 21 else 26
        close.Size=UDim2.fromOffset(37,35)
        close.Position=U(1,-margin-37,0,(header-35)/2)
        local cw=(w-margin*2-gap*(cols-1))/cols
        local ch=(h-header-margin-gap*(6/cols-1))/(6/cols)
        for i=1,6 do
            if not layouts[i] then layouts[i],cards[i]=card(panel,i) end
            layouts[i](margin+(i-1)%cols*(cw+gap),header+math.floor((i-1)/cols)*(ch+gap),cw,ch,i==slot)
        end
    end
    local function hit(p)
        if inside(close,p) or not inside(panel,p) then return 0 end
        for i,b in cards do if inside(b,p) then return i end end
        return nil
    end
    return dark,draw,hit
end
local function makeScope(root)
    local mask=rect(root,"Scope",2,C(0,0,0))
    mask.BackgroundTransparency=1
    mask.Size=UDim2.fromScale(1,1)
    mask.Visible=false
    local lens=rect(mask,"Sight picture",2,C(0,0,0))
    lens.BackgroundTransparency=1
    lens.AnchorPoint=V(.5,.5)
    lens.Position=U(.5,0,.5,0)
    local function bar(parent,x,y)
        local f=rect(parent,"Mask",2,C(1,3,5))
        f.Position=x
        f.Size=y
        return f
    end
    -- Symmetric strips cover everything outside the circular field.
    local count=192
    for i=0,count-1 do
        local y=2*(i+.5)/count-1
        local r=math.sqrt(1-y*y)*.5
        bar(lens,U(-4,0,i/count,0),U(4.5-r,0,1/count,1))
        bar(lens,U(.5+r,0,i/count,0),U(4.5-r,0,1/count,1))
    end
    bar(lens,U(-4,0,-4,0),U(9,0,4,0))
    bar(lens,U(-4,0,1,0),U(9,0,4,0))
    round(lens,9999)
    create("UIStroke",lens,{Thickness=5,Color=C(7,12,16),Transparency=.16})
    bar(lens,U(0,0,.5,0),U(1,0,0,1))
    bar(lens,U(.5,0,0,0),U(0,1,1,0))
    for i=-3,3 do
        if i~=0 then
            bar(lens,U(.5+i*.045,0,.5,-3),U(0,1,0,7))
            bar(lens,U(.5,-3,.5+i*.045,0),U(0,7,0,1))
        end
    end
    local dot=bar(lens,U(.5,-1,.5,-1),UDim2.fromOffset(3,3))
    dot.BackgroundColor3=C(245,98,69)
    return function(on)
        mask.Visible=on
        if on then
            local size=math.min(mask.AbsoluteSize.X,mask.AbsoluteSize.Y)*.924
            lens.Size=UDim2.fromOffset(size,size)
        end
    end
end
return {menu=buildMenu,scope=makeScope}
