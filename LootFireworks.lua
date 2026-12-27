local ADDON = ...

-- ===== Tweak me =====
local GLOW = "Interface\\AddOns\\" .. ADDON .. "\\glow.tga"
local MAX_PARTICLES = 800
local GRAVITY = -160 -- pixels per second^2
local DRAG = 1.6     -- higher = sparks slow down faster

-- Key = item quality (2 uncommon, 3 rare, 4 epic, 5 legendary)
local SHOWS = {
    [2] = { rockets = 2, sparks = 24, speed = 170, color = { 0.2, 1.0, 0.2 } },
    [3] = { rockets = 3, sparks = 36, speed = 230, color = { 0.1, 0.5, 1.0 } },
    [4] = { rockets = 6, sparks = 48, speed = 300, color = { 0.7, 0.25, 1.0 } },
    [5] = { rockets = 10, sparks = 60, speed = 360, color = { 1.0, 0.5, 0.0 } },
}
local GOLD = { rockets = 6, sparks = 48, speed = 300, color = { 1.0, 0.8, 0.2 } }

-- New Year's show: each part launches its rockets spread over "lasts" seconds
local PARTY_COLORS = {
    { 1.0, 0.2, 0.2 }, { 0.2, 1.0, 0.2 }, { 0.1, 0.5, 1.0 }, { 0.7, 0.25, 1.0 },
    { 1.0, 0.5, 0.0 }, { 1.0, 0.8, 0.2 }, { 1.0, 0.3, 0.7 }, { 0.2, 0.9, 0.9 },
}
local GRAND_SHOW = {
    { at = 0, lasts = 14, rockets = 10, sparks = 48, speed = 300, colors = PARTY_COLORS },
    { at = 14, lasts = 18, rockets = 36, sparks = 48, speed = 320, colors = PARTY_COLORS },
    { at = 32, lasts = 16, rockets = 56, sparks = 50, speed = 340, colors = PARTY_COLORS },
    { at = 50, lasts = 10, rockets = 45, sparks = 60, speed = 400, color = { 1.0, 0.8, 0.2 } },
}
-- ====================

local QUALITY_NAMES = { [2] = "uncommon", [3] = "rare", [4] = "epic", [5] = "legendary" }

local MIN_INTENSITY, MAX_INTENSITY = 25, 200 -- percent

local DEFAULTS = {
    enabled = true,
    intensity = 100,
    minQuality = 2,
    loot = true,
    levelUp = true,
    achievements = true,
    newYear = true,
}
local db = DEFAULTS

local stage = CreateFrame("Frame", nil, UIParent)
stage:SetAllPoints(UIParent)
stage:SetFrameStrata("HIGH")
stage:EnableMouse(false)
stage:Hide()

local pool, active, queue = {}, {}, {}

