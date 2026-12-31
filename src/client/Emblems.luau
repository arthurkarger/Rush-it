-- Original two-tone insignia. Scan lines keep the silhouettes crisp at small sizes
-- on mobile without network requests or writable image permissions.
local art={
    {
        {"5D28B4",5,62,18,45,9,47,22,26,19,16,36,25,51,4,61,17,77,12,74,32,92,41,83,49,96,70,51,89,8,73},
        {"9C50FF",9,64,30,37,23,38,25,27,44,36,60,14,61,30,77,21,72,39,87,42,75,53,94,62,70,81,50,94,24,80},
        {"DCABFF",13,61,31,40,27,55,53,25,49,40,70,27,65,44,85,44,79,51,61,66,34,65},
        {"271747",18,68,37,54,42,48,35,34,38,18,48,13,61,16,66,28,59,48,63,54,83,64,89,81,60,95,33,90,12,79},
        {"FBECFF",38,27,42,19,52,17,60,21,62,30,59,40,54,48,48,46,40,36},
        {"9262D9",51,26,60,23,61,34,55,45,51,46},
        {"412766",39,31,51,34,62,29,60,35,53,40,48,39},
        {"FFDF82",40,32,49,35,48,37,44,36},
        {"FFDF82",53,35,60,32,57,36,53,37},
        {"C6A2FF",44,48,53,54,58,49,61,59,53,69,39,58},
        {"ECE2FF",19,69,37,57,48,70,35,66,20,81,14,78},
        {"A17BEA",62,58,81,66,85,78,72,71,56,73},
        {"7751BD",24,81,34,68,49,74,49,89},
        {"8C69D1",54,76,71,73,68,84,54,91},
        {"FFF3C0",80,8,83,17,91,20,83,23,80,32,77,23,69,20,77,17},
        {"FFFFFF",18,39,20,45,26,47,20,49,18,55,16,49,10,47,16,45},
    },
    {
        {"B14A10",1,65,36,35,20,36,60,16,88,17,94,52,59,86,10,93,34,72},
        {"FA8518",1,57,51,22,22,48,64,36,84,54,33,91,42,74,6,84,37,57},
        {"FFF599",6,50,51,21,34,38},
        {"FFF599",3,78,34,51,43,58},
        {"FFF599",23,88,64,58,53,76},
        {"512044",30,48,41,25,63,11,85,14,96,30,95,55,76,69,57,71,39,64},
        {"FFE884",33,48,45,26,56,20,54,38,44,51},
        {"FFF3AC",56,38,59,19,68,15,70,34,65,45},
        {"FFCE43",73,34,71,15,81,17,86,34,82,45},
        {"FF9F2E",87,25,93,31,93,47,87,44},
        {"F2861B",34,52,53,40,62,47,47,59},
        {"FFFFFF",34,49,44,28,53,23,46,36},
        {"FFFEDE",40,53,56,45,67,50,80,47,92,51,81,60,62,65,53,62},
        {"FFAE22",54,56,69,52,80,53,72,60,59,64},
        {"FFF797",63,84,85,64,77,77},
        {"FFFFFF",23,12,25,19,33,21,25,23,23,30,21,23,14,21,21,19},
    }
}
local function render(parent,index)
    local frame=Instance.new("Frame")
    frame.Name="Emblem"
    frame.BackgroundTransparency=1
    frame.Size=UDim2.fromOffset(82,68)
    frame.Position=UDim2.fromOffset(6,3)
    local paths=art[index]
    local colors={}
    for _,row in paths do colors[row]=Color3.fromHex(row[1]) end
    local function raster(y)
        local pixels=table.create(82)
        for _,row in paths do
            local xList={}
            for i=2,#row,2 do
                local j=i+2>#row and 2 or i+2
                local ay,by=row[i+1],row[j+1]
                if (ay<=y)~=(by<=y) then
                    table.insert(xList,math.round((row[i]+(y-ay)/(by-ay)*(row[j]-row[i]))*.82))
                end
            end
            table.sort(xList)
            for i=1,#xList,2 do
                for x=xList[i]+1,xList[i+1] do pixels[x]=colors[row] end
            end
        end
        return pixels
    end
    for y=0,67 do
        local pixels=raster((y+.5)*100/68)
        local x=1
        while x<=82 do
            if not pixels[x] then
                x+=1
                continue
            end
            local first=x
            local changes={x}
            repeat
                x+=1
                if pixels[x] and pixels[x]~=pixels[x-1] then
                    if #changes==9 then break end
                    table.insert(changes,x)
                end
            until not pixels[x]
            local row=Instance.new("Frame")
            row.BorderSizePixel=0
            row.Size=UDim2.fromOffset(x-first,1)
            row.Position=UDim2.fromOffset(first-1,y)
            row.BackgroundColor3=pixels[first]
            if #changes>1 then
                row.BackgroundColor3=Color3.new(1,1,1)
                local keys={ColorSequenceKeypoint.new(0,pixels[first])}
                for k=2,#changes do
                    local at=(changes[k]-first)/(x-first)
                    table.insert(keys,ColorSequenceKeypoint.new(at-.001,pixels[changes[k-1]]))
                    table.insert(keys,ColorSequenceKeypoint.new(at,pixels[changes[k]]))
                end
                table.insert(keys,ColorSequenceKeypoint.new(1,pixels[x-1]))
                local g=Instance.new("UIGradient")
                g.Color=ColorSequence.new(keys)
                g.Parent=row
            end
            row.Parent=frame
        end
    end
    frame.Parent=parent
end
return render
