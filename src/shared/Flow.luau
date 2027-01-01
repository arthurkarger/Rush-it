-- Deterministic timing. Only the server takes input and advances this clock.
local Flow = {
    roster = table.freeze({
        "Star Platinum",
        "The World",
        "Hierophant Green",
        "Silver Chariot",
        "King Crimson",
        "Crazy Diamond",
        "Whitesnake",
    }),
    duration = 4.65,
    reveal = 2.33,
    show = 0.54,
    hide = 0.40,
    comboWindow = 0.88,
    gap = { 0.29, 0.30, 0.335, 0.64 },
    contact = { 0.15, 0.15, 0.17, 0.245 },
    damage = { 5, 5, 6, 11 },
    wind = 0.22,
    beat = 0.083,
    rushCount = 7,
    restoreBeats = { 0.87, 1.27, 1.68 },
    finishHit = 0.22,
    finish = 0.62,
    buffer = 0.17,
    dashTime = 0.205,
    dashBend = math.rad(48),
    preContact = 0.062,
    previewLife = 0.235,
    active = 0.075,
    perfect = 0.2,
    guardMax = 40,
}
-- One beat map for contact, recovery, movement, sound and both R6 rigs.
-- period, reach, radius, final impulse, lift, leading step, recoil side.
local patterns = {
    Whitesnake = { 0.086, 7.65, 2.85, 44, 18, 1.16, 0.16 },
    ["Star Platinum"] = { 0.083, 7.55, 2.85, 49, 25, 1.18, 0 },
    ["The World"] = { 0.091, 7.75, 3.15, 55, 15, 1.05, -0.12 },
    ["Hierophant Green"] = { 0.098, 8.45, 2.70, 39, 21, 0.55, 0.19 },
    ["Silver Chariot"] = { 0.072, 8.00, 2.22, 43, 11, 1.55, 0 },
    ["King Crimson"] = { 0.088, 7.35, 3.06, 51, 18, 1.32, 0.23 },
    ["Crazy Diamond"] = { 0.094, 7.60, 3.20, 46, 32, 1.14, -0.18 },
}
-- Keep advancing gently during network latency. Never speculate past contact.
function Flow.windup(age, cap)
    local lead = cap * 0.68
    if age <= lead then
        return age
    end
    local tail = cap - lead
    return cap - tail * math.exp(-(age - lead) / tail)
end
function Flow.pattern(kind)
    return patterns[kind] or patterns["Star Platinum"]
end
function Flow.rate(kind)
    return Flow.pattern(kind)[1]
end
function Flow.new()
    return { energy = 0, mode = "empty", start = 0, seq = 0, last = -10, combo = 0, hits = 0 }
end
local function switch(s, mode, t)
    s.seq += 1
    s.mode, s.start, s.hits = mode, t, 0
    s.queued, s.strike, s.variant = nil, nil, nil
end
function Flow.take(s, t)
    if s.mode ~= "empty" then
        return false
    end
    switch(s, "carry", t)
    return true
end
-- Arrow rolls are deliberately separate from the combat roster.
local arrows =
    { "Star Platinum", "The World", "Hierophant Green", "Silver Chariot", "King Crimson", "Crazy Diamond" }
function Flow.disc(s, t)
    if s.mode ~= "empty" or s.kind then
        return false
    end
    s.kind = "Whitesnake"
    switch(s, "awakening", t)
    return true
end
function Flow.use(s, t, random)
    if s.mode ~= "carry" then
        return false
    end
    s.kind = arrows[random:NextInteger(1, #arrows)]
    switch(s, "awakening", t)
    return true
end
local function jab(s, t, upper)
    s.combo = if t - s.last <= Flow.comboWindow then s.combo % 4 + 1 else 1
    s.last = t
    switch(s, "jab", t)
    if s.popUntil and t <= s.popUntil then
        s.popUntil = nil
        s.combo, s.variant = 4, "Slam"
    elseif s.combo == 3 and upper and not s.airborne then
        s.variant = "Upper"
    elseif s.combo == 4 then
        s.variant = (s.airborne or (s.followUntil and t <= s.followUntil)) and "Slam" or "Launch"
    end
end
function Flow.input(s, command, t)
    local mode = s.mode
    if command == "toggle" then
        if mode == "off" then
            s.combo = 0
            switch(s, "show", t)
        elseif mode == "idle" or mode == "rush" or mode == "jab" or mode == "finish" then
            switch(s, "hide", t)
        end
    elseif command == "punch" or command == "upper" then
        if mode == "idle" then
            jab(s, t, command == "upper")
        elseif mode == "jab" and s.combo < 4 and t - s.start >= Flow.gap[s.combo] - Flow.buffer then
            s.queued = command
        end
    elseif command == "press" and mode == "idle" then
        s.combo = 0
        s.finishLanded = nil
        switch(s, "rush", t)
    end
end
function Flow.advance(s, t, hit)
    local age, mode = t - s.start, s.mode
    if mode == "awakening" and age >= Flow.duration then
        switch(s, "idle", t)
    elseif mode == "show" and age >= Flow.show then
        switch(s, "idle", t)
    elseif mode == "hide" and age >= Flow.hide then
        switch(s, "off", t)
    elseif mode == "jab" then
        if s.hits == 0 and age >= Flow.contact[s.combo] then
            s.hits = 1
            hit(Flow.damage[s.combo], s.combo == 4)
            if s.mode ~= mode then
                return
            end
        end
        if age >= Flow.gap[s.combo] then
            if s.queued then
                jab(s, t, s.queued == "upper")
            else
                switch(s, "idle", t)
            end
        end
    elseif mode == "rush" then
        -- A single request schedules a fixed sequence, even on touch devices.
        local due = math.min(Flow.rushCount, math.floor((age - Flow.wind) / Flow.rate(s.kind)) + 1)
        if due > s.hits then
            s.hits = due
            hit(1.15, false)
            if s.mode == mode and due == Flow.rushCount then
                switch(s, "finish", t)
            end
        end
    elseif mode == "finish" then
        if age >= Flow.finishHit and s.hits == 0 then
            s.hits = 1
            hit(10, true)
            if s.mode ~= mode then
                return
            end
        end
        if age >= Flow.finish then
            switch(s, "idle", t)
        end
    end
end
return Flow
