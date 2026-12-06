local ADDON_NAME, VG = ...

VG.VERSION = "0.12.0"

-- =========================================================================
-- UNIVERSAL 9x9 CLASSIC VANILLA CLASS MATCHUP ENGINE (Auto-Detected)
-- =========================================================================
local CLASS_ORDER = {
    "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
}

local CLASS_META = {
    WARRIOR = { label = "Warrior", short = "War",  hex = "|cffc79c6e" },
    PALADIN = { label = "Paladin", short = "Pal",  hex = "|cfff58cba" },
    HUNTER  = { label = "Hunter",  short = "Hunt", hex = "|cffabd473" },
    ROGUE   = { label = "Rogue",   short = "Rog",  hex = "|cfffff569" },
    PRIEST  = { label = "Priest",  short = "Pri",  hex = "|cffffffff" },
    SHAMAN  = { label = "Shaman",  short = "Sham", hex = "|cff0070de" },
    MAGE    = { label = "Mage",    short = "Mage", hex = "|cff69ccf0" },
    WARLOCK = { label = "Warlock", short = "Lock", hex = "|cff9482c9" },
    DRUID   = { label = "Druid",   short = "Dru",  hex = "|cffff7d0a" },
}

local CLASS_BG_PROFILE = {
    PALADIN = {
        counterShort = "Drain",
        counterFull  = "Mana Drainers (Lock/Hunt/Pri)",
        hardVerdict  = "KITE / DRAIN HELL — Hug Pillars & Support",
        goodVerdict  = "BRAWL LOBBY — Push Mid & Cleanse!",
        mixedVerdict = "MIXED SKIRMISH — Pick Your Targets",
    },
    WARRIOR = {
        counterShort = "Kiter",
        counterFull  = "Hard Kiters (Mage/Hunt/Dru)",
        hardVerdict  = "KITE / ROOT HELL — Stick With Healers",
        goodVerdict  = "MELEE BRAWL — Charge & Cleave!",
        mixedVerdict = "MIXED SKIRMISH — Save Intercept",
    },
    ROGUE = {
        counterShort = "Anti-Stealth",
        counterFull  = "Anti-Stealth / Plate (Hunt/Pal/Dru)",
        hardVerdict  = "PLATE & FLARE LOBBY — Pick Backline",
        goodVerdict  = "CLOTH FEAST — Hunt Backline!",
        mixedVerdict = "MIXED SKIRMISH — Isolate & Vanish",
    },
    MAGE = {
        counterShort = "Dispel",
        counterFull  = "Dispel / Lockout (Lock/Pri/Sham)",
        hardVerdict  = "DISPEL & LOCKOUT HELL — Play Range",
        goodVerdict  = "MELEE TARGETS — Nova & Shatter!",
        mixedVerdict = "MIXED SKIRMISH — Sheep & Control",
    },
    WARLOCK = {
        counterShort = "Fear-Break",
        counterFull  = "Fear Breakers (War/Rog/Sham)",
        hardVerdict  = "FEAR-BREAK HEAVY — Play Peel & DoT",
        goodVerdict  = "ROT LOBBY — Spread DoTs & Drain!",
        mixedVerdict = "MIXED SKIRMISH — Coil & Pressure",
    },
    HUNTER = {
        counterShort = "Sustain",
        counterFull  = "DoT / Sustain (Lock/Pri/Dru)",
        hardVerdict  = "DOT & SUSTAIN HEAVY — Max Range & Viper",
        goodVerdict  = "OPEN FIELD — Kite & Pick Casters!",
        mixedVerdict = "MIXED SKIRMISH — Trap & Control",
    },
    PRIEST = {
        counterShort = "Lockdown",
        counterFull  = "Lockdown / MS (War/Rog/Lock)",
        hardVerdict  = "HEAVY LOCKDOWN — Hug Peel & Dispel",
        goodVerdict  = "CASTER LOBBY — Dispel & Mana Burn!",
        mixedVerdict = "MIXED SKIRMISH — Track Burns & Dispels",
    },
    SHAMAN = {
        counterShort = "Rot/Stun",
        counterFull  = "Rot / Stunlock (Lock/Rog/Hunt)",
        hardVerdict  = "ROT & STUNLOCK HEAVY — Ground & Kite",
        goodVerdict  = "PURGE FEAST — Strip Buffs & Burst!",
        mixedVerdict = "MIXED SKIRMISH — Drop Totems & Purge",
    },
    DRUID = {
        counterShort = "Purge",
        counterFull  = "Dispel / Drain (Lock/Pri/Sham)",
        hardVerdict  = "PURGE & BURN HEAVY — Play Pillar & Shift",
        goodVerdict  = "MELEE & MAGE LOBBY — Root & Kite!",
        mixedVerdict = "MIXED SKIRMISH — Shift & Outlast",
    },
}

-- CLASS_MATRIX[myClass][enemyClass] = { tier = MEAN|SLOG|GOOD, note = tactical cue, counter = BG threat flag }
local CLASS_MATRIX = {
    PALADIN = {
        WARLOCK = { tier = "MEAN", note = "Drain / Fear",         counter = true  },
        MAGE    = { tier = "MEAN", note = "Kite / Nova",          counter = false },
        HUNTER  = { tier = "MEAN", note = "Mana Drain / Kite",    counter = true  },
        PRIEST  = { tier = "MEAN", note = "Mana Burn / Dispel",   counter = true  },
        DRUID   = { tier = "SLOG", note = "Root / Shift Slog",    counter = false },
        SHAMAN  = { tier = "SLOG", note = "Purge / Totem Slog",   counter = false },
        ROGUE   = { tier = "GOOD", note = "Plate / Bubble Food",  counter = false },
        WARRIOR = { tier = "GOOD", note = "Cleanse / Plate Brawl",counter = false },
        PALADIN = { tier = "GOOD", note = "Mirror Brawl",         counter = false },
    },
    WARRIOR = {
        MAGE    = { tier = "MEAN", note = "Root / Kite Hell",     counter = true  },
        HUNTER  = { tier = "MEAN", note = "Deadzone / Trap Kite", counter = true  },
        WARLOCK = { tier = "MEAN", note = "Fear / DoT Rot",       counter = false },
        PALADIN = { tier = "MEAN", note = "Plate / Bubble Wall",  counter = false },
        DRUID   = { tier = "SLOG", note = "Root / Bear Kite",     counter = true  },
        SHAMAN  = { tier = "SLOG", note = "Frost Shock / Totems", counter = false },
        PRIEST  = { tier = "SLOG", note = "Shield / Fear / Burn", counter = false },
        ROGUE   = { tier = "GOOD", note = "Overpower / Plate",    counter = false },
        WARRIOR = { tier = "GOOD", note = "Mirror Brawl",         counter = false },
    },
    ROGUE = {
        PALADIN = { tier = "MEAN", note = "Plate / Bubble / BoP", counter = true  },
        WARRIOR = { tier = "MEAN", note = "Overpower / Bleeds",   counter = false },
        HUNTER  = { tier = "MEAN", note = "Flare / Mark / Kite",  counter = true  },
        DRUID   = { tier = "MEAN", note = "Faerie Fire / Bear",   counter = true  },
        WARLOCK = { tier = "SLOG", note = "Soul Link / DoTs",     counter = false },
        SHAMAN  = { tier = "SLOG", note = "Stun Resist / Totems", counter = false },
        ROGUE   = { tier = "SLOG", note = "Opener Mirror",        counter = false },
        MAGE    = { tier = "GOOD", note = "Vanish / Sprint Pick", counter = false },
        PRIEST  = { tier = "GOOD", note = "Kick / Burst Target",  counter = false },
    },
    MAGE = {
        WARLOCK = { tier = "MEAN", note = "Felhunter / DoTs",     counter = true  },
        HUNTER  = { tier = "MEAN", note = "Range / Viper / Pet",  counter = false },
        PRIEST  = { tier = "MEAN", note = "Dispel / Mana Burn",   counter = true  },
        DRUID   = { tier = "MEAN", note = "Shift Breaks Nova",    counter = false },
        SHAMAN  = { tier = "SLOG", note = "Grounding / Purge",    counter = true  },
        MAGE    = { tier = "SLOG", note = "Counterspell Mirror",  counter = false },
        ROGUE   = { tier = "SLOG", note = "Sprint / Blind / Vanish", counter = false },
        WARRIOR = { tier = "GOOD", note = "Nova / Kite Food",     counter = false },
        PALADIN = { tier = "GOOD", note = "Poly / Kite Control",  counter = false },
    },
    WARLOCK = {
        ROGUE   = { tier = "MEAN", note = "Kick / WotF / Burst",  counter = true  },
        WARRIOR = { tier = "MEAN", note = "Berserker Fear Break", counter = true  },
        SHAMAN  = { tier = "MEAN", note = "Tremor / Purge / Shock", counter = true },
        HUNTER  = { tier = "SLOG", note = "Range / Viper / Pet",  counter = false },
        PRIEST  = { tier = "SLOG", note = "Dispel / Shadow Ward", counter = false },
        WARLOCK = { tier = "SLOG", note = "Drain / Fear Mirror",  counter = false },
        MAGE    = { tier = "GOOD", note = "Felhunter / DoT Rot",  counter = false },
        PALADIN = { tier = "GOOD", note = "Fear / Drain Control", counter = false },
        DRUID   = { tier = "GOOD", note = "Curse / Fear Pressure",counter = false },
    },
    HUNTER = {
        WARLOCK = { tier = "MEAN", note = "DoT / Fear / Pet",     counter = true  },
        DRUID   = { tier = "MEAN", note = "Root / Travel / Bear", counter = true  },
        PRIEST  = { tier = "MEAN", note = "Shield / Mana Burn",   counter = true  },
        PALADIN = { tier = "SLOG", note = "Freedom / Bubble",     counter = false },
        ROGUE   = { tier = "SLOG", note = "Deadzone / Blind",     counter = false },
        SHAMAN  = { tier = "SLOG", note = "Frost Shock / Ground", counter = false },
        HUNTER  = { tier = "SLOG", note = "Mirror Kite",          counter = false },
        WARRIOR = { tier = "GOOD", note = "Trap / Aspect Kite",   counter = false },
        MAGE    = { tier = "GOOD", note = "Outrange / Viper",     counter = false },
    },
    PRIEST = {
        WARLOCK = { tier = "MEAN", note = "Felhunter / Fear / DoT", counter = true },
        ROGUE   = { tier = "MEAN", note = "Kick / Wound / Burst", counter = true  },
        WARRIOR = { tier = "MEAN", note = "Mortal Strike / Break",counter = true  },
        HUNTER  = { tier = "SLOG", note = "Viper Sting / Range",  counter = false },
        SHAMAN  = { tier = "SLOG", note = "Purge / Tremor / Shock", counter = false },
        DRUID   = { tier = "SLOG", note = "Shift / Outlast",      counter = false },
        PRIEST  = { tier = "SLOG", note = "Burn Mirror",          counter = false },
        MAGE    = { tier = "GOOD", note = "Dispel / Burn / Ward", counter = false },
        PALADIN = { tier = "GOOD", note = "Dispel / Mana Burn",   counter = false },
    },
    SHAMAN = {
        WARLOCK = { tier = "MEAN", note = "Curse / Fear / DoTs",  counter = true  },
        HUNTER  = { tier = "MEAN", note = "Viper / Outrange",     counter = true  },
        ROGUE   = { tier = "MEAN", note = "Stunlock / Kick",      counter = true  },
        PRIEST  = { tier = "SLOG", note = "Dispel / Mana Burn",   counter = false },
        DRUID   = { tier = "SLOG", note = "Root / Outlast",       counter = false },
        WARRIOR = { tier = "SLOG", note = "Mortal Strike / Burst",counter = false },
        SHAMAN  = { tier = "SLOG", note = "Purge Mirror",         counter = false },
        MAGE    = { tier = "GOOD", note = "Grounding / Purge",    counter = false },
        PALADIN = { tier = "GOOD", note = "Purge / Totem Control",counter = false },
    },
    DRUID = {
        WARLOCK = { tier = "MEAN", note = "Fear / DoT / Drain",   counter = true  },
        PRIEST  = { tier = "MEAN", note = "Dispel / Mana Burn",   counter = true  },
        SHAMAN  = { tier = "MEAN", note = "Purge / Frost Shock",  counter = true  },
        HUNTER  = { tier = "SLOG", note = "Viper / Track / Kite", counter = false },
        PALADIN = { tier = "SLOG", note = "Bubble / Cleanse Slog",counter = false },
        DRUID   = { tier = "SLOG", note = "Attrition Mirror",     counter = false },
        WARRIOR = { tier = "GOOD", note = "Root / Shift Kite",    counter = false },
        MAGE    = { tier = "GOOD", note = "Shift Breaks Nova",    counter = false },
        ROGUE   = { tier = "GOOD", note = "Faerie Fire / Bear",   counter = false },
    },
}

local MATCHUP = CLASS_MATRIX.PALADIN -- fallback reference only; runtime uses getMatchup() per player class

local COLORS = {
    bg      = { 0.043, 0.063, 0.090, 0.95 },
    panel   = { 0.075, 0.106, 0.149, 0.95 },
    panelHi = { 0.110, 0.160, 0.225, 0.98 },
    border  = { 0.130, 0.195, 0.275, 1.00 },
    cyan    = { 0.220, 0.741, 0.973, 1.00 },
    emerald = { 0.200, 0.830, 0.600, 1.00 },
    amber   = { 0.961, 0.620, 0.043, 1.00 },
    gold    = { 1.000, 0.840, 0.000, 1.00 },
    crimson = { 0.960, 0.360, 0.360, 1.00 },
    danger  = { 1.000, 0.180, 0.180, 1.00 },
    text    = { 0.890, 0.920, 0.960, 1.00 },
    muted   = { 0.540, 0.620, 0.720, 1.00 },
}

local TIER_COLOR = {
    RUN  = COLORS.danger,
    MEAN = COLORS.crimson,
    SLOG = COLORS.amber,
    GOOD = COLORS.emerald,
}

local TIER_HEX = {
    RUN  = "|cffff2a2a",
    MEAN = "|cfff87171",
    SLOG = "|cfff59e0b",
    GOOD = "|cff34d399",
}

local TIER_ORDER = { RUN = 0, MEAN = 1, SLOG = 2, GOOD = 3 }

local THREAT_TTL = 14          -- seconds before an out-of-sight enemy fades off the HUD
local SOUND_COOLDOWN = 18      -- seconds before re-pinging for the same enemy
local ENCOUNTER_GAP = 600      -- 10 min gap to count as a new encounter in history
local MAX_SEEN_ENTRIES = 300   -- cap encounter memory so SavedVariables stays tiny
local MAX_KILL_LOG = 500       -- cap World PvP kill log (exported to Waystone)
local MAX_MAP_EVENTS = 600     -- cap World Map pin/heatmap events (deaths, kills, PvP fights)
local TRAFFIC_DEDUPE_SEC = 900 -- 15 min per-enemy per-zone dedupe so AFK players don't inflate traffic
local FIGHT_PIN_COOLDOWN = 120 -- 2 min per-enemy cooldown so one duel drops 1 skirmish pin, not 40
local ENGAGED_TTL = 30         -- seconds an engaged living enemy stays eligible for death-transition kill detect
local KILL_DEDUPE_WINDOW = 20  -- seconds to dedupe/merge UNIT_HEALTH + HONOR_GAIN for the same victim
local TWINK_THRESHOLD_PCT = 30 -- +30% above expected quest-green HP triggers Twink Alert
local RUN_LEVEL_DIFF = 6       -- +6 levels above you (up through ?? Skull) triggers [RUN]

-- =========================================================================
-- SAFE HELPERS (WoW: Forever 1.60.1 secret-value & combat guards)
-- =========================================================================
local function isSecret(v)
    return issecretvalue and issecretvalue(v)
end

local function safeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    if isSecret(a) then a = nil end
    if isSecret(b) then b = nil end
    if isSecret(c) then c = nil end
    return a, b, c
end

-- Classic Vanilla expected quest-green Max HP curves by armor/health class archetype
local HP_ANCHORS = {
    CLOTH  = { {1,65}, {10,210}, {20,470}, {30,880},  {40,1420}, {50,2100}, {60,2950} },
    MEDIUM = { {1,80}, {10,245}, {20,560}, {30,1050}, {40,1680}, {50,2480}, {60,3450} },
    HEAVY  = { {1,90}, {10,275}, {20,640}, {30,1180}, {40,1900}, {50,2800}, {60,3900} },
}

local CLASS_HP_GROUP = {
    MAGE = "CLOTH", PRIEST = "CLOTH", WARLOCK = "CLOTH",
    HUNTER = "MEDIUM", ROGUE = "MEDIUM", SHAMAN = "MEDIUM", DRUID = "MEDIUM",
    WARRIOR = "HEAVY", PALADIN = "HEAVY",
}

local function expectedClassHP(classFile, level, isBearForm)
    if type(level) ~= "number" or level < 1 then return nil end
    local up = (type(classFile) == "string") and classFile:upper():gsub("%s+", "") or ""
    local grp = CLASS_HP_GROUP[up] or "MEDIUM"
    local pts = HP_ANCHORS[grp]
    local lvl = math.max(1, math.min(60, level))
    local base = pts[#pts][2]
    for i = 1, #pts - 1 do
        local l1, h1 = pts[i][1], pts[i][2]
        local l2, h2 = pts[i + 1][1], pts[i + 1][2]
        if lvl >= l1 and lvl <= l2 then
            local t = (lvl - l1) / math.max(1, l2 - l1)
            base = math.floor(h1 + (h2 - h1) * t + 0.5)
            break
        end
    end
    if up == "DRUID" and isBearForm then
        base = math.floor(base * 1.45 + 0.5)
    end
    return base
end

local function evaluateTwinkHP(unit, classFile, level)
    if type(level) ~= "number" or level < 15 then return nil, nil, nil, false end
    local maxHP = safeCall(UnitHealthMax, unit)
    if type(maxHP) ~= "number" or maxHP <= 0 then return nil, nil, nil, false end
    local pType = safeCall(UnitPowerType, unit)
    local isBear = (type(classFile) == "string" and classFile:upper() == "DRUID" and pType == 1)
    local baseHP = expectedClassHP(classFile, level, isBear)
    if not baseHP or baseHP <= 0 then return maxHP, nil, nil, false end
    local pctAbove = ((maxHP - baseHP) / baseHP) * 100
    return maxHP, baseHP, pctAbove, (pctAbove >= TWINK_THRESHOLD_PCT)
end

local function formatHP(hp)
    if type(hp) ~= "number" or hp <= 0 then return "--" end
    if hp >= 1000 then return string.format("%.1fk", hp / 1000) end
    return tostring(math.floor(hp + 0.5))
end

local function styleBox(frame, bg, border)
    if not frame or not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    bg = bg or COLORS.bg
    border = border or COLORS.border
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.95)
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

local function attachTooltip(frame, tipProvider, anchor)
    if not frame then return end
    frame._tipProvider = tipProvider
    frame._tipAnchor = anchor or "ANCHOR_TOP"
    if not frame._tipHooked then
        frame._tipHooked = true
        frame:HookScript("OnEnter", function(self)
            local p = self._tipProvider
            if not p then return end
            GameTooltip:SetOwner(self, self._tipAnchor or "ANCHOR_TOP")
            if type(p) == "function" then
                p(self)
            elseif type(p) == "table" then
                if p.title then
                    GameTooltip:AddLine(p.title, 0.22, 0.74, 0.97)
                end
                if type(p.lines) == "table" then
                    for _, line in ipairs(p.lines) do
                        if type(line) == "table" then
                            GameTooltip:AddLine(line[1], line[2] or 0.82, line[3] or 0.88, line[4] or 0.94, true)
                        else
                            GameTooltip:AddLine(tostring(line), 0.82, 0.88, 0.94, true)
                        end
                    end
                end
            end
            GameTooltip:Show()
        end)
        frame:HookScript("OnLeave", function()
            GameTooltip:Hide()
        end)
    end
end

local function makeButton(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    styleBox(b, COLORS.panel, COLORS.border)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetFont(STANDARD_TEXT_FONT, 9, "")
    fs:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3], 1)
    fs:SetText(label)
    b._label = fs
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3], 0.9)
    end)
    b:SetScript("OnLeave", function(self)
        local c = self._active and COLORS.cyan or COLORS.border
        self:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end)
    b:SetScript("OnClick", onClick)
    function b:SetActive(flag)
        self._active = flag and true or false
        if flag then
            self:SetBackdropColor(0.09, 0.19, 0.28, 1)
            self:SetBackdropBorderColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3], 1)
            self._label:SetTextColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3], 1)
        else
            self:SetBackdropColor(COLORS.panel[1], COLORS.panel[2], COLORS.panel[3], 1)
            self:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
            self._label:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3], 1)
        end
    end
    return b
end

local function normKey(s)
    if type(s) ~= "string" then return "" end
    return s:lower():match("^%s*(.-)%s*$") or ""
end

local NON_BG_CITIES = {
    ["ironforge"] = true,
    ["stormwind city"] = true,
    ["darnassus"] = true,
    ["orgrimmar"] = true,
    ["undercity"] = true,
    ["thunder bluff"] = true,
    ["shattrath city"] = true,
    ["dalaran"] = true,
    ["azeroth"] = true,
}

local function isInBattleground()
    if not IsInInstance then return false end
    local ok, inInst, instType = pcall(IsInInstance)
    return ok and inInst and instType == "pvp"
end

local function getBattlegroundName()
    if not isInBattleground() then return nil end
    if GetInstanceInfo then
        local ok, instName, instType = pcall(GetInstanceInfo)
        if ok and instType == "pvp" and type(instName) == "string" and instName ~= "" and not isSecret(instName) then
            if not NON_BG_CITIES[normKey(instName)] then
                return instName
            end
        end
    end
    local z = GetRealZoneText and safeCall(GetRealZoneText) or ""
    if type(z) == "string" and z ~= "" and not NON_BG_CITIES[normKey(z)] then
        return z
    end
    return nil
end

local function isInAnyInstance()
    if not IsInInstance then return false end
    local ok, inInst = pcall(IsInInstance)
    return ok and inInst == true
end

local cachedPlayerClass = nil

local function getPlayerClassToken()
    if cachedPlayerClass and CLASS_MATRIX[cachedPlayerClass] then
        return cachedPlayerClass
    end
    local _, cf = safeCall(UnitClass, "player")
    if type(cf) == "string" then
        local up = cf:upper():gsub("%s+", "")
        if CLASS_MATRIX[up] then
            cachedPlayerClass = up
            return up
        end
    end
    return "WARRIOR"
end

local function getPlayerCharKey()
    local nm = safeCall(UnitName, "player") or "Player"
    local rm = safeCall(GetRealmName) or "Forever"
    return tostring(nm) .. "-" .. tostring(rm)
end

local function getCharMatchupOverrides(create)
    if not VG.db then return nil end
    if type(VG.db.matchupOverrides) ~= "table" then
        if not create then return nil end
        VG.db.matchupOverrides = {}
    end
    local key = getPlayerCharKey()
    if type(VG.db.matchupOverrides[key]) ~= "table" then
        if not create then return nil end
        VG.db.matchupOverrides[key] = {}
    end
    return VG.db.matchupOverrides[key]
end

local function getBGProfile(classToken)
    local myClass = classToken or getPlayerClassToken()
    return CLASS_BG_PROFILE[myClass] or CLASS_BG_PROFILE.WARRIOR
end

local function normalizeClassToken(classFile)
    if type(classFile) ~= "string" then return nil end
    local up = classFile:upper():gsub("%s+", "")
    if CLASS_META[up] then return up end
    for tok, meta in pairs(CLASS_META) do
        if meta.label:upper() == up or meta.short:upper() == up then
            return tok
        end
    end
    return nil
end

local function getMatchup(classFile, forcePlayerClass)
    local tok = normalizeClassToken(classFile)
    if tok then
        local myClass = forcePlayerClass or getPlayerClassToken()
        local row = CLASS_MATRIX[myClass] or MATCHUP
        local base = row[tok]
        local meta = CLASS_META[tok]
        if base and meta then
            local ov = (not forcePlayerClass) and getCharMatchupOverrides(false) or nil
            local customTier = ov and ov[tok]
            local tier = (customTier == "MEAN" or customTier == "SLOG" or customTier == "GOOD") and customTier or base.tier
            return {
                classToken  = tok,
                tier        = tier,
                defaultTier = base.tier,
                overridden  = (customTier ~= nil and customTier ~= base.tier),
                label       = meta.label,
                short       = meta.short,
                hex         = meta.hex,
                note        = base.note,
                counter     = base.counter and true or false,
                drainer     = base.counter and true or false,
            }
        end
    end
    return {
        classToken = nil, tier = "SLOG", defaultTier = "SLOG", overridden = false,
        label = tostring(classFile or "Unknown"), short = "?", hex = "|cff94a3b8",
        note = "Unknown", counter = false, drainer = false,
    }
end

-- Expose for automated verification & optional cross-addon bridges
VG.CLASS_ORDER = CLASS_ORDER
VG.CLASS_META = CLASS_META
VG.CLASS_MATRIX = CLASS_MATRIX
VG.CLASS_BG_PROFILE = CLASS_BG_PROFILE
VG.GetMatchup = getMatchup
VG.GetPlayerClassToken = getPlayerClassToken
VG.GetBGProfile = getBGProfile

-- Forever 1.60.1 First+Last name resolver (UnitName returns only first name; GetUnitName(u,true) returns "First Last")
local function getFullPlayerName(unit)
    local full = safeCall(GetUnitName, unit, true)
    if type(full) == "string" and full ~= "" then
        local cleaned = full:gsub("%s*%-%s*[^%s]+$", "")
        if cleaned ~= "" then return cleaned end
    end
    local pvp = safeCall(UnitPVPName, unit)
    if type(pvp) == "string" and pvp ~= "" then return pvp end
    return safeCall(UnitName, unit)
end

local function getCurrentZone()
    local z = safeCall(GetRealZoneText)
    if type(z) == "string" and z ~= "" then return z end
    z = safeCall(GetZoneText)
    return (type(z) == "string" and z ~= "") and z or "Azeroth"
end

local function getCurrentSubZone()
    local sz = safeCall(GetSubZoneText)
    return (type(sz) == "string") and sz or ""
end

local function formatAgo(ts)
    if type(ts) ~= "number" or ts <= 0 then return "" end
    local d = math.max(0, time() - ts)
    if d < 60 then return "just now"
    elseif d < 3600 then return math.floor(d / 60) .. "m ago"
    elseif d < 86400 then return math.floor(d / 3600) .. "h ago"
    else return math.floor(d / 86400) .. "d ago" end
end

local function initDB()
    if type(VigilanceDB) ~= "table" then VigilanceDB = {} end
    if VigilanceDB.sound == nil then VigilanceDB.sound = true end
    if VigilanceDB.rivalPing == nil then VigilanceDB.rivalPing = true end
    if VigilanceDB.onlyAtOrAbove == nil then VigilanceDB.onlyAtOrAbove = true end
    if VigilanceDB.enabled == nil then VigilanceDB.enabled = true end
    -- Breaker Panel module switches (new keys). Traffic & briefings used to ride on the
    -- `enabled` radar toggle, so seed them from it to preserve each user's current behavior.
    local legacyRadarOn = (VigilanceDB.enabled ~= false)
    if VigilanceDB.targetAlert == nil then VigilanceDB.targetAlert = true end
    if VigilanceDB.twinkAlerts == nil then VigilanceDB.twinkAlerts = true end
    if VigilanceDB.entryBriefing == nil then VigilanceDB.entryBriefing = legacyRadarOn end
    if VigilanceDB.mapOverlay == nil then VigilanceDB.mapOverlay = true end
    if VigilanceDB.trackTraffic == nil then VigilanceDB.trackTraffic = legacyRadarOn end
    if VigilanceDB.trackKD == nil then VigilanceDB.trackKD = true end
    if VigilanceDB.bgForecast == nil then VigilanceDB.bgForecast = true end
    if VigilanceDB.unitTooltips == nil then VigilanceDB.unitTooltips = true end
    if VigilanceDB.shiftOnlyTooltips == nil then VigilanceDB.shiftOnlyTooltips = false end
    if VigilanceDB.loginBanner == nil then VigilanceDB.loginBanner = false end
    if type(VigilanceDB.threatPos) ~= "table" then
        VigilanceDB.threatPos = { point = "TOP", x = 0, y = -110 }
    end
    if type(VigilanceDB.bgPos) ~= "table" then
        VigilanceDB.bgPos = { point = "TOPRIGHT", x = -220, y = -110 }
    end
    if type(VigilanceDB.grudges) ~= "table" then VigilanceDB.grudges = {} end
    if type(VigilanceDB.guildGrudges) ~= "table" then VigilanceDB.guildGrudges = {} end
    if type(VigilanceDB.seen) ~= "table" then VigilanceDB.seen = {} end
    if type(VigilanceDB.kills) ~= "table" then VigilanceDB.kills = {} end
    if type(VigilanceDB.traffic) ~= "table" then VigilanceDB.traffic = {} end
    if type(VigilanceDB.mapEvents) ~= "table" then VigilanceDB.mapEvents = {} end
    if type(VigilanceDB.mapMode) ~= "string" then VigilanceDB.mapMode = "ALL" end
    if type(VigilanceDB.matchupOverrides) ~= "table" then VigilanceDB.matchupOverrides = {} end
    if VigilanceDB.showMinimap == nil then VigilanceDB.showMinimap = true end
    if type(VigilanceDB.minimapAngle) ~= "number" then VigilanceDB.minimapAngle = 144 end
    if type(VigilanceDB.pvpRecord) ~= "table" then VigilanceDB.pvpRecord = {} end
    local pr = VigilanceDB.pvpRecord
    if type(pr.world) ~= "table" then pr.world = {} end
    if type(pr.world.kills) ~= "number" then pr.world.kills = 0 end
    if type(pr.world.deaths) ~= "number" then pr.world.deaths = 0 end
    if type(pr.world.deathLog) ~= "table" then pr.world.deathLog = {} end
    if type(pr.bg) ~= "table" then pr.bg = {} end
    if type(pr.bg.kills) ~= "number" then pr.bg.kills = 0 end
    if type(pr.bg.hks) ~= "number" then pr.bg.hks = 0 end
    if type(pr.bg.deaths) ~= "number" then pr.bg.deaths = 0 end
    if type(pr.bg.matches) ~= "number" then pr.bg.matches = 0 end
    if type(pr.bg.wins) ~= "number" then pr.bg.wins = 0 end
    if type(pr.bg.losses) ~= "number" then pr.bg.losses = 0 end
    if type(pr.bg.matchLog) ~= "table" then pr.bg.matchLog = {} end

    -- One-time v0.7.0 backfill of historical World PvP kills & PVP_DEATH mapEvents
    if not pr.backfilledV070 then
        pr.backfilledV070 = true
        if #VigilanceDB.kills > pr.world.kills then
            pr.world.kills = #VigilanceDB.kills
        end
        if #pr.world.deathLog == 0 then
            for _, ev in ipairs(VigilanceDB.mapEvents) do
                if type(ev) == "table" and ev.kind == "PVP_DEATH" then
                    table.insert(pr.world.deathLog, {
                        t = ev.t or 0,
                        killer = ev.name or "Enemy Player",
                        guild = "",
                        classLabel = ev.classLabel or "Unknown",
                        level = (type(ev.level) == "number" and ev.level > 0) and ev.level or nil,
                        isSkull = (ev.level == -1),
                        zone = ev.zone or "Azeroth",
                        subZone = "",
                    })
                end
            end
            if #pr.world.deathLog > pr.world.deaths then
                pr.world.deaths = #pr.world.deathLog
            end
        end
    end

    -- One-time v0.7.1 cleanup of bogus 0/0/0 LOSS spam entries caused by GetActiveMatchWinner() returning 0 mid-match
    if not pr.bgSpamCleanV071 then
        pr.bgSpamCleanV071 = true
        local cleaned = {}
        local totKB, totHK, totD, totW, totL = 0, 0, 0, 0, 0
        for _, m in ipairs(pr.bg.matchLog) do
            if type(m) == "table" then
                local hasStats = ((m.kb or 0) > 0 or (m.hk or 0) > 0 or (m.deaths or 0) > 0 or (m.dmg or 0) > 0 or (m.heal or 0) > 0)
                if hasStats then
                    table.insert(cleaned, m)
                    totKB = totKB + (m.kb or 0)
                    totHK = totHK + (m.hk or 0)
                    totD  = totD  + (m.deaths or 0)
                    if m.result == "WIN" then totW = totW + 1
                    elseif m.result == "LOSS" then totL = totL + 1 end
                end
            end
        end
        pr.bg.matchLog = cleaned
        pr.bg.matches = #cleaned
        pr.bg.kills = totKB
        pr.bg.hks = totHK
        pr.bg.deaths = totD
        pr.bg.wins = totW
        pr.bg.losses = totL
    end

    -- Cleanup any phantom non-BG city entries (e.g. stale "Ironforge" 0/0/0 LIVE logged during BG load/exit transition)
    local nowT = time()
    local hadPhantom = false
    local prunedBG = {}
    for _, m in ipairs(pr.bg.matchLog) do
        if type(m) == "table" then
            local hasStats = ((m.kb or 0) > 0 or (m.hk or 0) > 0 or (m.deaths or 0) > 0 or (m.dmg or 0) > 0 or (m.heal or 0) > 0)
            local isCity = NON_BG_CITIES[normKey(m.bgName or "")] and true or false
            local isStaleEmptyLive = (m.result == "LIVE") and (not hasStats) and ((nowT - (m.updatedAt or m.t or 0)) > 2700)
            if (isCity and not hasStats) or isStaleEmptyLive then
                hadPhantom = true
            else
                table.insert(prunedBG, m)
            end
        end
    end
    if hadPhantom then
        local totKB, totHK, totD, totW, totL = 0, 0, 0, 0, 0
        for _, m in ipairs(prunedBG) do
            totKB = totKB + (m.kb or 0)
            totHK = totHK + (m.hk or 0)
            totD  = totD  + (m.deaths or 0)
            if m.result == "WIN" then totW = totW + 1
            elseif m.result == "LOSS" then totL = totL + 1 end
        end
        pr.bg.matchLog = prunedBG
        pr.bg.matches = #prunedBG
        pr.bg.kills = totKB
        pr.bg.hks = totHK
        pr.bg.deaths = totD
        pr.bg.wins = totW
        pr.bg.losses = totL
    end
    VG.db = VigilanceDB
