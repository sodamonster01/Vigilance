local ADDON_NAME, VG = ...

VG.ADDON_NAME = ADDON_NAME
VG.C = {}       -- Shared constants & 9x9 matchup tables
VG.H = {}       -- Shared safe helpers & UI primitives
VG.S = {}       -- Shared mutable runtime state
VG.Traffic = {} -- Prospective & hourly zone traffic tracker
VG.Map = {}     -- World Map PvP/death pin overlay
VG.Radar = {}   -- Threat radar, Grudge Book helpers, kill log & briefings
VG.Book = {}    -- /vig book UI & enemy player tooltips
VG.BG = {}      -- Battleground forecast & scoreboard K/D sync

local C = VG.C
local H = VG.H
local S = VG.S

VG.VERSION = "0.12.1"

-- =========================================================================
-- UNIVERSAL 9x9 CLASSIC VANILLA CLASS MATCHUP ENGINE (Auto-Detected)
-- =========================================================================
C.CLASS_ORDER = {
    "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
}

C.CLASS_META = {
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

C.CLASS_BG_PROFILE = {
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
C.CLASS_MATRIX = {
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

C.MATCHUP = C.CLASS_MATRIX.PALADIN -- fallback reference only; runtime uses getMatchup() per player class

C.COLORS = {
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

C.TIER_COLOR = {
    RUN  = C.COLORS.danger,
    MEAN = C.COLORS.crimson,
    SLOG = C.COLORS.amber,
    GOOD = C.COLORS.emerald,
}

C.TIER_HEX = {
    RUN  = "|cffff2a2a",
    MEAN = "|cfff87171",
    SLOG = "|cfff59e0b",
    GOOD = "|cff34d399",
}

C.TIER_ORDER = { RUN = 0, MEAN = 1, SLOG = 2, GOOD = 3 }

C.THREAT_TTL = 14          -- seconds before an out-of-sight enemy fades off the HUD
C.SOUND_COOLDOWN = 18      -- seconds before re-pinging for the same enemy
C.ENCOUNTER_GAP = 600      -- 10 min gap to count as a new encounter in history
C.MAX_SEEN_ENTRIES = 300   -- cap encounter memory so SavedVariables stays tiny
C.MAX_KILL_LOG = 500       -- cap World PvP kill log (exported to Waystone)
C.MAX_MAP_EVENTS = 600     -- cap World Map pin/heatmap events (deaths, kills, PvP fights)
C.TRAFFIC_DEDUPE_SEC = 900 -- 15 min per-enemy per-zone dedupe so AFK players don't inflate traffic
C.FIGHT_PIN_COOLDOWN = 120 -- 2 min per-enemy cooldown so one duel drops 1 skirmish pin, not 40
C.ENGAGED_TTL = 30         -- seconds an engaged living enemy stays eligible for death-transition kill detect
C.KILL_DEDUPE_WINDOW = 20  -- seconds to dedupe/merge UNIT_HEALTH + HONOR_GAIN for the same victim
C.TWINK_THRESHOLD_PCT = 30 -- +30% above expected quest-green HP triggers Twink Alert
C.RUN_LEVEL_DIFF = 6       -- +6 levels above you (up through ?? Skull) triggers [RUN]

-- =========================================================================
-- SAFE HELPERS (WoW: Forever 1.60.1 secret-value & combat guards)
-- =========================================================================
function H.isSecret(v)
    return issecretvalue and issecretvalue(v)
end

function H.safeCall(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok then return nil end
    if H.isSecret(a) then a = nil end
    if H.isSecret(b) then b = nil end
    if H.isSecret(c) then c = nil end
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

function H.evaluateTwinkHP(unit, classFile, level)
    if type(level) ~= "number" or level < 15 then return nil, nil, nil, false end
    local maxHP = H.safeCall(UnitHealthMax, unit)
    if type(maxHP) ~= "number" or maxHP <= 0 then return nil, nil, nil, false end
    local pType = H.safeCall(UnitPowerType, unit)
    local isBear = (type(classFile) == "string" and classFile:upper() == "DRUID" and pType == 1)
    local baseHP = expectedClassHP(classFile, level, isBear)
    if not baseHP or baseHP <= 0 then return maxHP, nil, nil, false end
    local pctAbove = ((maxHP - baseHP) / baseHP) * 100
    return maxHP, baseHP, pctAbove, (pctAbove >= C.TWINK_THRESHOLD_PCT)
end

function H.formatHP(hp)
    if type(hp) ~= "number" or hp <= 0 then return "--" end
    if hp >= 1000 then return string.format("%.1fk", hp / 1000) end
    return tostring(math.floor(hp + 0.5))
end

function H.styleBox(frame, bg, border)
    if not frame or not frame.SetBackdrop then return end
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    bg = bg or C.COLORS.bg
    border = border or C.COLORS.border
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.95)
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
end

function H.attachTooltip(frame, tipProvider, anchor)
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

function H.makeButton(parent, label, w, h, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(w, h)
    H.styleBox(b, C.COLORS.panel, C.COLORS.border)
    local fs = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("CENTER")
    fs:SetFont(STANDARD_TEXT_FONT, 9, "")
    fs:SetTextColor(C.COLORS.text[1], C.COLORS.text[2], C.COLORS.text[3], 1)
    fs:SetText(label)
    b._label = fs
    b:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(C.COLORS.cyan[1], C.COLORS.cyan[2], C.COLORS.cyan[3], 0.9)
    end)
    b:SetScript("OnLeave", function(self)
        local c = self._active and C.COLORS.cyan or C.COLORS.border
        self:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    end)
    b:SetScript("OnClick", onClick)
    function b:SetActive(flag)
        self._active = flag and true or false
        if flag then
            self:SetBackdropColor(0.09, 0.19, 0.28, 1)
            self:SetBackdropBorderColor(C.COLORS.cyan[1], C.COLORS.cyan[2], C.COLORS.cyan[3], 1)
            self._label:SetTextColor(C.COLORS.cyan[1], C.COLORS.cyan[2], C.COLORS.cyan[3], 1)
        else
            self:SetBackdropColor(C.COLORS.panel[1], C.COLORS.panel[2], C.COLORS.panel[3], 1)
            self:SetBackdropBorderColor(C.COLORS.border[1], C.COLORS.border[2], C.COLORS.border[3], 1)
            self._label:SetTextColor(C.COLORS.text[1], C.COLORS.text[2], C.COLORS.text[3], 1)
        end
    end
    return b
end

function H.normKey(s)
    if type(s) ~= "string" then return "" end
    return s:lower():match("^%s*(.-)%s*$") or ""
end

C.NON_BG_CITIES = {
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

function H.isInBattleground()
    if not IsInInstance then return false end
    local ok, inInst, instType = pcall(IsInInstance)
    return ok and inInst and instType == "pvp"
end

function H.getBattlegroundName()
    if not H.isInBattleground() then return nil end
    if GetInstanceInfo then
        local ok, instName, instType = pcall(GetInstanceInfo)
        if ok and instType == "pvp" and type(instName) == "string" and instName ~= "" and not H.isSecret(instName) then
            if not C.NON_BG_CITIES[H.normKey(instName)] then
                return instName
            end
        end
    end
    local z = GetRealZoneText and H.safeCall(GetRealZoneText) or ""
    if type(z) == "string" and z ~= "" and not C.NON_BG_CITIES[H.normKey(z)] then
        return z
    end
    return nil
end

function H.isInAnyInstance()
    if not IsInInstance then return false end
    local ok, inInst = pcall(IsInInstance)
    return ok and inInst == true
end

local cachedPlayerClass = nil

function H.getPlayerClassToken()
    if cachedPlayerClass and C.CLASS_MATRIX[cachedPlayerClass] then
        return cachedPlayerClass
    end
    local _, cf = H.safeCall(UnitClass, "player")
    if type(cf) == "string" then
        local up = cf:upper():gsub("%s+", "")
        if C.CLASS_MATRIX[up] then
            cachedPlayerClass = up
            return up
        end
    end
    return "WARRIOR"
end

function H.getPlayerCharKey()
    local nm = H.safeCall(UnitName, "player") or "Player"
    local rm = H.safeCall(GetRealmName) or "Forever"
    return tostring(nm) .. "-" .. tostring(rm)
end

function H.getCharMatchupOverrides(create)
    if not VG.db then return nil end
    if type(VG.db.matchupOverrides) ~= "table" then
        if not create then return nil end
        VG.db.matchupOverrides = {}
    end
    local key = H.getPlayerCharKey()
    if type(VG.db.matchupOverrides[key]) ~= "table" then
        if not create then return nil end
        VG.db.matchupOverrides[key] = {}
    end
    return VG.db.matchupOverrides[key]
end

function H.getBGProfile(classToken)
    local myClass = classToken or H.getPlayerClassToken()
    return C.CLASS_BG_PROFILE[myClass] or C.CLASS_BG_PROFILE.WARRIOR
end

function H.normalizeClassToken(classFile)
    if type(classFile) ~= "string" then return nil end
    local up = classFile:upper():gsub("%s+", "")
    if C.CLASS_META[up] then return up end
    for tok, meta in pairs(C.CLASS_META) do
        if meta.label:upper() == up or meta.short:upper() == up then
            return tok
        end
    end
    return nil
end

function H.getMatchup(classFile, forcePlayerClass)
    local tok = H.normalizeClassToken(classFile)
    if tok then
        local myClass = forcePlayerClass or H.getPlayerClassToken()
        local row = C.CLASS_MATRIX[myClass] or C.MATCHUP
        local base = row[tok]
        local meta = C.CLASS_META[tok]
        if base and meta then
            local ov = (not forcePlayerClass) and H.getCharMatchupOverrides(false) or nil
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
VG.CLASS_ORDER = C.CLASS_ORDER
VG.CLASS_META = C.CLASS_META
VG.CLASS_MATRIX = C.CLASS_MATRIX
VG.CLASS_BG_PROFILE = C.CLASS_BG_PROFILE
VG.GetMatchup = H.getMatchup
VG.GetPlayerClassToken = H.getPlayerClassToken
VG.GetBGProfile = H.getBGProfile

-- Forever 1.60.1 First+Last name resolver (UnitName returns only first name; GetUnitName(u,true) returns "First Last")
function H.getFullPlayerName(unit)
    local full = H.safeCall(GetUnitName, unit, true)
    if type(full) == "string" and full ~= "" then
        local cleaned = full:gsub("%s*%-%s*[^%s]+$", "")
        if cleaned ~= "" then return cleaned end
    end
    local pvp = H.safeCall(UnitPVPName, unit)
    if type(pvp) == "string" and pvp ~= "" then return pvp end
    return H.safeCall(UnitName, unit)
end

function H.getCurrentZone()
    local z = H.safeCall(GetRealZoneText)
    if type(z) == "string" and z ~= "" then return z end
    z = H.safeCall(GetZoneText)
    return (type(z) == "string" and z ~= "") and z or "Azeroth"
end

function H.getCurrentSubZone()
    local sz = H.safeCall(GetSubZoneText)
    return (type(sz) == "string") and sz or ""
end

function H.formatAgo(ts)
    if type(ts) ~= "number" or ts <= 0 then return "" end
    local d = math.max(0, time() - ts)
    if d < 60 then return "just now"
    elseif d < 3600 then return math.floor(d / 60) .. "m ago"
    elseif d < 86400 then return math.floor(d / 3600) .. "h ago"
    else return math.floor(d / 86400) .. "d ago" end
end

function H.initDB()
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
            local isCity = C.NON_BG_CITIES[H.normKey(m.bgName or "")] and true or false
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

