-- One authoritative order for input, emblems, server clocks and animation cues.
local Moves = { keys = { "E", "R", "T", "Y", "G" }, byId = {}, sets = {} }
Moves.range =
    { Bind = 36, Grapple = 58, Restore = 13, Prison = 8, Skip = 18, Blindside = 16, Clutch = 8, Snare = 32 }
Moves.aim = { Knives = 76, Blade = 92, Recall = 36, Splash = 64 }
-- Only a confirmed hit unlocks this shorter recovery. Multi-hits must finish first.
Moves.recovery = {
    Finger = 0.51,
    Pierce = 0.43,
    Chop = 0.40,
    Skip = 0.34,
    Blindside = 0.37,
    Snare = 0.46,
    Clutch = 0.67,
    Fleche = 0.50,
    Grapple = 1.04,
    Restore = 0.61,
    Armor = 0.39,
    Crusher = 0.51,
    Slash = 1.11,
    Knives = 0.55,
    Splash = 0.64,
    Recall = 0.6,
    Bind = 0.74,
}
Moves.air = { Crusher = true, Breaker = true, Slash = true, Impale = true, Skip = true }
-- Launches lead into a single aerial basic attack or one of the air finishers.
Moves.finish = { Ora = 0.34, Muda = 0.35 }
Moves.vaultHit = 0.39
Moves.gripHit = 0.55
Moves.skipHit = 0.23
Moves.tripDelay = 0.24
Moves.tripLife = 5
Moves.tripRadius = 5.5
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
            barrage = Moves.finish[row[1]] ~= nil,
            key = key,
            kind = kind,
        }
        Moves.byId[m.id] = m
        set[key] = m
    end
end
moves("Star Platinum", 0xB483FF, {
    { "Ora", "Ora Barrage", 8, 0.22, 1.4 },
    { "Crusher", "Skull Crusher", 10, 0.42, 0.93 },
    { "Finger", "Star Finger", 12, 0.34, 0.8 },
    { "StarStop", "Time Stop", 31, 0.64, 1.04 },
    { "Beatdown", "Final Ora Ora Barrage", 8, 0.32, 5.12 },
})
moves("The World", 0xFFD050, {
    { "Muda", "Muda Barrage", 8, 0.22, 1.4 },
    { "Knives", "Knife Volley", 9, 0.26, 0.73 },
    { "Skip", "Time Skip", 11, Moves.skipHit, 0.57 },
    { "WorldStop", "Time Stop", 36, 0.79, 1.21 },
    { "Roller", "Road Roller", 8, 0.96, 3.55 },
})
moves("Hierophant Green", 0x57F8AA, {
    { "Snare", "Emerald Snare", 9, 0.18, 0.56 },
    { "Splash", "Emerald Splash", 10, 0.38, 0.99 },
    { "Bind", "Tentacle Bind", 15, 0.45, 0.94 },
    { "Grapple", "Tentacle Grapple", 12, 0.32, 1.16 },
    { "Web", "20 Meter Emerald Splash", 8, 0.72, 1.23 },
})
moves("Silver Chariot", 0x99DDFF, {
    { "Fleche", "Rising Flèche", 8, 0.18, 0.69 },
    { "Pierce", "Piercing Thrust", 10, 0.27, 0.69 },
    { "Armor", "Armor Off", 16, 0.25, 0.59 },
    { "Slash", "Crosscut", 14, 0.21, 1.33 },
    { "Blade", "Last Shot", 8, 0.32, 0.76 },
})
moves("King Crimson", 0xFF547D, {
    { "Blindside", "Blindside", 9, 0.24, 0.62 },
    { "Impale", "Impale", 15, 0.39, 1.1 },
    { "Erase", "Time Erasure", 24, 0.52, 0.86 },
    { "Chop", "Chop", 10, 0.21, 0.62 },
    { "Epitaph", "Fatal Counter", 8, 0.19, 0.5 },
})
moves("Crazy Diamond", 0xFF89B6, {
    { "Clutch", "Diamond Grip", 9, 0.21, 0.87 },
    { "Breaker", "Diamond Breaker", 11, 0.41, 0.92 },
    { "Restore", "Restoration", 16, 0.46, 1.08 },
    { "Recall", "Shard Recall", 12, 0.33, 0.89 },
    { "Prison", "Restorative Beatdown", 8, 0.43, 2.48 },
})
-- Advance in studs, contact height velocity, lateral bias, body lead,
-- torso turn (degrees), anticipation depth. Authored per action, including
-- non-damaging casts. The server alone applies steps and knockback.
Moves.style = {
    Crusher = { 1.84, 9, -0.08, 1, 38, 1.19 },
    Finger = { 0.68, 2, 0, 1, 19, 0.55 },
    Beatdown = { 1.34, 23, 0.05, 1, 34, 1.22 },
    StarStop = { 0, 0, 0, -1, 31, 0.84 },
    Skip = { 0, 45, 0, -1, 49, 0.76 },
    Blindside = { 0, 2, 0.18, 1, 50, 0.84 },
    Snare = { 0, 0, 0, -1, 27, 0.64 },
    Fleche = { 3, 0, 0, 1, 37, 0.95 },
    Clutch = { 1.64, 0, 0, 1, 33, 1.11 },
    Knives = { 0, 0, 0, -1, 39, 0.68 },
    Roller = { 0, 32, 0, 0, 12, 1.16 },
    WorldStop = { 0, 0, 0, 0, 8, 1.25 },
    Splash = { 0, 0, 0, 0, 11, 0.79 },
    Bind = { 0, 0, 0, -1, 34, 0.86 },
    Grapple = { 0, 0, 0, 1, 25, 1.04 },
    Web = { 0, 0, 0, 0, 17, 1.12 },
    Pierce = { 3.65, 5, 0, 1, 36, 0.87 },
    Blade = { 0.52, 12, 0.12, 1, 26, 0.62 },
    Slash = { 1.77, 3, 0.34, 1, 41, 0.75 },
    Armor = { 0, 0, 0, 0, 14, 1 },
    Impale = { 2.15, 19, 0, 1, 43, 1.15 },
    Epitaph = { 0, 0, 0, 1, 15, 0.39 },
    Chop = { 1.11, 1, -0.39, 1, 34, 0.88 },
    Erase = { 0, 0, 0, 1, 42, 0.8 },
    Breaker = { 1.93, 34, 0.14, 1, 40, 1.28 },
    Restore = { 0, 0, 0, 0, 7, 0.52 },
    Recall = { 0, 7, -0.15, 1, 36, 0.82 },
    Prison = { 1.05, 30, 0, 1, 27, 1.23 },
}
-- The visible nodes and the shot origins of the web share this geometry.
function Moves.node(center, i)
    local a = i * math.pi / 4
    return center + Vector3.new(20 * math.cos(a), i % 2 == 0 and 1 or 8, 20 * math.sin(a))
end
return Moves