end

-- =========================================================================
-- ENEMY TRAFFIC HEATMAP (Session-Buffered -> Flushed to SavedVariables on Logout)
-- =========================================================================
local sessionTraffic = {}     -- [zone][hour 0..23] = { m = mins, e = uniqueEnemySightings }
local trafficSeenWindow = {}  -- ["zone|normName"] = timestamp (15m dedupe)
local trafficTickAccum = 0

local VTraffic = { active = nil, ready = false }

function VTraffic.Finish(reason)
    local v = VTraffic.active
    if not v or not VG.db then return end
    v.seconds = math.max(0, GetTime() - v.startedClock)
    v.startedClock = nil
    v.endedAt = time()
    v.interrupted = reason ~= "zone"
    if type(VG.db.trafficVisits) ~= "table" then VG.db.trafficVisits = {} end
    local visits = VG.db.trafficVisits[v.zone]
    if type(visits) ~= "table" then visits = {}; VG.db.trafficVisits[v.zone] = visits end
    table.insert(visits, v)
    while #visits > 2 do table.remove(visits, 1) end
    VTraffic.active = nil
end

function VTraffic.Sync(partialStart)
    if not VG.db or not VTraffic.ready then return end
    local enabled = VG.db.trackTraffic ~= false
    local zone = enabled and not isInAnyInstance() and getCurrentZone() or nil
    if zone == "" or zone == "Azeroth" then zone = nil end
    local active = VTraffic.active
    if active and active.zone ~= zone then
        VTraffic.Finish(enabled and zone and "zone" or "interrupted")
    end
    if zone and not VTraffic.active then
        VTraffic.active = {
            zone = zone, startedAt = time(), startedClock = GetTime(),
            sightings = 0, partialStart = partialStart and true or false,
        }
    end
end

function VTraffic.Recent(zone)
    local result = {}
    local visits = VG.db and VG.db.trafficVisits and VG.db.trafficVisits[zone]
    if type(visits) == "table" then
        for i = math.max(1, #visits - 1), #visits do
            if type(visits[i]) == "table" then table.insert(result, visits[i]) end
        end
    end
    local active = VTraffic.active
    if active and active.zone == zone then
        table.insert(result, {
            startedAt = active.startedAt, seconds = math.max(0, GetTime() - active.startedClock),
            sightings = active.sightings, partialStart = active.partialStart, ongoing = true,
        })
    end
    while #result > 2 do table.remove(result, 1) end
    return result
end

function VTraffic.Summary(zone)
    local visits = VTraffic.Recent(zone)
    if #visits == 0 then return "Recent visits: none recorded" end
    local seconds, sightings, partial = 0, 0, false
    for _, v in ipairs(visits) do
        seconds = seconds + (tonumber(v.seconds) or 0)
        sightings = sightings + (tonumber(v.sightings) or 0)
        partial = partial or v.ongoing or v.partialStart or v.interrupted
    end
    local rate = seconds > 0 and sightings * 3600 / seconds or nil
    local label = seconds < 600 and "low sample" or (rate >= 4 and "dangerous" or (rate >= 1 and "active" or "low traffic"))
    local latest = visits[#visits]
    local when = latest.ongoing and "ongoing" or formatAgo(latest.endedAt)
    return string.format("Last %d visit%s: %s (%s; %d sightings in %.1fm%s; %s)",
        #visits, #visits == 1 and "" or "s", rate and string.format("%.1f/hr", rate) or "rate unavailable",
        label, sightings, seconds / 60, partial and "; partial" or "", when)
end

function VTraffic.AddTooltip(zone)
    GameTooltip:AddLine(VTraffic.Summary(zone), 0.85, 0.90, 0.95, true)
    for _, v in ipairs(VTraffic.Recent(zone)) do
        local state = v.ongoing and "ongoing" or formatAgo(v.endedAt)
        if v.ongoing or v.partialStart or v.interrupted then state = state .. ", partial" end
        GameTooltip:AddLine(string.format("  %s: %d sightings in %.1fm", state, v.sightings or 0, (v.seconds or 0) / 60), 0.58, 0.64, 0.72, true)
    end
end

local function getCurrentHour()
    local h = date and tonumber(date("%H"))
    return (type(h) == "number" and h >= 0 and h <= 23) and h or 0
end

local function ensureSessionBucket(zone, hour)
    if not zone or zone == "" or zone == "Azeroth" then return nil end
    local zt = sessionTraffic[zone]
    if not zt then
        zt = {}
        sessionTraffic[zone] = zt
    end
    local b = zt[hour]
    if not b then
        b = { m = 0, e = 0 }
        zt[hour] = b
    end
    return b
end

local function tickTrafficMinute()
    if not VG.db or VG.db.trackTraffic == false then return end
    VTraffic.Sync(true)
    if isInAnyInstance() then return end
    local zone = getCurrentZone()
    if not zone or zone == "" or zone == "Azeroth" then return end
    local b = ensureSessionBucket(zone, getCurrentHour())
    if b then
        b.m = (b.m or 0) + 1
    end
end

local function recordTrafficEnemy(name, zone)
    if not VG.db or VG.db.trackTraffic == false then return end
    if isInAnyInstance() then return end
    VTraffic.Sync(true)
    local nk = normKey(name)
    if nk == "" or not zone or zone == "" or zone == "Azeroth" then return end
    local now = time()
    local dKey = zone .. "|" .. nk
    local prevT = trafficSeenWindow[dKey]
    if prevT and (now - prevT) < TRAFFIC_DEDUPE_SEC then
        return
    end
    trafficSeenWindow[dKey] = now
    if VTraffic.active and VTraffic.active.zone == zone then
        VTraffic.active.sightings = VTraffic.active.sightings + 1
    end
    local b = ensureSessionBucket(zone, getCurrentHour())
    if b then
        b.e = (b.e or 0) + 1
    end
end

local function flushSessionTrafficToDB()
    if not VG.db then return end
    if type(VG.db.traffic) ~= "table" then VG.db.traffic = {} end
    for zone, hours in pairs(sessionTraffic) do
        if type(hours) == "table" then
            local dz = VG.db.traffic[zone]
            if type(dz) ~= "table" then
                dz = {}
                VG.db.traffic[zone] = dz
            end
            for hr, b in pairs(hours) do
                if type(b) == "table" and ((b.m or 0) > 0 or (b.e or 0) > 0) then
                    local dbB = dz[hr]
                    if type(dbB) ~= "table" then
                        dbB = { m = 0, e = 0 }
                        dz[hr] = dbB
                    end
                    -- If enemy spotted before first 60s minute tick elapsed, credit 1 min so rate stays finite
                    local addM = (b.m or 0)
                    if addM == 0 and (b.e or 0) > 0 then addM = 1 end
                    dbB.m = (dbB.m or 0) + addM
                    dbB.e = (dbB.e or 0) + (b.e or 0)
                end
            end
        end
    end
    sessionTraffic = {}
end

-- =========================================================================
-- WORLD MAP DEATH & PVP HEATMAP OVERLAY (Taint-Free Canvas Pins + Continent Bubbles)
-- =========================================================================
local mapOverlay = nil
local mapToolbar = nil
local mapPins = {}
local mapBubbles = {}
local mapHooked = false
local mapPreviewEvents = nil
local lastFightPinByKey = {}

local function getPlayerMapCoords()
    if isInAnyInstance() then return nil, nil, nil end
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then
        return nil, nil, nil
    end
    local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not okM or isSecret(mapID) or type(mapID) ~= "number" or mapID <= 0 then
        return nil, nil, nil
    end
    local okP, pos = pcall(C_Map.GetPlayerMapPosition, mapID, "player")
    if not okP or type(pos) ~= "table" then return mapID, nil, nil end
    local x = tonumber(pos.x)
    local y = tonumber(pos.y)
    if not x or not y or (x == 0 and y == 0) then return mapID, nil, nil end
    x = math.floor(x * 10000 + 0.5) / 10000
    y = math.floor(y * 10000 + 0.5) / 10000
    return mapID, x, y
end

local refreshMapOverlay -- forward declaration
local getCombinedTrafficZones -- forward declaration
local getStanding -- forward declaration

local function recordMapEvent(kind, who, classLabel, level, guild)
    if not VG.db or type(VG.db.mapEvents) ~= "table" then return nil end
    if isInAnyInstance() then return nil end
    local mapID, x, y = getPlayerMapCoords()
    if not mapID or not x or not y then return nil end

    local ev = {
        t       = time(),
        kind    = kind, -- "PVP_KILL" | "PVP_DEATH" | "PVE_DEATH" | "PVP_FIGHT"
        mapID   = mapID,
        x       = x,
        y       = y,
        zone    = getCurrentZone(),
        subZone = getCurrentSubZone(),
        who     = (type(who) == "string" and who ~= "") and who or nil,
        guild   = (type(guild) == "string" and guild ~= "") and guild or nil,
        class   = (type(classLabel) == "string" and classLabel ~= "") and classLabel or nil,
        level   = (type(level) == "number") and level or nil,
        myLvl   = safeCall(UnitLevel, "player") or 1,
        char    = getFullPlayerName("player") or safeCall(UnitName, "player") or "Player",
    }
    table.insert(VG.db.mapEvents, ev)
    while #VG.db.mapEvents > MAX_MAP_EVENTS do
        table.remove(VG.db.mapEvents, 1)
    end
    if refreshMapOverlay and WorldMapFrame and WorldMapFrame:IsShown() then
        refreshMapOverlay()
    end
    return ev
end

local function mapEventMatchesMode(ev, mode)
    if mode == "OFF" then return false end
    if mode == "ALL" then return true end
    if mode == "PVP" then
        return ev.kind == "PVP_KILL" or ev.kind == "PVP_DEATH" or ev.kind == "PVP_FIGHT"
    end
    if mode == "DEATHS" then
        return ev.kind == "PVP_DEATH" or ev.kind == "PVE_DEATH"
    end
    return true
end

local function ensureMapOverlayFrames()
    if not WorldMapFrame or not WorldMapFrame.GetCanvas then return false end
    local canvas = WorldMapFrame:GetCanvas()
    if not canvas then return false end

    if not mapOverlay then
        local ov = CreateFrame("Frame", "VigilanceMapOverlay", canvas)
        ov:SetAllPoints(canvas)
        ov:SetFrameLevel(2520)
        ov:EnableMouse(false)
        mapOverlay = ov
    end

    if not mapToolbar then
        local host = WorldMapFrame.ScrollContainer or WorldMapFrame
        local bar = CreateFrame("Frame", "VigilanceMapToolbar", host, "BackdropTemplate")
        bar:SetSize(372, 24)
        bar:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 10, 10)
        bar:SetFrameStrata("HIGH")
        bar:SetFrameLevel(200)
        bar:EnableMouse(true)
        styleBox(bar, COLORS.bg, COLORS.cyan)

        local lbl = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        lbl:SetPoint("LEFT", 7, 0)
        lbl:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        lbl:SetTextColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3], 1)
        lbl:SetText("VIG MAP:")

        local modes = {
            { key = "ALL",    label = "ALL",    w = 34 },
            { key = "PVP",    label = "PVP",    w = 34 },
            { key = "DEATHS", label = "DEATHS", w = 52 },
            { key = "OFF",    label = "OFF",    w = 32 },
        }
        bar._btns = {}
        local prev = lbl
        for idx, m in ipairs(modes) do
            local b = makeButton(bar, m.label, m.w, 16, function()
                if VG.db then VG.db.mapMode = m.key end
                if refreshMapOverlay then refreshMapOverlay() end
            end)
            b:SetPoint("LEFT", prev, "RIGHT", (idx == 1) and 6 or 3, 0)
            b._label:SetFont(STANDARD_TEXT_FONT, 8, "")
            bar._btns[m.key] = b
            prev = b
        end

        local stat = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        stat:SetPoint("LEFT", prev, "RIGHT", 8, 0)
        stat:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
        stat:SetJustifyH("RIGHT")
        stat:SetWordWrap(false)
        stat:SetFont(STANDARD_TEXT_FONT, 9, "")
        stat:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
        bar._stat = stat

        mapToolbar = bar
    end
    return true
end

-- Shared zone-pin tooltip handlers (one closure for all pins; per-pin data stored on the frame)
local function onMapPinEnter(self)
    local ev = self._ev
    if type(ev) ~= "table" then return end
    local viewedName = self._viewedName or ""
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if ev.kind == "PVP_KILL" then
        GameTooltip:AddLine("WORLD PVP KILL" .. (ev.isPreview and " (Preview)" or ""), 0.20, 0.83, 0.60)
    elseif ev.kind == "PVP_DEATH" then
        GameTooltip:AddLine("WORLD PVP DEATH" .. (ev.isPreview and " (Preview)" or ""), 1.00, 0.22, 0.22)
    elseif ev.kind == "PVE_DEATH" then
        GameTooltip:AddLine("PVE DEATH" .. (ev.isPreview and " (Preview)" or ""), 0.72, 0.78, 0.86)
    else
        GameTooltip:AddLine("WORLD PVP SKIRMISH" .. (ev.isPreview and " (Preview)" or ""), 0.96, 0.62, 0.04)
    end
    if self._standing == "RIVAL" then
        local pGrudge = self._pGrudge
        local gNote = self._gNote
        local wl = pGrudge and string.format(" · %dW-%dL", pGrudge.wins or 0, pGrudge.losses or 0) or ""
        local srcTag = (self._gSrc == "GUILD") and "GUILD RIVAL" or "RIVAL"
        GameTooltip:AddDoubleLine("Grudge Standing:", "[" .. srcTag .. wl .. "]", 0.75, 0.82, 0.90, 1.00, 0.84, 0.00)
        if type(gNote) == "string" and gNote ~= "" then
            GameTooltip:AddLine("  Note: \"" .. gNote .. "\"", 1.00, 0.84, 0.00, true)
        end
    end
    if ev.who then
        local lvlS = (ev.level == -1) and "??" or (ev.level and ("L" .. tostring(ev.level)) or "")
        local clS = ev.class and (" " .. ev.class) or ""
        GameTooltip:AddDoubleLine("Opponent:", string.format("%s (%s%s)", ev.who, lvlS, clS),
            0.75, 0.82, 0.90, 1, 1, 1)
    end
    local loc = (ev.subZone and ev.subZone ~= "" and ev.subZone ~= ev.zone)
        and (tostring(ev.zone or viewedName) .. " — " .. ev.subZone) or tostring(ev.zone or viewedName)
    GameTooltip:AddDoubleLine("Spot:", string.format("%s (%.1f, %.1f)", loc, (ev.x or 0) * 100, (ev.y or 0) * 100),
        0.75, 0.82, 0.90, 0.85, 0.90, 0.95)
    if ev.myLvl then
        GameTooltip:AddDoubleLine("Character:", string.format("%s (L%d) · %s", tostring(ev.char or "You"), ev.myLvl, formatAgo(ev.t)),
            0.75, 0.82, 0.90, 0.58, 0.64, 0.72)
    end
    GameTooltip:Show()
end

local function onMapPinLeave()
    GameTooltip:Hide()
end

refreshMapOverlay = function()
    if not VG.db or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    if VG.db.mapOverlay == false then
        -- Breaker OFF: overlay (pins + continent bubbles are its children) and toolbar stay hidden
        if mapOverlay then mapOverlay:Hide() end
        if mapToolbar then mapToolbar:Hide() end
        return
    end
    if not ensureMapOverlayFrames() then return end

    local mode = VG.db.mapMode or "ALL"
    if mapToolbar and mapToolbar._btns then
        for k, b in pairs(mapToolbar._btns) do b:SetActive(k == mode) end
        mapToolbar:Show()
    end

    for _, pin in ipairs(mapPins) do pin:Hide() end
    for _, bub in ipairs(mapBubbles) do bub:Hide() end

    if mode == "OFF" then
        mapOverlay:Hide()
        if mapToolbar and mapToolbar._stat then
            mapToolbar._stat:SetText("Overlay hidden")
        end
        return
    end

    local canvas = WorldMapFrame:GetCanvas()
    local cw = canvas and canvas:GetWidth() or 0
    local ch = canvas and canvas:GetHeight() or 0
    if cw <= 10 or ch <= 10 then return end

    local viewedMapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID() or nil
    if not viewedMapID then return end

    local mapInfo = C_Map and C_Map.GetMapInfo and safeCall(C_Map.GetMapInfo, viewedMapID)
    local mapType = mapInfo and mapInfo.mapType or 3
    local viewedName = (mapInfo and mapInfo.name) or ""

    -- Combine saved mapEvents with temporary /vig maptest preview events (if active)
    local srcEvents = {}
    for _, ev in ipairs(VG.db.mapEvents or {}) do
        if type(ev) == "table" and mapEventMatchesMode(ev, mode) then
            table.insert(srcEvents, ev)
        end
    end
    if type(mapPreviewEvents) == "table" then
        for _, ev in ipairs(mapPreviewEvents) do
            if type(ev) == "table" and mapEventMatchesMode(ev, mode) then
                table.insert(srcEvents, ev)
            end
        end
    end

    -- Lookup traffic rate by zone name for tooltips & scorecard
    local trafficByZone = {}
    for _, tr in ipairs(getCombinedTrafficZones()) do
        trafficByZone[tr.zone] = tr
    end

    mapOverlay:SetFrameLevel(2520)
    mapOverlay:Show()

    -- Mode A: Zone map -> plot exact (x, y) pins
    local directEvents = {}
    for _, ev in ipairs(srcEvents) do
        if ev.mapID == viewedMapID then
            table.insert(directEvents, ev)
        end
    end

    if mapType == 3 or #directEvents > 0 then
        local kCnt, pdCnt, pveCnt, fCnt = 0, 0, 0, 0
        for idx, ev in ipairs(directEvents) do
            if ev.kind == "PVP_KILL" then kCnt = kCnt + 1
            elseif ev.kind == "PVP_DEATH" then pdCnt = pdCnt + 1
            elseif ev.kind == "PVE_DEATH" then pveCnt = pveCnt + 1
            elseif ev.kind == "PVP_FIGHT" then fCnt = fCnt + 1 end

            local standing, gNote, gSrc = nil, nil, nil
            if ev.who then
                local gGuess = ev.guild
                if (not gGuess or gGuess == "") and VG.db and VG.db.seen then
                    local sRec = VG.db.seen[normKey(ev.who)]
                    if type(sRec) == "table" and sRec.guild then gGuess = sRec.guild end
                end
                standing, gNote, gSrc = getStanding(ev.who, gGuess)
            end
            local isRivalPin = (standing == "RIVAL")
            local pGrudge = (isRivalPin and ev.who and VG.db and VG.db.grudges) and VG.db.grudges[normKey(ev.who)] or nil

            local pin = mapPins[idx]
            if not pin then
                pin = CreateFrame("Button", nil, mapOverlay, "BackdropTemplate")
                pin:EnableMouse(true)
                local sk = pin:CreateTexture(nil, "OVERLAY")
                sk:SetAllPoints(pin)
                sk:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Skull")
                pin._skull = sk
                local rt = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
                rt:SetPoint("BOTTOMRIGHT", 4, -3)
                rt:SetFont(STANDARD_TEXT_FONT, 8, "OUTLINE")
                rt:SetTextColor(1.00, 0.84, 0.00, 1)
                rt:SetText("R")
                pin._rivalTag = rt
                pin:SetScript("OnEnter", onMapPinEnter)
                pin:SetScript("OnLeave", onMapPinLeave)
                mapPins[idx] = pin
            end
            pin._ev = ev
            pin._standing = standing
            pin._gNote = gNote
            pin._gSrc = gSrc
            pin._pGrudge = pGrudge
            pin._viewedName = viewedName

            pin:ClearAllPoints()
            pin:SetPoint("CENTER", mapOverlay, "TOPLEFT", (ev.x or 0.5) * cw, -((ev.y or 0.5) * ch))
            pin:SetFrameLevel(isRivalPin and 2528 or 2525)

            if ev.kind == "PVP_DEATH" then
                pin:SetSize(isRivalPin and 18 or 16, isRivalPin and 18 or 16)
                if isRivalPin then
                    styleBox(pin, { 0.12, 0.04, 0.04, 0.85 }, COLORS.gold)
                else
                    pin:SetBackdrop(nil)
                end
                pin._skull:SetVertexColor(1.00, 0.20, 0.20, 1.00)
                pin._skull:Show()
            elseif ev.kind == "PVE_DEATH" then
                pin:SetSize(14, 14)
                pin:SetBackdrop(nil)
                pin._skull:SetVertexColor(0.72, 0.78, 0.86, 0.92)
                pin._skull:Show()
            elseif ev.kind == "PVP_KILL" then
                pin:SetSize(isRivalPin and 13 or 11, isRivalPin and 13 or 11)
                pin._skull:Hide()
                styleBox(pin, { 0.16, 0.85, 0.55, 0.95 }, isRivalPin and COLORS.gold or { 0.04, 0.18, 0.12, 1 })
            else -- PVP_FIGHT
                pin:SetSize(isRivalPin and 12 or 10, isRivalPin and 12 or 10)
                pin._skull:Hide()
                styleBox(pin, { 0.96, 0.62, 0.04, 0.92 }, isRivalPin and COLORS.gold or { 0.25, 0.14, 0.02, 1 })
            end
            if pin._rivalTag then
                pin._rivalTag:SetShown(isRivalPin)
            end

            pin:Show()
        end

        if mapToolbar and mapToolbar._stat then
            local tr = trafficByZone[viewedName]
            local trStr = tr and string.format(" · all %.1f/hr%s", tr.ratePerHr or 0, tr.lowSample and " low sample" or "")
                or " · traffic unknown"
            local prevTag = mapPreviewEvents and " [TEST]" or ""
            mapToolbar._stat:SetText(string.format("%dK · %dD · %dF%s%s", kCnt, pdCnt + pveCnt, fCnt, trStr, prevTag))
        end
        return
    end

    -- Mode B: Continent / World map -> project per-zone Heat Bubbles via C_Map.GetMapRectOnMap
    if (mapType == 1 or mapType == 2) and C_Map and C_Map.GetMapRectOnMap then
        local byZoneMap = {}
        local maxTotal = 1
        for _, ev in ipairs(srcEvents) do
            if ev.mapID then
                local g = byZoneMap[ev.mapID]
                if not g then
                    g = { mapID = ev.mapID, zone = ev.zone or ("Map #" .. ev.mapID), kills = 0, pvpDeaths = 0, pveDeaths = 0, fights = 0, total = 0, recent = {} }
                    byZoneMap[ev.mapID] = g
                end
                g.total = g.total + 1
                if ev.kind == "PVP_KILL" then g.kills = g.kills + 1
                elseif ev.kind == "PVP_DEATH" then g.pvpDeaths = g.pvpDeaths + 1
                elseif ev.kind == "PVE_DEATH" then g.pveDeaths = g.pveDeaths + 1
                elseif ev.kind == "PVP_FIGHT" then g.fights = g.fights + 1 end
                table.insert(g.recent, ev)
                if g.total > maxTotal then maxTotal = g.total end
            end
        end

        local bIdx = 0
        local totalShown = 0
        for zMapID, g in pairs(byZoneMap) do
            local okR, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, zMapID, viewedMapID)
            if okR and type(minX) == "number" and type(maxX) == "number" and type(minY) == "number" and type(maxY) == "number" and maxX > minX and maxY > minY then
                bIdx = bIdx + 1
                totalShown = totalShown + g.total
                local cx = (minX + maxX) * 0.5
                local cy = (minY + maxY) * 0.5
                local bub = mapBubbles[bIdx]
                if not bub then
                    bub = CreateFrame("Button", nil, mapOverlay, "BackdropTemplate")
                    bub:EnableMouse(true)
                    local txt = bub:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                    txt:SetPoint("CENTER")
                    txt:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
                    bub._txt = txt
                    mapBubbles[bIdx] = bub
                end

                local ratio = g.total / math.max(1, maxTotal)
                local sz = math.floor(26 + (ratio * 28) + 0.5)
                bub:SetSize(sz, sz)
                bub:ClearAllPoints()
                bub:SetPoint("CENTER", mapOverlay, "TOPLEFT", cx * cw, -(cy * ch))
                bub:SetFrameLevel(2525)

                local deaths = g.pvpDeaths + g.pveDeaths
                local fill, border, txtCol
                if mode == "DEATHS" then
                    fill = (g.pvpDeaths > 0) and { 0.85, 0.14, 0.14, 0.42 } or { 0.55, 0.62, 0.72, 0.38 }
                    border = (g.pvpDeaths > 0) and COLORS.danger or COLORS.muted
                    txtCol = (g.pvpDeaths > 0) and { 1.0, 0.45, 0.45 } or COLORS.text
                elseif mode == "PVP" then
                    if g.kills >= g.pvpDeaths and g.kills > 0 then
                        fill, border, txtCol = { 0.12, 0.68, 0.46, 0.40 }, COLORS.emerald, COLORS.emerald
                    elseif g.pvpDeaths > 0 then
                        fill, border, txtCol = { 0.85, 0.14, 0.14, 0.42 }, COLORS.danger, { 1.0, 0.45, 0.45 }
                    else
                        fill, border, txtCol = { 0.85, 0.54, 0.04, 0.40 }, COLORS.amber, COLORS.amber
                    end
                else
                    if deaths > g.kills and deaths > g.fights then
                        fill, border, txtCol = { 0.85, 0.14, 0.14, 0.40 }, COLORS.danger, { 1.0, 0.45, 0.45 }
                    elseif g.kills >= g.fights and g.kills > 0 then
                        fill, border, txtCol = { 0.12, 0.68, 0.46, 0.38 }, COLORS.emerald, COLORS.emerald
                    else
                        fill, border, txtCol = { 0.85, 0.54, 0.04, 0.38 }, COLORS.amber, COLORS.amber
                    end
                end
                styleBox(bub, fill, border)
                bub._txt:SetTextColor(txtCol[1], txtCol[2], txtCol[3], 1)
                if mode == "DEATHS" then
                    bub._txt:SetText(tostring(deaths) .. "D")
                elseif mode == "PVP" then
                    bub._txt:SetText(tostring(g.kills + g.pvpDeaths + g.fights))
                else
                    bub._txt:SetText(tostring(g.total))
                end

                bub:SetScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                    GameTooltip:AddLine(g.zone .. " — Vigilance Heatmap", 0.22, 0.74, 0.97)
                    GameTooltip:AddDoubleLine("World PvP Kills:", tostring(g.kills), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                    GameTooltip:AddDoubleLine("World PvP Deaths:", tostring(g.pvpDeaths), 0.75, 0.82, 0.90, 1.00, 0.25, 0.25)
                    GameTooltip:AddDoubleLine("PvE Deaths:", tostring(g.pveDeaths), 0.75, 0.82, 0.90, 0.72, 0.78, 0.86)
                    GameTooltip:AddDoubleLine("PvP Skirmishes:", tostring(g.fights), 0.75, 0.82, 0.90, 0.96, 0.62, 0.04)
                    local tr = trafficByZone[g.zone]
                    if tr then
                        GameTooltip:AddDoubleLine("Recorded Traffic:", string.format("%.1f/hr (%d sightings in %dm)", tr.ratePerHr or 0, tr.totalEnemies or 0, tr.totalMins),
                            0.75, 0.82, 0.90, 0.22, 0.74, 0.97)
                        if tr.lowSample then
                            GameTooltip:AddLine("Low sample: fewer than 10 minutes recorded.", 0.96, 0.62, 0.04, true)
                        end
                        GameTooltip:AddLine("Aggregate traffic has no visit dates. Low traffic does not mean safe. Aggregate sightings may credit a minimum of 1 minute.", 0.58, 0.64, 0.72, true)
                    else
                        GameTooltip:AddLine("Traffic unknown: no recorded data. This does not mean safe.", 0.58, 0.64, 0.72, true)
                    end
                    VTraffic.AddTooltip(g.zone)
                    if #g.recent > 0 then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine("Recent Events:", 0.58, 0.64, 0.72)
                        for rIdx = #g.recent, math.max(1, #g.recent - 3), -1 do
                            local re = g.recent[rIdx]
                            local tag = (re.kind == "PVP_KILL" and "Kill") or (re.kind == "PVP_DEATH" and "PvP Death") or (re.kind == "PVE_DEATH" and "PvE Death") or "Skirmish"
                            local detail = re.who and (tag .. " vs " .. re.who) or tag
                            GameTooltip:AddDoubleLine("  " .. detail, formatAgo(re.t), 0.85, 0.90, 0.95, 0.58, 0.64, 0.72)
                        end
                    end
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Click zone on map to zoom in for exact (x, y) pins.", 0.50, 0.58, 0.68, true)
                    GameTooltip:Show()
                end)
                bub:SetScript("OnLeave", function() GameTooltip:Hide() end)
                bub:SetScript("OnClick", function()
                    if WorldMapFrame and WorldMapFrame.SetMapID then
                        pcall(WorldMapFrame.SetMapID, WorldMapFrame, zMapID)
                    end
                end)
                bub:Show()
            end
        end
        if mapToolbar and mapToolbar._stat then
            local prevTag = mapPreviewEvents and " [TEST]" or ""
            mapToolbar._stat:SetText(string.format("%d zones · %d events%s", bIdx, totalShown, prevTag))
        end
    else
        if mapToolbar and mapToolbar._stat then
            mapToolbar._stat:SetText("0 events here")
        end
    end
end

local function hookWorldMap()
    if mapHooked or not WorldMapFrame then return end
    mapHooked = true
    WorldMapFrame:HookScript("OnShow", function()
        C_Timer.After(0.05, refreshMapOverlay)
    end)
    if hooksecurefunc and WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
            C_Timer.After(0.05, refreshMapOverlay)
        end)
    end
end

function VG.ToggleMapPreview()
    if mapPreviewEvents then
        mapPreviewEvents = nil
        print("|cff38bdf8[Vigilance]|r Map preview cleared.")
        if refreshMapOverlay then refreshMapOverlay() end
        return
    end
    local mapID, px, py = getPlayerMapCoords()
    mapID = mapID or 1455 -- Stranglethorn Vale fallback
    px = px or 0.38
    py = py or 0.32
    local z = getCurrentZone()
    local me = safeCall(UnitName, "player") or "You"
    local now = time()
    local clamp = function(v) return math.max(0.08, math.min(0.92, v)) end
    mapPreviewEvents = {
        { t = now - 120,  kind = "PVP_KILL",  mapID = mapID, x = clamp(px + 0.04), y = clamp(py - 0.03), zone = z, who = "Kragthar Bloodfang", class = "Hunter", level = 36, myLvl = 35, char = me, isPreview = true },
        { t = now - 360,  kind = "PVP_DEATH", mapID = mapID, x = clamp(px - 0.05), y = clamp(py + 0.04), zone = z, who = "Bwajamon Husher",    class = "Priest", level = 48, myLvl = 35, char = me, isPreview = true },
        { t = now - 900,  kind = "PVE_DEATH", mapID = mapID, x = clamp(px + 0.02), y = clamp(py + 0.06), zone = z, myLvl = 35, char = me, isPreview = true },
        { t = now - 1800, kind = "PVP_FIGHT", mapID = mapID, x = clamp(px - 0.03), y = clamp(py - 0.05), zone = z, who = "Keymaster Vinz",     class = "Warlock", level = 37, myLvl = 35, char = me, isPreview = true },
        -- Extra sample zones so zooming out to Continent shows multi-zone heat bubbles!
        { t = now - 2400, kind = "PVP_DEATH", mapID = 1441, x = 0.45, y = 0.52, zone = "Thousand Needles", who = "Bwajamon Husher", class = "Priest", level = 48, myLvl = 35, char = me, isPreview = true },
        { t = now - 2600, kind = "PVP_KILL",  mapID = 1441, x = 0.50, y = 0.55, zone = "Thousand Needles", who = "Shadow Priest",   class = "Priest", level = 33, myLvl = 35, char = me, isPreview = true },
        { t = now - 3200, kind = "PVP_FIGHT", mapID = 1446, x = 0.51, y = 0.29, zone = "Tanaris",          who = "Dr Freeze",       class = "Mage",   level = 45, myLvl = 35, char = me, isPreview = true },
        { t = now - 3600, kind = "PVP_KILL",  mapID = 1431, x = 0.61, y = 0.44, zone = "Duskwood",         who = "Stabbinz Quick",  class = "Rogue",  level = 30, myLvl = 30, char = me, isPreview = true },
    }
    print("|cff38bdf8[Vigilance]|r Map preview ON — press M to see zone pins & right-click to zoom out for continent heat bubbles! Run /vig maptest again to clear.")
    if refreshMapOverlay then refreshMapOverlay() end
