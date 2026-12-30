local players = game:GetService("Players")
players.CharacterAutoLoads = false
if not game:GetService("RunService"):IsStudio()
    and (game.GameId ~= 10795145990 or game.PlaceId ~= 77891325947092) then
    warn("Weapon Test: unexpected destination")
    return
end
local owner
local function admit(player)
    if owner and owner ~= player then
        player:Kick("Este estande já está em uso. Entre em um servidor vazio.")
        return
    end
    owner = player
    player:SetAttribute("RangeReady", true)
end
players.PlayerRemoving:Connect(function(player)
    if player == owner then owner = nil end
end)
players.PlayerAdded:Connect(admit)
for _, player in players:GetPlayers() do admit(player) end

-- Avatar colors are optional. Never hold up input or spawn for an API call.
local function colors(player)
    task.spawn(function()
        local ok,desc=pcall(function()
            return players:GetHumanoidDescriptionFromUserIdAsync(player.UserId)
        end)
        if ok and player.Parent==players then
            player:SetAttribute("RightArmColor",desc.RightArmColor)
            player:SetAttribute("LeftArmColor",desc.LeftArmColor)
        end
    end)
end
players.PlayerAdded:Connect(colors)
for _,player in players:GetPlayers() do colors(player) end
