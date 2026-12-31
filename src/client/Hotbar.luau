local input=game:GetService("UserInputService")
local tween=game:GetService("TweenService")
local player=game:GetService("Players").LocalPlayer
local draw=require(script.Parent.Glyphs)
local scale=UDim2.fromScale
local offset=UDim2.fromOffset
local RGB=Color3.fromRGB
local white=RGB(247,253,255)
local ink=RGB(6,12,26)
local accents={RGB(91,168,255),RGB(255,163,66),RGB(52,238,227)}
local ground={RGB(31,51,127),RGB(114,34,28),RGB(7,82,113)}
local keys={Enum.KeyCode.One,Enum.KeyCode.Two,Enum.KeyCode.Three}
local names={"Chidori","Bola de Fogo","Dragões de Água"}

local function ui(kind,parent,properties)
    local obj=Instance.new(kind)
    for k,v in properties do obj[k]=v end
    obj.Parent=parent
    return obj
end
local function label(button,text,pos,size)
    local label=ui("TextLabel",button,{Name="Title",BackgroundTransparency=1,Text=text,TextColor3=white,
        TextScaled=true,Font=Enum.Font.GothamBold,Size=size,Position=pos,ZIndex=4})
    ui("UIStroke",label,{Color=ink,Thickness=1.4})
    return label
end

return function(cast)
    local screen=ui("ScreenGui",player:WaitForChild("PlayerGui"),{Name="Jutsu",ResetOnSpawn=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
    local row=ui("Frame",screen,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,1),Position=scale(.5,.954),Size=offset(304,94)})
    local zoom=ui("UIScale",row,{})
    local function resize()
        local v=screen.AbsoluteSize
        zoom.Scale=math.min(1.23,v.X/350,math.clamp(v.Y/545,.63,1.23))
    end
    screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
    resize()
    local feedback={}
    local function trigger(i)
        if cast(i) then feedback[i]() end
    end
    for i,title in names do
        local accent=accents[i]
        local b=ui("TextButton",row,{Name=title,Text="",AutoButtonColor=false,Size=offset(94,94),AnchorPoint=Vector2.new(.5,.5),
            Position=offset(47+105*(i-1),47),BackgroundColor3=white,BorderSizePixel=0})
        ui("UICorner",b,{CornerRadius=UDim.new(0,11)})
        ui("UIStroke",b,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Thickness=3,Color=ink})
        ui("UIGradient",b,{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,ink),ColorSequenceKeypoint.new(.55,ground[i]),ColorSequenceKeypoint.new(1,ink)}),Rotation=67})
        local rim=ui("Frame",b,{BackgroundTransparency=1,Position=offset(2,2),Size=offset(90,90),ZIndex=2})
        ui("UICorner",rim,{CornerRadius=UDim.new(0,9)})
        local edge=ui("UIStroke",rim,{Color=accent,Thickness=1.8})
        ui("UIGradient",edge,{Color=ColorSequence.new(white,RGB(105,134,181)),Rotation=65})
        for _,x in {7,87} do
            ui("Frame",b,{BorderSizePixel=0,BackgroundColor3=accent,Rotation=45,Size=offset(4,4),Position=offset(x-2,68),ZIndex=3})
        end
        draw(b,i)
        label(b,title,offset(5,71),offset(84,16))
        if input.KeyboardEnabled then
            local num=label(b,tostring(i),offset(5,5),offset(18,18))
            num.BackgroundColor3=ink
            num.BackgroundTransparency=.1
            ui("UICorner",num,{CornerRadius=UDim.new(0,5)})
        end
        local press=ui("UIScale",b,{})
        feedback[i]=function()
            press.Scale=.88
            edge.Color=white
            edge.Thickness=4
            tween:Create(press,TweenInfo.new(.3,Enum.EasingStyle.Back),{Scale=1}):Play()
            tween:Create(edge,TweenInfo.new(.33),{Color=accent,Thickness=1.8}):Play()
        end
        b.Activated:Connect(function() trigger(i) end)
    end
    input.InputBegan:Connect(function(key,used)
        if used then return end
        local i=table.find(keys,key.KeyCode)
        if i then trigger(i) end
    end)
end
