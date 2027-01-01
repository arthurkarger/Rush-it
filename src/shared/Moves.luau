-- One authoritative order for input, emblems, server clocks and animation cues.
local Moves = { keys = { "E", "R", "T", "Y", "G" }, byId = {}, sets = {} }
Moves.rollerAim = 25
Moves.range = {
    Mirage = 17,
    Melt = 22,
    TwinDISC = 12,
    Bind = 36,
    Grapple = 58,
    Restore = 13,
    Prison = 8,
    Skip = 18,
    Blindside = 16,
    Clutch = 8,
    Snare = 32,
}
Moves.aim = { DiscArc = 30, Knives = 76, Blade = 92, Recall = 36, Splash = 64 }
-- Only a confirmed hit unlocks this shorter recovery. Multi-hits must finish first.
Moves.recovery = {
    Extract = 0.49,
    Melt = 0.78,
    DiscArc = 0.79,
    Mirage = 0.53,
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
Moves.air = { Mirage = true, Crusher = true, Breaker = true, Slash = true, Impale = true, Skip = true }
-- Launches lead into a single aerial basic attack or one of the air finishers.
Moves.finish = { Ora = 0.34, Muda = 0.35 }
-- Geometry is shared by the preview, the authoritative cast and late joiners.
Moves.stopRadius = { StarStop = 28, WorldStop = 46 }
Moves.fissure = { { 0.53, 10, 4.5 }, { 0.64, 16, 5.5 }, { 0.75, 22, 6.5 } }
Moves.crashRadius = 14
Moves.rollerRadius = 22
Moves.rollerEnd = 3.06
function Moves.rollerFront(age)
    return math.min(Moves.rollerRadius, 12 + math.max(0, age - Moves.rollerEnd) * 30)
end
Moves.collapse = 4.59
Moves.oraReach = 15
Moves.heelRadius = 10
Moves.fingerReach = 24
Moves.fork = 5
Moves.knifeBurst = 9
Moves.echoRadius = 8
-- Stop a fast projectile exactly at field entry even when a frame spans both edges.
function Moves.flight(field, pos, vel, dt)
    if not field or not field.center or not Moves.stopRadius[field.id] then
        return dt
    end
    local rel = pos - field.center
    local c = rel:Dot(rel) - Moves.stopRadius[field.id] ^ 2
    if c <= 0.001 then
        return 0
    end
    local a, b = vel:Dot(vel), rel:Dot(vel)
    local disc = b * b - a * c
    if b >= 0 or disc < 0 or a < 0.001 then
        return dt
    end
    return math.min(dt, math.max(0, (-b - math.sqrt(disc)) / a))
end
function Moves.knifeOffset(i, stopped)
    local wing = math.abs(i)
    local span = if stopped then 3.4 else 2.15
    return Vector3.new(i * span, 0.42 + (wing == 0 and 0 or wing == 1 and 2.65 or 1.45), 0)
end
-- Anticipation, a staccato pair of hooks, flurry, rising strike, hammer.
Moves.oraBeats = {
    0.75,
    1.06,
    1.31,
    1.49,
    1.61,
    1.73,
    1.85,
    1.97,
    2.09,
    2.21,
    2.33,
    2.45,
    2.57,
    2.69,
    2.81,
    2.93,
    3.05,
    3.17,
    3.29,
    3.41,
    3.53,
    3.85,
}
-- Shared by the hit arcs, directional trails, and the R6 motion clock.
Moves.cuts = { 0.21, 0.335, 0.505, 0.675, 0.79, 1.01 }
Moves.cutSides = { -1, 1, 0, 1, -1, 0 }
function Moves.cutPhase(age)
    for i = 2, #Moves.cuts do
        local a, b = Moves.cuts[i - 1], Moves.cuts[i]
        if age <= b then
            return i - 2 + math.clamp((age - a) / (b - a), 0, 1)
        end
    end
    return #Moves.cuts - 1
end
Moves.lanceReach = 14
Moves.armorReach = 18
Moves.vaultHit = 0.39
Moves.bladeRadius = 10
Moves.diveRadius = 10
Moves.clampRadius = 8
Moves.hammerRadius = 12
Moves.prisonRadius = 16
Moves.prisonEnd = 2.12
Moves.shardAngle = 0.195
Moves.gripHit = 0.55
Moves.skipHit = 0.23
Moves.tripDelay = 0.24
Moves.tripLife = 5
Moves.tripRadius = 4.65
Moves.gardenRange = 24
Moves.gardenRadius = 20
Moves.gardenClose = 4.2
Moves.gardenEnd = 5.05
Moves.gardenCore = 10
Moves.branchRadius = 11
Moves.swingRadius = 8.5
Moves.eraseWidth = 3.2
Moves.eraseDelay = 0.33
Moves.replyHit = 0.58
Moves.replyEnd = 0.95
Moves.replyRadius = 11
Moves.cutRadius = 12
Moves.spikeRadius = 10
Moves.shotGap = 0.105
function Moves.bloom(pos, axis)
    return { pos, pos + axis * 4.5, pos - axis * 4.5 }
end
function Moves.gem(i)
    local ang = (i - 1) * math.pi * 2 / 3
    return Vector3.new(math.sin(ang) * 3.2, 0.46 + math.cos(ang) * 2.5, 0)
end
function Moves.front(age)
    local f = math.clamp((age - Moves.gardenClose) / (Moves.gardenEnd - Moves.gardenClose), 0, 1)
    return Moves.gardenRadius + (Moves.gardenCore - Moves.gardenRadius) * f
end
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
    { "Ora", "Ora Vortex", 8, 0.22, 1.4 },
    { "Crusher", "Meteor Break", 10, 0.42, 0.93 },
    { "Finger", "Star Pincer", 12, 0.34, 0.8 },
    { "StarStop", "Star Pulse", 31, 0.64, 1.04 },
    { "Beatdown", "Final Orbit", 8, 0.32, 5.12 },
})
moves("The World", 0xFFD050, {
    { "Muda", "Muda Cyclone", 8, 0.22, 1.4 },
    { "Knives", "Knife Crown", 9, 0.26, 0.73 },
    { "Skip", "Rift Step", 11, Moves.skipHit, 0.57 },
    { "WorldStop", "World Stop", 36, 0.79, 1.21 },
    { "Roller", "Road Roller", 8, 0.96, 3.55 },
})
moves("Hierophant Green", 0x57F8AA, {
    { "Snare", "Jade Bloom", 9, 0.18, 0.56 },
    { "Splash", "Prism Volley", 10, 0.38, 0.99 },
    { "Bind", "Vine Relay", 15, 0.45, 0.94 },
    { "Grapple", "Vine Vault", 12, 0.32, 1.16 },
    { "Web", "Emerald Eclipse", 8, 0.72, 1.23 },
})
moves("Silver Chariot", 0x99DDFF, {
    { "Fleche", "Sky Spiral", 8, 0.18, 0.69 },
    { "Pierce", "Needle Rush", 10, 0.27, 0.69 },
    { "Armor", "Mirror Step", 16, 0.25, 0.59 },
    { "Slash", "Six Petals", 14, 0.21, 1.33 },
    { "Blade", "Prism Break", 8, 0.32, 0.76 },
})
moves("King Crimson", 0xFF547D, {
    { "Blindside", "Split Second", 9, 0.24, 0.62 },
    { "Impale", "Fate Breaker", 15, 0.39, 1.1 },
    { "Erase", "Erased Path", 24, 0.52, 0.86 },
    { "Chop", "Cross Cut", 10, 0.21, 0.62 },
    { "Epitaph", "Epitaph Reversal", 8, 0.19, 0.5 },
})
moves("Crazy Diamond", 0xFF89B6, {
    { "Clutch", "Stone Vice", 9, 0.21, 0.87 },
    { "Breaker", "Fault Line", 11, 0.41, 0.92 },
    { "Restore", "Reassemble", 16, 0.46, 1.08 },
    { "Recall", "Shard Fan", 12, 0.33, 0.89 },
    { "Prison", "Cathedral Fall", 8, 0.43, 2.48 },
})
moves("Whitesnake", 0xAA87FF, {
    { "Extract", "Extração", 10, 0.18, 0.71 },
    { "Melt", "Ácido Onírico", 13, 0.25, 1.04 },
    { "DiscArc", "Disco Bumerangue", 9, 0.16, 0.97 },
    { "Mirage", "Miragem", 12, 0.23, 0.75 },
    { "TwinDISC", "Dois DISCs", 8, 0.34, 2.09 },
})
-- One timeline drives the strike sweeps, poses and visible pulses.
Moves.discs = {
    Extract = { 0.18, 0.36 },
    Melt = { 0.25, 0.47, 0.69 },
    DiscArc = { 0.16, 0.44, 0.72 },
    Mirage = { 0.23, 0.40 },
    TwinDISC = { 0.34, 0.54, 0.78, 1.0, 1.28, 1.62 },
}
Moves.acidRadius = { 5.5, 7.5, 9 }
Moves.eclipseRadius = { 11, 10.5, 10, 9.5, 9, 11 }
function Moves.discPoint(c, phase)
    -- Stop at the apex, then accelerate home along the same lane.
    return c.origin.Position + c.dir * (c.range or 30) * (1 - (phase - 1) ^ 2)
end
Moves.byId.Beatdown.beats = Moves.oraBeats
-- Advance in studs, contact height velocity, lateral bias, body lead,
-- torso turn (degrees), anticipation depth. Authored per action, including
-- non-damaging casts. The server alone applies steps and knockback.
Moves.style = {
    Extract = { 1.42, 0, -0.12, 1, 39, 0.72 },
    Melt = { 0.38, 0, 0, -1, 31, 0.96 },
    DiscArc = { 0, 0, 0, 1, 54, 0.85 },
    Mirage = { 0, 0, 0.12, 1, 46, 0.99 },
    TwinDISC = { 0.66, 0, 0, 1, 28, 1.06 },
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
    Armor = { 3.85, 0, 0, 0, 14, 1 },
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
    return center
        + Vector3.new(
            Moves.gardenRadius * math.cos(a),
            i % 2 == 0 and 1 or 8,
            Moves.gardenRadius * math.sin(a)
        )
end
return Moves