local function spawn(x, y, vx, vy, life, size, color)
    if #active >= MAX_PARTICLES then return end
    local p = table.remove(pool)
    if not p then
        p = { tex = stage:CreateTexture(nil, "OVERLAY") }
        p.tex:SetTexture(GLOW)
        p.tex:SetBlendMode("ADD")
    end
    p.x, p.y, p.vx, p.vy = x, y, vx, vy
    p.life, p.age = life, 0
    p.show = nil
    p.tex:SetSize(size, size)
    p.tex:SetVertexColor(color[1], color[2], color[3])
    p.tex:SetAlpha(1)
    p.tex:ClearAllPoints()
    p.tex:SetPoint("CENTER", stage, "BOTTOMLEFT", x, y)
    p.tex:Show()
    active[#active + 1] = p
    return p
end

local function explode(x, y, show)
    spawn(x, y, 0, 0, 0.35, 180, show.color) -- flash in the center
    for _ = 1, show.sparks do
        local angle = math.random() * 2 * math.pi
        local speed = show.speed * (0.35 + 0.65 * math.random())
        local color = math.random() < 0.2 and { 1, 1, 1 } or show.color
        spawn(x, y, math.cos(angle) * speed, math.sin(angle) * speed,
            0.9 + math.random() * 0.8, 10 + math.random() * 14, color)
    end
end

local function launch(show)
    local w, h = stage:GetWidth(), stage:GetHeight()
    local flight = 0.7 + math.random() * 0.3
    local targetY = h * (0.6 + math.random() * 0.25)
    local p = spawn(w * (0.2 + math.random() * 0.6), 0,
        (math.random() - 0.5) * 80, targetY / flight, flight, 22, { 1, 0.9, 0.6 })
    if p then p.show = show end
end

local function round(value)
    return math.floor(value + 0.5)
end

-- Intensity scales the number of rockets. The sparks per rocket only make up
-- for rounding, so 200% means twice as many sparks in total, not four times.
local function enqueue(show)
    local scale = db.intensity / 100
    local rockets = math.max(1, round(show.rockets * scale))
    local sparks = round(show.rockets * show.sparks * scale / rockets)
    local start = show.at or 0
    local gap = show.lasts and show.lasts / rockets or 0.22
    for i = 1, rockets do
        local color = show.color or show.colors[math.random(#show.colors)]
        queue[#queue + 1] = {
            delay = start + (i - 1) * gap,
            show = { sparks = sparks, speed = show.speed, color = color },
        }
    end
    stage:Show()
end

local function isBusy()
    return #queue > 30 * math.max(1, db.intensity / 100)
end

local function play(show)
    if not isBusy() then enqueue(show) end
end

local banner = stage:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
banner:SetPoint("CENTER", stage, "CENTER", 0, 150)
banner:SetTextScale(2.5)
banner:SetText("Happy New Year!")
banner:SetAlpha(0)

local bannerFade = banner:CreateAnimationGroup()
local fadeIn = bannerFade:CreateAnimation("Alpha")
fadeIn:SetFromAlpha(0)
fadeIn:SetToAlpha(1)
fadeIn:SetDuration(1)
fadeIn:SetOrder(1)
local fadeOut = bannerFade:CreateAnimation("Alpha")
fadeOut:SetFromAlpha(1)
fadeOut:SetToAlpha(0)
fadeOut:SetStartDelay(7)
fadeOut:SetDuration(2)
fadeOut:SetOrder(2)

local function playGrandShow()
    if isBusy() then return end
    for _, part in ipairs(GRAND_SHOW) do enqueue(part) end
    bannerFade:Stop()
    bannerFade:Play()
end

stage:SetScript("OnUpdate", function(self, dt)
    dt = math.min(dt, 0.05)

    for i = #queue, 1, -1 do
        local q = queue[i]
        q.delay = q.delay - dt
        if q.delay <= 0 then
            table.remove(queue, i)
            launch(q.show)
        end
    end

    for i = #active, 1, -1 do
        local p = active[i]
        p.age = p.age + dt
        if p.age >= p.life then
            p.tex:Hide()
            active[i] = active[#active]
            active[#active] = nil
            pool[#pool + 1] = p
            if p.show then explode(p.x, p.y, p.show) end
        else
            if not p.show then -- rockets fly straight, sparks fall
                local brake = math.max(0, 1 - DRAG * dt)
                p.vx = p.vx * brake
                p.vy = p.vy * brake + GRAVITY * dt
                p.tex:SetAlpha(1 - (p.age / p.life) ^ 2)
            end
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.tex:SetPoint("CENTER", self, "BOTTOMLEFT", p.x, p.y)
        end
    end

    if #active == 0 and #queue == 0 then self:Hide() end
end)

-- Addons are not allowed to inspect "secret values"
local function isSecret(value)
    return issecretvalue ~= nil and issecretvalue(value)
end

local function isMine(name, guid)
    local myGuid, myName = UnitGUID("player"), UnitName("player")
    if not isSecret(guid) and not isSecret(myGuid) and guid and guid ~= "" then
        return guid == myGuid
    end
    if isSecret(name) or isSecret(myName) or not name then return false end
    return name:match("^[^-]+") == myName
end

local function say(message)
    print("|cffffcc33Loot Fireworks:|r " .. message)
end

-- ===== Settings menu =====
local category
local settings = {} -- key in db -> setting object of the menu

local function percent(value)
    return round(value) .. "%"
end

local function qualityOptions()
    local container = Settings.CreateControlTextContainer()
    container:Add(2, "Uncommon")
    container:Add(3, "Rare")
    container:Add(4, "Epic")
    container:Add(5, "Legendary")
    return container:GetData()
end

local function createMenu()
    local layout
    category, layout = Settings.RegisterVerticalLayoutCategory("Loot Fireworks")

    local function register(key, name)
        local default = DEFAULTS[key]
        settings[key] = Settings.RegisterAddOnSetting(category, "LootFireworks_" .. key, key, db,
            type(default), name, default)
        return settings[key]
    end

    Settings.CreateCheckbox(category, register("enabled", "Enable fireworks"),
        "Turn all automatic fireworks on or off.")

    local slider = Settings.CreateSliderOptions(MIN_INTENSITY, MAX_INTENSITY, 5)
    slider:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, percent)
    Settings.CreateSlider(category, register("intensity", "Intensity"), slider,
        "How many sparks each show has in total.")

    Settings.CreateDropdown(category, register("minQuality", "Minimum quality"), qualityOptions,
        "Only celebrate looted items of this quality or better.")

    Settings.CreateCheckbox(category, register("loot", "Loot"),
        "Fireworks when you loot a good item.")
    Settings.CreateCheckbox(category, register("levelUp", "Level-ups"),
        "Fireworks when you gain a level.")
    Settings.CreateCheckbox(category, register("achievements", "Achievements"),
        "Fireworks when you earn an achievement.")
    Settings.CreateCheckbox(category, register("newYear", "New Year's show"),
        "A one-minute show at midnight on New Year's Eve (your local time).")

    -- Last argument: no search tags. Tags added by an addon taint the search in the
    -- options, and the game then blocks Blizzard code and blames this addon.
    layout:AddInitializer(CreateSettingsButtonInitializer("Test", "Play demo",
        function() play(SHOWS[4]) end, "Play a demo with the current intensity.", false))

    Settings.RegisterAddOnCategory(category)
end

local function openMenu()
    if InCombatLockdown() then
        say("the settings can't be opened in combat")
    else
        Settings.OpenToCategory(category:GetID())
    end
end
-- =========================

local handlers = {}

function handlers.ADDON_LOADED(name)
    if name ~= ADDON then return end
    LootFireworksDB = LootFireworksDB or {}
    db = LootFireworksDB
    for key, value in pairs(DEFAULTS) do
        if db[key] == nil then db[key] = value end
    end
    createMenu()
end

function handlers.CHAT_MSG_LOOT(text, ...)
    if not (db.enabled and db.loot) or isSecret(text) then return end
    local name, guid = select(4, ...), select(11, ...)
    if not isMine(name, guid) then return end
    local link = text:match("|Hitem:[^|]+|h.-|h")
    if not link then return end
    local item = Item:CreateFromItemLink(link)
    if item:IsItemEmpty() then return end
    item:ContinueOnItemLoad(function()
        local quality = item:GetItemQuality()
        if quality and quality >= db.minQuality then
            play(SHOWS[math.min(quality, 5)])
        end
    end)
end

function handlers.PLAYER_LEVEL_UP()
    if db.enabled and db.levelUp then play(GOLD) end
end

function handlers.ACHIEVEMENT_EARNED()
    if db.enabled and db.achievements then play(GOLD) end
end

local showAfterCombat = false

local function celebrateNewYear()
    showAfterCombat = InCombatLockdown()
    if db.enabled and db.newYear and not showAfterCombat then playGrandShow() end
end

function handlers.PLAYER_LOGIN()
    local wait = time({ year = date("*t").year + 1, month = 1, day = 1, hour = 0 }) - time()
    if wait < 2 * 24 * 60 * 60 then C_Timer.After(wait, celebrateNewYear) end
end

function handlers.PLAYER_REGEN_ENABLED()
    if showAfterCombat then celebrateNewYear() end
end

local events = CreateFrame("Frame")
for event in pairs(handlers) do
    pcall(events.RegisterEvent, events, event) -- in case the client lacks an event
end
events:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)

SLASH_LOOTFIREWORKS1 = "/fireworks"
SLASH_LOOTFIREWORKS2 = "/lootfireworks"
SlashCmdList.LOOTFIREWORKS = function(msg)
    local cmd, arg = msg:lower():match("^%s*(%S*)%s*(%S*)")
    local number = tonumber(arg)
    if cmd == "" then
        openMenu()
    elseif cmd == "test" then
        play(SHOWS[4])
    elseif cmd == "show" then
        playGrandShow()
    elseif SHOWS[tonumber(cmd)] then
        play(SHOWS[tonumber(cmd)])
    elseif cmd == "min" and SHOWS[number] then
        settings.minQuality:SetValue(number)
        say("minimum quality is now " .. QUALITY_NAMES[number])
    elseif cmd == "intensity" and number and number >= MIN_INTENSITY and number <= MAX_INTENSITY then
        settings.intensity:SetValue(round(number))
        say("intensity is now " .. percent(number))
    elseif cmd == "on" or cmd == "off" then
        settings.enabled:SetValue(cmd == "on")
        say(cmd)
    else
        say("/fireworks (settings), /fireworks test (demo), /fireworks show (New Year's show), "
            .. "/fireworks 2-5 (test a quality), /fireworks min 2-5, /fireworks intensity 25-200, /fireworks on/off")
    end
end