end

getCombinedTrafficZones = function()
    local merged = {}
    local function addTable(src)
        if type(src) ~= "table" then return end
        for zone, hours in pairs(src) do
            if type(zone) == "string" and type(hours) == "table" then
                local mz = merged[zone]
                if not mz then mz = {}; merged[zone] = mz end
                for hr, b in pairs(hours) do
                    local hNum = tonumber(hr)
                    if hNum and hNum >= 0 and hNum <= 23 and type(b) == "table" then
                        local mb = mz[hNum]
                        if not mb then mb = { m = 0, e = 0 }; mz[hNum] = mb end
                        mb.m = mb.m + (tonumber(b.m) or 0)
                        mb.e = mb.e + (tonumber(b.e) or 0)
                    end
                end
            end
        end
    end
    addTable(VG.db and VG.db.traffic)
    addTable(sessionTraffic)

    local list = {}
    for zone, hours in pairs(merged) do
        local totM, totE = 0, 0
        local blocks = {
            Night = { m = 0, e = 0 }, -- 00-05
            Morn  = { m = 0, e = 0 }, -- 06-11
            Aftn  = { m = 0, e = 0 }, -- 12-17
            Prime = { m = 0, e = 0 }, -- 18-23
        }
        local peakHr, peakRate = nil, -1
        local quietHr, quietRate = nil, 1e9
        for hr = 0, 23 do
            local b = hours[hr]
            if b and (b.m > 0 or b.e > 0) then
                local effM = math.max(1, b.m)
                totM = totM + effM
                totE = totE + b.e
                local bk = (hr < 6) and blocks.Night or ((hr < 12) and blocks.Morn or ((hr < 18) and blocks.Aftn or blocks.Prime))
                bk.m = bk.m + effM
                bk.e = bk.e + b.e
                local rate = (b.e / effM) * 60
                if effM >= 3 then
                    if rate > peakRate then peakRate = rate; peakHr = hr end
                    if rate < quietRate then quietRate = rate; quietHr = hr end
                end
            end
        end
        if totM > 0 then
            table.insert(list, {
                zone = zone,
                totalMins = totM,
                totalEnemies = totE,
                ratePerHr = (totE / totM) * 60,
                lowSample = (totM < 10),
                blocks = blocks,
                hours = hours,
                peakHr = peakHr,
                peakRate = (peakRate >= 0) and peakRate or nil,
                quietHr = quietHr,
                quietRate = (quietRate < 1e8) and quietRate or nil,
            })
        end
    end
    table.sort(list, function(a, b)
        if a.lowSample ~= b.lowSample then return not a.lowSample end
        if a.ratePerHr ~= b.ratePerHr then return a.ratePerHr > b.ratePerHr end
        if a.totalEnemies ~= b.totalEnemies then return a.totalEnemies > b.totalEnemies end
        return a.totalMins > b.totalMins
    end)
    return list
end

-- =========================================================================
-- GRUDGE BOOK & ENCOUNTER MEMORY HELPERS
-- =========================================================================
getStanding = function(name, guild)
    if not VG.db then return nil, nil, nil end
    local nk = normKey(name)
    if nk ~= "" and VG.db.grudges[nk] then
        local g = VG.db.grudges[nk]
        return g.tag, g.note, "PLAYER"
    end
    local gk = normKey(guild)
    if gk ~= "" and VG.db.guildGrudges[gk] then
        local g = VG.db.guildGrudges[gk]
        return g.tag, g.note, "GUILD"
    end
    return nil, nil, nil
end

local function pruneSeenHistory()
    if not VG.db or type(VG.db.seen) ~= "table" then return end
    local list = {}
    for k, v in pairs(VG.db.seen) do
        if type(v) == "table" then
            table.insert(list, { k = k, t = v.lastSeen or 0 })
        end
    end
    if #list <= MAX_SEEN_ENTRIES then return end
    table.sort(list, function(a, b) return a.t > b.t end)
    for i = MAX_SEEN_ENTRIES + 1, #list do
        local key = list[i].k
        -- Never prune players who are in the Grudge Book
        if not (VG.db.grudges and VG.db.grudges[key]) then
            VG.db.seen[key] = nil
        end
    end
end

local function recordEncounter(name, level, classLabel, guild)
    if not VG.db or type(VG.db.seen) ~= "table" then return nil end
    local nk = normKey(name)
    if nk == "" then return nil end
    local now = time()
    local zone = getCurrentZone()
    local rec = VG.db.seen[nk]
    if type(rec) ~= "table" then
        rec = {
            name = name,
            guild = guild or "",
            level = level,
            classLabel = classLabel or "",
            zone = zone,
            prevZone = nil,
            prevLevel = nil,
            count = 1,
            firstSeen = now,
            lastSeen = now,
        }
        VG.db.seen[nk] = rec
        pruneSeenHistory()
        return rec
    end

    local isNewEncounter = ((now - (rec.lastSeen or 0)) >= ENCOUNTER_GAP) or (rec.zone and rec.zone ~= zone)
    if isNewEncounter then
        if rec.zone and rec.zone ~= "" and rec.zone ~= zone then
            rec.prevZone = rec.zone
        end
        if rec.level and level and rec.level ~= level then
            rec.prevLevel = rec.level
        end
        rec.count = (rec.count or 1) + 1
    end
    rec.name = name
    if guild and guild ~= "" then rec.guild = guild end
    if level and level > 0 then rec.level = level end
    if classLabel and classLabel ~= "" then rec.classLabel = classLabel end
    rec.zone = zone
    rec.lastSeen = now
    return rec
end

local function setPlayerGrudge(name, tag, note, classLabel, guild)
    if not VG.db then return end
    local nk = normKey(name)
    if nk == "" then return end
    if not tag or tag == "" then
        VG.db.grudges[nk] = nil
        print("|cff38bdf8[Vigilance]|r Cleared Grudge Book tag for " .. tostring(name) .. ".")
        return
    end
    local seenRec = VG.db.seen and VG.db.seen[nk]
    VG.db.grudges[nk] = {
        name = name,
        tag = tag,
        note = (note and note ~= "") and note or "",
        classLabel = classLabel or (seenRec and seenRec.classLabel) or "",
        guild = guild or (seenRec and seenRec.guild) or "",
        addedAt = time(),
    }
    local hex = (tag == "RIVAL") and "|cffffd700" or "|cff38bdf8"
    local noteStr = (note and note ~= "") and (" — \"" .. note .. "\"") or ""
    print(string.format("|cff38bdf8[Vigilance]|r Marked %s as %s%s|r%s.", tostring(name), hex, tag, noteStr))
end

local function setGuildGrudge(guild, tag, note)
    if not VG.db then return end
    local gk = normKey(guild)
    if gk == "" then return end
    if not tag or tag == "" then
        VG.db.guildGrudges[gk] = nil
        print("|cff38bdf8[Vigilance]|r Cleared Grudge Book tag for <" .. tostring(guild) .. ">.")
        return
    end
    VG.db.guildGrudges[gk] = {
        guild = guild,
        tag = tag,
        note = (note and note ~= "") and note or "",
        addedAt = time(),
    }
    local hex = (tag == "RIVAL") and "|cffffd700" or "|cff38bdf8"
    local noteStr = (note and note ~= "") and (" — \"" .. note .. "\"") or ""
    print(string.format("|cff38bdf8[Vigilance]|r Marked guild <%s> as %s%s|r%s.", tostring(guild), hex, tag, noteStr))
end

-- =========================================================================
-- ENEMY GUILD VENDETTA ROLLUP + ZONE/BG ENTRY BRIEFINGS + BG HEALER WATCH
-- =========================================================================
local HEALER_CLASSES = { PRIEST = true, PALADIN = true, DRUID = true, SHAMAN = true }
local bgActiveHealers = {}   -- [normName] = { name, classToken, classLabel, heal, dmg }
local lastBriefZone = nil
local lastBriefAt = 0
local lastBriefBGMatchID = nil

local function buildGuildRollup()
    if not VG.db then return {} end
    local byG = {}
    local function ensureG(guildName)
        if type(guildName) ~= "string" then return nil end
        local clean = guildName:match("^%s*(.-)%s*$")
        if not clean or clean == "" then return nil end
        local gk = normKey(clean)
        if gk == "" then return nil end
        local rec = byG[gk]
        if not rec then
            rec = {
                key = gk,
                guild = clean,
                wins = 0,
                losses = 0,
                sightings = 0,
                members = {},
                memberList = {},
                zones = {},
                zoneList = {},
                rivalMembers = 0,
                lastTs = 0,
                tag = nil,
                note = "",
            }
            byG[gk] = rec
        end
        return rec
    end

    local function touchMember(rec, pName, zone, ts)
        if pName and pName ~= "" then
            local pk = normKey(pName)
            if pk ~= "" and not rec.members[pk] then
                rec.members[pk] = pName
                table.insert(rec.memberList, pName)
            end
        end
        if zone and zone ~= "" and zone ~= "Azeroth" then
            if not rec.zones[zone] then
                rec.zones[zone] = 0
                table.insert(rec.zoneList, zone)
            end
            rec.zones[zone] = rec.zones[zone] + 1
        end
        if (ts or 0) > (rec.lastTs or 0) then rec.lastTs = ts or 0 end
    end

    for _, krec in ipairs(VG.db.kills or {}) do
        if type(krec) == "table" and krec.guild and krec.guild ~= "" then
            local g = ensureG(krec.guild)
            if g then
                g.wins = g.wins + 1
                touchMember(g, krec.victim, krec.zone, krec.t)
            end
        end
    end

    local dlog = VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog or {}
    for _, drec in ipairs(dlog) do
        if type(drec) == "table" and drec.guild and drec.guild ~= "" then
            local g = ensureG(drec.guild)
            if g then
                g.losses = g.losses + 1
                touchMember(g, drec.killer, drec.zone, drec.t)
            end
        end
    end

    for _, s in pairs(VG.db.seen or {}) do
        if type(s) == "table" and s.guild and s.guild ~= "" then
            local g = ensureG(s.guild)
            if g then
                g.sightings = g.sightings + (tonumber(s.count) or 1)
                touchMember(g, s.name, s.zone, s.lastSeen)
            end
        end
    end

    for _, gr in pairs(VG.db.grudges or {}) do
        if type(gr) == "table" and gr.guild and gr.guild ~= "" then
            local g = ensureG(gr.guild)
            if g then
                if gr.tag == "RIVAL" then g.rivalMembers = g.rivalMembers + 1 end
                touchMember(g, gr.name, nil, gr.addedAt)
            end
        end
    end

    for gk, gg in pairs(VG.db.guildGrudges or {}) do
        if type(gg) == "table" then
            local g = ensureG(gg.guild or gk)
            if g then
                g.tag = gg.tag or "RIVAL"
                g.note = gg.note or ""
                if (gg.addedAt or 0) > (g.lastTs or 0) then g.lastTs = gg.addedAt or 0 end
            end
        end
    end

    local out = {}
    for _, g in pairs(byG) do
        table.sort(g.zoneList, function(a, b) return (g.zones[a] or 0) > (g.zones[b] or 0) end)
        g.memberCount = #g.memberList
        g.heatScore = (g.losses * 10) + (g.rivalMembers * 6) + (g.wins * 4) + (g.memberCount * 2) + math.min(10, g.sightings)
        table.insert(out, g)
    end
    table.sort(out, function(a, b)
        local ra = (a.tag == "RIVAL") and 1 or 0
        local rb = (b.tag == "RIVAL") and 1 or 0
        if ra ~= rb then return ra > rb end
        if a.heatScore ~= b.heatScore then return a.heatScore > b.heatScore end
        if a.memberCount ~= b.memberCount then return a.memberCount > b.memberCount end
        return a.guild:lower() < b.guild:lower()
    end)
    return out
end

local function announceZoneBriefing(force)
    if not VG.db then return end
    if VG.db.entryBriefing == false and force ~= true then return end
    if isInAnyInstance() then return end
    local zone = getCurrentZone()
    if not zone or zone == "" or NON_BG_CITIES[normKey(zone)] then return end
    local now = time()
    if lastBriefZone == zone and (now - lastBriefAt) < 600 then return end

    local zLow = normKey(zone)
    local rate, mins, sightings = nil, 0, 0
    if getCombinedTrafficZones then
        for _, tr in ipairs(getCombinedTrafficZones()) do
            if normKey(tr.zone) == zLow then
                rate = tr.ratePerHr
                mins = tr.totalMins or 0
                sightings = tr.totalEnemies or 0
                break
            end
        end
    end

    local zKills, zDeaths = 0, 0
    for _, kr in ipairs(VG.db.kills or {}) do
        if type(kr) == "table" and normKey(kr.zone or "") == zLow then zKills = zKills + 1 end
    end
    local dlog = VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog or {}
    for _, dr in ipairs(dlog) do
        if type(dr) == "table" and normKey(dr.zone or "") == zLow then zDeaths = zDeaths + 1 end
    end

    local zRivals = 0
    for _, s in pairs(VG.db.seen or {}) do
        if type(s) == "table" and normKey(s.zone or "") == zLow then
            if getStanding(s.name, s.guild) == "RIVAL" then
                zRivals = zRivals + 1
            end
        end
    end

    local recentVisits = VTraffic.Recent(zone)
    local hasPastVisit = #recentVisits > 1 or (#recentVisits == 1 and not recentVisits[1].ongoing)
    if (not rate or mins < 3) and not hasPastVisit and zKills == 0 and zDeaths == 0 and zRivals == 0 then
        return
    end
    lastBriefZone = zone
    lastBriefAt = now

    local parts = {}
    if rate and mins >= 3 then
        local rHex = (mins < 10) and "|cff94a3b8" or ((rate >= 4) and "|cfff87171" or ((rate >= 1) and "|cfff59e0b" or "|cff34d399"))
        local heatLbl = (mins < 10) and "low sample" or ((rate >= 4) and "Hot" or ((rate >= 1) and "Active" or "Low traffic"))
        table.insert(parts, string.format("All recorded: %s%.1f enemies/hr|r (%s; %d sightings in %dm)", rHex, rate, heatLbl, sightings, mins))
    else
        table.insert(parts, "Traffic unknown (<3m recorded)")
    end
    table.insert(parts, VTraffic.Summary(zone))
    if zKills > 0 or zDeaths > 0 then
        table.insert(parts, string.format("Zone record: |cff34d399%dK|r-|cfff87171%dD|r", zKills, zDeaths))
    end
    if zRivals > 0 then
        table.insert(parts, string.format("|cffffd700%d Rival%s spotted here|r", zRivals, zRivals == 1 and "" or "s"))
    end
    print(string.format("|cff38bdf8[Vigilance]|r Entering |cffffffff%s|r — %s", zone, table.concat(parts, " · ")))
end

local function announceBGBriefing(matchRec, force)
    if not VG.db or not matchRec or not matchRec.bgName then return end
    if VG.db.entryBriefing == false and force ~= true then return end
    if lastBriefBGMatchID == matchRec.id then return end
    lastBriefBGMatchID = matchRec.id

    local bgName = matchRec.bgName
    local bgLow = normKey(bgName)
    local log = VG.db.pvpRecord and VG.db.pvpRecord.bg and VG.db.pvpRecord.bg.matchLog or {}
    local cnt, wins, losses, totKB, totHK, totD = 0, 0, 0, 0, 0, 0
    for _, m in ipairs(log) do
        if type(m) == "table" and m.id ~= matchRec.id and normKey(m.bgName or "") == bgLow then
            cnt = cnt + 1
            totKB = totKB + (m.kb or 0)
            totHK = totHK + (m.hk or 0)
            totD  = totD  + (m.deaths or 0)
            if m.result == "WIN" then wins = wins + 1
            elseif m.result == "LOSS" then losses = losses + 1 end
        end
    end

    if cnt == 0 then
        print(string.format("|cff38bdf8[Vigilance]|r |cfff59e0b%s|r — First tracked match! BG Forecast & Healer Watch active.", bgName))
        return
    end

    local wlTot = wins + losses
    local wrStr = (wlTot > 0) and string.format(" (%.0f%%)", (wins / wlTot) * 100) or ""
    local avgKB = totKB / cnt
    local avgHK = totHK / cnt
    local kdStr = (totD > 0) and string.format("%.2f", totKB / totD) or string.format("%.1f", totKB)
    print(string.format("|cff38bdf8[Vigilance]|r |cfff59e0b%s|r Career (%d match%s) — |cff34d399%dW|r-|cfff87171%dL|r%s · |cff34d399%s K/D|r · avg %.1f KB / %.1f HK",
        bgName, cnt, cnt == 1 and "" or "es", wins, losses, wrStr, kdStr, avgKB, avgHK))
end

-- =========================================================================
-- 1. NEARBY ENEMY THREAT BANNER (World PvP Nameplate + Mouseover/Target)
-- =========================================================================
local threats = {}           -- [key] = threat record
local engaged = {}           -- [key] = recently engaged living enemy players (for zero-CLEU kill log)
local lastPingByKey = {}     -- [key] = timestamp
local lastTargetPingByKey = {}
local lastRivalChatByKey = {}
local rivalFlashUntil = 0
local lastSpottedEnemy = nil -- fallback target for `/vig rival` right after spotting someone
local lastAggressor = nil    -- last enemy targeting you (for Last Aggressor death prompt)
local aggPromptFrame = nil
local previewActive = false
local threatFrame = nil

local refreshBookFrame -- forward declaration

local function buildThreatFrame()
    if threatFrame then return threatFrame end
    local f = CreateFrame("Frame", "VigilanceThreatFrame", UIParent, "BackdropTemplate")
    f:SetSize(410, 62)
    local pos = (VG.db and VG.db.threatPos) or { point = "TOP", x = 0, y = -110 }
    f:SetPoint(pos.point or "TOP", UIParent, pos.point or "TOP", pos.x or 0, pos.y or -110)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if IsShiftKeyDown() then
            self._dragging = true
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        if self._dragging then
            self._dragging = false
            self:StopMovingOrSizing()
            local pt, _, _, x, y = self:GetPoint()
            if VG.db then
                VG.db.threatPos = { point = pt, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
            end
        end
    end)
    styleBox(f, COLORS.bg, COLORS.crimson)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hdr:SetPoint("TOPLEFT", 10, -7)
    hdr:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    hdr:SetTextColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 1)
    f._hdr = hdr

    local closeBtn = CreateFrame("Button", nil, f)
    closeBtn:SetSize(16, 16)
    closeBtn:SetPoint("TOPRIGHT", -4, -4)
    local ct = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ct:SetPoint("CENTER")
    ct:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    ct:SetText("×")
    closeBtn:SetScript("OnClick", function()
        previewActive = false
        threats = {}
        f:Hide()
    end)

    local bookBtn = makeButton(f, "Book", 40, 16, function()
        VG.ToggleBook()
    end)
    bookBtn:SetPoint("TOPRIGHT", -24, -4)

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("RIGHT", bookBtn, "LEFT", -8, 0)
    hint:SetFont(STANDARD_TEXT_FONT, 9, "")
    hint:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 0.85)
    hint:SetText("Shift-Drag · R-Click: Tag")
    f._hint = hint

    f._rows = {}
    for i = 1, 4 do
        local rowBtn = CreateFrame("Button", nil, f)
        rowBtn:SetHeight(17)
        rowBtn:SetPoint("TOPLEFT", 8, -24 - (i - 1) * 18)
        rowBtn:SetPoint("TOPRIGHT", -8, -24 - (i - 1) * 18)
        rowBtn:RegisterForClicks("RightButtonUp")
        local fs = rowBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetAllPoints(rowBtn)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        fs:SetFont(STANDARD_TEXT_FONT, 10, "")
        rowBtn._text = fs
        rowBtn:Hide()
        f._rows[i] = rowBtn
    end

    f:Hide()
    threatFrame = f
    return f
end

