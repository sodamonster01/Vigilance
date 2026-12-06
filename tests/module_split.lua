-- Integration test verifying all 6 Vigilance modules load cleanly in .toc order
-- and exercise cross-module interactions (Book, Radar, Traffic/Map, BG, Breakers, Slash, Events).

local frames, evHandlers = {}, {}
local function makeObj(kind)
    local o = { _kind = kind, shown = false, scripts = {}, events = {}, children = {}, width = 600, height = 400 }
    setmetatable(o, {
        __index = function(self, k)
            if k:sub(1, 1) == "_" then return nil end
            if k == "CreateFontString" or k == "CreateTexture" or k == "CreateLine" or k == "CreateMaskTexture" then
                return function() return makeObj(k) end
            end
            if k == "SetScript" then return function(s, ev, fn) s.scripts[ev] = fn end end
            if k == "HookScript" then
                return function(s, ev, fn)
                    local prev = s.scripts[ev]
                    s.scripts[ev] = function(...) if prev then prev(...) end; fn(...) end
                end
            end
            if k == "RegisterEvent" then
                return function(s, ev)
                    s.events[ev] = true
                    evHandlers[ev] = evHandlers[ev] or {}
                    table.insert(evHandlers[ev], s)
                end
            end
            if k == "Show" then return function(s) s.shown = true; if s.scripts.OnShow then s.scripts.OnShow(s) end end end
            if k == "Hide" then return function(s) s.shown = false; if s.scripts.OnHide then s.scripts.OnHide(s) end end end
            if k == "SetShown" then return function(s, b) if b then s:Show() else s:Hide() end end end
            if k == "IsShown" then return function(s) return s.shown end end
            if k == "GetWidth" then return function(s) return s.width end end
            if k == "GetHeight" then return function(s) return s.height end end
            if k == "SetSize" then return function(s, w, h) s.width, s.height = w, h end end
            if k == "SetWidth" then return function(s, w) s.width = w end end
            if k == "SetHeight" then return function(s, h) s.height = h end end
            if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
            if k == "GetCenter" then return function() return 100, 100 end end
            if k == "GetEffectiveScale" then return function() return 1 end end
            if k == "GetText" then return function(s) return s._text or "" end end
            if k == "SetText" then return function(s, v) s._text = v end end
            if k == "GetStringWidth" then return function(s) return #(s._text or "") * 6 end end
            if k == "GetMapID" then return function() return 1419 end end
            if k == "GetCanvas" then return function(s) return s end end
            if k == "IsForbidden" then return function() return false end end
            if k == "GetUnit" then return function() return "Enemy", "mouseover" end end
            return function() end
        end,
    })
    return o
end

CreateFrame = function(_, name)
    local f = makeObj("Frame")
    if name then _G[name] = f end
    frames[#frames + 1] = f
    return f
end
UIParent = makeObj("UIParent")
Minimap = makeObj("Minimap")
GameTooltip = makeObj("GameTooltip")
WorldMapFrame = makeObj("WorldMapFrame")
UISpecialFrames = {}
SlashCmdList = {}
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"
tinsert = table.insert
hooksecurefunc = function() end
GetTime = function() return 1000 end
time = function() return 1700000000 end
date = function(fmt) if fmt == "%H" then return "14" end return "2026-12-06" end
UnitClass = function() return "Paladin", "PALADIN" end
UnitName = function() return "Vigil" end
GetRealmName = function() return "Forever" end
UnitFactionGroup = function() return "Alliance" end
UnitLevel = function() return 35 end
UnitExists = function() return false end
IsInInstance = function() return false, "none" end
GetRealZoneText = function() return "Stranglethorn Vale" end
GetSubZoneText = function() return "Nesingwary's Expedition" end
GetZoneText = function() return "Stranglethorn Vale" end
InCombatLockdown = function() return false end
IsShiftKeyDown = function() return false end
PlaySound = function() end
C_Timer = { After = function(_, fn) if fn then fn() end end, NewTicker = function() return {} end }
C_Map = {
    GetBestMapForUnit = function() return 1434 end,
    GetPlayerMapPosition = function() return { x = 0.42, y = 0.55 } end,
    GetMapInfo = function(id) return { mapID = id, name = "Stranglethorn Vale", mapType = 3 } end,
}

local VG = {}
local tocOrder = {
    "Core.lua",
    "MapTraffic.lua",
    "Radar.lua",
    "Book.lua",
    "Battlegrounds.lua",
    "Vigilance.lua",
}
for _, file in ipairs(tocOrder) do
    assert(loadfile(file))("Vigilance", VG)
end

-- Fire ADDON_LOADED and PLAYER_ENTERING_WORLD
local function fire(ev, ...)
    for _, f in ipairs(evHandlers[ev] or {}) do
        if f.scripts.OnEvent then f.scripts.OnEvent(f, ev, ...) end
    end
end
fire("ADDON_LOADED", "Vigilance")
assert(VG.db and VG.db.enabled == true)
fire("PLAYER_ENTERING_WORLD")
fire("ZONE_CHANGED_NEW_AREA")

-- Exercise every major slash command / cross-module UI flow
local slash = SlashCmdList["VIGILANCE"]
assert(type(slash) == "function")
slash("test")
assert(VG.S.previewActive == true and VG.S.threatFrame and VG.S.threatFrame:IsShown())
slash("book")
assert(VG.S.bookFrame and VG.S.bookFrame:IsShown())
slash("kills")
slash("guilds")
slash("traffic")
slash("matchups")
slash("history")
slash("bglog")
slash("breakers")
slash("brief")
slash("clear Krug")

-- Verify Shift-only tooltip live refresh hook doesn't error
VG.db.shiftOnlyTooltips = true
GameTooltip:Show()
fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)

-- Verify BG sync and Grudge setters
VG.Radar.setPlayerGrudge("Krug", "RIVAL", "Camped STV", "Warrior", "Horde Guild")
local tag, note, src = VG.Radar.getStanding("Krug", "Horde Guild")
assert(tag == "RIVAL" and note == "Camped STV" and src == "PLAYER")
VG.Radar.recordWorldPvPKill({ victim = "Krug", classFile = "WARRIOR", classLabel = "Warrior", level = 36, guild = "Horde Guild", hk = true })
assert(#VG.db.kills == 1)
VG.Radar.recordWorldPvPDeath({ killer = "Krug", classLabel = "Warrior", level = 36, guild = "Horde Guild" })
assert(#VG.db.pvpRecord.world.deathLog == 1)

print("vigilance module split integration tests passed")
