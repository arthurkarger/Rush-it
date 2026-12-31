-- One authoritative order for input, emblems, server clocks and animation cues.
local Moves = { keys = { "E", "R", "T", "Y", "G" }, byId = {}, sets = {} }
Moves.range = { Bind = 36, Grapple = 58, Restore = 13, Prison = 8 }
local function moves(kind, color, list)
    local set = { color = color }
    Moves.sets[kind] = set
    for i, row in list do
        local key = Moves.keys[i]
        local m = {
            id = row[1],
            title = row[2],
            cd = row[3],
            hit = row[4],
            length = row[5],
            key = key,
            kind = kind,
        }
        Moves.byId[m.id] = m
        set[key] = m
    end
end
moves("Star Platinum", 0xB483FF, {
    { "Ora", "Ora Barrage", 8, 0.22, 2.5 },
    { "Crusher", "Skull Crusher", 10, 0.42, 0.93 },
    { "Finger", "Star Finger", 12, 0.34, 0.8 },
    { "Beatdown", "Ora Beatdown", 40, 0.32, 5.12 },
    { "StarStop", "Time Stop", 60, 0.64, 1.04 },
})
moves("The World", 0xFFD050, {
    { "Muda", "Muda Barrage", 8, 0.22, 2.5 },
    { "Kick", "Kick Barrage", 12, 0.26, 1.76 },
    { "Knives", "Knife Throw", 10, 0.32, 0.79 },
    { "Roller", "Road Roller", 45, 0.96, 3.55 },
    { "WorldStop", "Time Stop", 75, 0.79, 1.21 },
})
moves("Hierophant Green", 0x57F8AA, {
    { "Vine", "Stand Barrage", 8, 0.22, 2.5 },
    { "Splash", "Emerald Splash", 10, 0.38, 0.99 },
    { "Bind", "Tentacle Bind", 15, 0.45, 0.94 },
    { "Grapple", "Tentacle Grapple", 12, 0.32, 1.16 },
    { "Web", "20 Meter Emerald Splash", 45, 0.72, 1.23 },
})
moves("Silver Chariot", 0x99DDFF, {
    { "Sword", "Sword Barrage", 8, 0.22, 2.5 },
    { "Pierce", "Piercing Thrust", 10, 0.27, 0.69 },
    { "Blade", "Blade Launch", 15, 0.32, 0.76 },
    { "Slash", "Rapid Slash", 14, 0.21, 1.33 },
    { "Armor", "Armor Off", 45, 0.47, 0.84 },
})
moves("King Crimson", 0xFF547D, {
    { "Crimson", "Crimson Barrage", 8, 0.22, 2.5 },
    { "Impale", "Impale", 15, 0.39, 1.1 },
    { "Epitaph", "Epitaph", 25, 0.19, 0.5 },
    { "Chop", "Chop", 10, 0.21, 0.62 },
    { "Erase", "Time Erasure", 60, 0.52, 0.86 },
})
moves("Crazy Diamond", 0xFF89B6, {
    { "Dora", "Dora Barrage", 8, 0.22, 2.5 },
    { "Breaker", "Diamond Breaker", 11, 0.41, 0.92 },
    { "Restore", "Restoration", 16, 0.46, 1.08 },
    { "Recall", "Shard Recall", 12, 0.33, 0.89 },
    { "Prison", "Rock Prison", 42, 0.43, 2.48 },
})
-- The visible nodes and the shot origins of the web share this geometry.
function Moves.node(center, i)
    local a = i * math.pi / 4
    return center + Vector3.new(20 * math.cos(a), i % 2 == 0 and 1 or 8, 20 * math.sin(a))
end
return Moves
