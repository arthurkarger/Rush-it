local C=require(game:GetService("ReplicatedStorage").RushIt.Shared.Config)
local CP={}
local pads,starts={},{}
function CP.init()
 local map=workspace:WaitForChild("RushItTestEnvironment")
 for _,pad in ipairs(map:GetDescendants()) do
  if pad:IsA("BasePart") and pad:GetAttribute("Checkpoint") then
   table.insert(pads,pad)
   if pad:GetAttribute("Start") then starts[pad:GetAttribute("Area")]=pad end
  end
 end
 for i=1,7 do assert(starts[i],"Pista ausente "..i) end
end
function CP.choose(d,id)
 local pad=starts[id]
 if not pad then return false end
 d.pad=pad d.player:SetAttribute("RushArea",id)
 return true
end
function CP.spawn(d)
 if not d.pad or not d.pad.Parent then CP.choose(d,1) end
 return d.pad.CFrame*CFrame.new(0,C.Rig.Foot+.17,0)
end
function CP.update(d)
 local pos=d.root.Position
 if pos.Y<C.Course.Recovery then return true end
 if not C.Test or not d.onGround then return false end
 for _,pad in ipairs(pads) do
  local q=pad.CFrame:PointToObjectSpace(pos)
  if math.abs(q.X)<=pad.Size.X*.5 and math.abs(q.Z)<=pad.Size.Z*.5 and math.abs(q.Y-C.Rig.Foot)<.85 then
   if d.pad~=pad then d.pad=pad d.player:SetAttribute("RushArea",pad:GetAttribute("Area")) end
   break
  end
 end
 return false
end
return CP
