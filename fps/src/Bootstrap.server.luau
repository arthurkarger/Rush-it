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