local function renderThreats()
    local f = buildThreatFrame()
    -- Threat Radar HUD breaker: OFF hides the frame and skips all rendering (manual preview still allowed)
    if (not previewActive) and VG.db and not VG.db.enabled then
        f:Hide()
        return
    end
    local now = time()
    local active = {}
    local tgtOn = not (VG.db and VG.db.targetAlert == false)
    local twinkOn = not (VG.db and VG.db.twinkAlerts == false)
    local healOn = not (VG.db and VG.db.bgForecast == false)
    for k, rec in pairs(threats) do
        if (not previewActive) and (now - (rec.seenAt or 0)) > THREAT_TTL then
            threats[k] = nil
        else
            -- Refresh live standing in case user tagged Rival/Truce while visible
            local tag, note, src = getStanding(rec.name, rec.guild)
            rec.standing = tag
            rec.grudgeNote = note
            rec.grudgeSrc = src
            -- Re-apply Target-You / Twink breakers live from the raw scan flags
            if rec._rawTgt == nil then rec._rawTgt = rec.targetingYou and true or false end
            if rec._rawTwink == nil then rec._rawTwink = rec.isTwink and true or false end
            rec.targetingYou = rec._rawTgt and tgtOn
            rec.isTwink = rec._rawTwink and twinkOn
            local hInfo = (healOn and isInBattleground()) and bgActiveHealers[normKey(rec.name)] or nil
            rec.isBGHealer = (hInfo ~= nil)
            rec.bgHealDone = hInfo and hInfo.heal or 0
            table.insert(active, rec)
        end
    end

    if #active == 0 then
        f:Hide()
        return
    end

    table.sort(active, function(a, b)
        -- 1) Actively TARGETING YOU always tops the list
        if (a.targetingYou and 1 or 0) ~= (b.targetingYou and 1 or 0) then
            return a.targetingYou
        end
        -- 2) RIVAL next, TRUCE last
        local sa = (a.standing == "RIVAL") and 0 or ((a.standing == "TRUCE") and 3 or 1)
        local sb = (b.standing == "RIVAL") and 0 or ((b.standing == "TRUCE") and 3 or 1)
        if sa ~= sb then return sa < sb end
        -- 2.5) Active BG Healers jump right to priority target inside Battlegrounds
        if (a.isBGHealer and 1 or 0) ~= (b.isBGHealer and 1 or 0) then
            return a.isBGHealer
        end
        -- 3) Matchup threat tier (MEAN -> SLOG -> GOOD)
        local ta = TIER_ORDER[a.tier] or 2
        local tb = TIER_ORDER[b.tier] or 2
        if ta ~= tb then return ta < tb end
        if (a.isSkull and 1 or 0) ~= (b.isSkull and 1 or 0) then
            return a.isSkull
        end
        return (a.level or 0) > (b.level or 0)
    end)

    local top = active[1]
    local bc
    if top.targetingYou then
        bc = COLORS.gold
    elseif top.standing == "RIVAL" then
        bc = COLORS.gold
    elseif top.standing == "TRUCE" then
        bc = COLORS.cyan
    else
        bc = TIER_COLOR[top.tier] or COLORS.crimson
    end
    styleBox(f, (rivalFlashUntil and GetTime() < rivalFlashUntil) and { 0.16, 0.12, 0.03, 0.97 } or COLORS.bg, bc)
    f._hdr:SetTextColor(bc[1], bc[2], bc[3], 1)

    local prefix = previewActive and "PREVIEW · " or ""
    local enemyFaction = (safeCall(UnitFactionGroup, "player") == "Horde") and "ALLIANCE" or "HORDE"
    local hdrTxt = string.format("%s%s NEARBY (%d)", prefix, enemyFaction, #active)
    local isUrgent = top.targetingYou or (top.standing == "RIVAL") or top.isRun
    if top.targetingYou then
        local runTag = top.isRun and " [RUN]" or ""
        hdrTxt = prefix .. "TARGETING YOU!" .. runTag .. " · " .. enemyFaction .. " (" .. #active .. ")"
    elseif top.standing == "RIVAL" then
        local runTag = top.isRun and " [RUN]" or ""
        hdrTxt = prefix .. "RIVAL SPOTTED!" .. runTag .. " · " .. enemyFaction .. " (" .. #active .. ")"
    elseif top.isRun then
        hdrTxt = prefix .. "RUN! · HIGH-LEVEL " .. enemyFaction .. " (" .. #active .. ")"
    end
    f._hdr:SetText(hdrTxt)
    if f._hint then f._hint:SetShown(not isUrgent) end

    local shown = math.min(4, #active)
    for i = 1, 4 do
        local rb = f._rows[i]
        if i <= shown then
            local rec = active[i]
            local badge
            if rec.targetingYou then
                badge = rec.isRun and "|cffffd700[TGT YOU!]|r |cffff2a2a[RUN]|r" or "|cffffd700[TGT YOU!]|r"
            elseif rec.standing == "RIVAL" then
                badge = rec.isRun and "|cffffd700[RIVAL]|r |cffff2a2a[RUN]|r" or "|cffffd700[RIVAL]|r"
            elseif rec.standing == "TRUCE" then
                badge = "|cff38bdf8[TRUCE]|r"
            elseif rec.isRun then
                badge = "|cffff2a2a[RUN]|r"
            else
                badge = (TIER_HEX[rec.tier] or "|cfff59e0b") .. "[" .. tostring(rec.tier) .. "]|r"
            end

            local lvlStr = rec.isSkull and "|cffff2a2a?? SKULL|r" or ("L" .. tostring(rec.level or "?"))
            local healTag = rec.isBGHealer and " |cff34d399[HEAL]|r" or ""
            local twinkTag = (rec.isTwink and rec.hpPctAbove)
                and string.format(" |cffd946ef[TWINK +%.0f%%]|r", rec.hpPctAbove) or ""
            local tail
            if rec.isBGHealer and (rec.bgHealDone or 0) > 0 then
                tail = string.format("|cff34d399Healer (%s healed)|r", formatHP(rec.bgHealDone))
            elseif rec.standing == "RIVAL" and rec.grudgeNote and rec.grudgeNote ~= "" then
                tail = "|cffffd700" .. rec.grudgeNote .. "|r"
            elseif rec.standing == "TRUCE" and rec.grudgeNote and rec.grudgeNote ~= "" then
                tail = "|cff38bdf8" .. rec.grudgeNote .. "|r"
            elseif rec.seenCount and rec.seenCount > 1 then
                local prevInfo = rec.prevZone and (" · " .. rec.prevZone) or ""
                tail = string.format("|cff94a3b8%s · Seen %dx%s|r", rec.note or "", rec.seenCount, prevInfo)
            else
                tail = "|cff94a3b8" .. tostring(rec.note or "") .. "|r"
            end

            rb._text:SetText(string.format("%s%s %s%s  (%s %s)  · %s",
                badge, healTag, rec.name or "Enemy", twinkTag, lvlStr, rec.classLabel or "?", tail))
            rb:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
                GameTooltip:AddLine(tostring(rec.name or "Enemy"), 0.22, 0.74, 0.97)
                if rec.guild and rec.guild ~= "" then
                    GameTooltip:AddLine("<" .. rec.guild .. ">", 0.58, 0.64, 0.72)
                end
                if rec.isBGHealer then
                    GameTooltip:AddLine("ACTIVE BG HEALER (" .. formatHP(rec.bgHealDone or 0) .. " healed) — Priority stun/interrupt!", 0.20, 0.83, 0.60, true)
                end
                local lTxt = rec.isSkull and "?? Skull" or ("Level " .. tostring(rec.level or "?"))
                local tierLabel = rec.isRun and ("RUN / " .. tostring(rec.matchupTier or "MEAN")) or tostring(rec.tier)
                local rc = TIER_COLOR[rec.tier] or bc
                GameTooltip:AddDoubleLine(lTxt .. " " .. tostring(rec.classLabel or ""), tierLabel .. " · " .. tostring(rec.note or ""),
                    0.89, 0.91, 0.94, rc[1], rc[2], rc[3])
                if rec.isRun then
                    local diffTxt = rec.isSkull and "?? Skull" or ("+" .. tostring(rec.lvlDiff or RUN_LEVEL_DIFF) .. " levels above you")
                    GameTooltip:AddLine("RUN: " .. diffTxt .. " — disengage / mount up!", 1.00, 0.18, 0.18)
                end
                if rec.maxHP and rec.baseHP then
                    local hr, hg, hb = rec.isTwink and 0.85 or 0.75, rec.isTwink and 0.27 or 0.82, rec.isTwink and 0.94 or 0.90
                    local tNote = rec.isTwink and "  [TWINK ALERT!]" or ""
                    GameTooltip:AddDoubleLine("Max HP vs Class Avg:",
                        string.format("%s (%+.0f%% vs %s)%s", formatHP(rec.maxHP), rec.hpPctAbove or 0, formatHP(rec.baseHP), tNote),
                        0.75, 0.82, 0.90, hr, hg, hb)
                end
                if rec.targetingYou then
                    GameTooltip:AddLine("WARNING: Actively targeting you right now!", 1.00, 0.84, 0.00)
                end
                if rec.standing == "RIVAL" then
                    local srcTag = (rec.grudgeSrc == "GUILD") and " (Guild Rival)" or ""
                    GameTooltip:AddLine("Grudge Book: RIVAL" .. srcTag .. (rec.grudgeNote ~= "" and (" — " .. rec.grudgeNote) or ""), 1.00, 0.84, 0.00, true)
                elseif rec.standing == "TRUCE" then
                    local srcTag = (rec.grudgeSrc == "GUILD") and " (Guild Truce)" or ""
                    GameTooltip:AddLine("Grudge Book: TRUCE" .. srcTag .. (rec.grudgeNote ~= "" and (" — " .. rec.grudgeNote) or ""), 0.22, 0.74, 0.97, true)
                end
                if rec.seenCount and rec.seenCount > 1 then
                    local pz = rec.prevZone and (" (prev: " .. rec.prevZone .. (rec.prevLevel and (" L" .. rec.prevLevel) or "") .. ")") or ""
                    GameTooltip:AddLine(string.format("Encounter History: Seen %dx%s", rec.seenCount, pz), 0.70, 0.78, 0.88, true)
                end
                if not previewActive then
                    GameTooltip:AddLine("Right-Click: cycle RIVAL -> TRUCE -> Clear  ·  /vig rival <note>", 0.50, 0.58, 0.68)
                end
                GameTooltip:Show()
            end)
            rb:SetScript("OnLeave", function() GameTooltip:Hide() end)
            rb:SetScript("OnClick", function(_, btn)
                if btn == "RightButton" and not previewActive then
                    local curTag = VG.db and VG.db.grudges and VG.db.grudges[normKey(rec.name)] and VG.db.grudges[normKey(rec.name)].tag
                    if not curTag then
                        setPlayerGrudge(rec.name, "RIVAL", "", rec.classLabel, rec.guild)
                    elseif curTag == "RIVAL" then
                        setPlayerGrudge(rec.name, "TRUCE", "", rec.classLabel, rec.guild)
                    else
                        setPlayerGrudge(rec.name, nil)
                    end
                    renderThreats()
                    if refreshBookFrame then refreshBookFrame() end
                end
            end)
            rb:Show()
        else
            rb:Hide()
        end
    end
    f:SetHeight(28 + (shown * 18) + 6)
    f:Show()
end

local function isUnitTargetingPlayer(unit)
    if type(unit) ~= "string" or unit == "" then return false end
    local tgt = unit .. "target"
    local hit = safeCall(UnitIsUnit, tgt, "player")
    return hit == true
end

-- =========================================================================
-- WORLD PVP KILL LOG (Zero CLEU; exports cleanly via VigilanceDB.kills)
-- =========================================================================
local function isUnitFeignDeath(unit)
    if type(UnitIsFeignDeath) ~= "function" then return false end
    return safeCall(UnitIsFeignDeath, unit) == true
end

local function formatRelLevel(rel, isSkull)
    if isSkull then return "??" end
    if type(rel) ~= "number" then return "?" end
    if rel > 0 then return "+" .. tostring(rel) end
    if rel == 0 then return "=0" end
    return tostring(rel)
end

local function recordWorldPvPKill(info)
    if not VG.db or type(VG.db.kills) ~= "table" then return nil end
    if isInBattleground() then return nil end
    if type(info) ~= "table" or not info.victim or info.victim == "" then return nil end

    local now = time()
    local nk = normKey(info.victim)
    local kills = VG.db.kills

    -- Deduplicate/merge if both UNIT_HEALTH and CHAT_MSG_COMBAT_HONOR_GAIN fire for the same kill
    for i = #kills, math.max(1, #kills - 8), -1 do
        local prev = kills[i]
        if type(prev) == "table" and (now - (prev.t or 0)) <= KILL_DEDUPE_WINDOW then
            local pnk = normKey(prev.victim)
            local same = (pnk == nk)
                or (pnk:match("^([^%s]+)") == nk)
                or (nk:match("^([^%s]+)") == pnk)
            if same then
                if info.hk then prev.hk = true end
                if (not prev.level) and info.level then
                    prev.level = info.level
                    prev.isSkull = info.isSkull or false
                    if prev.myLevel then prev.relLevel = info.level - prev.myLevel end
                end
                if (not prev.classLabel or prev.classLabel == "Unknown" or prev.classLabel == "") and info.classLabel and info.classLabel ~= "" then
                    prev.classLabel = info.classLabel
                    prev.classFile = info.classFile or prev.classFile
                end
                if (not prev.guild or prev.guild == "") and info.guild and info.guild ~= "" then
                    prev.guild = info.guild
                end
                if info.note and info.note ~= "" and (not prev.note or prev.note == "") then
                    prev.note = info.note
                end
                if refreshBookFrame then refreshBookFrame() end
                return prev, false
            end
        end
    end

    local myLvl = info.myLevel or safeCall(UnitLevel, "player") or 1
    local lvl = (type(info.level) == "number" and info.level > 0) and info.level or nil
    local isSkull = info.isSkull and true or false
    local rel = (lvl and myLvl) and (lvl - myLvl) or nil
    local zone = (info.zone and info.zone ~= "") and info.zone or getCurrentZone()
    local subZone = (info.subZone and info.subZone ~= "") and info.subZone or getCurrentSubZone()
    local myName = getFullPlayerName("player") or safeCall(UnitName, "player") or "Player"
    local standing = info.standing or getStanding(info.victim, info.guild) or ""
    local m = getMatchup(info.classFile or info.classLabel)
    local isRun = isSkull or (lvl and lvl >= (myLvl + RUN_LEVEL_DIFF)) or false

    local entry = {
        id         = string.format("%d:%s", now, nk),
        t          = now,
        victim     = info.victim,
        guild      = info.guild or "",
        classFile  = info.classFile or "",
        classLabel = (info.classLabel and info.classLabel ~= "") and info.classLabel or m.label,
        level      = lvl,
        isSkull    = isSkull,
        myLevel    = myLvl,
        relLevel   = rel,
        zone       = zone,
        subZone    = subZone,
        char       = myName,
        tier       = isRun and "RUN" or (info.tier or m.tier),
        isTwink    = info.isTwink and true or false,
        hk         = info.hk and true or false,
        standing   = standing,
        note       = info.note or "",
    }

    table.insert(kills, entry)
    while #kills > MAX_KILL_LOG do
        table.remove(kills, 1)
    end
    if VG.db.pvpRecord and VG.db.pvpRecord.world then
        VG.db.pvpRecord.world.kills = (VG.db.pvpRecord.world.kills or 0) + 1
    end
    recordMapEvent("PVP_KILL", entry.victim, entry.classLabel, entry.isSkull and -1 or entry.level, entry.guild)

    -- Auto-increment W score if victim is a tagged RIVAL in Grudge Book
    local rivalMsg = ""
    local grec = VG.db.grudges and VG.db.grudges[nk]
    if grec and grec.tag == "RIVAL" then
        grec.wins = (grec.wins or 0) + 1
        rivalMsg = string.format(" · |cffffd700RIVAL %dW-%dL|r", grec.wins or 0, grec.losses or 0)
    end

    local lvlStr = isSkull and "??" or ("L" .. tostring(lvl or "?"))
    local relStr = formatRelLevel(rel, isSkull)
    print(string.format("|cff34d399[Vigilance]|r Kill logged: |cffffffff%s|r (%s %s · %s vs your L%d) in %s%s",
        entry.victim, lvlStr, entry.classLabel, relStr, myLvl, zone, rivalMsg))

    if refreshBookFrame then refreshBookFrame() end
    return entry, true
end

local function formatKD(kills, deaths)
    kills = tonumber(kills) or 0
    deaths = tonumber(deaths) or 0
    if deaths <= 0 then
        return (kills > 0) and string.format("%.1f", kills) or "0.0"
    end
    return string.format("%.2f", kills / deaths)
end

local function recordWorldPvPDeath(aggressor)
    if not VG.db or not VG.db.pvpRecord or not VG.db.pvpRecord.world then return end
    if isInAnyInstance() then return end
    local w = VG.db.pvpRecord.world
    w.deaths = (w.deaths or 0) + 1
    local entry = {
        t          = time(),
        killer     = (aggressor and aggressor.name) or "Enemy Player",
        guild      = (aggressor and aggressor.guild) or "",
        classLabel = (aggressor and aggressor.classLabel) or "Unknown",
        level      = (aggressor and type(aggressor.level) == "number" and aggressor.level > 0) and aggressor.level or nil,
        isSkull    = (aggressor and aggressor.isSkull) and true or false,
        zone       = (aggressor and aggressor.zone and aggressor.zone ~= "") and aggressor.zone or getCurrentZone(),
        subZone    = getCurrentSubZone(),
        char       = getFullPlayerName("player") or safeCall(UnitName, "player") or "Player",
    }
    table.insert(w.deathLog, entry)
    while #w.deathLog > 300 do
        table.remove(w.deathLog, 1)
    end
    local kStr = entry.killer
    print(string.format("|cfff87171[Vigilance]|r World PvP death logged (vs |cffffffff%s|r) · World K/D: |cff34d399%d|r-|cfff87171%d|r (%s)",
        kStr, w.kills or 0, w.deaths or 0, formatKD(w.kills, w.deaths)))
    if refreshBookFrame then refreshBookFrame() end
end

local function resolveWorldPvPKiller()
    local now = time()
    if lastAggressor and (now - (lastAggressor.t or 0)) <= 30 then
        return lastAggressor
    end
    local best, bestT = nil, -1
    for _, e in pairs(engaged) do
        if type(e) == "table" and (now - (e.seenAliveAt or 0)) <= 25 then
            if (e.wasTargetingYou or e.wasTarget or e.inCombat) and (e.seenAliveAt or 0) > bestT then
                best, bestT = e, e.seenAliveAt or 0
            end
        end
    end
    if best then
        return {
            name = best.name,
            guild = best.guild,
            level = best.level,
            isSkull = best.isSkull,
            classLabel = best.classLabel,
            tier = best.tier,
            zone = getCurrentZone(),
            t = best.seenAliveAt or now,
        }
    end
    return nil
end

local function findBestEnemyMeta(rawName)
    local nk = normKey(rawName)
    if nk == "" then return nil end
    local firstWord = nk:match("^([^%s]+)") or nk

    local function pickFromTable(tbl, tsField)
        if type(tbl) ~= "table" then return nil end
        if tbl[nk] then return tbl[nk] end
        local best, bestT = nil, -1
        for k, v in pairs(tbl) do
            if type(v) == "table" then
                local kf = (type(k) == "string") and k:match("^([^%s]+)") or ""
                if kf == firstWord then
                    local t = v[tsField] or 0
                    if t > bestT then
                        best, bestT = v, t
                    end
                end
            end
        end
        return best
    end

    return pickFromTable(engaged, "seenAliveAt")
        or pickFromTable(threats, "seenAt")
        or pickFromTable(VG.db and VG.db.seen, "lastSeen")
end

local function handleHonorGainChat(msg)
    if isInBattleground() or type(msg) ~= "string" or msg == "" then return end
    if VG.db and VG.db.trackKD == false then return end -- World PvP K/D Logging breaker
    local rawName = msg:match("^(.+)%s+dies[,%.!]") or msg:match("^(.+)%s+dies%s")
    if not rawName or rawName == "" then return end
    rawName = rawName:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    if not rawName or rawName == "" then return end

    local meta = findBestEnemyMeta(rawName)
    local victimName = (meta and meta.name) or rawName
    local nk = normKey(victimName)
    local myLvl = safeCall(UnitLevel, "player") or 1

    recordWorldPvPKill({
        victim     = victimName,
        guild      = meta and meta.guild or "",
        classFile  = meta and meta.classFile or "",
        classLabel = meta and meta.classLabel or "Unknown",
        level      = meta and meta.level or nil,
        isSkull    = meta and meta.isSkull or false,
        myLevel    = myLvl,
        zone       = (meta and meta.zone and meta.zone ~= "") and meta.zone or getCurrentZone(),
        subZone    = getCurrentSubZone(),
        tier       = meta and meta.tier or nil,
        isTwink    = meta and meta.isTwink or false,
        hk         = true,
        standing   = meta and meta.standing or getStanding(victimName, meta and meta.guild),
    })

    engaged[nk] = nil
    if threats[nk] then
        threats[nk] = nil
        renderThreats()
    end
end

local function checkUnitDeathKill(unit)
    if isInBattleground() or type(unit) ~= "string" or unit == "" then return end
    if unit == "player" or unit == "pet" then return end
    if not safeCall(UnitIsPlayer, unit) then return end
    if not safeCall(UnitIsEnemy, "player", unit) then return end
    if not safeCall(UnitIsDeadOrGhost, unit) then return end
    if isUnitFeignDeath(unit) then return end

    local name = getFullPlayerName(unit)
    if not name or name == "" then return end
    local nk = normKey(name)
    local now = time()

    -- Remove dead enemy from live radar right away
    if threats[nk] then
        threats[nk] = nil
        renderThreats()
    end

    local eng = engaged[nk]
    if not eng then return end
    engaged[nk] = nil

    if VG.db and VG.db.trackKD == false then return end -- World PvP K/D Logging breaker
    if (now - (eng.seenAliveAt or 0)) > ENGAGED_TTL then return end
    local inCombatNow = safeCall(UnitAffectingCombat, "player") == true
    if not (eng.wasTarget or eng.wasTargetingYou or eng.inCombat or inCombatNow) then return end

    local lvl = safeCall(UnitLevel, unit)
    local classLoc, classFile = safeCall(UnitClass, unit)
    local guildName = safeCall(GetGuildInfo, unit)
    local isSkull = (lvl == -1) or eng.isSkull
    local numLvl = (type(lvl) == "number" and lvl > 0) and lvl or eng.level

    recordWorldPvPKill({
        victim     = name,
        guild      = guildName or eng.guild or "",
        classFile  = classFile or eng.classFile or "",
        classLabel = classLoc or eng.classLabel or "Unknown",
        level      = numLvl,
        isSkull    = isSkull,
        myLevel    = safeCall(UnitLevel, "player") or eng.myLevel or 1,
        zone       = getCurrentZone(),
        subZone    = getCurrentSubZone(),
        tier       = eng.tier,
        isTwink    = eng.isTwink,
        hk         = false,
        standing   = eng.standing or getStanding(name, guildName or eng.guild),
    })
end

-- Scanning feeds three independent breakers: Threat Radar HUD (`enabled`), K/D logging
-- (`trackKD`, needs engagement memory) and Enemy Traffic (`trackTraffic`).
local function isEnemyScanNeeded()
    if not VG.db then return false end
    return (VG.db.enabled and true or false) or (VG.db.trackKD ~= false) or (VG.db.trackTraffic ~= false)
end

local function inspectEnemyUnit(unit, isSweep)
    if not isEnemyScanNeeded() then return end
    if isInBattleground() then return end
    if type(unit) ~= "string" or unit == "" then return end

    local isPlayer = safeCall(UnitIsPlayer, unit)
    if not isPlayer then return end
    local isEnemy = safeCall(UnitIsEnemy, "player", unit)
    if not isEnemy then return end
    local isDead = safeCall(UnitIsDeadOrGhost, unit)
    if isDead then
        checkUnitDeathKill(unit)
        return
    end

    local name = getFullPlayerName(unit)
    local lvl = safeCall(UnitLevel, unit)
    local classLoc, classFile = safeCall(UnitClass, unit)
    local guildName = safeCall(GetGuildInfo, unit)
    if not name or name == "" then return end

    local standing, grudgeNote, grudgeSrc = getStanding(name, guildName)
    local targetingYou = isUnitTargetingPlayer(unit)
    local myLvl = safeCall(UnitLevel, "player") or 1
    local isSkull = (lvl == -1)
    local numLvl = (type(lvl) == "number" and lvl > 0) and lvl or nil
    local key = normKey(name)
    local now = time()

    -- Always record lightweight encounter memory & hourly enemy traffic even on lower-level passersby
    local seenRec = recordEncounter(name, numLvl, classLoc, guildName)
    recordTrafficEnemy(name, getCurrentZone())

    -- Always track live engagement BEFORE the HUD level filter so lower-level kills (e.g. L33 vs L35) still log accurately!
    local inCombat = safeCall(UnitAffectingCombat, "player") == true
    local curHP = safeCall(UnitHealth, unit)
    local maxHPCheck = safeCall(UnitHealthMax, unit)
    local wounded = (type(curHP) == "number" and type(maxHPCheck) == "number" and maxHPCheck > 0 and curHP < maxHPCheck)
    if (unit == "target") or targetingYou or inCombat or wounded then
        local mEng = getMatchup(classFile)
        local prevEng = engaged[key]
        local _, _, _, engTwink = evaluateTwinkHP(unit, classFile, numLvl)
        if VG.db.twinkAlerts == false then engTwink = false end
        engaged[key] = {
            name            = name,
            guild           = guildName or (prevEng and prevEng.guild) or (seenRec and seenRec.guild) or "",
            level           = numLvl or (prevEng and prevEng.level),
            isSkull         = isSkull,
            classFile       = classFile or (prevEng and prevEng.classFile) or "",
            classLabel      = classLoc or mEng.label,
            tier            = (isSkull or (numLvl and numLvl >= (myLvl + RUN_LEVEL_DIFF))) and "RUN" or mEng.tier,
            isTwink         = engTwink or (prevEng and prevEng.isTwink) or false,
            standing        = standing,
            myLevel         = myLvl,
            zone            = getCurrentZone(),
            seenAliveAt     = now,
            wasTarget       = (unit == "target") or (prevEng and prevEng.wasTarget) or false,
            wasTargetingYou = targetingYou or (prevEng and prevEng.wasTargetingYou) or false,
            inCombat        = inCombat or (prevEng and prevEng.inCombat) or false,
        }
        -- Drop 1 skirmish pin per enemy per 2-minute window during live PvP combat
        if inCombat and (targetingYou or unit == "target" or wounded) then
            local lastF = lastFightPinByKey[key] or 0
            if (now - lastF) >= FIGHT_PIN_COOLDOWN then
                lastFightPinByKey[key] = now
                recordMapEvent("PVP_FIGHT", name, classLoc or mEng.label, isSkull and -1 or numLvl, guildName)
            end
        end
    end

    local isRun = isSkull or (numLvl and numLvl >= (myLvl + RUN_LEVEL_DIFF)) or false
    local m = getMatchup(classFile)

    -- Last Aggressor (death attribution & prompt) always uses the raw targeting flag,
    -- independent of the Target-You Escalation and Threat Radar breakers.
    if targetingYou then
        lastAggressor = {
            name = name,
            guild = guildName or (seenRec and seenRec.guild) or "",
            level = numLvl,
            isSkull = isSkull,
            classLabel = classLoc or m.label,
            tier = isRun and "RUN" or m.tier,
            zone = getCurrentZone(),
            t = now,
        }
    end

    -- Threat Radar HUD breaker OFF: stop here (no HUD, no pings, no rival chat)
    if not VG.db.enabled then return end

    local tgtOn = (VG.db.targetAlert ~= false)
    local effTargeting = targetingYou and tgtOn

    -- RIVALs and anyone actively TARGETING YOU (when escalation is ON) bypass the level floor
    local bypassLevel = (standing == "RIVAL") or effTargeting
    if (not bypassLevel) and VG.db.onlyAtOrAbove and (not isSkull) and numLvl and numLvl < myLvl then
        return
    end

    if previewActive then
        threats = {}
        previewActive = false
    end

    local maxHP, baseHP, hpPctAbove, rawTwink = evaluateTwinkHP(unit, classFile, numLvl)
    local isTwink = rawTwink and (VG.db.twinkAlerts ~= false)
    local lvlDiff = numLvl and (numLvl - myLvl) or nil
    local prev = threats[key]
    local isNew = (prev == nil)
    local newlyTargeting = effTargeting and (not prev or not prev.targetingYou)

    local rec = {
        name = name,
        guild = guildName or (seenRec and seenRec.guild) or "",
        level = (type(lvl) == "number" and lvl > 0) and lvl or nil,
        lvlDiff = lvlDiff,
        isSkull = isSkull,
        isRun = isRun,
        classFile = classFile or "",
        classLabel = classLoc or m.label,
        matchupTier = m.tier,
        tier = isRun and "RUN" or m.tier,
        note = m.note,
        standing = standing,
        grudgeNote = grudgeNote,
        grudgeSrc = grudgeSrc,
        targetingYou = effTargeting,
        _rawTgt = targetingYou and true or false,
        maxHP = maxHP,
        baseHP = baseHP,
        hpPctAbove = hpPctAbove,
        isTwink = isTwink,
        _rawTwink = rawTwink and true or false,
        seenCount = (seenRec and seenRec.count) or 1,
        prevZone = seenRec and seenRec.prevZone or nil,
        prevLevel = seenRec and seenRec.prevLevel or nil,
        seenAt = now,
    }
    threats[key] = rec
    lastSpottedEnemy = rec
    if unit == "target" then
        lastAggressor = {
            name = rec.name,
            guild = rec.guild,
            level = rec.level,
            isSkull = rec.isSkull,
            classLabel = rec.classLabel,
            tier = rec.tier,
            zone = getCurrentZone(),
            t = now,
        }
    end

    -- Rival proximity visual flash + 60s anti-spam chat ping
    if standing == "RIVAL" and (now - (lastRivalChatByKey[key] or 0)) >= 60 then
        lastRivalChatByKey[key] = now
        rivalFlashUntil = GetTime() + 2.6
        if C_Timer and C_Timer.After then
            C_Timer.After(2.7, renderThreats)
        end
        if VG.db.rivalPing ~= false then
            local lTag = isSkull and "??" or ("L" .. tostring(numLvl or "?"))
            local gRec = VG.db.grudges and VG.db.grudges[key]
            local wlTag = (gRec and ((gRec.wins or 0) > 0 or (gRec.losses or 0) > 0))
                and string.format(" · %dW-%dL", gRec.wins or 0, gRec.losses or 0) or ""
            local noteTag = (grudgeNote and grudgeNote ~= "") and (" — " .. grudgeNote) or ""
            print(string.format("|cffffd700[Vigilance RIVAL NEARBY]|r %s (%s %s%s)%s",
                name, lTag, classLoc or m.label, wlTag, noteTag))
        end
    end

    -- Sound alerts: silent for TRUCE (unless they target you!), sharp chime for TARGETING YOU / RIVAL / RUN / TWINK / MEAN
    if VG.db.sound then
        if newlyTargeting and (now - (lastTargetPingByKey[key] or 0)) >= 8 then
            lastTargetPingByKey[key] = now
            if PlaySound and SOUNDKIT then
                pcall(PlaySound, SOUNDKIT.READY_CHECK or 8960, "Master")
            end
        elseif standing ~= "TRUCE" and (not isSweep or isNew) and (isNew or (now - (lastPingByKey[key] or 0)) >= SOUND_COOLDOWN) then
            lastPingByKey[key] = now
            if PlaySound and SOUNDKIT then
                local highPri = (standing == "RIVAL") or isRun or isTwink or (m.tier == "MEAN")
                local kit = highPri and (SOUNDKIT.READY_CHECK or 8960) or (SOUNDKIT.IG_QUEST_LIST_OPEN or 875)
                pcall(PlaySound, kit, "Master")
            end
        end
    end

    renderThreats()
end

-- =========================================================================
-- LAST AGGRESSOR DEATH PROMPT (Zero CLEU; tracks last enemy targeting you)
-- =========================================================================
local function showLastAggressorPrompt(agg)
    if not agg or not agg.name then return end
    if not aggPromptFrame then
        local f = CreateFrame("Frame", "VigilanceAggressorFrame", UIParent, "BackdropTemplate")
        f:SetSize(340, 68)
        f:SetPoint("TOP", UIParent, "TOP", 0, -195)
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        styleBox(f, COLORS.bg, COLORS.gold)

        local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        hdr:SetPoint("TOPLEFT", 10, -7)
        hdr:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        hdr:SetTextColor(COLORS.gold[1], COLORS.gold[2], COLORS.gold[3], 1)
        f._hdr = hdr

        local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sub:SetPoint("TOPLEFT", 10, -23)
        sub:SetPoint("RIGHT", -10, 0)
        sub:SetJustifyH("LEFT")
        sub:SetFont(STANDARD_TEXT_FONT, 10, "")
        sub:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3], 1)
        f._sub = sub

        local btnRival = makeButton(f, "+ Mark Rival & Log Loss", 148, 20, nil)
        btnRival:SetPoint("BOTTOMLEFT", 10, 8)
        btnRival:SetActive(true)
        f._btnRival = btnRival

        local btnDismiss = makeButton(f, "Dismiss", 62, 20, function() f:Hide() end)
        btnDismiss:SetPoint("LEFT", btnRival, "RIGHT", 6, 0)

        local closeBtn = makeButton(f, "×", 18, 18, function() f:Hide() end)
        closeBtn:SetPoint("TOPRIGHT", -5, -5)

        aggPromptFrame = f
    end

    local f = aggPromptFrame
    local nk = normKey(agg.name)
    local existing = VG.db and VG.db.grudges and VG.db.grudges[nk]
    local lvlTxt = agg.isSkull and "?? Skull" or (agg.level and ("L" .. agg.level) or "")
    f._hdr:SetText("VIGILANCE // LAST AGGRESSOR")
    f._sub:SetText(string.format("%s (%s %s) · %s", agg.name, lvlTxt, agg.classLabel or "Enemy", agg.zone or getCurrentZone()))
    if existing and existing.tag == "RIVAL" then
        f._btnRival._label:SetText("Log Loss (+1 L)")
    else
        f._btnRival._label:SetText("+ Mark Rival & Log Loss")
    end
    f._btnRival:SetScript("OnClick", function()
        if not (existing and existing.tag == "RIVAL") then
            setPlayerGrudge(agg.name, "RIVAL", "Jumped me in " .. (agg.zone or getCurrentZone()), agg.classLabel, agg.guild)
        end
        local rec = VG.db and VG.db.grudges and VG.db.grudges[nk]
        if rec then
            rec.losses = (rec.losses or 0) + 1
            print(string.format("|cff38bdf8[Vigilance]|r Score vs %s: %dW-%dL", agg.name, rec.wins or 0, rec.losses or 0))
        end
        renderThreats()
        if refreshBookFrame then refreshBookFrame() end
        f:Hide()
    end)
    f:Show()
    print(string.format("|cffffd700[Vigilance]|r Last Aggressor: %s (%s %s) in %s.",
        agg.name, lvlTxt, agg.classLabel or "Enemy", agg.zone or getCurrentZone()))
end

local function sweepVisibleNameplates()
    if not isEnemyScanNeeded() or isInBattleground() then return end
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return end
    for _, plate in ipairs(plates) do
        local u = plate and (plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit))
        if type(u) == "string" and u ~= "" then
            inspectEnemyUnit(u, true)
        end
    end
end

-- =========================================================================
-- 2. GRUDGE BOOK, KILL LOG, BG LOG, TRAFFIC & ENCOUNTER HISTORY (/vig book)
-- =========================================================================
local bookFrame = nil
local bookTab = "GRUDGES" -- GRUDGES | KILLS | BGLOG | TRAFFIC | MATCHUPS | HISTORY
local killSubTab = "KILLS" -- KILLS | DEATHS

local NEXT_TIER = { MEAN = "SLOG", SLOG = "GOOD", GOOD = "MEAN" }

local function tallyWorldClassRecord()
    local stats = {}
    for _, tok in ipairs(CLASS_ORDER) do
        stats[tok] = { w = 0, l = 0 }
    end
    if not VG.db then return stats end
    for _, kr in ipairs(VG.db.kills or {}) do
        if type(kr) == "table" then
            local tok = normalizeClassToken(kr.classFile or kr.classLabel)
            if tok and stats[tok] then
                stats[tok].w = stats[tok].w + 1
            end
        end
    end
    local dlog = VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog
    for _, dr in ipairs(dlog or {}) do
        if type(dr) == "table" then
            local tok = normalizeClassToken(dr.classFile or dr.classLabel)
            if tok and stats[tok] then
                stats[tok].l = stats[tok].l + 1
            end
        end
    end
    return stats
end

local function applyMatchupChangeToLiveHUD()
    for _, rec in pairs(threats) do
        if type(rec) == "table" and rec.classFile then
            local m = getMatchup(rec.classFile)
            rec.matchupTier = m.tier
            rec.note = m.note
            if not rec.isRun then
                rec.tier = m.tier
            end
        end
    end
    renderThreats()
    if isInBattleground() and VG.RefreshBGForecast then
        VG.RefreshBGForecast()
    elseif previewActive and VG.ShowPreview then
        VG.ShowPreview()
    end
end

-- Book header gear (Breaker Panel) handlers: hoisted, shared, no per-build closures
local GEAR_TINT     = { 0.86, 0.80, 0.64, 1 }  -- warm silver/gold
local GEAR_TINT_HOT = { 1.00, 0.56, 0.30, 1 }  -- bright crimson-gold

local function bookGear_OnClick()
    if VG.ToggleBreakerPanel then VG.ToggleBreakerPanel() end
end

local function bookGear_OnEnter(self)
    if self._tex then self._tex:SetVertexColor(GEAR_TINT_HOT[1], GEAR_TINT_HOT[2], GEAR_TINT_HOT[3], 1) end
    if self.SetBackdropBorderColor then
        self:SetBackdropBorderColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 1)
    end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:AddLine("Breaker Panel", 1.00, 0.84, 0.00)
    GameTooltip:AddLine("Flip any Vigilance module ON or OFF.", 0.85, 0.90, 0.95, true)
    GameTooltip:AddLine("/vig breakers", 0.50, 0.58, 0.68)
    GameTooltip:Show()
end

local function bookGear_OnLeave(self)
    if self._tex then self._tex:SetVertexColor(GEAR_TINT[1], GEAR_TINT[2], GEAR_TINT[3], 1) end
    if self.SetBackdropBorderColor then
        self:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
    end
    GameTooltip:Hide()
end

local function buildBookFrame()
    if bookFrame then return bookFrame end
    local f = CreateFrame("Frame", "VigilanceBookFrame", UIParent, "BackdropTemplate")
    f:SetSize(608, 454)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    styleBox(f, COLORS.bg, COLORS.cyan)
    tinsert(UISpecialFrames, "VigilanceBookFrame")

    local hdr = CreateFrame("Frame", nil, f, "BackdropTemplate")
    hdr:SetHeight(28)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)
    styleBox(hdr, COLORS.panel, COLORS.border)

    local title = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", 10, 0)
    title:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    title:SetTextColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3], 1)
    title:SetText("VIGILANCE  |cff64748b// GRUDGE BOOK, MATCHUPS & PVP RECORD|r")

    local closeBtn = makeButton(hdr, "×", 20, 18, function() f:Hide() end)
    closeBtn:SetPoint("RIGHT", -5, 0)

    -- Breaker Panel gear: 22x20, 4px left of the close button (title is LEFT-anchored, no overlap)
    local gearBtn = CreateFrame("Button", nil, hdr, "BackdropTemplate")
    gearBtn:SetSize(22, 20)
    gearBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    styleBox(gearBtn, COLORS.panel, COLORS.border)
    local gearTex = gearBtn:CreateTexture(nil, "ARTWORK")
    gearTex:SetSize(14, 14)
    gearTex:SetPoint("CENTER", 0, 0)
    gearTex:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    gearTex:SetVertexColor(GEAR_TINT[1], GEAR_TINT[2], GEAR_TINT[3], 1)
    gearBtn._tex = gearTex
    gearBtn:RegisterForClicks("LeftButtonUp")
    gearBtn:SetScript("OnClick", bookGear_OnClick)
    gearBtn:SetScript("OnEnter", bookGear_OnEnter)
    gearBtn:SetScript("OnLeave", bookGear_OnLeave)
    f._gearBtn = gearBtn

    local tabGrudges = makeButton(f, "RIVALS", 52, 20, function()
        bookTab = "GRUDGES"
        refreshBookFrame()
    end)
    tabGrudges:SetPoint("TOPLEFT", 10, -35)
    attachTooltip(tabGrudges, {
        title = "Rivals & Truces (Grudge Book)",
        lines = {
            "Your personal Kill-on-Sight (Rival) and friendly (Truce) list.",
            "Rivals trigger a bright gold alert + chime whenever they appear near you.",
            "Tip: Right-click any enemy on your radar HUD or use /vig rival <note>.",
        },
    })
    f._tabGrudges = tabGrudges

    local tabGuilds = makeButton(f, "GUILDS", 54, 20, function()
        bookTab = "GUILDS"
        refreshBookFrame()
    end)
    tabGuilds:SetPoint("LEFT", tabGrudges, "RIGHT", 4, 0)
    attachTooltip(tabGuilds, {
        title = "Enemy Guild Vendetta Rollup",
        lines = {
            "Aggregates every enemy guild across your Kills, Deaths, and Sightings.",
            "Ranks repeat-offender gank guilds at the top so you can spot hostile clans and 1-click Rival the whole guild!",
        },
    })
    f._tabGuilds = tabGuilds

    local tabKills = makeButton(f, "WORLD", 82, 20, function()
        bookTab = "KILLS"
        refreshBookFrame()
    end)
    tabKills:SetPoint("LEFT", tabGuilds, "RIGHT", 4, 0)
    attachTooltip(tabKills, {
        title = "World PvP Kills & Deaths",
        lines = {
            "Open-world PvP history (Kills / Deaths).",
            "Strictly separated from Battlegrounds — and PvE mob deaths never count.",
            "Use the top-right toggle button to switch between Kills and Deaths.",
        },
    })
    f._tabKills = tabKills

    local tabBG = makeButton(f, "BG LOG", 66, 20, function()
        bookTab = "BGLOG"
        refreshBookFrame()
    end)
    tabBG:SetPoint("LEFT", tabKills, "RIGHT", 4, 0)
    attachTooltip(tabBG, {
        title = "Battleground Match Log",
        lines = {
            "Match-by-match record for Warsong Gulch, Arathi Basin, and Alterac Valley.",
            "Tracks Killing Blows (KB), Honorable Kills (HK), Deaths, Damage, Healing, and W-L.",
        },
    })
    f._tabBG = tabBG

    local tabTraffic = makeButton(f, "TRAFFIC", 56, 20, function()
        bookTab = "TRAFFIC"
        refreshBookFrame()
    end)
    tabTraffic:SetPoint("LEFT", tabBG, "RIGHT", 4, 0)
    attachTooltip(tabTraffic, {
        title = "Zone Enemy Traffic Forecast",
        lines = {
            "Measures enemy sightings per hour across all recorded time in each zone.",
            "Time-of-day totals combine visits. Recent visits are tracked separately from now on; low traffic does not mean safe.",
        },
    })
    f._tabTraffic = tabTraffic

    local tabMatchups = makeButton(f, "MATCHUPS", 72, 20, function()
        bookTab = "MATCHUPS"
        refreshBookFrame()
    end)
    tabMatchups:SetPoint("LEFT", tabTraffic, "RIGHT", 4, 0)
    attachTooltip(tabMatchups, {
        title = "Class 1v1 Matchup Ratings",
        lines = {
            "Shows how tough each enemy class is for your current character.",
            "MEAN = dangerous counter  ·  SLOG = even/long fight  ·  GOOD = favorable for you.",
            "Click any class's tier button to customize ratings for your specific spec.",
        },
    })
    f._tabMatchups = tabMatchups

    local tabHist = makeButton(f, "SEEN", 46, 20, function()
        bookTab = "HISTORY"
        refreshBookFrame()
    end)
    tabHist:SetPoint("LEFT", tabMatchups, "RIGHT", 4, 0)
    attachTooltip(tabHist, {
        title = "Recently Spotted Enemies",
        lines = {
            "Rolling log of the last 300 enemy players your radar spotted in the open world.",
            "Tracks repeat sightings and whether they moved from another zone.",
        },
    })
    f._tabHist = tabHist

    local helpLbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    helpLbl:SetPoint("RIGHT", f, "TOPRIGHT", -10, -45)
    helpLbl:SetFont(STANDARD_TEXT_FONT, 9, "")
    helpLbl:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    helpLbl:SetText("/vig rival <note>")
    f._helpLbl = helpLbl

    local killSubBtn = makeButton(f, "DEATHS (0)", 78, 18, function()
        killSubTab = (killSubTab == "KILLS") and "DEATHS" or "KILLS"
        refreshBookFrame()
    end)
    killSubBtn:SetPoint("RIGHT", f, "TOPRIGHT", -10, -45)
    killSubBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(killSubBtn, function()
        if killSubTab == "DEATHS" then
            GameTooltip:AddLine("Switch to World PvP Kills", 0.22, 0.74, 0.97)
            GameTooltip:AddLine("View enemy players you defeated in the open world.", 0.82, 0.88, 0.94, true)
        else
            GameTooltip:AddLine("Switch to World PvP Deaths", 0.96, 0.36, 0.36)
            GameTooltip:AddLine("View enemy players who killed you in the open world (PvE deaths are never listed).", 0.82, 0.88, 0.94, true)
        end
    end)
    killSubBtn:Hide()
    f._killSubBtn = killSubBtn

    local resetMatchBtn = makeButton(f, "Reset Defaults", 86, 18, function()
        if VG.db and type(VG.db.matchupOverrides) == "table" then
            VG.db.matchupOverrides[getPlayerCharKey()] = nil
        end
        applyMatchupChangeToLiveHUD()
        refreshBookFrame()
    end)
    resetMatchBtn:SetPoint("RIGHT", f, "TOPRIGHT", -10, -45)
    resetMatchBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(resetMatchBtn, {
        title = "Reset Matchup Defaults",
        lines = {
            "Clears your custom MEAN / SLOG / GOOD overrides for this character and restores the default class matrix.",
        },
    })
    resetMatchBtn:Hide()
    f._resetMatchBtn = resetMatchBtn

    -- Persistent Separated World PvP vs. Battlegrounds K/D Record Strip
    local recBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    recBar:SetHeight(24)
    recBar:SetPoint("TOPLEFT", 10, -60)
    recBar:SetPoint("TOPRIGHT", -10, -60)
    recBar:EnableMouse(true)
    styleBox(recBar, COLORS.panel, COLORS.border)

    local recWorld = recBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    recWorld:SetPoint("LEFT", 8, 0)
    recWorld:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    recBar._world = recWorld

    local recBG = recBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    recBG:SetPoint("RIGHT", -8, 0)
    recBG:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    recBar._bg = recBG

    recBar:SetScript("OnEnter", function(self)
        if not VG.db or not VG.db.pvpRecord then return end
        local w = VG.db.pvpRecord.world or {}
        local b = VG.db.pvpRecord.bg or {}
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Vigilance — Separated PvP Record", 0.22, 0.74, 0.97)
        GameTooltip:AddDoubleLine("World PvP (Open World):",
            string.format("%d Kills - %d Deaths (%s K/D)", w.kills or 0, w.deaths or 0, formatKD(w.kills, w.deaths)),
            0.85, 0.90, 0.95, 0.20, 0.83, 0.60)
        GameTooltip:AddDoubleLine("Battlegrounds (KB / HK - D):",
            string.format("%d KB · %d HK · %d Deaths (%s K/D)", b.kills or 0, b.hks or 0, b.deaths or 0, formatKD(b.kills, b.deaths)),
            0.85, 0.90, 0.95, 0.96, 0.62, 0.04)
        GameTooltip:AddDoubleLine("Battleground W-L:",
            string.format("%dW - %dL (%d matches)", b.wins or 0, b.losses or 0, b.matches or 0),
            0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("KB = Killing Blows (final hit)  ·  HK = Honorable Kills (team assists)", 0.72, 0.80, 0.88, true)
        GameTooltip:AddLine("K/D = Kills (or KB) divided by Deaths. PvE deaths never count.", 0.55, 0.65, 0.75, true)
        GameTooltip:Show()
    end)
    recBar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f._recBar = recBar

    local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -89)
    sf:SetPoint("BOTTOMRIGHT", -28, 38)
    if sf.SetClipsChildren then sf:SetClipsChildren(true) end
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(564, 1)
    sf:SetScrollChild(content)
    f._content = content
    f._rows = {}

    local emptyLbl = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    emptyLbl:SetPoint("CENTER", sf, "CENTER", 0, 0)
    emptyLbl:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    emptyLbl:Hide()
    f._empty = emptyLbl

    -- Bottom Quick-Settings Bar (zero slash commands required for new users!)
    local cfgBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    cfgBar:SetHeight(24)
    cfgBar:SetPoint("BOTTOMLEFT", 10, 8)
    cfgBar:SetPoint("BOTTOMRIGHT", -10, 8)
    styleBox(cfgBar, COLORS.panel, COLORS.border)

    local clsHit = CreateFrame("Frame", nil, cfgBar)
    clsHit:SetPoint("LEFT", 4, 0)
    clsHit:SetSize(215, 22)
    clsHit:EnableMouse(true)

    local clsLbl = clsHit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    clsLbl:SetPoint("LEFT", 4, 0)
    clsLbl:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    cfgBar._cls = clsLbl

    attachTooltip(clsHit, function()
        local myTok = getPlayerClassToken()
        local myMeta = CLASS_META[myTok]
        local prof = getBGProfile(myTok)
        GameTooltip:AddLine("Active Character Profile: " .. ((myMeta and myMeta.label) or myTok), 0.22, 0.74, 0.97)
        if prof and prof.counterShort and prof.counterShort ~= "" then
            GameTooltip:AddDoubleLine("Primary Threat Archetype:", prof.counterShort, 0.75, 0.82, 0.90, 0.96, 0.84, 0.30)
        end
        GameTooltip:AddLine("Vigilance automatically adapts Matchup tiers and Radar danger badges to whichever character you are playing.", 0.82, 0.88, 0.94, true)
    end)

    local previewBtn = makeButton(cfgBar, "Preview HUD", 76, 18, function()
        if VG.ShowPreview then VG.ShowPreview() end
    end)
    previewBtn:SetPoint("RIGHT", -4, 0)
    previewBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(previewBtn, {
        title = "Preview Radar HUD",
        lines = {
            "Shows sample enemy threat cards on screen so you can see how alerts look and drag the HUD wherever you want.",
        },
    })

    local radarBtn = makeButton(cfgBar, "Radar: ON", 68, 18, function()
        if not VG.db then return end
        VG.db.enabled = not VG.db.enabled
        if VG.ApplyBreakers then VG.ApplyBreakers() else refreshBookFrame() end
    end)
    radarBtn:SetPoint("RIGHT", previewBtn, "LEFT", -4, 0)
    radarBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(radarBtn, function()
        local on = VG.db and VG.db.enabled
        GameTooltip:AddLine("Enemy Radar: " .. (on and "ON" or "OFF"), on and 0.20 or 0.96, on and 0.83 or 0.36, on and 0.60 or 0.36)
        GameTooltip:AddLine("Toggles the live nearby-enemy radar HUD and its alerts. Traffic, K/D logging and briefings have their own switches in the Breaker Panel (gear icon).", 0.82, 0.88, 0.94, true)
    end)
    cfgBar._radarBtn = radarBtn

    local soundBtn = makeButton(cfgBar, "Sound: ON", 68, 18, function()
        if not VG.db then return end
        VG.db.sound = not VG.db.sound
        if VG.ApplyBreakers then VG.ApplyBreakers() else refreshBookFrame() end
    end)
    soundBtn:SetPoint("RIGHT", radarBtn, "LEFT", -4, 0)
    soundBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(soundBtn, function()
        local on = VG.db and VG.db.sound
        GameTooltip:AddLine("Alert Sound: " .. (on and "ON" or "OFF"), on and 0.20 or 0.96, on and 0.83 or 0.36, on and 0.60 or 0.36)
        GameTooltip:AddLine("Plays an audio chime when a dangerous enemy, Twink, or Rival enters your radar.", 0.82, 0.88, 0.94, true)
    end)
    cfgBar._soundBtn = soundBtn

    local filterBtn = makeButton(cfgBar, "Filter: >=Lvl", 82, 18, function()
        if not VG.db then return end
        VG.db.onlyAtOrAbove = not VG.db.onlyAtOrAbove
        if VG.ApplyBreakers then VG.ApplyBreakers() else refreshBookFrame() end
    end)
    filterBtn:SetPoint("RIGHT", soundBtn, "LEFT", -4, 0)
    filterBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(filterBtn, function()
        local highOnly = VG.db and VG.db.onlyAtOrAbove
        GameTooltip:AddLine(highOnly and "Radar Filter: Equal or Higher Level (>=Lvl)" or "Radar Filter: ALL Enemy Levels", 0.22, 0.74, 0.97)
        if highOnly then
            GameTooltip:AddLine("Only alerts on enemies at or above your level (lower-level enemies are ignored unless marked Rival).", 0.82, 0.88, 0.94, true)
        else
            GameTooltip:AddLine("Alerts on every enemy player spotted nearby, regardless of their level.", 0.82, 0.88, 0.94, true)
        end
        GameTooltip:AddLine("Click to toggle between ALL and >=Lvl.", 0.58, 0.64, 0.72)
    end)
    cfgBar._filterBtn = filterBtn

    f._cfgBar = cfgBar

    f:Hide()
    bookFrame = f
    return f
