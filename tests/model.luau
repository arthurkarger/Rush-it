local fs=require("@lune/fs")
local rb=require("@lune/roblox")
local args=require("@lune/process").args
local place=rb.deserializePlace(fs.readFile(args[1]))
local ws=place:GetService("Workspace")
assert(ws.Baseplate.Anchored and ws.Baseplate.CFrame.Position.Y+ws.Baseplate.Size.Y/2==0)
assert(ws:FindFirstChild("Origin").Duration==0 and ws:FindFirstChild("Origin").Transparency==1)
local rs=place:GetService("ReplicatedStorage")
assert(rs.Cast.ClassName=="RemoteEvent" and rs.Jutsu.Casts.ClassName=="ModuleScript")
local folder=place:GetService("StarterPlayer").StarterPlayerScripts.Jutsu
assert(folder.Player.ClassName=="LocalScript" and not folder.Player.Disabled)
assert(place:GetService("ServerScriptService").Jutsu.Cast.ClassName=="Script")
for _,name in {"Elements","Paths","Stage","Sculpt","Geometry","Hotbar","Glyphs","Ink"} do
    assert(folder:FindFirstChild(name).ClassName=="ModuleScript")
end
print("Place verified",#place:GetDescendants())