end

refreshBookFrame = function()
    if not bookFrame or not bookFrame:IsShown() or not VG.db then return end
    local f = bookFrame
    local killList = (type(VG.db.kills) == "table") and VG.db.kills or {}
    local pr = VG.db.pvpRecord or {}
    local wRec = pr.world or { kills = 0, deaths = 0, deathLog = {} }
    local bRec = pr.bg or { kills = 0, hks = 0, deaths = 0, matches = 0, wins = 0, losses = 0, matchLog = {} }
    local deathList = (type(wRec.deathLog) == "table") and wRec.deathLog or {}
    local bgLog = (type(bRec.matchLog) == "table") and bRec.matchLog or {}

    f._tabGrudges:SetActive(bookTab == "GRUDGES")
    if f._tabGuilds then f._tabGuilds:SetActive(bookTab == "GUILDS") end
    f._tabKills:SetActive(bookTab == "KILLS")
    if f._tabBG then
        f._tabBG:SetActive(bookTab == "BGLOG")
        f._tabBG._label:SetText(#bgLog > 0 and string.format("BG LOG (%d)", #bgLog) or "BG LOG")
    end
    if f._tabTraffic then f._tabTraffic:SetActive(bookTab == "TRAFFIC") end
    if f._tabMatchups then f._tabMatchups:SetActive(bookTab == "MATCHUPS") end
    f._tabHist:SetActive(bookTab == "HISTORY")
    f._tabKills._label:SetText(string.format("WORLD (%d/%d)", wRec.kills or 0, wRec.deaths or 0))

    if f._cfgBar then
        local myTok = getPlayerClassToken()
        local myMeta = CLASS_META[myTok]
        local prof = getBGProfile(myTok)
        f._cfgBar._cls:SetText(string.format("|cff64748bCLASS:|r %s%s|r  |cff64748b(%s)|r",
            (myMeta and myMeta.hex) or "|cffffffff", (myMeta and myMeta.label) or myTok, prof.counterShort or ""))
        f._cfgBar._filterBtn._label:SetText(VG.db.onlyAtOrAbove and "Filter: >=Lvl" or "Filter: ALL")
        f._cfgBar._filterBtn:SetActive(not VG.db.onlyAtOrAbove)
        f._cfgBar._soundBtn._label:SetText(VG.db.sound and "Sound: ON" or "Sound: OFF")
        f._cfgBar._soundBtn:SetActive(VG.db.sound and true or false)
        f._cfgBar._radarBtn._label:SetText(VG.db.enabled and "Radar: ON" or "Radar: OFF")
        f._cfgBar._radarBtn:SetActive(VG.db.enabled and true or false)
    end

    if f._recBar then
        f._recBar._world:SetText(string.format("|cff38bdf8WORLD:|r |cff34d399%dK|r - |cfff87171%dD|r |cff94a3b8(%s K/D)|r",
            wRec.kills or 0, wRec.deaths or 0, formatKD(wRec.kills, wRec.deaths)))
        local wlStr = ((bRec.wins or 0) > 0 or (bRec.losses or 0) > 0)
            and string.format(" · %dW-%dL", bRec.wins or 0, bRec.losses or 0) or ""
        f._recBar._bg:SetText(string.format("|cfff59e0bBG:|r |cff34d399%dKB|r |cff94a3b8(%dHK)|r - |cfff87171%dD|r |cff94a3b8(%s%s)|r",
            bRec.kills or 0, bRec.hks or 0, bRec.deaths or 0, formatKD(bRec.kills, bRec.deaths), wlStr))
    end

    if f._killSubBtn then
        f._killSubBtn:SetShown(bookTab == "KILLS")
        if bookTab == "KILLS" then
            if killSubTab == "DEATHS" then
                f._killSubBtn._label:SetText(string.format("KILLS (%d)", #killList))
                f._killSubBtn:SetActive(true)
            else
                f._killSubBtn._label:SetText(string.format("DEATHS (%d)", #deathList))
                f._killSubBtn:SetActive(false)
            end
        end
    end
    if f._resetMatchBtn then
        f._resetMatchBtn:SetShown(bookTab == "MATCHUPS")
    end
    f._helpLbl:SetShown(bookTab ~= "KILLS" and bookTab ~= "MATCHUPS")

    for _, r in ipairs(f._rows) do r:Hide() end
    local items = {}

    if bookTab == "GRUDGES" then
        f._helpLbl:SetText("/vig rival <note>")
        for k, g in pairs(VG.db.grudges or {}) do
            if type(g) == "table" then
                table.insert(items, {
                    kind = "PLAYER",
                    key = k,
                    name = g.name or k,
                    tag = g.tag or "RIVAL",
                    note = g.note or "",
                    sub = ((g.classLabel and g.classLabel ~= "") and (g.classLabel .. " ") or "")
                        .. ((g.guild and g.guild ~= "") and ("<" .. g.guild .. ">") or ""),
                    ts = g.addedAt or 0,
                })
            end
        end
        for k, g in pairs(VG.db.guildGrudges or {}) do
            if type(g) == "table" then
                table.insert(items, {
                    kind = "GUILD",
                    key = k,
                    name = "<" .. tostring(g.guild or k) .. ">",
                    tag = g.tag or "RIVAL",
                    note = g.note or "",
                    sub = "Guild Tag",
                    ts = g.addedAt or 0,
                })
            end
        end
        table.sort(items, function(a, b)
            if a.tag ~= b.tag then return a.tag == "RIVAL" end
            return (a.ts or 0) > (b.ts or 0)
        end)
    elseif bookTab == "GUILDS" then
        local glist = buildGuildRollup()
        for _, g in ipairs(glist) do
            table.insert(items, {
                kind = "GUILD_ROLLUP",
                key = g.key,
                name = g.guild,
                tag = g.tag,
                rec = g,
                ts = g.lastTs,
            })
        end
        f._helpLbl:SetText(string.format("%d enemy guild%s", #glist, #glist == 1 and "" or "s"))
    elseif bookTab == "KILLS" then
        if killSubTab == "DEATHS" then
            for idx = #deathList, 1, -1 do
                local drec = deathList[idx]
                if type(drec) == "table" then
                    local tag = getStanding(drec.killer, drec.guild)
                    table.insert(items, {
                        kind = "WDEATH",
                        deathIdx = idx,
                        rec = drec,
                        name = drec.killer or "Enemy Player",
                        tag = tag,
                        ts = drec.t or 0,
                    })
                end
            end
        else
            for idx = #killList, 1, -1 do
                local krec = killList[idx]
                if type(krec) == "table" then
                    local tag = getStanding(krec.victim, krec.guild)
                    table.insert(items, {
                        kind = "KILL",
                        killIdx = idx,
                        rec = krec,
                        name = krec.victim or "Enemy",
                        tag = tag,
                        ts = krec.t or 0,
                    })
                end
            end
        end
    elseif bookTab == "BGLOG" then
        for idx = #bgLog, 1, -1 do
            local mrec = bgLog[idx]
            if type(mrec) == "table" then
                table.insert(items, {
                    kind = "BGMATCH",
                    bgIdx = idx,
                    rec = mrec,
                    name = mrec.bgName or "Battleground",
                    ts = mrec.updatedAt or mrec.t or 0,
                })
            end
        end
        f._helpLbl:SetText(string.format("%d matches · %dW-%dL", bRec.matches or 0, bRec.wins or 0, bRec.losses or 0))
    elseif bookTab == "TRAFFIC" then
        local zlist = getCombinedTrafficZones()
        local totM = 0
        for _, z in ipairs(zlist) do
            totM = totM + (z.totalMins or 0)
            table.insert(items, { kind = "TRAFFIC", rec = z, name = z.zone })
        end
        f._helpLbl:SetText(string.format("%d zones · %.1fh", #zlist, totM / 60))
    elseif bookTab == "MATCHUPS" then
        local classWL = tallyWorldClassRecord()
        for _, tok in ipairs(CLASS_ORDER) do
            local m = getMatchup(tok)
            local wl = classWL[tok] or { w = 0, l = 0 }
            table.insert(items, {
                kind = "MATCHUP",
                classToken = tok,
                matchup = m,
                wins = wl.w,
                losses = wl.l,
                name = m.label,
            })
        end
        table.sort(items, function(a, b)
            local ta = TIER_ORDER[a.matchup.tier] or 2
            local tb = TIER_ORDER[b.matchup.tier] or 2
            if ta ~= tb then return ta < tb end
            return a.name < b.name
        end)
    else
        f._helpLbl:SetText("Capped 300 · R-Click HUD")
        for k, s in pairs(VG.db.seen or {}) do
            if type(s) == "table" then
                local tag = getStanding(s.name, s.guild)
                table.insert(items, {
                    kind = "SEEN",
                    key = k,
                    name = s.name or k,
                    tag = tag,
                    guild = s.guild or "",
                    classLabel = s.classLabel or "",
                    level = s.level,
                    zone = s.zone or "",
                    prevZone = s.prevZone,
                    count = s.count or 1,
                    ts = s.lastSeen or 0,
                })
            end
        end
        table.sort(items, function(a, b) return (a.ts or 0) > (b.ts or 0) end)
    end

    if #items == 0 then
        if bookTab == "GRUDGES" then
            f._empty:SetText("No Rivals or Truces yet.\nTarget an enemy and run /vig rival <note> or Right-Click them on the HUD.")
        elseif bookTab == "GUILDS" then
            f._empty:SetText("No enemy guilds logged yet.\nRoam contested zones — Vigilance automatically tracks guilds from sightings, kills, and deaths.")
        elseif bookTab == "KILLS" then
            if killSubTab == "DEATHS" then
                f._empty:SetText("No World PvP deaths logged yet.\nOnly PvP deaths attributed to an enemy player are counted (never PvE).")
            else
                f._empty:SetText("No World PvP kills logged yet.\nFight an opposing-faction player to get started, or use /vig kill [note].")
            end
        elseif bookTab == "BGLOG" then
            f._empty:SetText("No Battleground matches logged yet.\nQueue up for WSG / AB / AV — Vigilance tracks KB, HK, Deaths & W-L automatically.")
        elseif bookTab == "TRAFFIC" then
            f._empty:SetText("No enemy traffic recorded yet; danger is unknown.\nRoam open-world zones to record time and enemy sightings.")
        else
            f._empty:SetText("No enemy players spotted yet.\nTurn on Enemy Nameplates (V) and roam contested zones!")
        end
        f._empty:Show()
        f._content:SetHeight(1)
        return
    end
    f._empty:Hide()

    local rowH = 38
    local curZoneNow = getCurrentZone()
    for i, it in ipairs(items) do
        local r = f._rows[i]
        if not r then
            r = CreateFrame("Frame", nil, f._content, "BackdropTemplate")
            r:SetSize(564, rowH)
            r:EnableMouse(true)
            r._top = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            r._top:SetPoint("TOPLEFT", 8, -5)
            r._top:SetPoint("RIGHT", -150, 0)
            r._top:SetJustifyH("LEFT")
            r._top:SetWordWrap(false)
            r._top:SetFont(STANDARD_TEXT_FONT, 10, "")
            r._bot = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            r._bot:SetPoint("BOTTOMLEFT", 8, 5)
            r._bot:SetPoint("RIGHT", -150, 0)
            r._bot:SetJustifyH("LEFT")
            r._bot:SetWordWrap(false)
            r._bot:SetFont(STANDARD_TEXT_FONT, 9, "")
            r._bot:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
            r._win = makeButton(r, "+W", 24, 20, nil)
            r._win:SetPoint("RIGHT", -114, 0)
            r._loss = makeButton(r, "+L", 24, 20, nil)
            r._loss:SetPoint("RIGHT", -86, 0)
            r._act = makeButton(r, "Rival", 52, 20, nil)
            r._act:SetPoint("RIGHT", -30, 0)
            r._del = makeButton(r, "×", 20, 20, nil)
            r._del:SetPoint("RIGHT", -6, 0)
            f._rows[i] = r
        end

        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -(i - 1) * (rowH + 3))
        r:SetScript("OnEnter", nil)
        r:SetScript("OnLeave", nil)
        local isRival = (it.tag == "RIVAL")
        local isTruce = (it.tag == "TRUCE")
        local bc = isRival and COLORS.gold or (isTruce and COLORS.cyan or COLORS.border)
        if bookTab == "KILLS" and it.kind == "WDEATH" then
            bc = COLORS.crimson
        elseif bookTab == "KILLS" and it.rec then
            local rel = it.rec.relLevel
            if it.rec.isSkull or (type(rel) == "number" and rel >= 2) then
                bc = COLORS.gold
            elseif type(rel) == "number" and rel >= 0 then
                bc = COLORS.emerald
            else
                bc = COLORS.border
            end
        elseif bookTab == "BGLOG" and it.rec then
            if it.rec.result == "WIN" then
                bc = COLORS.emerald
            elseif it.rec.result == "LOSS" then
                bc = COLORS.crimson
            else
                bc = COLORS.amber
            end
        elseif bookTab == "TRAFFIC" and it.rec then
            if it.rec.zone == curZoneNow then
                bc = COLORS.cyan
            elseif it.rec.lowSample then
                bc = COLORS.border
            elseif (it.rec.ratePerHr or 0) >= 4 then
                bc = COLORS.crimson
            elseif (it.rec.ratePerHr or 0) >= 1 then
                bc = COLORS.amber
            else
                bc = COLORS.emerald
            end
        elseif bookTab == "MATCHUPS" and it.matchup then
            bc = TIER_COLOR[it.matchup.tier] or COLORS.border
        elseif bookTab == "GUILDS" and it.rec then
            if it.rec.tag == "RIVAL" then
                bc = COLORS.gold
            elseif it.rec.tag == "TRUCE" then
                bc = COLORS.cyan
            elseif (it.rec.losses or 0) >= 2 then
                bc = COLORS.crimson
            elseif (it.rec.losses or 0) >= 1 then
                bc = COLORS.amber
            else
                bc = COLORS.border
            end
        end
        styleBox(r, COLORS.panel, bc)
        attachTooltip(r._win, nil)
        attachTooltip(r._loss, nil)
        attachTooltip(r._act, nil)
        attachTooltip(r._del, nil)

        if bookTab == "GRUDGES" then
            local badge = isRival and "|cffffd700[RIVAL]|r " or "|cff38bdf8[TRUCE]|r "
            local grec = (it.kind == "PLAYER") and VG.db.grudges[it.key] or nil
            local w, l = (grec and grec.wins) or 0, (grec and grec.losses) or 0
            local scoreStr = (it.kind == "PLAYER" and (w > 0 or l > 0))
                and string.format("  |cff34d399%dW|r-|cfff87171%dL|r", w, l) or ""
            r._top:SetText(badge .. it.name .. scoreStr .. (it.sub ~= "" and ("  |cff64748b" .. it.sub .. "|r") or ""))
            r._bot:SetText((it.note ~= "" and ("\"" .. it.note .. "\"  ·  ") or "") .. "Added " .. formatAgo(it.ts))
            if it.kind == "PLAYER" and isRival then
                r._win:Show()
                r._loss:Show()
                r._win:SetScript("OnClick", function()
                    if VG.db.grudges[it.key] then
                        VG.db.grudges[it.key].wins = (VG.db.grudges[it.key].wins or 0) + 1
                        refreshBookFrame()
                    end
                end)
                attachTooltip(r._win, {
                    title = "Add +1 Win",
                    lines = { "Manually record a victory against this rival (auto-increments on World PvP kills too)." },
                })
                r._loss:SetScript("OnClick", function()
                    if VG.db.grudges[it.key] then
                        VG.db.grudges[it.key].losses = (VG.db.grudges[it.key].losses or 0) + 1
                        refreshBookFrame()
                    end
                end)
                attachTooltip(r._loss, {
                    title = "Add +1 Loss",
                    lines = { "Manually record a loss against this rival (auto-increments when they kill you too)." },
                })
            else
                r._win:Hide()
                r._loss:Hide()
            end
            r._act:Show()
            r._act._label:SetText(isRival and "Truce" or "Rival")
            attachTooltip(r._act, {
                title = isRival and "Mark as Truce" or "Mark as Rival",
                lines = {
                    isRival
                        and "Downgrades from Kill-on-Sight Rival to friendly Truce (silences alarm chime)."
                        or "Upgrades to Kill-on-Sight Rival (bright gold radar highlight + chime).",
                },
            })
            r._act:SetScript("OnClick", function()
                local nextTag = isRival and "TRUCE" or "RIVAL"
                if it.kind == "GUILD" then
                    if VG.db.guildGrudges[it.key] then VG.db.guildGrudges[it.key].tag = nextTag end
                else
                    if VG.db.grudges[it.key] then VG.db.grudges[it.key].tag = nextTag end
                end
                renderThreats()
                refreshBookFrame()
            end)
            r._del:Show()
            attachTooltip(r._del, {
                title = "Remove Entry",
                lines = { "Deletes this player or guild from your Grudge Book." },
            })
            r._del:SetScript("OnClick", function()
                if it.kind == "GUILD" then
                    VG.db.guildGrudges[it.key] = nil
                else
                    VG.db.grudges[it.key] = nil
                end
                renderThreats()
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine((isRival and "[RIVAL] " or "[TRUCE] ") .. tostring(it.name), isRival and 1.00 or 0.22, isRival and 0.84 or 0.74, isRival and 0.00 or 0.97)
                if it.sub ~= "" then GameTooltip:AddLine(it.sub, 0.72, 0.80, 0.88) end
                if it.kind == "PLAYER" then
                    GameTooltip:AddDoubleLine("Head-to-Head Record:", string.format("%dW - %dL", w, l), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                end
                if it.note ~= "" then
                    GameTooltip:AddLine("Note: \"" .. it.note .. "\"", 1.00, 0.84, 0.00, true)
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(isRival
                    and "Rivals always alert on your Radar HUD (even if below your level filter)."
                    or "Truces appear in calm blue on your Radar HUD without playing an alarm.", 0.58, 0.66, 0.76, true)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif bookTab == "GUILDS" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            r._del:Hide()
            local gr = it.rec
            local gBadge = (gr.tag == "RIVAL") and "|cffffd700[RIVAL GUILD]|r "
                or ((gr.tag == "TRUCE") and "|cff38bdf8[TRUCE]|r "
                or ((gr.losses or 0) >= 2 and "|cfff87171[HOSTILE]|r " or ""))
            local wlStr = ((gr.wins or 0) > 0 or (gr.losses or 0) > 0)
                and string.format("  |cff34d399%dW|r-|cfff87171%dL|r", gr.wins or 0, gr.losses or 0)
                or ""
            local rivStr = (gr.rivalMembers and gr.rivalMembers > 0)
                and string.format(" · |cffffd700%d rival%s|r", gr.rivalMembers, gr.rivalMembers == 1 and "" or "s") or ""
            r._top:SetText(string.format("%s<%s>%s  |cff94a3b8(%d member%s · %d seen%s)|r",
                gBadge, gr.guild, wlStr, gr.memberCount or 0, (gr.memberCount == 1) and "" or "s", gr.sightings or 0, rivStr))

            local topM = {}
            for mi = 1, math.min(3, #gr.memberList) do table.insert(topM, gr.memberList[mi]) end
            if #gr.memberList > 3 then table.insert(topM, "+" .. (#gr.memberList - 3) .. " more") end
            local topZ = {}
            for zi = 1, math.min(2, #gr.zoneList) do table.insert(topZ, gr.zoneList[zi]) end
            local mTxt = (#topM > 0) and table.concat(topM, ", ") or "No named members yet"
            local zTxt = (#topZ > 0) and (" · " .. table.concat(topZ, ", ")) or ""
            r._bot:SetText(mTxt .. zTxt)

            r._act:Show()
            r._act._label:SetText((gr.tag == "RIVAL") and "Clear" or "Rival")
            attachTooltip(r._act, {
                title = (gr.tag == "RIVAL") and "Clear Guild Rival Tag" or "Mark Entire Guild as Rival",
                lines = {
                    (gr.tag == "RIVAL")
                        and "Removes the guild-wide Rival alert for <" .. tostring(gr.guild) .. ">."
                        or "Flags EVERY member of <" .. tostring(gr.guild) .. "> as a Kill-on-Sight Rival on your Radar HUD!",
                },
            })
            r._act:SetScript("OnClick", function()
                if gr.tag == "RIVAL" then
                    setGuildGrudge(gr.guild, nil)
                else
                    setGuildGrudge(gr.guild, "RIVAL", "Hostile guild rollup")
                end
                renderThreats()
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine("<" .. tostring(gr.guild) .. "> — Guild Vendetta Dossier", gr.tag == "RIVAL" and 1.00 or 0.22, gr.tag == "RIVAL" and 0.84 or 0.74, gr.tag == "RIVAL" and 0.00 or 0.97)
                GameTooltip:AddDoubleLine("Your World PvP Record:", string.format("%dW - %dL", gr.wins or 0, gr.losses or 0), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                GameTooltip:AddDoubleLine("Known Members / Sightings:", string.format("%d players · %d sightings", gr.memberCount or 0, gr.sightings or 0), 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                if #gr.zoneList > 0 then
                    local zs = {}
                    for zi = 1, math.min(4, #gr.zoneList) do table.insert(zs, gr.zoneList[zi]) end
                    GameTooltip:AddDoubleLine("Roams In:", table.concat(zs, ", "), 0.75, 0.82, 0.90, 0.96, 0.84, 0.30)
                end
                if #gr.memberList > 0 then
                    GameTooltip:AddLine(" ")
                    GameTooltip:AddLine("Known Members:", 0.58, 0.64, 0.72)
                    for mi = 1, math.min(8, #gr.memberList) do
                        local mn = gr.memberList[mi]
                        local mk = (getStanding(mn, nil) == "RIVAL") and " |cffffd700[RIVAL]|r" or ""
                        GameTooltip:AddLine("  " .. mn .. mk, 0.85, 0.90, 0.95)
                    end
                    if #gr.memberList > 8 then
                        GameTooltip:AddLine("  ...and " .. (#gr.memberList - 8) .. " more", 0.58, 0.64, 0.72)
                    end
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Click Rival to flag EVERY member of this guild on your Radar HUD.", 0.55, 0.65, 0.75, true)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif bookTab == "KILLS" and it.kind == "WDEATH" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            local dr = it.rec
            local lvlStr = dr.isSkull and "??" or (dr.level and ("L" .. tostring(dr.level)) or "?")
            local rivalTag = isRival and " |cffffd700[RIVAL]|r" or ""
            r._top:SetText(string.format("|cfff87171[DEATH]|r vs %s  |cff94a3b8(%s %s)|r%s",
                dr.killer or "Enemy Player", lvlStr, dr.classLabel or "?", rivalTag))
            local locStr = (dr.subZone and dr.subZone ~= "" and dr.subZone ~= dr.zone)
                and (tostring(dr.zone or "Azeroth") .. " — " .. dr.subZone) or tostring(dr.zone or "Azeroth")
            r._bot:SetText(string.format("%s · %s", locStr, formatAgo(dr.t)))
            r._act:Show()
            r._act._label:SetText(isRival and "Clear" or "Rival")
            attachTooltip(r._act, {
                title = isRival and "Clear Rival Tag" or "Add to Rivals",
                lines = { isRival and "Removes this player from your Grudge Book." or "Flags this killer as a Kill-on-Sight Rival on your Radar HUD." },
            })
            r._act:SetScript("OnClick", function()
                if isRival then
                    setPlayerGrudge(dr.killer, nil)
                else
                    setPlayerGrudge(dr.killer, "RIVAL", "Killed me in " .. tostring(dr.zone or "World"), dr.classLabel, dr.guild)
                end
                renderThreats()
                refreshBookFrame()
            end)
            r._del:Show()
            attachTooltip(r._del, {
                title = "Delete Death Entry",
                lines = { "Removes this death from your log and decrements your World PvP death count by 1." },
            })
            r._del:SetScript("OnClick", function()
                if VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog then
                    table.remove(VG.db.pvpRecord.world.deathLog, it.deathIdx)
                    VG.db.pvpRecord.world.deaths = math.max(0, (VG.db.pvpRecord.world.deaths or 1) - 1)
                end
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine("World PvP Death — " .. tostring(dr.killer or "Enemy Player"), 0.96, 0.36, 0.36)
                if dr.guild and dr.guild ~= "" then
                    GameTooltip:AddLine("<" .. dr.guild .. ">", 0.58, 0.64, 0.72)
                end
                GameTooltip:AddDoubleLine("Killer:", lvlStr .. " " .. tostring(dr.classLabel or "?"), 0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddDoubleLine("Location:", locStr, 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                GameTooltip:AddDoubleLine("When:", formatAgo(dr.t), 0.75, 0.82, 0.90, 0.72, 0.80, 0.88)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif bookTab == "BGLOG" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            local mr = it.rec
            local resTag = (mr.result == "WIN") and "|cff34d399[WIN]|r"
                or ((mr.result == "LOSS") and "|cfff87171[LOSS]|r" or "|cfff59e0b[LIVE]|r")
            local kb, hk, dd = mr.kb or 0, mr.hk or 0, mr.deaths or 0
            r._top:SetText(string.format("%s %s  |cff34d399%d KB|r · |cff38bdf8%d HK|r · |cfff87171%d D|r  |cff94a3b8(%s K/D)|r",
                resTag, mr.bgName or "Battleground", kb, hk, dd, formatKD(kb, dd)))
            local dmgStr = (mr.dmg and mr.dmg > 0) and ("Dmg " .. formatHP(mr.dmg)) or ""
            local healStr = (mr.heal and mr.heal > 0) and ("Heal " .. formatHP(mr.heal)) or ""
            local statsSep = (dmgStr ~= "" and healStr ~= "") and " · " or ""
            local extra = (dmgStr ~= "" or healStr ~= "") and (dmgStr .. statsSep .. healStr .. " · ") or ""
            r._bot:SetText(string.format("%s%s · %s", extra, mr.char or "Player", formatAgo(mr.updatedAt or mr.t)))
            r._act:Show()
            r._act._label:SetText((mr.result == "WIN") and "->Loss" or "->Win")
            attachTooltip(r._act, {
                title = (mr.result == "WIN") and "Change Result to LOSS" or "Change Result to WIN",
                lines = { "Manually fix a match's Win/Loss tag if you left early or missed the final scoreboard." },
            })
            r._act:SetScript("OnClick", function()
                local bg = VG.db and VG.db.pvpRecord and VG.db.pvpRecord.bg
                if not bg then return end
                mr.result = (mr.result == "WIN") and "LOSS" or "WIN"
                local wCnt, lCnt = 0, 0
                for _, m in ipairs(bg.matchLog or {}) do
                    if type(m) == "table" then
                        if m.result == "WIN" then wCnt = wCnt + 1
                        elseif m.result == "LOSS" then lCnt = lCnt + 1 end
                    end
                end
                bg.wins = wCnt
                bg.losses = lCnt
                refreshBookFrame()
            end)
            r._del:Show()
            attachTooltip(r._del, {
                title = "Delete Match Entry",
                lines = { "Removes this Battleground match and recalculates your career BG totals." },
            })
            r._del:SetScript("OnClick", function()
                local bg = VG.db and VG.db.pvpRecord and VG.db.pvpRecord.bg
                if bg and bg.matchLog then
                    table.remove(bg.matchLog, it.bgIdx)
                    local tKB, tHK, tD, tW, tL = 0, 0, 0, 0, 0
                    for _, m in ipairs(bg.matchLog) do
                        if type(m) == "table" then
                            tKB = tKB + (m.kb or 0)
                            tHK = tHK + (m.hk or 0)
                            tD = tD + (m.deaths or 0)
                            if m.result == "WIN" then tW = tW + 1
                            elseif m.result == "LOSS" then tL = tL + 1 end
                        end
                    end
                    bg.matches = #bg.matchLog
                    bg.kills = tKB
                    bg.hks = tHK
                    bg.deaths = tD
                    bg.wins = tW
                    bg.losses = tL
                end
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tostring(mr.bgName or "Battleground") .. " (" .. tostring(mr.result or "LIVE") .. ")", 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Killing Blows (KB):", tostring(kb), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                GameTooltip:AddDoubleLine("Honorable Kills (HK):", tostring(hk), 0.75, 0.82, 0.90, 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Deaths:", tostring(dd), 0.75, 0.82, 0.90, 0.96, 0.36, 0.36)
                GameTooltip:AddDoubleLine("Match K/D:", formatKD(kb, dd), 0.75, 0.82, 0.90, 1, 0.84, 0)
                if mr.dmg and mr.dmg > 0 then
                    GameTooltip:AddDoubleLine("Damage Done:", formatHP(mr.dmg), 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                end
                if mr.heal and mr.heal > 0 then
                    GameTooltip:AddDoubleLine("Healing Done:", formatHP(mr.heal), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("KB = final killing blows · HK = all team kills you participated in.", 0.55, 0.65, 0.75, true)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif bookTab == "KILLS" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            local kr = it.rec
            local relStr = formatRelLevel(kr.relLevel, kr.isSkull)
            local relHex = (kr.isSkull or (type(kr.relLevel) == "number" and kr.relLevel >= 2)) and "|cffffd700"
                or ((type(kr.relLevel) == "number" and kr.relLevel >= 0) and "|cff34d399" or "|cff94a3b8")
            local lvlStr = kr.isSkull and "??" or ("L" .. tostring(kr.level or "?"))
            local hkTag = kr.hk and " |cff38bdf8[HK]|r" or ""
            local twinkTag = kr.isTwink and " |cffd946ef[TWINK]|r" or ""
            local rivalTag = isRival and " |cffffd700[RIVAL]|r" or ""
            r._top:SetText(string.format("%s[%s]|r %s  |cff94a3b8(%s %s vs your L%d)|r%s%s%s",
                relHex, relStr, kr.victim or "Enemy", lvlStr, kr.classLabel or "?", kr.myLevel or 0, hkTag, twinkTag, rivalTag))
            local locStr = (kr.subZone and kr.subZone ~= "" and kr.subZone ~= kr.zone)
                and (tostring(kr.zone or "Azeroth") .. " — " .. kr.subZone) or tostring(kr.zone or "Azeroth")
            local noteStr = (kr.note and kr.note ~= "") and (" · \"" .. kr.note .. "\"") or ""
            r._bot:SetText(string.format("%s%s · %s", locStr, noteStr, formatAgo(kr.t)))
            r._act:Show()
            r._act._label:SetText(isRival and "Clear" or "Rival")
            attachTooltip(r._act, {
                title = isRival and "Clear Rival Tag" or "Add to Rivals",
                lines = { isRival and "Removes this player from your Grudge Book." or "Flags this enemy as a Kill-on-Sight Rival on your Radar HUD." },
            })
            r._act:SetScript("OnClick", function()
                if isRival then
                    setPlayerGrudge(kr.victim, nil)
                else
                    setPlayerGrudge(kr.victim, "RIVAL", "", kr.classLabel, kr.guild)
                end
                renderThreats()
                refreshBookFrame()
            end)
            r._del:Show()
            attachTooltip(r._del, {
                title = "Delete Kill Entry",
                lines = { "Removes this kill from your World PvP kill list." },
            })
            r._del:SetScript("OnClick", function()
                table.remove(VG.db.kills, it.killIdx)
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tostring(kr.victim or "Enemy"), 0.20, 0.83, 0.60)
                if kr.guild and kr.guild ~= "" then
                    GameTooltip:AddLine("<" .. kr.guild .. ">", 0.58, 0.64, 0.72)
                end
                GameTooltip:AddDoubleLine("Target:", lvlStr .. " " .. tostring(kr.classLabel or "?"), 0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddDoubleLine("Level Diff [" .. relStr .. "]:", "Enemy vs your L" .. tostring(kr.myLevel or "?") .. " (+ = punch-up, =0 = even)", 0.75, 0.82, 0.90, 1, 0.84, 0)
                GameTooltip:AddDoubleLine("Location:", locStr, 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                if kr.char and kr.char ~= "" then
                    GameTooltip:AddDoubleLine("Slain By:", kr.char, 0.75, 0.82, 0.90, 0.22, 0.74, 0.97)
                end
                if kr.hk then
                    GameTooltip:AddLine("Confirmed Honorable Kill", 0.22, 0.74, 0.97)
                end
                if kr.note and kr.note ~= "" then
                    GameTooltip:AddLine("Note: " .. kr.note, 1.00, 0.84, 0.00, true)
                end
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif bookTab == "TRAFFIC" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            r._act:Hide()
            local tr = it.rec
            local rate = tr.ratePerHr or 0
            local rHex = tr.lowSample and "|cff94a3b8" or ((rate >= 4) and "|cfff87171" or ((rate >= 1) and "|cfff59e0b" or "|cff34d399"))
            local curTag = (tr.zone == curZoneNow) and " |cff38bdf8[HERE]|r" or ""
            local lowTag = tr.lowSample and " |cff64748b[low sample]|r" or ""
            local durStr = (tr.totalMins >= 60) and string.format("%.1fh", tr.totalMins / 60) or string.format("%dm", tr.totalMins)
            r._top:SetText(string.format("%s%.1f/hr|r  %s%s  |cff94a3b8(%d seen · %s)|r%s",
                rHex, rate, tr.zone, curTag, tr.totalEnemies or 0, durStr, lowTag))

            local function fmtBlock(lbl, b)
                if not b or (b.m or 0) <= 0 then
                    return "|cff64748b" .. lbl .. ":--|r"
                end
                local br = (b.e / math.max(1, b.m)) * 60
                local bh = (b.m < 10) and "|cff94a3b8" or ((br >= 4) and "|cfff87171" or ((br >= 1) and "|cfff59e0b" or "|cff34d399"))
                return string.format("%s:%s%.1f|r", lbl, bh, br)
            end
            local b = tr.blocks
            r._bot:SetText(string.format("%s  ·  %s  ·  %s  ·  %s  |cff64748b(enemies/hr)|r",
                fmtBlock("Night", b.Night), fmtBlock("Morn", b.Morn), fmtBlock("Aftn", b.Aftn), fmtBlock("Prime", b.Prime)))

            r._del:Show()
            attachTooltip(r._del, {
                title = "Clear Zone Traffic",
                lines = { "Clears aggregate traffic and recorded visits for " .. tostring(tr.zone) .. "." },
            })
            r._del:SetScript("OnClick", function()
                if VG.db and VG.db.traffic then VG.db.traffic[tr.zone] = nil end
                if VG.db and VG.db.trafficVisits then VG.db.trafficVisits[tr.zone] = nil end
                sessionTraffic[tr.zone] = nil
                if VTraffic.active and VTraffic.active.zone == tr.zone then
                    VTraffic.active = nil
                    VTraffic.Sync(true)
                end
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tr.zone .. " — Enemy Traffic", 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Recorded Rate:", string.format("%.1f enemies/hr (%d sightings in %s)", rate, tr.totalEnemies or 0, durStr),
                    0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddLine("Aggregate traffic has no visit dates. Low traffic does not mean safe. Aggregate sightings may credit a minimum of 1 minute.", 0.58, 0.64, 0.72, true)
                VTraffic.AddTooltip(tr.zone)
                if tr.lowSample then
                    GameTooltip:AddLine("Low Sample (<10m logged): sorted below confident zones so brief fly-throughs don't skew rankings.", 0.96, 0.62, 0.04, true)
                end
                if tr.peakHr ~= nil then
                    GameTooltip:AddDoubleLine("Busiest Hour:", string.format("%02d:00 (%.1f/hr)", tr.peakHr, tr.peakRate or 0),
                        0.75, 0.82, 0.90, 0.96, 0.36, 0.36)
                end
                if tr.quietHr ~= nil then
                    GameTooltip:AddDoubleLine("Quietest Hour:", string.format("%02d:00 (%.1f/hr)", tr.quietHr, tr.quietRate or 0),
                        0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Time Blocks: Night 00-06 · Morn 06-12 · Aftn 12-18 · Prime 18-24", 0.58, 0.64, 0.72)
                GameTooltip:AddLine("Grey rates have fewer than 10 minutes recorded for that period.", 0.58, 0.64, 0.72, true)
                GameTooltip:AddLine("Observed Hours (Local Clock):", 0.58, 0.64, 0.72)
                for hr = 0, 23 do
                    local hb = tr.hours[hr]
                    if hb and ((hb.m or 0) > 0 or (hb.e or 0) > 0) then
                        local em = math.max(1, hb.m or 0)
                        local hrRate = ((hb.e or 0) / em) * 60
                        local hrR, hrG, hrB = (em < 10) and 0.58 or ((hrRate >= 1) and 0.96 or 0.20),
                            (em < 10) and 0.64 or ((hrRate >= 4) and 0.36 or ((hrRate >= 1) and 0.62 or 0.83)),
                            (em < 10) and 0.72 or ((hrRate >= 4) and 0.36 or ((hrRate >= 1) and 0.04 or 0.60))
                        GameTooltip:AddDoubleLine(
                            string.format("  %02d:00 - %02d:59", hr, hr),
                            string.format("%.1f/hr (%d in %dm)", hrRate, hb.e or 0, em),
                            0.85, 0.90, 0.95, hrR, hrG, hrB)
                    end
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Each enemy is counted once per 15 min so AFK players don't inflate numbers.", 0.50, 0.58, 0.68, true)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif bookTab == "MATCHUPS" and it.matchup then
            r._win:Hide()
            r._loss:Hide()
            r._del:Hide()
            local m = it.matchup
            local tHex = TIER_HEX[m.tier] or "|cfff59e0b"
            local customTag = m.overridden and ("  |cff38bdf8*custom (default " .. tostring(m.defaultTier) .. ")|r") or ""
            local wlStr = ((it.wins or 0) > 0 or (it.losses or 0) > 0)
                and string.format("  |cff34d399%dW|r-|cfff87171%dL|r", it.wins or 0, it.losses or 0)
                or "  |cff64748b0W-0L|r"
            local cntTag = m.counter and "  |cfff87171[BG Counter]|r" or ""
            r._top:SetText(string.format("%s[%s]|r  %s%s|r%s%s%s",
                tHex, m.tier, m.hex or "|cffffffff", m.label, wlStr, cntTag, customTag))
            r._bot:SetText(tostring(m.note or "") .. "  |cff64748b· Click tier button to customize for your spec|r")
            r._act:Show()
            r._act._label:SetText(m.tier)
            attachTooltip(r._act, {
                title = "Cycle Matchup Tier (" .. tostring(m.tier) .. " -> " .. tostring(NEXT_TIER[m.tier] or "SLOG") .. ")",
                lines = {
                    "MEAN = Tough counter (high danger on Radar HUD).",
                    "SLOG = Even or attrition fight (comes down to cooldowns/opener).",
                    "GOOD = Favorable matchup (you hold the edge).",
                    "Saved per-character so each spec can tune its own ratings.",
                },
            })
            r._act:SetScript("OnClick", function()
                local nextT = NEXT_TIER[m.tier] or "SLOG"
                local ov = getCharMatchupOverrides(true)
                if ov then
                    if nextT == m.defaultTier then
                        ov[it.classToken] = nil
                    else
                        ov[it.classToken] = nextT
                    end
                end
                applyMatchupChangeToLiveHUD()
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                local myMeta = CLASS_META[getPlayerClassToken()]
                local tierDesc = (m.tier == "MEAN") and "Dangerous counter — save defensive cooldowns."
                    or ((m.tier == "GOOD") and "Favorable matchup — you hold the advantage."
                    or "Even/attrition fight — comes down to mana, cooldowns & opener.")
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine((myMeta and myMeta.label or "You") .. " vs. " .. m.label, 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Active Tier:", m.tier .. (m.overridden and (" (default: " .. m.defaultTier .. ")") or " (default)"),
                    0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddLine(tierDesc, 0.82, 0.88, 0.94, true)
                GameTooltip:AddDoubleLine("Watch Out For:", m.note or "", 0.75, 0.82, 0.90, 0.96, 0.84, 0.30)
                GameTooltip:AddDoubleLine("Your World PvP W-L:", string.format("%dW - %dL", it.wins or 0, it.losses or 0),
                    0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                if m.counter then
                    GameTooltip:AddLine("[BG Counter] Highlighted as a priority threat on your Battleground Forecast HUD.", 0.96, 0.36, 0.36, true)
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Click the tier button to cycle MEAN -> SLOG -> GOOD for this character.", 0.55, 0.65, 0.75, true)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        else
            r._win:Hide()
            r._loss:Hide()
            local badge = isRival and "|cffffd700[RIVAL]|r " or (isTruce and "|cff38bdf8[TRUCE]|r " or "")
            local lvl = it.level and ("L" .. it.level .. " ") or ""
            local gStr = (it.guild and it.guild ~= "") and (" <" .. it.guild .. ">") or ""
            r._top:SetText(string.format("%s%s  |cff94a3b8(%s%s)%s|r", badge, it.name, lvl, it.classLabel, gStr))
            local pz = it.prevZone and (" · prev " .. it.prevZone) or ""
            r._bot:SetText(string.format("Seen %dx · %s%s · %s", it.count, it.zone, pz, formatAgo(it.ts)))
            r._act:Show()
            r._act._label:SetText(isRival and "Clear" or "Rival")
            attachTooltip(r._act, {
                title = isRival and "Clear Rival Tag" or "Mark as Rival",
                lines = { isRival and "Removes this player from your Grudge Book." or "Flags this enemy as a Kill-on-Sight Rival on your Radar HUD." },
            })
            r._act:SetScript("OnClick", function()
                if isRival then
                    setPlayerGrudge(it.name, nil)
                else
                    setPlayerGrudge(it.name, "RIVAL", "", it.classLabel, it.guild)
                end
                renderThreats()
                refreshBookFrame()
            end)
            r._del:Show()
            attachTooltip(r._del, {
                title = "Forget Sighting",
                lines = { "Removes this enemy from your recently spotted list." },
            })
            r._del:SetScript("OnClick", function()
                VG.db.seen[it.key] = nil
                refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tostring(it.name), 0.22, 0.74, 0.97)
                if it.guild and it.guild ~= "" then
                    GameTooltip:AddLine("<" .. it.guild .. ">", 0.58, 0.64, 0.72)
                end
                GameTooltip:AddDoubleLine("Identity:", lvl .. tostring(it.classLabel or "?"), 0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddDoubleLine("Last Seen:", tostring(it.zone or "?") .. " (" .. formatAgo(it.ts) .. ")", 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                if it.prevZone then
                    GameTooltip:AddDoubleLine("Previously Seen In:", tostring(it.prevZone), 0.75, 0.82, 0.90, 0.96, 0.84, 0.30)
                end
                GameTooltip:AddDoubleLine("Total Sightings:", tostring(it.count or 1) .. "x", 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        r:Show()
    end
    f._content:SetHeight(math.max(1, #items * (rowH + 3)))
end

function VG.ToggleBook()
    local f = buildBookFrame()
    if f:IsShown() then
        f:Hide()
    else
        if isInBattleground() then
            if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
            if VG.RefreshBGForecast then VG.RefreshBGForecast() end
        end
        f:Show()
        refreshBookFrame()
    end
end

-- =========================================================================
-- 3. ENEMY PLAYER TOOLTIP INTEGRATION (Out-of-Combat, Secret-Value Guarded)
-- =========================================================================
local function onUnitTooltip(tooltip)
    if not tooltip or not VG.db then return end
    if VG.db.unitTooltips == false then return end -- Player Tooltip Notes breaker
    if VG.db.shiftOnlyTooltips == true and not (IsShiftKeyDown and IsShiftKeyDown()) then return end -- Shift-Only Tooltips breaker
    if InCombatLockdown and InCombatLockdown() then return end
    if not tooltip.GetUnit then return end
    local okU, _, unit = pcall(tooltip.GetUnit, tooltip)
    if not okU or isSecret(unit) or type(unit) ~= "string" or unit == "" then return end

    if not safeCall(UnitIsPlayer, unit) then return end
    if not safeCall(UnitIsEnemy, "player", unit) then return end

    local name = getFullPlayerName(unit)
    if not name or name == "" then return end
    local guild = safeCall(GetGuildInfo, unit)
    local lvl = safeCall(UnitLevel, unit)
    local myLvl = safeCall(UnitLevel, "player") or 1
    local isSkull = (lvl == -1)
    local isRun = isSkull or (type(lvl) == "number" and lvl >= (myLvl + RUN_LEVEL_DIFF))
    local tag, note, src = getStanding(name, guild)
    local seenRec = VG.db.seen and VG.db.seen[normKey(name)]

    if isRun then
        local diffTxt = isSkull and "?? Skull" or ("+" .. tostring(lvl - myLvl) .. " levels above you")
        tooltip:AddLine("Vigilance: [RUN] " .. diffTxt, 1.00, 0.18, 0.18)
    end
    if tag == "RIVAL" then
        local srcTag = (src == "GUILD") and " [Guild]" or ""
        tooltip:AddLine("Vigilance: RIVAL" .. srcTag .. ((note and note ~= "") and (" — " .. note) or ""), 1.00, 0.84, 0.00, true)
    elseif tag == "TRUCE" then
        local srcTag = (src == "GUILD") and " [Guild]" or ""
        tooltip:AddLine("Vigilance: TRUCE" .. srcTag .. ((note and note ~= "") and (" — " .. note) or ""), 0.22, 0.74, 0.97, true)
    end
    if seenRec and (seenRec.count or 0) > 1 then
        local prev = seenRec.prevZone and (" · prev " .. seenRec.prevZone) or ""
        tooltip:AddLine(string.format("Vigilance: Seen %dx%s (%s)", seenRec.count, prev, formatAgo(seenRec.lastSeen)), 0.58, 0.64, 0.72)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, onUnitTooltip)
elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetUnit", onUnitTooltip)
end

-- =========================================================================
-- 4. BATTLEGROUND ENEMY COMPOSITION FORECAST (Universal Class Matchup Analyzer)
-- =========================================================================
local bgFrame = nil
local lastBGData = nil
local cachedBGEnemies = nil
local cachedBGMatchID = nil

local function buildBGFrame()
    if bgFrame then return bgFrame end
    local f = CreateFrame("Frame", "VigilanceBGFrame", UIParent, "BackdropTemplate")
    f:SetSize(308, 124)
    local pos = (VG.db and VG.db.bgPos) or { point = "TOPRIGHT", x = -220, y = -110 }
    f:SetPoint(pos.point or "TOPRIGHT", UIParent, pos.point or "TOPRIGHT", pos.x or -220, pos.y or -110)
    f:SetFrameStrata("HIGH")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if IsShiftKeyDown() then
            self._dragging = true
            self:StartMoving()
        end
    end)
    f:SetScript("OnDragStop", function(self)
        if self._dragging then
            self._dragging = false
            self:StopMovingOrSizing()
            local pt, _, _, x, y = self:GetPoint()
            if VG.db then
                VG.db.bgPos = { point = pt, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
            end
        end
    end)
    styleBox(f, COLORS.bg, COLORS.cyan)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hdr:SetPoint("TOPLEFT", 10, -7)
    hdr:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    hdr:SetTextColor(COLORS.cyan[1], COLORS.cyan[2], COLORS.cyan[3], 1)
    hdr:SetText("VIGILANCE // BG MATCHUP")
    f._hdr = hdr

    local closeBtn = CreateFrame("Button", nil, f)
    closeBtn:SetSize(16, 16)
    closeBtn:SetPoint("TOPRIGHT", -4, -4)
    local ct = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ct:SetPoint("CENTER")
    ct:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    ct:SetText("×")
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    local refBtn = makeButton(f, "Refresh", 48, 16, function()
        if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
        VG.RefreshBGForecast()
    end)
    refBtn:SetPoint("TOPRIGHT", -24, -5)

    local verdict = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    verdict:SetPoint("TOPLEFT", 10, -24)
    verdict:SetPoint("RIGHT", -10, 0)
    verdict:SetJustifyH("LEFT")
    verdict:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    f._verdict = verdict

    local counts = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    counts:SetPoint("TOPLEFT", 10, -42)
    counts:SetPoint("RIGHT", -10, 0)
    counts:SetJustifyH("LEFT")
    counts:SetFont(STANDARD_TEXT_FONT, 10, "")
    f._counts = counts

    local line1 = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    line1:SetPoint("TOPLEFT", 10, -59)
    line1:SetPoint("RIGHT", -10, 0)
    line1:SetJustifyH("LEFT")
    line1:SetWordWrap(false)
    line1:SetFont(STANDARD_TEXT_FONT, 9, "")
    f._line1 = line1

    local line2 = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    line2:SetPoint("TOPLEFT", 10, -74)
    line2:SetPoint("RIGHT", -10, 0)
    line2:SetJustifyH("LEFT")
    line2:SetWordWrap(false)
    line2:SetFont(STANDARD_TEXT_FONT, 9, "")
    f._line2 = line2

    local lineHeal = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lineHeal:SetPoint("TOPLEFT", 10, -89)
    lineHeal:SetPoint("RIGHT", -10, 0)
    lineHeal:SetJustifyH("LEFT")
    lineHeal:SetWordWrap(false)
    lineHeal:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    f._lineHeal = lineHeal

    local footer = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    footer:SetPoint("BOTTOMLEFT", 10, 6)
    footer:SetPoint("RIGHT", -10, 0)
    footer:SetJustifyH("LEFT")
    footer:SetFont(STANDARD_TEXT_FONT, 9, "")
    footer:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    f._footer = footer

    f:SetScript("OnEnter", function(self)
        local d = lastBGData
        if not d or d.total == 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        local prof = getBGProfile()
        local myMeta = CLASS_META[getPlayerClassToken()]
        GameTooltip:AddLine("Vigilance — Enemy BG Roster (" .. d.total .. ") · vs. " .. (myMeta and myMeta.label or "You"), 0.22, 0.74, 0.97)
        GameTooltip:AddDoubleLine((prof.counterFull or "Key Counters") .. ":", tostring(d.drainers), 0.85, 0.90, 0.95, 0.96, 0.36, 0.36)
        if d.healers and #d.healers > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("ACTIVE HEALERS — Kill Priority (" .. #d.healers .. "):", 0.20, 0.83, 0.60)
            for hi = 1, math.min(#d.healers, 6) do
                local h = d.healers[hi]
                GameTooltip:AddDoubleLine("  [HEAL] " .. tostring(h.name),
                    string.format("%s · %s healed", tostring(h.classLabel or "?"), formatHP(h.heal or 0)),
                    0.89, 0.91, 0.94, 0.20, 0.83, 0.60)
            end
        end
        local function addGroup(title, list, r, g, b)
            if #list == 0 then return end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(title .. " (" .. #list .. "):", r, g, b)
            for i = 1, math.min(#list, 10) do
                local p = list[i]
                local rivalMark = (getStanding(p.name, nil) == "RIVAL") and "|cffffd700* |r" or ""
                GameTooltip:AddDoubleLine("  " .. rivalMark .. p.name, p.classLabel .. " · " .. p.note, 0.89, 0.91, 0.94, r, g, b)
            end
            if #list > 10 then
                GameTooltip:AddLine("  ...and " .. (#list - 10) .. " more", 0.58, 0.64, 0.72)
            end
        end
        addGroup("MEAN (Tough Matchup)", d.byTier.MEAN, 0.96, 0.36, 0.36)
        addGroup("SLOG (Even / Attrition)", d.byTier.SLOG, 0.96, 0.62, 0.04)
        addGroup("GOOD (Favorable Matchup)", d.byTier.GOOD, 0.20, 0.83, 0.60)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine("Shift-Drag to reposition.", 0.50, 0.58, 0.68)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f:Hide()
    bgFrame = f
    return f
end

local function readEnemyBGRoster()
    local myFactionStr = safeCall(UnitFactionGroup, "player") or "Alliance"
    local myFactionID = (myFactionStr == "Alliance") and 1 or 0
    local enemyFactionID = 1 - myFactionID

    local enemies = {}
    local n = (GetNumBattlefieldScores and GetNumBattlefieldScores()) or 0
    if n <= 0 then return enemies end

    for i = 1, n do
        local name, faction, classToken, classLoc
        local dmgDone, healDone = 0, 0
        if C_PvP and C_PvP.GetScoreInfo then
            local ok, info = pcall(C_PvP.GetScoreInfo, i)
            if ok and type(info) == "table" then
                name = info.name
                faction = info.faction
                classToken = info.classToken
                classLoc = info.className
                dmgDone = (type(info.damageDone) == "number" and not isSecret(info.damageDone)) and info.damageDone or 0
                healDone = (type(info.healingDone) == "number" and not isSecret(info.healingDone)) and info.healingDone or 0
            end
        end
        if (not name) and GetBattlefieldScore then
            local ok, bName, _, _, _, _, bFaction, _, bClass, bToken, bDmg, bHeal = pcall(GetBattlefieldScore, i)
            if ok then
                name = bName
                faction = bFaction
                classLoc = bClass
                classToken = bToken
                dmgDone = (type(bDmg) == "number" and not isSecret(bDmg)) and bDmg or 0
                healDone = (type(bHeal) == "number" and not isSecret(bHeal)) and bHeal or 0
            end
        end
        if name and (not isSecret(name)) and faction == enemyFactionID then
            local cleanName = tostring(name):gsub("%s*%-%s*[^%s]+$", "")
            local m = getMatchup(classToken or classLoc)
            local normTok = normalizeClassToken(classToken or classLoc)
            local isHealer = (HEALER_CLASSES[normTok] == true)
                and ((healDone >= 1500 and healDone >= (dmgDone * 0.65)) or healDone >= 4000)
            table.insert(enemies, {
                name = cleanName,
                classFile = normTok or classToken or "",
                classLabel = classLoc or m.label,
                short = m.short,
                tier = m.tier,
                note = m.note,
                drainer = m.drainer,
                dmg = dmgDone,
                heal = healDone,
                isHealer = isHealer,
            })
        end
    end
    -- Update live BG Healer Watch lookup table for Radar HUD badges
    local newHealers = {}
    for _, e in ipairs(enemies) do
        if e.isHealer then
            newHealers[normKey(e.name)] = {
                name = e.name,
                classToken = e.classFile,
                classLabel = e.classLabel,
                heal = e.heal or 0,
                dmg = e.dmg or 0,
            }
        end
    end
    bgActiveHealers = newHealers
    return enemies
end

-- =========================================================================
-- BATTLEGROUND K/D & MATCH LOG (Exact Delta Sync from Live BG Scoreboard)
-- =========================================================================
local activeBGMatch = nil
local chatBGWinner = nil -- 1 = Alliance, 0 = Horde (parsed from BG win chat announcement)

local function safeNum(v)
    if v == nil or isSecret(v) then return 0 end
    local ok, n = pcall(tonumber, v)
    return (ok and type(n) == "number") and n or 0
end

local function getLifetimeHKs()
    if type(GetPVPLifetimeStats) ~= "function" then return nil end
    local hk = safeCall(GetPVPLifetimeStats)
    return (type(hk) == "number" and hk >= 0) and hk or nil
end

local function getStatNumber(statID)
    if type(GetStatistic) ~= "function" then return nil end
    local raw = safeCall(GetStatistic, statID)
    if type(raw) == "number" then return raw end
    if type(raw) == "string" then
        local cleaned = raw:gsub(",", ""):gsub("%s+", "")
        local n = tonumber(cleaned)
        if type(n) == "number" and n >= 0 then return n end
    end
    return nil
end

local function getCareerKillingBlows()
    -- 1491 = Battleground Killing Blows, 1487 = Total Killing Blows
    return getStatNumber(1491) or getStatNumber(1487)
end

local function readMyBGScore()
    local myFull = normKey(getFullPlayerName("player") or "")
    local myShort = normKey(safeCall(UnitName, "player") or "")
    local myGuid = safeCall(UnitGUID, "player")
    local best = nil

    local function mergeScore(kb, hk, deaths, dmg, heal)
        if not best then
            best = { kb = 0, hk = 0, deaths = 0, dmg = 0, heal = 0 }
        end
        best.kb = math.max(best.kb, safeNum(kb))
        best.hk = math.max(best.hk, safeNum(hk))
        best.deaths = math.max(best.deaths, safeNum(deaths))
        best.dmg = math.max(best.dmg, safeNum(dmg))
        best.heal = math.max(best.heal, safeNum(heal))
    end

    -- Source 1: Retail 10.0+ / 12.x direct GUID lookup
    if myGuid and C_PvP and C_PvP.GetScoreInfoByPlayerGuid then
        local ok, info = pcall(C_PvP.GetScoreInfoByPlayerGuid, myGuid)
        if ok and type(info) == "table" then
            mergeScore(info.killingBlows, info.honorableKills, info.deaths, info.damageDone, info.healingDone)
        end
    end

    -- Source 2 & 3: Scoreboard index scan (checks BOTH C_PvP.GetScoreInfo and legacy GetBattlefieldScore)
    local n = (GetNumBattlefieldScores and safeCall(GetNumBattlefieldScores)) or 0
    if type(n) == "number" and n > 0 then
        for i = 1, n do
            if C_PvP and C_PvP.GetScoreInfo then
                local ok, info = pcall(C_PvP.GetScoreInfo, i)
                if ok and type(info) == "table" then
                    local guid = info.guid
                    local name = info.name
                    local matched = false
                    if guid and (not isSecret(guid)) and myGuid and guid == myGuid then
                        matched = true
                    elseif name and (not isSecret(name)) then
                        local cleaned = normKey(tostring(name):gsub("%s*%-%s*[^%s]+$", ""))
                        if cleaned ~= "" and (cleaned == myFull or cleaned == myShort) then
                            matched = true
                        end
                    end
                    if matched then
                        mergeScore(info.killingBlows, info.honorableKills, info.deaths, info.damageDone, info.healingDone)
                    end
                end
            end
            if GetBattlefieldScore then
                local ok, bName, bKB, bHK, bDeaths, _, _, _, _, _, bDmg, bHeal = pcall(GetBattlefieldScore, i)
                if ok and bName and (not isSecret(bName)) then
                    local cleaned = normKey(tostring(bName):gsub("%s*%-%s*[^%s]+$", ""))
                    if cleaned ~= "" and (cleaned == myFull or cleaned == myShort) then
                        mergeScore(bKB, bHK, bDeaths, bDmg, bHeal)
                    end
                end
            end
        end
    end
    return best
end

local function isBGMatchComplete()
    if chatBGWinner == 0 or chatBGWinner == 1 then return true end
    if GetBattlefieldWinner then
        local w = safeCall(GetBattlefieldWinner)
        if w == 0 or w == 1 then return true end
    end
    if C_PvP and C_PvP.IsMatchComplete then
        local done = safeCall(C_PvP.IsMatchComplete)
        if done ~= nil then return done == true end
    end
    if C_PvP and C_PvP.GetActiveMatchState and Enum and Enum.PvPMatchState then
        local st = safeCall(C_PvP.GetActiveMatchState)
        if st ~= nil then
            return st == Enum.PvPMatchState.Complete or st == Enum.PvPMatchState.PostRound
        end
    end
    return false
end

local function getBGWinnerFaction()
    if not isBGMatchComplete() then return nil end
    if chatBGWinner == 0 or chatBGWinner == 1 then return chatBGWinner end
    -- Prefer legacy GetBattlefieldWinner() (Forever 1.60.1 C_PvP.GetActiveMatchWinner() always returns 0!)
    if GetBattlefieldWinner then
        local w = safeCall(GetBattlefieldWinner)
        if w == 0 or w == 1 then return w end
    end
    return nil
end

local function ensureActiveBGMatch()
    if not isInBattleground() or not VG.db or not VG.db.pvpRecord or not VG.db.pvpRecord.bg then
        return nil
    end
    local bgName = getBattlegroundName()
    if not bgName then return nil end
    local bg = VG.db.pvpRecord.bg
    local log = bg.matchLog
    local now = time()

    if activeBGMatch and activeBGMatch.bgName == bgName then
        return activeBGMatch
    end

    -- Resume live match across mid-BG /reload if same BG within 40 min
    if #log > 0 then
        local last = log[#log]
        if type(last) == "table" and last.result == "LIVE" and last.bgName == bgName
            and (now - (last.updatedAt or last.t or 0)) <= 2400 then
            activeBGMatch = last
            return activeBGMatch
        end
    end

    local myName = getFullPlayerName("player") or safeCall(UnitName, "player") or "Player"
    local mrec = {
        id = string.format("%s:%d", normKey(bgName), now),
        t = now,
        updatedAt = now,
        bgName = bgName,
        kb = 0,
        hk = 0,
        deaths = 0,
        eventDeaths = 0,
        dmg = 0,
        heal = 0,
        startLifetimeHK = getLifetimeHKs(),
        startStatKB = getCareerKillingBlows(),
        result = "LIVE",
        char = myName,
    }
    table.insert(log, mrec)
    while #log > 200 do
        table.remove(log, 1)
    end
    bg.matches = (bg.matches or 0) + 1
    activeBGMatch = mrec
    return activeBGMatch
end

local bgSyncInProgress = false
local function syncBattlegroundRecord(skipBookRefresh)
    if bgSyncInProgress then return activeBGMatch end
    if not isInBattleground() or not VG.db or not VG.db.pvpRecord or not VG.db.pvpRecord.bg then
        return nil
    end
    bgSyncInProgress = true

    local m = ensureActiveBGMatch()
    if not m then
        bgSyncInProgress = false
        return nil
    end

    local bg = VG.db.pvpRecord.bg
    local score = readMyBGScore() or { kb = 0, hk = 0, deaths = 0, dmg = 0, heal = 0 }
    local now = time()

    -- Fuse scoreboard values with non-secret career deltas + PLAYER_DEAD counter
    local curHK = getLifetimeHKs()
    local deltaLifeHK = 0
    if curHK then
        if m.startLifetimeHK == nil then m.startLifetimeHK = curHK end
        deltaLifeHK = math.max(0, curHK - m.startLifetimeHK)
    end
    local curStatKB = getCareerKillingBlows()
    local deltaStatKB = 0
    if curStatKB then
        if m.startStatKB == nil then m.startStatKB = curStatKB end
        deltaStatKB = math.max(0, curStatKB - m.startStatKB)
    end

    local effKB = math.max(m.kb or 0, score.kb or 0, deltaStatKB)
    local effHK = math.max(m.hk or 0, score.hk or 0, deltaLifeHK)
    local effD  = math.max(m.deaths or 0, score.deaths or 0, m.eventDeaths or 0)
    local effDmg = math.max(m.dmg or 0, score.dmg or 0)
    local effHeal = math.max(m.heal or 0, score.heal or 0)

    local dKB = math.max(0, effKB - (m.kb or 0))
    local dHK = math.max(0, effHK - (m.hk or 0))
    local dD  = math.max(0, effD - (m.deaths or 0))

    if dKB > 0 then bg.kills = (bg.kills or 0) + dKB end
    if dHK > 0 then bg.hks = (bg.hks or 0) + dHK end
    if dD > 0 then bg.deaths = (bg.deaths or 0) + dD end

    m.kb = effKB
    m.hk = effHK
    m.deaths = effD
    m.dmg = effDmg
    m.heal = effHeal
    m.updatedAt = now

    if m.result == "LIVE" and isBGMatchComplete() then
        local winner = getBGWinnerFaction()
        if winner == 0 or winner == 1 then
            local myFactionStr = safeCall(UnitFactionGroup, "player") or "Alliance"
            local myFactionID = (myFactionStr == "Alliance") and 1 or 0
            if winner == myFactionID then
                m.result = "WIN"
                bg.wins = (bg.wins or 0) + 1
            else
                m.result = "LOSS"
                bg.losses = (bg.losses or 0) + 1
            end
            local resCol = (m.result == "WIN") and "|cff34d399WIN|r" or "|cfff87171LOSS|r"
            print(string.format("|cff38bdf8[Vigilance]|r BG Complete (%s · %s): |cff34d399%d KB|r · %d HK · |cfff87171%d D|r (%s K/D)",
                m.bgName or "Battleground", resCol, m.kb, m.hk, m.deaths, formatKD(m.kb, m.deaths)))
        end
    end

    bgSyncInProgress = false
    if (not skipBookRefresh) and refreshBookFrame then refreshBookFrame() end
    return m
end

local function hookBGScoreboardFrames()
    local targets = { _G.PVPMatchScoreboard, _G.PVPMatchResults, _G.WorldStateScoreFrame }
    for _, fr in ipairs(targets) do
        if fr and not fr._vigBGWatcher then
            local w = CreateFrame("Frame", nil, fr)
            w:SetSize(1, 1)
            w:SetPoint("TOPLEFT", fr, "TOPLEFT", 0, 0)
            w:Show()
            w:SetScript("OnShow", function()
                if isInBattleground() then
                    if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                    syncBattlegroundRecord()
                    C_Timer.After(0.4, VG.RefreshBGForecast)
                end
            end)
            fr._vigBGWatcher = w
        end
    end
end

local function summarizeAndRenderBG(enemies, isPreview)
    local f = buildBGFrame()
    local byTier = { MEAN = {}, SLOG = {}, GOOD = {} }
    local healers = {}
    local drainers = 0
    local rivalCount = 0
    for _, e in ipairs(enemies) do
        table.insert(byTier[e.tier] or byTier.SLOG, e)
        if e.drainer then drainers = drainers + 1 end
        if e.isHealer then table.insert(healers, e) end
        if getStanding(e.name, nil) == "RIVAL" then rivalCount = rivalCount + 1 end
    end
    table.sort(healers, function(a, b) return (a.heal or 0) > (b.heal or 0) end)

    local total = #enemies
    local nMean, nSlog, nGood = #byTier.MEAN, #byTier.SLOG, #byTier.GOOD
    lastBGData = {
        total = total,
        nMean = nMean,
        nSlog = nSlog,
        nGood = nGood,
        drainers = drainers,
        byTier = byTier,
        healers = healers,
    }

    f._hdr:SetText(isPreview and "VIGILANCE // BG MATCHUP (PREVIEW)" or "VIGILANCE // BG MATCHUP")

    if total == 0 then
        styleBox(f, COLORS.bg, COLORS.border)
        f._verdict:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
        f._verdict:SetText("WAITING FOR ENEMY ROSTER...")
        f._counts:SetText("|cff64748bClick Refresh or open Scoreboard (Shift+Space)|r")
        f._line1:SetText("")
        f._line2:SetText("")
        if f._lineHeal then f._lineHeal:SetText("") end
        f._footer:SetText("Shift-Drag to move · Hover for enemy breakdown")
        f:Show()
        return
    end

    local prof = getBGProfile()
    local meanPct = (nMean / total) * 100
    local goodPct = (nGood / total) * 100
    local vCol, vTxt
    if meanPct >= 50 then
        vCol = COLORS.crimson
        vTxt = prof.hardVerdict or "TOUGH LOBBY — Hug Pillars & Peel"
    elseif goodPct >= 45 and nGood > nMean then
        vCol = COLORS.emerald
        vTxt = prof.goodVerdict or "FAVORABLE LOBBY — Push Tempo!"
    else
        vCol = COLORS.amber
        vTxt = prof.mixedVerdict or "MIXED SKIRMISH — Pick Your Targets"
    end

    styleBox(f, COLORS.bg, vCol)
    f._verdict:SetTextColor(vCol[1], vCol[2], vCol[3], 1)
    f._verdict:SetText(vTxt)
    local rStr = (rivalCount > 0) and string.format(" · |cffffd700%d Rival|r", rivalCount) or ""
    f._counts:SetText(string.format("|cfff87171%d Mean|r · |cfff59e0b%d Slog|r · |cff34d399%d Good|r |cff94a3b8(%d %s)|r%s",
        nMean, nSlog, nGood, drainers, prof.counterShort or "Counter", rStr))

    local function fmtTierClasses(list)
        local tally = {}
        local order = {}
        for _, p in ipairs(list) do
            if not tally[p.short] then table.insert(order, p.short) end
            tally[p.short] = (tally[p.short] or 0) + 1
        end
        local parts = {}
        for _, s in ipairs(order) do
            table.insert(parts, string.format("%d %s", tally[s], s))
        end
        return (#parts > 0) and table.concat(parts, ", ") or "none"
    end

    f._line1:SetText("|cfff87171Mean:|r " .. fmtTierClasses(byTier.MEAN))
    f._line2:SetText("|cff34d399Good:|r " .. fmtTierClasses(byTier.GOOD) .. "   |cfff59e0bSlog:|r " .. fmtTierClasses(byTier.SLOG))
    if f._lineHeal then
        if #healers > 0 then
            local hParts = {}
            for hi = 1, math.min(2, #healers) do
                table.insert(hParts, string.format("%s (%s)", healers[hi].name, formatHP(healers[hi].heal or 0)))
            end
            if #healers > 2 then table.insert(hParts, "+" .. (#healers - 2)) end
            f._lineHeal:SetText("|cff34d399Healers (" .. #healers .. "):|r " .. table.concat(hParts, ", "))
        else
            f._lineHeal:SetText("|cff64748bHealers: watching scoreboard...|r")
        end
    end
    if (not isPreview) and activeBGMatch then
        f._footer:SetText(string.format("You: |cff34d399%d KB|r · %d HK · |cfff87171%d D|r  |cff64748b(%d foes · Hover)|r",
            activeBGMatch.kb or 0, activeBGMatch.hk or 0, activeBGMatch.deaths or 0, total))
    else
        f._footer:SetText(string.format("Enemy team: %d scanned · Hover for roster · Shift-Drag", total))
    end
    f:Show()
end

function VG.RefreshBGForecast()
    if not isInBattleground() then
        if not previewActive then
            cachedBGEnemies = nil
            cachedBGMatchID = nil
            if bgFrame then bgFrame:Hide() end
        end
        return
    end
    syncBattlegroundRecord()
    -- BG Forecast & HUD breaker OFF: match log / BG K/D keep syncing above, but the HUD,
    -- roster forecast and [HEAL] healer spotter stand down.
    if VG.db and VG.db.bgForecast == false then
        bgActiveHealers = {}
        lastBGData = nil
        if bgFrame then bgFrame:Hide() end
        return
    end
    local enemies = readEnemyBGRoster()
    local curMatchID = (activeBGMatch and activeBGMatch.id) or getCurrentZone()
    if #enemies > 0 then
        cachedBGEnemies = enemies
        cachedBGMatchID = curMatchID
    elseif cachedBGEnemies and #cachedBGEnemies > 0 and cachedBGMatchID == curMatchID then
        -- Scoreboard faction filter is likely set to our own team (e.g. Alliance tab on Shift+Space):
        -- preserve cached enemy roster for this match and re-evaluate live matchup tiers.
        local refreshed = {}
        for _, e in ipairs(cachedBGEnemies) do
            local m = getMatchup(e.classFile or e.classLabel)
            table.insert(refreshed, {
                name = e.name,
                classFile = e.classFile,
                classLabel = e.classLabel or m.label,
                short = m.short,
                tier = m.tier,
                note = m.note,
                drainer = m.drainer,
            })
        end
        cachedBGEnemies = refreshed
        enemies = refreshed
    end
    summarizeAndRenderBG(enemies, false)
end

-- =========================================================================
-- 5. MINIMAP RING BUTTON ("VIG" UNDERNEATH "AM" — OPENS [BOOK])
-- =========================================================================
local minimapBtn = nil

local function positionMinimapBtn(btn, angleDeg)
    if not btn or not Minimap then return end
    local rad = math.rad(angleDeg or 144)
    local r = ((Minimap:GetWidth() or 140) * 0.5) + 6
    local x = math.cos(rad) * r
    local y = math.sin(rad) * r
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

local function ensureMinimapButton()
    if not Minimap then return end
    if not minimapBtn then
        local b = CreateFrame("Button", "VigilanceMinimapBtn", Minimap)
        b:SetSize(30, 30)
        b:SetFrameStrata("MEDIUM")
        b:SetFrameLevel(8)
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")

        local ringTex = b:CreateTexture(nil, "BACKGROUND")
        ringTex:SetSize(30, 30)
        ringTex:SetPoint("CENTER", 0, 0)
        ringTex:SetTexture("Interface\\Buttons\\WHITE8X8")
        ringTex:SetVertexColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 0.95)
        if b.CreateMaskTexture then
            local ringMask = b:CreateMaskTexture()
            ringMask:SetAllPoints(ringTex)
            ringMask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            ringTex:AddMaskTexture(ringMask)
        end
        b._ring = ringTex

        local bgTex = b:CreateTexture(nil, "BORDER")
        bgTex:SetSize(26, 26)
        bgTex:SetPoint("CENTER", 0, 0)
        bgTex:SetTexture("Interface\\Buttons\\WHITE8X8")
        bgTex:SetVertexColor(0.05, 0.07, 0.11, 0.96)
        if b.CreateMaskTexture then
            local bgMask = b:CreateMaskTexture()
            bgMask:SetAllPoints(bgTex)
            bgMask:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            bgTex:AddMaskTexture(bgMask)
        end

        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

        local lbl = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        lbl:SetPoint("CENTER", 0, 0)
        lbl:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        lbl:SetTextColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 1)
        lbl:SetText("VIG")
        b._label = lbl

        b:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                bookTab = isInBattleground() and "BGLOG" or "KILLS"
                local f = buildBookFrame()
                f:Show()
                refreshBookFrame()
            else
                VG.ToggleBook()
            end
        end)

        b:SetScript("OnDragStart", function(self)
            self._dragging = true
            self:SetScript("OnUpdate", function()
                local mx, my = Minimap:GetCenter()
                local cx, cy = GetCursorPosition()
                local scale = Minimap:GetEffectiveScale() or 1
                cx, cy = cx / scale, cy / scale
                local deg = math.deg(math.atan2(cy - my, cx - mx))
                if VG.db then VG.db.minimapAngle = deg end
                positionMinimapBtn(self, deg)
            end)
        end)
        b:SetScript("OnDragStop", function(self)
            self._dragging = false
            self:SetScript("OnUpdate", nil)
        end)

        b:SetScript("OnEnter", function(self)
            if self._ring then self._ring:SetVertexColor(COLORS.amber[1], COLORS.amber[2], COLORS.amber[3], 1) end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("Vigilance  |cff64748bv" .. VG.VERSION .. "|r", 0.96, 0.36, 0.36)
            if VG.db and VG.db.pvpRecord then
                local w = VG.db.pvpRecord.world or {}
                local bg = VG.db.pvpRecord.bg or {}
                GameTooltip:AddDoubleLine("World PvP:",
                    string.format("%dK - %dD (%s K/D)", w.kills or 0, w.deaths or 0, formatKD(w.kills, w.deaths)),
                    0.85, 0.90, 0.95, 0.20, 0.83, 0.60)
                local wl = ((bg.wins or 0) > 0 or (bg.losses or 0) > 0)
                    and string.format(" · %dW-%dL", bg.wins or 0, bg.losses or 0) or ""
                GameTooltip:AddDoubleLine("Battlegrounds:",
                    string.format("%d KB / %d HK - %dD%s", bg.kills or 0, bg.hks or 0, bg.deaths or 0, wl),
                    0.85, 0.90, 0.95, 0.96, 0.62, 0.04)
            end
            local nRivals, nTruces = 0, 0
            for _, g in pairs((VG.db and VG.db.grudges) or {}) do
                if type(g) == "table" then
                    if g.tag == "TRUCE" then nTruces = nTruces + 1 else nRivals = nRivals + 1 end
                end
            end
            GameTooltip:AddDoubleLine("Grudge Book:", string.format("%d rivals · %d truces", nRivals, nTruces),
                0.75, 0.82, 0.90, 1.00, 0.84, 0.00)
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Left-Click: Toggle Grudge Book ([BOOK])", 0.85, 0.90, 0.95)
            GameTooltip:AddLine("Right-Click: Open Kill / BG Log", 0.85, 0.90, 0.95)
            GameTooltip:AddLine("Drag: Move along minimap ring", 0.58, 0.64, 0.72)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function(self)
            if self._ring then self._ring:SetVertexColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 0.95) end
            GameTooltip:Hide()
        end)
        minimapBtn = b
    end
    positionMinimapBtn(minimapBtn, (VG.db and VG.db.minimapAngle) or 144)
    local show = (not VG.db) or (VG.db.showMinimap ~= false)
    minimapBtn:SetShown(show)
end

-- =========================================================================
-- 6. BREAKER PANEL (Modular ON/OFF switch for every Vigilance module)
-- =========================================================================
-- Every key below is a real VigilanceDB boolean read by the feature it names.
-- Reused existing keys: enabled, sound, rivalPing, onlyAtOrAbove, showMinimap.
local BREAKER_DEFS = {
    { section = "RADAR & ALERTS" },
    {
        key  = "enabled",
        name = "Threat Radar HUD",
        desc = "The floating nearby-enemy radar: MEAN / SLOG / GOOD / RUN threat cards built from nameplate, mouseover and target scans.",
        off  = "The radar frame hides at once and stops scanning for alerts or rendering. Audio pings, Rival chat pings and Target-You flashes go quiet with it. K/D logging, traffic and Seen history keep running if their own breakers are ON.",
        cmd  = "/vig toggle",
    },
    {
        key  = "sound",
        name = "Audio Threat Pings",
        desc = "Plays a chime when a new threat enters the radar, and a sharp ready-check alarm for Rivals, RUN-level enemies, Twinks, MEAN matchups and enemies targeting you.",
        off  = "Every Vigilance sound is muted. Visual alerts don't change.",
        cmd  = "/vig sound",
    },
    {
        key  = "targetAlert",
        name = "Target-You Escalation",
        desc = "Marks enemies who are targeting you with a gold [TGT YOU!] badge, a TARGETING YOU! header, a gold border, top-of-list priority and an alarm. It also lets them past the level filter.",
        off  = "Enemies targeting you look like any other threat: no badge, no gold escalation, no alarm. Kill and death attribution still use who targeted you.",
    },
    {
        key  = "twinkAlerts",
        name = "Twink Gear Alerts",
        desc = "Compares each enemy's max HP with the normal quest-gear HP for their class and level, then flags anyone 30% or more above it with [TWINK +XX%] on the radar, in alert sounds and in the kill log.",
        off  = "No [TWINK] badges, no twink sound priority, and no [TWINK] tag on new kill log entries. Max HP still shows in the radar tooltip.",
    },
    {
        key  = "rivalPing",
        name = "Rival Chat Pings",
        desc = "Prints a gold [Vigilance RIVAL NEARBY] line in chat, at most once a minute per Rival, with your W-L score and grudge note.",
        off  = "No chat line. The gold Rival flash on the radar HUD still fires.",
        cmd  = "/vig rivalping",
    },
    {
        key  = "onlyAtOrAbove",
        name = "Only Same/Higher Level",
        desc = "The radar only shows enemies at or above your level. ?? Skulls, Rivals and enemies targeting you always show.",
        off  = "The radar shows every enemy player, whatever their level.",
        cmd  = "/vig level",
    },
    {
        key  = "entryBriefing",
        name = "Zone & BG Briefings",
        desc = "Prints a chat briefing when you enter a zone (enemies/hr, zone K-D, Rivals seen there) or a Battleground (career W-L, K/D, average KB/HK).",
        off  = "No automatic briefings. /vig brief still prints one when you ask.",
        cmd  = "/vig brief",
    },
    { section = "WORLD MAP & TRACKING" },
    {
        key  = "mapOverlay",
        name = "World Map PvP Pins",
        desc = "Kill, death and skirmish pins on zone maps, danger bubbles on continent maps, and the VIG MAP filter toolbar on the World Map.",
        off  = "The overlay, pins, bubbles and toolbar leave the World Map at once. New map events are still saved.",
        cmd  = "/vig maptest",
    },
    {
        key  = "trackTraffic",
        name = "Enemy Traffic Tracking",
        desc = "Records unique enemy sightings per zone for each hour of the day (each enemy counted at most once per 15 min). This feeds the TRAFFIC forecast and zone briefings.",
        off  = "No new traffic minutes or sightings are recorded. Traffic data you already have is kept.",
        cmd  = "/vig traffic",
    },
    {
        key  = "trackKD",
        name = "World PvP K/D Logging",
        desc = "Logs your open-world kills (seen dying or from honor gains) and PvP deaths in your World K/D, kill log, death log and map pins.",
        off  = "Kills and deaths aren't logged automatically. /vig kill still logs one by hand. Battleground records aren't affected.",
        cmd  = "/vig kd  ·  /vig kill",
    },
    { section = "BATTLEGROUNDS & UI" },
    {
        key  = "bgForecast",
        name = "BG Forecast & HUD",
        desc = "The Battleground matchup HUD: lobby verdict, MEAN / SLOG / GOOD class breakdown, healer watch, and the [HEAL] healer badge on the radar.",
        off  = "The BG HUD hides at once and the healer spotter stops. Your BG match log and K/D still record.",
        cmd  = "/vig bg",
    },
    {
        key  = "unitTooltips",
        name = "Player Tooltip Notes",
        desc = "Adds Vigilance lines to enemy player tooltips: [RUN] warnings, RIVAL / TRUCE notes and how many times you've seen them.",
        off  = "Enemy tooltips show only the normal game text.",
    },
    {
        key  = "shiftOnlyTooltips",
        name = "Shift-Only Tooltips",
        default = false,
        desc = "When ON, Vigilance keeps enemy player tooltips completely vanilla unless you are holding Shift (requires Player Tooltip Notes ON).",
        off  = "Enemy tooltip notes show on every mouseover whenever Player Tooltip Notes is ON (default).",
    },
    {
        key  = "showMinimap",
        name = "Minimap Icon",
        desc = "The round VIG button on the minimap ring. Left-click opens the Grudge Book, right-click opens the Kill / BG log, drag to move it.",
        off  = "The minimap button hides at once. Use /vig book or Esc -> Options -> AddOns instead.",
        cmd  = "/vig minimap",
    },
    {
        key  = "loginBanner",
        name = "Login Chat Banner",
        default = false,
        desc = "Prints a startup summary line in chat when logging in or reloading.",
        off  = "Silent login with zero chat messages on login or /reload (default).",
    },
}

-- MINIMAL = quiet Grudge Book + World PvP K/D log
local BREAKER_MINIMAL_OFF = {
    "enabled", "sound", "targetAlert", "twinkAlerts", "rivalPing",
    "entryBriefing", "mapOverlay", "bgForecast", "unitTooltips", "shiftOnlyTooltips", "loginBanner",
}
local BREAKER_MINIMAL_ON = { "showMinimap", "trackKD" }

-- Single table keeps the main chunk well under Lua 5.1's 200-local limit
local BRK = {
    onTrack   = { 0.10, 0.56, 0.34, 0.95 },
    onBorder  = { 0.20, 0.85, 0.52, 1 },
    offTrack  = { 0.16, 0.18, 0.22, 0.95 },
    offBorder = { 0.35, 0.38, 0.44, 0.90 },
    bg        = { 0.030, 0.035, 0.050, 0.97 },  -- obsidian
    hdrBg     = { 0.085, 0.045, 0.055, 0.98 },
    edge      = { 0.45, 0.14, 0.16, 1.00 },     -- dark crimson
    card      = { 0.055, 0.070, 0.098, 0.95 },
    cardHi    = { 0.095, 0.070, 0.085, 0.98 },
}

local breakerPanel = nil
local refreshBreakerPanel -- forward declaration
local applyBreakers       -- forward declaration

local function isBreakerOn(key)
    if not VG.db then return true end
    return VG.db[key] ~= false and VG.db[key] ~= nil
end

local function setBreaker(key, value)
    if not VG.db or type(key) ~= "string" then return end
    VG.db[key] = value and true or false
end

local function paintBreakerRow(row)
    local def = row and row._def
    if not def then return end
    local on = isBreakerOn(def.key)
    local sw = row._switch
    local tr = on and BRK.onTrack or BRK.offTrack
    local bd = on and BRK.onBorder or BRK.offBorder
    sw:SetBackdropColor(tr[1], tr[2], tr[3], tr[4])
    sw:SetBackdropBorderColor(bd[1], bd[2], bd[3], bd[4])
    sw._thumb:ClearAllPoints()
    sw._txt:ClearAllPoints()
    if on then
        sw._thumb:SetPoint("RIGHT", sw, "RIGHT", -3, 0)
        sw._thumb:SetVertexColor(0.93, 1.00, 0.95, 1)
        sw._thumbEdge:SetVertexColor(0.05, 0.30, 0.18, 1)
        sw._txt:SetPoint("LEFT", sw, "LEFT", 7, 0)
        sw._txt:SetText("ON")
        sw._txt:SetTextColor(0.92, 1.00, 0.95, 1)
        row._name:SetTextColor(COLORS.text[1], COLORS.text[2], COLORS.text[3], 1)
    else
        sw._thumb:SetPoint("LEFT", sw, "LEFT", 3, 0)
        sw._thumb:SetVertexColor(0.46, 0.49, 0.55, 1)
        sw._thumbEdge:SetVertexColor(0.10, 0.11, 0.14, 1)
        sw._txt:SetPoint("RIGHT", sw, "RIGHT", -7, 0)
        sw._txt:SetText("OFF")
        sw._txt:SetTextColor(0.62, 0.66, 0.72, 1)
        row._name:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    end
end

local function breakerRow_OnEnter(self)
    local def = self._def
    if not def then return end
    self:SetBackdropColor(BRK.cardHi[1], BRK.cardHi[2], BRK.cardHi[3], BRK.cardHi[4])
    self:SetBackdropBorderColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 1)
    local on = isBreakerOn(def.key)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddDoubleLine(def.name, on and "[ON]" or "[OFF]",
        1.00, 0.84, 0.00,
        on and 0.20 or 0.62, on and 0.85 or 0.66, on and 0.52 or 0.72)
    GameTooltip:AddLine(def.desc, 0.85, 0.90, 0.95, true)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("When OFF: " .. def.off, 0.96, 0.62, 0.42, true)
    if def.cmd then
        GameTooltip:AddLine("Slash: " .. def.cmd, 0.22, 0.74, 0.97, true)
    end
    GameTooltip:AddLine("Click anywhere on this row to flip it.", 0.50, 0.58, 0.68)
    GameTooltip:Show()
end

local function breakerRow_OnLeave(self)
    self:SetBackdropColor(BRK.card[1], BRK.card[2], BRK.card[3], BRK.card[4])
    self:SetBackdropBorderColor(COLORS.border[1], COLORS.border[2], COLORS.border[3], 1)
    GameTooltip:Hide()
end

local function breakerRow_OnClick(self)
    local key = self._key
    if not key or not VG.db then return end
    setBreaker(key, not isBreakerOn(key))
    applyBreakers()
    if GameTooltip:IsOwned(self) then breakerRow_OnEnter(self) end
end

local function breakerAllOn_OnClick()
    for _, def in ipairs(BREAKER_DEFS) do
        if def.key then
            -- Keep Shift-Only Tooltips OFF on ALL ON so enemy tooltip notes stay visible without holding Shift
            setBreaker(def.key, def.key ~= "shiftOnlyTooltips")
        end
    end
    applyBreakers()
    print("|cff38bdf8[Vigilance]|r Breaker Panel: |cff34d399ALL modules ON|r.")
end

function VG.ResetBreakersToDefaults()
    if not VG.db then return end
    for _, def in ipairs(BREAKER_DEFS) do
        if def.key then
            setBreaker(def.key, def.default ~= false)
        end
    end
    applyBreakers()
    print("|cff38bdf8[Vigilance]|r Breaker Panel reset to factory defaults.")
end

function VG.ResetPositions()
    if not VG.db then return end
    VG.db.threatPos = { point = "TOP", x = 0, y = -110 }
    VG.db.bgPos = { point = "TOPRIGHT", x = -220, y = -110 }
    VG.db.minimapAngle = 144
    if threatFrame then
        threatFrame:ClearAllPoints()
        threatFrame:SetPoint("TOP", UIParent, "TOP", 0, -110)
    end
    if bgFrame then
        bgFrame:ClearAllPoints()
        bgFrame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -110)
    end
    if bookFrame then
        bookFrame:ClearAllPoints()
        bookFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
    end
    ensureMinimapButton()
    print("|cff38bdf8[Vigilance]|r Threat HUD, BG HUD, Grudge Book & Minimap positions reset.")
end

local function breakerMinimal_OnClick()
    for _, k in ipairs(BREAKER_MINIMAL_OFF) do setBreaker(k, false) end
    for _, k in ipairs(BREAKER_MINIMAL_ON) do setBreaker(k, true) end
    applyBreakers()
    print("|cff38bdf8[Vigilance]|r Breaker Panel: |cff94a3b8MINIMAL|r. Quiet Grudge Book + World PvP K/D log only.")
end

local function breakerClose_OnClick()
    if breakerPanel then breakerPanel:Hide() end
end

local function breakerPanel_OnShow()
    if refreshBreakerPanel then refreshBreakerPanel() end
end

local function buildBreakerPanel()
    if breakerPanel then return breakerPanel end
    local f = CreateFrame("Frame", "VigilanceBreakerPanel", UIParent, "BackdropTemplate")
    f:SetSize(480, 500)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 10)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    styleBox(f, BRK.bg, COLORS.crimson)
    tinsert(UISpecialFrames, "VigilanceBreakerPanel")

    local hdr = CreateFrame("Frame", nil, f, "BackdropTemplate")
    hdr:SetHeight(28)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)
    styleBox(hdr, BRK.hdrBg, BRK.edge)

    local title = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", 10, 0)
    title:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    title:SetTextColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 1)
    title:SetText("VIGILANCE // BREAKER PANEL")

    local closeBtn = makeButton(hdr, "×", 20, 18, breakerClose_OnClick)
    closeBtn:SetPoint("RIGHT", -5, 0)

    local minimalBtn = makeButton(hdr, "MINIMAL", 54, 18, breakerMinimal_OnClick)
    minimalBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    minimalBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(minimalBtn, {
        title = "MINIMAL",
        lines = {
            "Strips Vigilance down to a quiet Grudge Book + World PvP K/D log.",
            { "OFF: Threat Radar HUD, Audio Pings, Target-You, Twink Alerts, Rival Chat Pings, Zone/BG Briefings, World Map Pins, BG Forecast & HUD, Tooltip Notes, Login Banner.", 0.96, 0.62, 0.42 },
            { "ON: Minimap Icon, World PvP K/D Logging. Traffic and the level filter stay as they are.", 0.20, 0.85, 0.52 },
        },
    }, "ANCHOR_BOTTOM")

    local defBtn = makeButton(hdr, "DEFAULTS", 58, 18, VG.ResetBreakersToDefaults)
    defBtn:SetPoint("RIGHT", minimalBtn, "LEFT", -4, 0)
    defBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(defBtn, {
        title = "DEFAULTS",
        lines = { "Resets every breaker to its factory default (all standard features ON; Shift-Only Tooltips and Login Chat Banner OFF)." },
    }, "ANCHOR_BOTTOM")

    local allOnBtn = makeButton(hdr, "ALL ON", 46, 18, breakerAllOn_OnClick)
    allOnBtn:SetPoint("RIGHT", defBtn, "LEFT", -4, 0)
    allOnBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(allOnBtn, {
        title = "ALL ON",
        lines = { "Turns all feature breakers ON (keeps Shift-Only Tooltips OFF so enemy notes remain visible without holding Shift)." },
    }, "ANCHOR_BOTTOM")

    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 12, -37)
    sub:SetPoint("RIGHT", -12, 0)
    sub:SetJustifyH("LEFT")
    sub:SetFont(STANDARD_TEXT_FONT, 9, "")
    sub:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    sub:SetText("Green = ON  ·  Grey = OFF  ·  Hover any row for full description")

    local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    sf:SetPoint("TOPLEFT", 10, -54)
    sf:SetPoint("BOTTOMRIGHT", -30, 30)
    if sf.SetClipsChildren then sf:SetClipsChildren(true) end
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(440, 1)
    sf:SetScrollChild(content)

    f._rows = {}
    local y = 0
    for _, def in ipairs(BREAKER_DEFS) do
        if def.section then
            local sh = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            sh:SetPoint("TOPLEFT", 4, -(y + 7))
            sh:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
            sh:SetTextColor(COLORS.crimson[1], COLORS.crimson[2], COLORS.crimson[3], 1)
            sh:SetText(def.section)
            local ln = content:CreateTexture(nil, "ARTWORK")
            ln:SetTexture("Interface\\Buttons\\WHITE8x8")
            ln:SetVertexColor(BRK.edge[1], BRK.edge[2], BRK.edge[3], 0.85)
            ln:SetHeight(1)
            ln:SetPoint("LEFT", sh, "RIGHT", 8, 0)
            ln:SetPoint("RIGHT", content, "RIGHT", -4, 0)
            y = y + 24
        else
            local row = CreateFrame("Button", nil, content, "BackdropTemplate")
            row:SetHeight(32)
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
            row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y)
            styleBox(row, BRK.card, COLORS.border)
            row:RegisterForClicks("LeftButtonUp")
            row._key = def.key
            row._def = def

            local nm = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            nm:SetPoint("LEFT", 12, 0)
            nm:SetPoint("RIGHT", -72, 0)
            nm:SetJustifyH("LEFT")
            nm:SetWordWrap(false)
            nm:SetFont(STANDARD_TEXT_FONT, 11, "")
            nm:SetText(def.name)
            row._name = nm

            -- Tactile switch: mouse-transparent so the whole row (switch included) is one click target
            local sw = CreateFrame("Frame", nil, row, "BackdropTemplate")
            sw:SetSize(54, 20)
            sw:SetPoint("RIGHT", -10, 0)
            sw:EnableMouse(false)
            styleBox(sw, BRK.offTrack, BRK.offBorder)
            local edge = sw:CreateTexture(nil, "ARTWORK")
            edge:SetTexture("Interface\\Buttons\\WHITE8x8")
            edge:SetSize(16, 16)
            local thumb = sw:CreateTexture(nil, "OVERLAY")
            thumb:SetTexture("Interface\\Buttons\\WHITE8x8")
            thumb:SetSize(14, 14)
            edge:SetPoint("CENTER", thumb, "CENTER", 0, 0)
            local txt = sw:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            txt:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
            sw._thumb = thumb
            sw._thumbEdge = edge
            sw._txt = txt
            row._switch = sw

            row:SetScript("OnClick", breakerRow_OnClick)
            row:SetScript("OnEnter", breakerRow_OnEnter)
            row:SetScript("OnLeave", breakerRow_OnLeave)
            table.insert(f._rows, row)
            y = y + 34
        end
    end
    content:SetHeight(y + 2)

    local foot = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    foot:SetPoint("BOTTOMLEFT", 12, 10)
    foot:SetFont(STANDARD_TEXT_FONT, 9, "")
    foot:SetTextColor(COLORS.muted[1], COLORS.muted[2], COLORS.muted[3], 1)
    foot:SetText("Flips apply instantly and persist across /reload.")

    local resetPosBtn = makeButton(f, "RESET POS", 66, 18, VG.ResetPositions)
    resetPosBtn:SetPoint("BOTTOMRIGHT", -10, 6)
    resetPosBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    attachTooltip(resetPosBtn, {
        title = "Reset Positions",
        lines = { "Resets the Threat Radar HUD, BG HUD, Grudge Book, and VIG minimap icon back to factory positions (/vig reset)." },
    }, "ANCHOR_TOP")

    local count = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    count:SetPoint("RIGHT", resetPosBtn, "LEFT", -10, 0)
    count:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    f._count = count

    f:SetScript("OnShow", breakerPanel_OnShow)
    f:Hide()
    breakerPanel = f
    return f
end

refreshBreakerPanel = function()
    if not breakerPanel or not breakerPanel:IsShown() then return end
    local onCnt, total = 0, 0
    for _, row in ipairs(breakerPanel._rows) do
        paintBreakerRow(row)
        total = total + 1
        if isBreakerOn(row._key) then onCnt = onCnt + 1 end
    end
    if breakerPanel._count then
        breakerPanel._count:SetText(string.format("|cff34d399%d ON|r  ·  |cff94a3b8%d OFF|r", onCnt, total - onCnt))
    end
end

-- Enforce every breaker on live frames/state immediately (safe to call any time, in or out of combat:
-- all frames touched are Vigilance-owned, non-secure frames).
local function applyBreakersCore()
    if not VG.db then return end
    VTraffic.Sync(true)

    -- Threat Radar HUD
    if not VG.db.enabled and not previewActive then
        threats = {}
        if threatFrame then threatFrame:Hide() end
    end

    -- BG Forecast & HUD (+ [HEAL] healer spotter)
    if VG.db.bgForecast == false then
        bgActiveHealers = {}
        lastBGData = nil
        if bgFrame then bgFrame:Hide() end
    elseif isInBattleground() then
        VG.RefreshBGForecast()
    end

    -- Re-render the radar so Target-You / Twink / [HEAL] gates take effect on visible cards
    if next(threats) ~= nil then renderThreats() end

    -- World Map PvP Pins (overlay, pins, continent bubbles, toolbar)
    if VG.db.mapOverlay == false then
        if mapOverlay then mapOverlay:Hide() end
        if mapToolbar then mapToolbar:Hide() end
    elseif WorldMapFrame and WorldMapFrame:IsShown() then
        refreshMapOverlay()
    end

    -- Minimap Icon
    ensureMinimapButton()

    -- Keep the Grudge Book quick-settings bar in sync
    refreshBookFrame()
end

applyBreakers = function()
    local ok, err = pcall(applyBreakersCore)
    if not ok then
        print("|cfff87171[Vigilance]|r Breaker apply error: " .. tostring(err))
    end
    refreshBreakerPanel()
end

VG.ApplyBreakers = applyBreakers
VG.RefreshBreakerPanel = function() refreshBreakerPanel() end
VG.IsBreakerOn = isBreakerOn

function VG.OpenBreakerPanel()
    local f = buildBreakerPanel()
    if not f:IsShown() then f:Show() end
    f:Raise()
    refreshBreakerPanel()
end

function VG.ToggleBreakerPanel()
    local f = buildBreakerPanel()
    if f:IsShown() then
        f:Hide()
    else
        VG.OpenBreakerPanel()
    end
end

function VG.RegisterBlizzardOptions()
    if VG._optionsRegistered then return end
    VG._optionsRegistered = true
    local panel = CreateFrame("Frame", "VigilanceOptionsPanel")
    panel.name = "Vigilance"

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Vigilance  |cff64748bv" .. tostring(VG.VERSION) .. "|r")

    local desc = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    desc:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
    desc:SetWidth(540)
    desc:SetJustifyH("LEFT")
    desc:SetText("Zero-CLEU World PvP threat radar, Grudge Book, Rival map pins, separated World/BG K/D tracker, and BG matchup forecast for WoW: Forever.")

    local openBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    openBtn:SetSize(160, 26)
    openBtn:SetPoint("TOPLEFT", desc, "BOTTOMLEFT", 0, -18)
    openBtn:SetText("Open Grudge Book")
    openBtn:SetScript("OnClick", function()
        local bf = buildBookFrame()
        if bf:IsShown() then bf:Hide() else bf:Show(); refreshBookFrame() end
    end)

    local brkBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    brkBtn:SetSize(170, 26)
    brkBtn:SetPoint("LEFT", openBtn, "RIGHT", 10, 0)
    brkBtn:SetText("Open Breaker Panel")
    brkBtn:SetScript("OnClick", function()
        VG.OpenBreakerPanel()
    end)

    local rstBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    rstBtn:SetSize(170, 26)
    rstBtn:SetPoint("LEFT", brkBtn, "RIGHT", 10, 0)
    rstBtn:SetText("Reset HUD Positions")
    rstBtn:SetScript("OnClick", function()
        VG.ResetPositions()
    end)

    local cmds = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cmds:SetPoint("TOPLEFT", openBtn, "BOTTOMLEFT", 0, -18)
    cmds:SetWidth(540)
    cmds:SetJustifyH("LEFT")
    cmds:SetText("|cff38bdf8Slash Commands:|r  /vig book  ·  /vig breakers (settings)  ·  /vig kd  ·  /vig brief  ·  /vig reset")

    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, cat = pcall(Settings.RegisterCanvasLayoutCategory, panel, panel.name)
        if ok and cat then pcall(Settings.RegisterAddOnCategory, cat) end
    elseif InterfaceOptions_AddCategory then
        pcall(InterfaceOptions_AddCategory, panel)
    end
end

-- =========================================================================
-- PREVIEW & SLASH COMMANDS (/vig, /vigilance)
-- =========================================================================
function VG.ShowPreview()
    previewActive = true
    local myLvl = safeCall(UnitLevel, "player") or 35
    local mHunt = getMatchup("HUNTER")
    local mLock = getMatchup("WARLOCK")
    local mRog  = getMatchup("ROGUE")
    threats = {
        ["kragthar bloodfang"] = {
            name = "Kragthar Bloodfang", guild = "Ironclad", level = myLvl + 2, isSkull = false,
            classFile = "HUNTER", classLabel = mHunt.label, tier = mHunt.tier,
            note = mHunt.note, standing = "RIVAL", grudgeNote = "Arathi skirmish rival",
            targetingYou = true, maxHP = 2100, baseHP = 1490, hpPctAbove = 41, isTwink = true,
            seenCount = 3, prevZone = "Arathi Highlands", prevLevel = myLvl - 1, seenAt = time(),
        },
        ["dreadlock shadow"] = {
            name = "Dreadlock Shadow", guild = "Blackhand", level = nil, isSkull = true, isRun = true,
            classFile = "WARLOCK", classLabel = mLock.label, matchupTier = mLock.tier, tier = "RUN",
            note = mLock.note, seenCount = 2, prevZone = "Duskwood", seenAt = time(),
        },
        ["stabbinz quick"] = {
            name = "Stabbinz Quick", guild = "", level = myLvl, isSkull = false,
            classFile = "ROGUE", classLabel = mRog.label, tier = mRog.tier,
            note = mRog.note, seenCount = 1, seenAt = time(),
        },
    }
    renderThreats()

    local sampleSpecs = {
        { "Kragthar Bloodfang", "HUNTER"  },
        { "Bowz Windrunner",    "HUNTER"  },
        { "Zulhex Dark",        "WARLOCK" },
        { "Frostbite Cold",     "MAGE"    },
        { "Shadowm Void",       "PRIEST"  },
        { "Moonglow Wild",      "DRUID"   },
        { "Totemz Storm",       "SHAMAN"  },
        { "Grommash Axe",       "WARRIOR" },
        { "Stabbinz Quick",     "ROGUE"   },
        { "Slicem Night",       "ROGUE"   },
    }
    local sampleBG = {}
    for _, sp in ipairs(sampleSpecs) do
        local m = getMatchup(sp[2])
        table.insert(sampleBG, {
            name = sp[1], classLabel = m.label, short = m.short,
            tier = m.tier, note = m.note, drainer = m.counter,
        })
    end
    if not (VG.db and VG.db.bgForecast == false) then
        summarizeAndRenderBG(sampleBG, true)
    elseif bgFrame then
        bgFrame:Hide()
    end
    print("|cff38bdf8[Vigilance]|r Preview shown for " .. (CLASS_META[getPlayerClassToken()].label or "Your Class") .. " — Shift-Drag panels or click × to dismiss. /vig book opens your Grudge Book.")
end

local function resolveCommandTarget()
    if safeCall(UnitIsPlayer, "target") and safeCall(UnitIsEnemy, "player", "target") then
        local nm = getFullPlayerName("target")
        local cl = safeCall(UnitClass, "target")
        local gd = safeCall(GetGuildInfo, "target")
        if nm and nm ~= "" then
            return nm, cl, gd
        end
    end
    if lastSpottedEnemy and lastSpottedEnemy.name then
        return lastSpottedEnemy.name, lastSpottedEnemy.classLabel, lastSpottedEnemy.guild
    end
    return nil, nil, nil
end

-- =========================================================================
-- EVENT DRIVER (Zero COMBAT_LOG_EVENT_UNFILTERED; 100% Forever 1.60.1 safe)
-- =========================================================================
local evFrame = CreateFrame("Frame")
local function safeRegEv(ev)
    pcall(evFrame.RegisterEvent, evFrame, ev)
end
safeRegEv("ADDON_LOADED")
safeRegEv("PLAYER_ENTERING_WORLD")
safeRegEv("ZONE_CHANGED_NEW_AREA")
safeRegEv("NAME_PLATE_UNIT_ADDED")
safeRegEv("UPDATE_MOUSEOVER_UNIT")
safeRegEv("PLAYER_TARGET_CHANGED")
safeRegEv("UNIT_TARGET")
safeRegEv("UNIT_HEALTH")
safeRegEv("CHAT_MSG_COMBAT_HONOR_GAIN")
safeRegEv("PLAYER_DEAD")
safeRegEv("PLAYER_LOGOUT")
safeRegEv("UPDATE_BATTLEFIELD_SCORE")
safeRegEv("UPDATE_BATTLEFIELD_STATUS")
safeRegEv("PVP_MATCH_ACTIVE")
safeRegEv("PVP_MATCH_STATE_CHANGED")
safeRegEv("PVP_MATCH_COMPLETE")
safeRegEv("PLAYER_PVP_KILLS_CHANGED")
safeRegEv("CHAT_MSG_BG_SYSTEM_NEUTRAL")
safeRegEv("CHAT_MSG_BG_SYSTEM_ALLIANCE")
safeRegEv("CHAT_MSG_BG_SYSTEM_HORDE")
safeRegEv("CHAT_MSG_SYSTEM")
safeRegEv("MODIFIER_STATE_CHANGED")

local ticker = nil
local bgTickCount = 0

evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        initDB()
        hookWorldMap()
        ensureMinimapButton()
        hookBGScoreboardFrames()
        VG.RegisterBlizzardOptions()
        if not ticker and C_Timer and C_Timer.NewTicker then
            ticker = C_Timer.NewTicker(2.0, function()
                VTraffic.Sync(true)
                if isInBattleground() then
                    bgTickCount = bgTickCount + 1
                    if bgTickCount >= 3 then
                        bgTickCount = 0
                        hookBGScoreboardFrames()
                        if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                        C_Timer.After(0.4, VG.RefreshBGForecast)
                    end
                else
                    sweepVisibleNameplates()
                    if next(threats) ~= nil and not previewActive then
                        renderThreats()
                    end
                    -- Accumulate 1-minute open-world traffic presence ticks in session memory
                    trafficTickAccum = trafficTickAccum + 2
                    if trafficTickAccum >= 60 then
                        trafficTickAccum = trafficTickAccum - 60
                        tickTrafficMinute()
                    end
                    -- Prune stale engagement memory
                    local now = time()
                    for k, e in pairs(engaged) do
                        if (now - (e.seenAliveAt or 0)) > (ENGAGED_TTL + 10) then
                            engaged[k] = nil
                        end
                    end
                    -- Prune stale per-enemy ping/chat cooldown stamps (all cooldowns are << 600s)
                    for k, t in pairs(lastPingByKey) do
                        if (now - (t or 0)) > 600 then lastPingByKey[k] = nil end
                    end
                    for k, t in pairs(lastTargetPingByKey) do
                        if (now - (t or 0)) > 600 then lastTargetPingByKey[k] = nil end
                    end
                    for k, t in pairs(lastRivalChatByKey) do
                        if (now - (t or 0)) > 600 then lastRivalChatByKey[k] = nil end
                    end
                end
            end)
        end
        if VG.db and VG.db.loginBanner == true then
            print("|cff38bdf8[Vigilance]|r v" .. VG.VERSION .. " loaded. /vig book · /vig kills · /vig traffic · /vig test.")
        end

    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        VTraffic.ready = true
        VTraffic.Sync(event == "PLAYER_ENTERING_WORLD")
        previewActive = false
        threats = {}
        engaged = {}
        ensureMinimapButton()
        if threatFrame then threatFrame:Hide() end
        if isInBattleground() then
            chatBGWinner = nil
            bgActiveHealers = {}
            if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
            C_Timer.After(1.5, function()
                if isInBattleground() then
                    local m = ensureActiveBGMatch()
                    if m then announceBGBriefing(m) end
                    VG.RefreshBGForecast()
                end
            end)
        else
            activeBGMatch = nil
            chatBGWinner = nil
            cachedBGEnemies = nil
            cachedBGMatchID = nil
            bgActiveHealers = {}
            lastBGData = nil
            if bgFrame then bgFrame:Hide() end
            C_Timer.After(1.0, sweepVisibleNameplates)
            if event == "ZONE_CHANGED_NEW_AREA" then
                C_Timer.After(0.8, announceZoneBriefing)
            end
        end

    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if type(arg1) == "string" then
            inspectEnemyUnit(arg1, false)
        end

    elseif event == "UNIT_TARGET" then
        if type(arg1) == "string" and arg1 ~= "player" and arg1 ~= "pet" then
            inspectEnemyUnit(arg1, true)
        end

    elseif event == "UNIT_HEALTH" then
        if type(arg1) == "string" and arg1 ~= "player" and arg1 ~= "pet" and (not isInBattleground()) then
            if safeCall(UnitIsPlayer, arg1) and safeCall(UnitIsEnemy, "player", arg1) then
                if safeCall(UnitIsDeadOrGhost, arg1) then
                    checkUnitDeathKill(arg1)
                else
                    inspectEnemyUnit(arg1, true)
                end
            end
        end

    elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" then
        if isInBattleground() then
            if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
            C_Timer.After(0.5, VG.RefreshBGForecast)
        elseif type(arg1) == "string" then
            handleHonorGainChat(arg1)
        end

    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        inspectEnemyUnit("mouseover", false)

    elseif event == "PLAYER_TARGET_CHANGED" then
        inspectEnemyUnit("target", false)

    elseif event == "PLAYER_DEAD" then
        if isInBattleground() then
            -- Immediately increment BG death counter (never secret) and request scoreboard refresh
            local m = ensureActiveBGMatch()
            if m then
                m.eventDeaths = (m.eventDeaths or 0) + 1
                syncBattlegroundRecord()
            end
            C_Timer.After(0.8, function()
                if isInBattleground() then
                    if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                    C_Timer.After(0.4, VG.RefreshBGForecast)
                end
            end)
        elseif not isInAnyInstance() then
            local killer = resolveWorldPvPKiller()
            if killer then
                if VG.db and VG.db.trackKD ~= false then -- World PvP K/D Logging breaker
                    recordMapEvent("PVP_DEATH", killer.name, killer.classLabel, killer.isSkull and -1 or killer.level, killer.guild)
                    recordWorldPvPDeath(killer)
                end
                showLastAggressorPrompt(killer)
            else
                recordMapEvent("PVE_DEATH", nil, nil, nil)
            end
        end

    elseif event == "MODIFIER_STATE_CHANGED" then
        if arg1 ~= "LSHIFT" and arg1 ~= "RSHIFT" then return end
        if not VG.db or VG.db.unitTooltips == false or VG.db.shiftOnlyTooltips ~= true then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if not GameTooltip or not GameTooltip:IsShown() then return end
        if GameTooltip.IsForbidden and GameTooltip:IsForbidden() then return end
        local now = GetTime and GetTime() or 0
        if GameTooltip._amShiftRefreshT == now then return end
        if GameTooltip.GetUnit then
            local okU, _, u = pcall(GameTooltip.GetUnit, GameTooltip)
            if okU and (not isSecret(u)) and type(u) == "string" and u ~= "" then
                if (not UnitExists) or safeCall(UnitExists, u) then
                    GameTooltip._amShiftRefreshT = now
                    if GameTooltip.SetUnit then
                        pcall(GameTooltip.SetUnit, GameTooltip, u)
                    elseif GameTooltip.RefreshData then
                        pcall(GameTooltip.RefreshData, GameTooltip)
                    end
                end
            end
        end

    elseif event == "PLAYER_LOGOUT" then
        VTraffic.Finish("logout")
        VTraffic.ready = false
        if isInBattleground() then
            syncBattlegroundRecord(true)
        end
        flushSessionTrafficToDB()

    elseif event == "CHAT_MSG_BG_SYSTEM_NEUTRAL" or event == "CHAT_MSG_BG_SYSTEM_ALLIANCE"
        or event == "CHAT_MSG_BG_SYSTEM_HORDE" or event == "CHAT_MSG_SYSTEM" then
        if isInBattleground() and type(arg1) == "string" then
            local low = arg1:lower()
            if low:find("alliance wins", 1, true) or low:find("alliance is victorious", 1, true) then
                chatBGWinner = 1
                C_Timer.After(0.4, VG.RefreshBGForecast)
            elseif low:find("horde wins", 1, true) or low:find("horde is victorious", 1, true) then
                chatBGWinner = 0
                C_Timer.After(0.4, VG.RefreshBGForecast)
            end
        end

    elseif event == "UPDATE_BATTLEFIELD_SCORE" or event == "UPDATE_BATTLEFIELD_STATUS"
        or event == "PVP_MATCH_ACTIVE" or event == "PVP_MATCH_STATE_CHANGED"
        or event == "PVP_MATCH_COMPLETE" or event == "PLAYER_PVP_KILLS_CHANGED" then
        if isInBattleground() then
            hookBGScoreboardFrames()
            if event ~= "UPDATE_BATTLEFIELD_SCORE" and RequestBattlefieldScoreData then
                pcall(RequestBattlefieldScoreData)
            end
            VG.RefreshBGForecast()
            if event == "PVP_MATCH_COMPLETE" or event == "PVP_MATCH_STATE_CHANGED" then
                C_Timer.After(0.6, VG.RefreshBGForecast)
            end
        end
    end
end)

SLASH_VIGILANCE1 = "/vig"
SLASH_VIGILANCE2 = "/vigilance"
SlashCmdList["VIGILANCE"] = function(msg)
    local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = (cmd or ""):lower()
    rest = rest or ""

    if cmd == "test" or cmd == "preview" then
        VG.ShowPreview()
    elseif cmd == "maptest" or cmd == "map" then
        VG.ToggleMapPreview()
    elseif cmd == "breakers" or cmd == "breaker" or cmd == "settings" or cmd == "config" or cmd == "options" then
        VG.OpenBreakerPanel()
    elseif cmd == "minimap" then
        VG.db.showMinimap = not VG.db.showMinimap
        VG.ApplyBreakers()
        print("|cff38bdf8[Vigilance]|r Minimap button: " .. (VG.db.showMinimap and "SHOWN" or "HIDDEN"))
    elseif cmd == "kd" or cmd == "record" then
        local w = (VG.db and VG.db.pvpRecord and VG.db.pvpRecord.world) or {}
        local b = (VG.db and VG.db.pvpRecord and VG.db.pvpRecord.bg) or {}
        print(string.format("|cff38bdf8[Vigilance]|r World PvP: |cff34d399%dK|r - |cfff87171%dD|r (%s K/D)  ·  Battlegrounds: |cff34d399%d KB|r (%d HK) - |cfff87171%dD|r (%s K/D · %dW-%dL)",
            w.kills or 0, w.deaths or 0, formatKD(w.kills, w.deaths),
            b.kills or 0, b.hks or 0, b.deaths or 0, formatKD(b.kills, b.deaths), b.wins or 0, b.losses or 0))
    elseif cmd == "bgdebug" then
        local inBG = isInBattleground()
        local nScores = (GetNumBattlefieldScores and safeCall(GetNumBattlefieldScores)) or 0
        local sc = readMyBGScore()
        local done = isBGMatchComplete()
        local w = getBGWinnerFaction()
        local rawActiveW = (C_PvP and C_PvP.GetActiveMatchWinner) and safeCall(C_PvP.GetActiveMatchWinner) or nil
        local rawLegacyW = GetBattlefieldWinner and safeCall(GetBattlefieldWinner) or nil
        local lhk = getLifetimeHKs()
        local skb = getCareerKillingBlows()
        local myGuid = safeCall(UnitGUID, "player")
        local gInfo = (myGuid and C_PvP and C_PvP.GetScoreInfoByPlayerGuid) and select(2, pcall(C_PvP.GetScoreInfoByPlayerGuid, myGuid)) or nil
        local secFlags = ""
        if type(gInfo) == "table" then
            secFlags = string.format(" sec(kb=%s,hk=%s,d=%s,dmg=%s)",
                tostring(isSecret(gInfo.killingBlows)), tostring(isSecret(gInfo.honorableKills)),
                tostring(isSecret(gInfo.deaths)), tostring(isSecret(gInfo.damageDone)))
        end
        print(string.format("|cff38bdf8[Vigilance BG Debug]|r inBG=%s scores=%s done=%s win=%s(leg=%s,act=%s,chat=%s) lifeHK=%s statKB=%s%s",
            tostring(inBG), tostring(nScores), tostring(done), tostring(w), tostring(rawLegacyW), tostring(rawActiveW), tostring(chatBGWinner), tostring(lhk), tostring(skb), secFlags))
        if sc then
            print(string.format("  readScore: KB=%d HK=%d D=%d Dmg=%d Heal=%d", sc.kb, sc.hk, sc.deaths, sc.dmg, sc.heal))
        else
            print("  readScore: nil (myFull=" .. tostring(getFullPlayerName("player")) .. ", myShort=" .. tostring(safeCall(UnitName, "player")) .. ")")
        end
        if activeBGMatch then
            print(string.format("  activeMatch: %s [%s] KB=%d HK=%d D=%d evD=%d",
                tostring(activeBGMatch.bgName), tostring(activeBGMatch.result),
                activeBGMatch.kb or 0, activeBGMatch.hk or 0, activeBGMatch.deaths or 0, activeBGMatch.eventDeaths or 0))
        end
    elseif cmd == "brief" or cmd == "briefing" then
        lastBriefZone = nil
        lastBriefAt = 0
        -- Manual briefing always works, even with the Zone & BG Briefings breaker OFF
        if isInBattleground() then
            local m = ensureActiveBGMatch()
            if m then lastBriefBGMatchID = nil; announceBGBriefing(m, true) end
        else
            announceZoneBriefing(true)
        end
    elseif cmd == "book" or cmd == "grudge" or cmd == "grudges" or cmd == "rivals" or cmd == "guilds" or cmd == "guild" or cmd == "history" or cmd == "kills" or cmd == "killlog" or cmd == "bglog" or cmd == "traffic" or cmd == "heat" or cmd == "matchups" or cmd == "matchup" then
        if cmd == "guilds" or cmd == "guild" then
            bookTab = "GUILDS"
        elseif cmd == "history" then
            bookTab = "HISTORY"
        elseif cmd == "kills" or cmd == "killlog" then
            bookTab = "KILLS"
        elseif cmd == "bglog" then
            bookTab = "BGLOG"
        elseif cmd == "traffic" or cmd == "heat" then
            bookTab = "TRAFFIC"
        elseif cmd == "matchups" or cmd == "matchup" then
            bookTab = "MATCHUPS"
        else
            bookTab = "GRUDGES"
        end
        local f = buildBookFrame()
        if f:IsShown() and cmd == "book" then
            f:Hide()
        else
            if isInBattleground() then
                if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                if VG.RefreshBGForecast then VG.RefreshBGForecast() end
            end
            f:Show()
            refreshBookFrame()
        end
    elseif cmd == "kill" then
        -- Manual kill log fallback (target enemy player, or most recent engaged/spotted enemy)
        local myLvl = safeCall(UnitLevel, "player") or 1
        if safeCall(UnitIsPlayer, "target") and safeCall(UnitIsEnemy, "player", "target") then
            local nm = getFullPlayerName("target")
            local lvl = safeCall(UnitLevel, "target")
            local cl, cf = safeCall(UnitClass, "target")
            local gd = safeCall(GetGuildInfo, "target")
            if nm and nm ~= "" then
                recordWorldPvPKill({
                    victim = nm, guild = gd or "", classFile = cf or "", classLabel = cl or "Unknown",
                    level = (type(lvl) == "number" and lvl > 0) and lvl or nil, isSkull = (lvl == -1),
                    myLevel = myLvl, zone = getCurrentZone(), subZone = getCurrentSubZone(),
                    hk = false, note = rest,
                })
                return
            end
        end
        local best = nil
        for _, e in pairs(engaged) do
            if not best or (e.seenAliveAt or 0) > (best.seenAliveAt or 0) then best = e end
        end
        local src = best or lastSpottedEnemy
        if src and src.name then
            recordWorldPvPKill({
                victim = src.name, guild = src.guild or "", classFile = src.classFile or "",
                classLabel = src.classLabel or "Unknown", level = src.level, isSkull = src.isSkull,
                myLevel = myLvl, zone = getCurrentZone(), subZone = getCurrentSubZone(),
                tier = src.tier, isTwink = src.isTwink, hk = false, note = rest,
            })
        else
            print("|cff38bdf8[Vigilance]|r Target an enemy player (or fight one first) to log a kill.")
        end
    elseif cmd == "rival" or cmd == "kos" then
        local nm, cl, gd = resolveCommandTarget()
        if not nm then
            print("|cff38bdf8[Vigilance]|r Target an enemy player (or spot one first) to mark as RIVAL.")
        else
            setPlayerGrudge(nm, "RIVAL", rest, cl, gd)
            renderThreats()
            refreshBookFrame()
        end
    elseif cmd == "truce" or cmd == "chill" then
        local nm, cl, gd = resolveCommandTarget()
        if not nm then
            print("|cff38bdf8[Vigilance]|r Target an enemy player (or spot one first) to mark as TRUCE.")
        else
            setPlayerGrudge(nm, "TRUCE", rest, cl, gd)
            renderThreats()
            refreshBookFrame()
        end
    elseif cmd == "guild" then
        local sub, note = rest:match("^(%S*)%s*(.-)%s*$")
        sub = (sub or ""):lower()
        local _, _, gd = resolveCommandTarget()
        if not gd or gd == "" then
            print("|cff38bdf8[Vigilance]|r Target an enemy player in a guild first.")
        elseif sub == "rival" or sub == "kos" then
            setGuildGrudge(gd, "RIVAL", note)
            renderThreats()
            refreshBookFrame()
        elseif sub == "truce" or sub == "chill" then
            setGuildGrudge(gd, "TRUCE", note)
            renderThreats()
            refreshBookFrame()
        elseif sub == "clear" then
            setGuildGrudge(gd, nil)
            renderThreats()
            refreshBookFrame()
        else
            print("|cff38bdf8[Vigilance]|r Usage: /vig guild rival [note]  |  /vig guild truce [note]  |  /vig guild clear")
        end
    elseif cmd == "clear" then
        if rest ~= "" then
            setPlayerGrudge(rest, nil)
        else
            local nm = resolveCommandTarget()
            if nm then setPlayerGrudge(nm, nil) else print("|cff38bdf8[Vigilance]|r Usage: /vig clear [Player Name]") end
        end
        renderThreats()
        refreshBookFrame()
    elseif cmd == "sound" then
        VG.db.sound = not VG.db.sound
        VG.ApplyBreakers()
        print("|cff38bdf8[Vigilance]|r Alert sound: " .. (VG.db.sound and "ON" or "OFF"))
    elseif cmd == "rivalping" then
        VG.db.rivalPing = (VG.db.rivalPing == false)
        VG.ApplyBreakers()
        print("|cff38bdf8[Vigilance]|r RIVAL NEARBY chat ping: " .. (VG.db.rivalPing and "ON" or "OFF (flash still shown)"))
    elseif cmd == "level" or cmd == "all" then
        VG.db.onlyAtOrAbove = not VG.db.onlyAtOrAbove
        VG.ApplyBreakers()
        print("|cff38bdf8[Vigilance]|r Threat filter: " .. (VG.db.onlyAtOrAbove and ">= Your Level (or ?? Skull)" or "ALL Enemy Players"))
    elseif cmd == "toggle" then
        VG.db.enabled = not VG.db.enabled
        VG.ApplyBreakers()
        print("|cff38bdf8[Vigilance]|r World PvP Threat Radar: " .. (VG.db.enabled and "ENABLED" or "PAUSED"))
    elseif cmd == "reset" then
        VG.ResetPositions()
    elseif cmd == "bg" then
        if VG.db and VG.db.bgForecast == false then
            print("|cff38bdf8[Vigilance]|r BG Forecast & HUD is OFF. Turn it back on in /vig breakers.")
        end
        if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
        VG.RefreshBGForecast()
    else
        local myMeta = CLASS_META[getPlayerClassToken()]
        print("|cff38bdf8[Vigilance]|r v" .. VG.VERSION .. " — Universal World PvP Radar (" .. (myMeta and myMeta.label or "Auto-Class") .. "), PvP K/D Log & BG Forecast:")
        print("  /vig book — open Grudge Book, Matchups, World/BG K/D & Traffic")
        print("  /vig breakers (or /vig settings) — open the Breaker Panel to flip any module ON/OFF")
        print("  /vig matchups — view & customize all 9 class matchups (+ your W-L vs each)")
        print("  /vig kd — print separated World PvP vs. Battleground K/D")
        print("  /vig kills — open World PvP Kills & Deaths directly")
        print("  /vig bglog — open Battleground Match Log directly")
        print("  /vig minimap — toggle VIG minimap ring button (" .. (VG.db and VG.db.showMinimap and "ON" or "OFF") .. ")")
        print("  /vig traffic — open Zone Enemy Traffic (enemies/hr by hour)")
        print("  /vig maptest — preview World Map pins & continent heat bubbles")
        print("  /vig kill [note] — manually log a kill on target (or last enemy)")
        print("  /vig rival [note] — mark target (or last spotted) as RIVAL")
        print("  /vig truce [note] — mark target (or last spotted) as TRUCE (silent)")
        print("  /vig guild rival/truce/clear [note] — mark target's <Guild>")
        print("  /vig test — preview & Shift-Drag HUD panels")
        print("  /vig sound — toggle alert chime (" .. (VG.db and VG.db.sound and "ON" or "OFF") .. ")")
        print("  /vig rivalping — toggle RIVAL NEARBY chat ping (" .. ((VG.db and VG.db.rivalPing == false) and "OFF" or "ON") .. ")")
        print("  /vig level — toggle >= Your Level vs ALL (" .. (VG.db and VG.db.onlyAtOrAbove and ">= Your Level" or "ALL") .. ")")
    end
end
