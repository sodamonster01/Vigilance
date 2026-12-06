local ADDON_NAME, VG = ...

local C = VG.C
local H = VG.H
local S = VG.S
local Traffic = VG.Traffic
local Map = VG.Map
local Radar = VG.Radar
local Book = VG.Book
local BG = VG.BG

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
        ringTex:SetVertexColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 0.95)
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
        lbl:SetTextColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 1)
        lbl:SetText("VIG")
        b._label = lbl

        b:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                S.bookTab = H.isInBattleground() and "BGLOG" or "KILLS"
                local f = Book.buildBookFrame()
                f:Show()
                Book.refreshBookFrame()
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
            if self._ring then self._ring:SetVertexColor(C.COLORS.amber[1], C.COLORS.amber[2], C.COLORS.amber[3], 1) end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("Vigilance  |cff64748bv" .. VG.VERSION .. "|r", 0.96, 0.36, 0.36)
            if VG.db and VG.db.pvpRecord then
                local w = VG.db.pvpRecord.world or {}
                local bg = VG.db.pvpRecord.bg or {}
                GameTooltip:AddDoubleLine("World PvP:",
                    string.format("%dK - %dD (%s K/D)", w.kills or 0, w.deaths or 0, Radar.formatKD(w.kills, w.deaths)),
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
            if self._ring then self._ring:SetVertexColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 0.95) end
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
        row._name:SetTextColor(C.COLORS.text[1], C.COLORS.text[2], C.COLORS.text[3], 1)
    else
        sw._thumb:SetPoint("LEFT", sw, "LEFT", 3, 0)
        sw._thumb:SetVertexColor(0.46, 0.49, 0.55, 1)
        sw._thumbEdge:SetVertexColor(0.10, 0.11, 0.14, 1)
        sw._txt:SetPoint("RIGHT", sw, "RIGHT", -7, 0)
        sw._txt:SetText("OFF")
        sw._txt:SetTextColor(0.62, 0.66, 0.72, 1)
        row._name:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    end
end

local function breakerRow_OnEnter(self)
    local def = self._def
    if not def then return end
    self:SetBackdropColor(BRK.cardHi[1], BRK.cardHi[2], BRK.cardHi[3], BRK.cardHi[4])
    self:SetBackdropBorderColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 1)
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
    self:SetBackdropBorderColor(C.COLORS.border[1], C.COLORS.border[2], C.COLORS.border[3], 1)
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
    if S.threatFrame then
        S.threatFrame:ClearAllPoints()
        S.threatFrame:SetPoint("TOP", UIParent, "TOP", 0, -110)
    end
    if S.bgFrame then
        S.bgFrame:ClearAllPoints()
        S.bgFrame:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -110)
    end
    if S.bookFrame then
        S.bookFrame:ClearAllPoints()
        S.bookFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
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
    H.styleBox(f, BRK.bg, C.COLORS.crimson)
    tinsert(UISpecialFrames, "VigilanceBreakerPanel")

    local hdr = CreateFrame("Frame", nil, f, "BackdropTemplate")
    hdr:SetHeight(28)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)
    H.styleBox(hdr, BRK.hdrBg, BRK.edge)

    local title = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", 10, 0)
    title:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    title:SetTextColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 1)
    title:SetText("VIGILANCE // BREAKER PANEL")

    local closeBtn = H.makeButton(hdr, "×", 20, 18, breakerClose_OnClick)
    closeBtn:SetPoint("RIGHT", -5, 0)

    local minimalBtn = H.makeButton(hdr, "MINIMAL", 54, 18, breakerMinimal_OnClick)
    minimalBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    minimalBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(minimalBtn, {
        title = "MINIMAL",
        lines = {
            "Strips Vigilance down to a quiet Grudge Book + World PvP K/D log.",
            { "OFF: Threat Radar HUD, Audio Pings, Target-You, Twink Alerts, Rival Chat Pings, Zone/BG Briefings, World Map Pins, BG Forecast & HUD, Tooltip Notes, Login Banner.", 0.96, 0.62, 0.42 },
            { "ON: Minimap Icon, World PvP K/D Logging. Traffic and the level filter stay as they are.", 0.20, 0.85, 0.52 },
        },
    }, "ANCHOR_BOTTOM")

    local defBtn = H.makeButton(hdr, "DEFAULTS", 58, 18, VG.ResetBreakersToDefaults)
    defBtn:SetPoint("RIGHT", minimalBtn, "LEFT", -4, 0)
    defBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(defBtn, {
        title = "DEFAULTS",
        lines = { "Resets every breaker to its factory default (all standard features ON; Shift-Only Tooltips and Login Chat Banner OFF)." },
    }, "ANCHOR_BOTTOM")

    local allOnBtn = H.makeButton(hdr, "ALL ON", 46, 18, breakerAllOn_OnClick)
    allOnBtn:SetPoint("RIGHT", defBtn, "LEFT", -4, 0)
    allOnBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(allOnBtn, {
        title = "ALL ON",
        lines = { "Turns all feature breakers ON (keeps Shift-Only Tooltips OFF so enemy notes remain visible without holding Shift)." },
    }, "ANCHOR_BOTTOM")

    local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", 12, -37)
    sub:SetPoint("RIGHT", -12, 0)
    sub:SetJustifyH("LEFT")
    sub:SetFont(STANDARD_TEXT_FONT, 9, "")
    sub:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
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
            sh:SetTextColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 1)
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
            H.styleBox(row, BRK.card, C.COLORS.border)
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
            H.styleBox(sw, BRK.offTrack, BRK.offBorder)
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
    foot:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    foot:SetText("Flips apply instantly and persist across /reload.")

    local resetPosBtn = H.makeButton(f, "RESET POS", 66, 18, VG.ResetPositions)
    resetPosBtn:SetPoint("BOTTOMRIGHT", -10, 6)
    resetPosBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(resetPosBtn, {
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
    Traffic.VTraffic.Sync(true)

    -- Threat Radar HUD
    if not VG.db.enabled and not S.previewActive then
        S.threats = {}
        if S.threatFrame then S.threatFrame:Hide() end
    end

    -- BG Forecast & HUD (+ [HEAL] healer spotter)
    if VG.db.bgForecast == false then
        S.bgActiveHealers = {}
        S.lastBGData = nil
        if S.bgFrame then S.bgFrame:Hide() end
    elseif H.isInBattleground() then
        VG.RefreshBGForecast()
    end

    -- Re-render the radar so Target-You / Twink / [HEAL] gates take effect on visible cards
    if next(S.threats) ~= nil then Radar.renderThreats() end

    -- World Map PvP Pins (overlay, pins, continent bubbles, toolbar)
    if VG.db.mapOverlay == false then
        if S.mapOverlay then S.mapOverlay:Hide() end
        if S.mapToolbar then S.mapToolbar:Hide() end
    elseif WorldMapFrame and WorldMapFrame:IsShown() then
        Map.refreshMapOverlay()
    end

    -- Minimap Icon
    ensureMinimapButton()

    -- Keep the Grudge Book quick-settings bar in sync
    Book.refreshBookFrame()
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
        local bf = Book.buildBookFrame()
        if bf:IsShown() then bf:Hide() else bf:Show(); Book.refreshBookFrame() end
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
    S.previewActive = true
    local myLvl = H.safeCall(UnitLevel, "player") or 35
    local mHunt = H.getMatchup("HUNTER")
    local mLock = H.getMatchup("WARLOCK")
    local mRog  = H.getMatchup("ROGUE")
    S.threats = {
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
    Radar.renderThreats()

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
        local m = H.getMatchup(sp[2])
        table.insert(sampleBG, {
            name = sp[1], classLabel = m.label, short = m.short,
            tier = m.tier, note = m.note, drainer = m.counter,
        })
    end
    if not (VG.db and VG.db.bgForecast == false) then
        BG.summarizeAndRenderBG(sampleBG, true)
    elseif S.bgFrame then
        S.bgFrame:Hide()
    end
    print("|cff38bdf8[Vigilance]|r Preview shown for " .. (C.CLASS_META[H.getPlayerClassToken()].label or "Your Class") .. " — Shift-Drag panels or click × to dismiss. /vig book opens your Grudge Book.")
end

local function resolveCommandTarget()
    if H.safeCall(UnitIsPlayer, "target") and H.safeCall(UnitIsEnemy, "player", "target") then
        local nm = H.getFullPlayerName("target")
        local cl = H.safeCall(UnitClass, "target")
        local gd = H.safeCall(GetGuildInfo, "target")
        if nm and nm ~= "" then
            return nm, cl, gd
        end
    end
    if S.lastSpottedEnemy and S.lastSpottedEnemy.name then
        return S.lastSpottedEnemy.name, S.lastSpottedEnemy.classLabel, S.lastSpottedEnemy.guild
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
        H.initDB()
        Map.hookWorldMap()
        ensureMinimapButton()
        BG.hookBGScoreboardFrames()
        VG.RegisterBlizzardOptions()
        if not ticker and C_Timer and C_Timer.NewTicker then
            ticker = C_Timer.NewTicker(2.0, function()
                Traffic.VTraffic.Sync(true)
                if H.isInBattleground() then
                    bgTickCount = bgTickCount + 1
                    if bgTickCount >= 3 then
                        bgTickCount = 0
                        BG.hookBGScoreboardFrames()
                        if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                        C_Timer.After(0.4, VG.RefreshBGForecast)
                    end
                else
                    Radar.sweepVisibleNameplates()
                    if next(S.threats) ~= nil and not S.previewActive then
                        Radar.renderThreats()
                    end
                    -- Accumulate 1-minute open-world traffic presence ticks in session memory
                    S.trafficTickAccum = S.trafficTickAccum + 2
                    if S.trafficTickAccum >= 60 then
                        S.trafficTickAccum = S.trafficTickAccum - 60
                        Traffic.tickTrafficMinute()
                    end
                    -- Prune stale engagement memory
                    local now = time()
                    for k, e in pairs(S.engaged) do
                        if (now - (e.seenAliveAt or 0)) > (C.ENGAGED_TTL + 10) then
                            S.engaged[k] = nil
                        end
                    end
                    -- Prune stale per-enemy ping/chat cooldown stamps (all cooldowns are << 600s)
                    for k, t in pairs(S.lastPingByKey) do
                        if (now - (t or 0)) > 600 then S.lastPingByKey[k] = nil end
                    end
                    for k, t in pairs(S.lastTargetPingByKey) do
                        if (now - (t or 0)) > 600 then S.lastTargetPingByKey[k] = nil end
                    end
                    for k, t in pairs(S.lastRivalChatByKey) do
                        if (now - (t or 0)) > 600 then S.lastRivalChatByKey[k] = nil end
                    end
                end
            end)
        end
        if VG.db and VG.db.loginBanner == true then
            print("|cff38bdf8[Vigilance]|r v" .. VG.VERSION .. " loaded. /vig book · /vig kills · /vig traffic · /vig test.")
        end

    elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
        Traffic.VTraffic.ready = true
        Traffic.VTraffic.Sync(event == "PLAYER_ENTERING_WORLD")
        S.previewActive = false
        S.threats = {}
        S.engaged = {}
        ensureMinimapButton()
        if S.threatFrame then S.threatFrame:Hide() end
        if H.isInBattleground() then
            S.chatBGWinner = nil
            S.bgActiveHealers = {}
            if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
            C_Timer.After(1.5, function()
                if H.isInBattleground() then
                    local m = BG.ensureActiveBGMatch()
                    if m then Radar.announceBGBriefing(m) end
                    VG.RefreshBGForecast()
                end
            end)
        else
            S.activeBGMatch = nil
            S.chatBGWinner = nil
            S.cachedBGEnemies = nil
            S.cachedBGMatchID = nil
            S.bgActiveHealers = {}
            S.lastBGData = nil
            if S.bgFrame then S.bgFrame:Hide() end
            C_Timer.After(1.0, Radar.sweepVisibleNameplates)
            if event == "ZONE_CHANGED_NEW_AREA" then
                C_Timer.After(0.8, Radar.announceZoneBriefing)
            end
        end

    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if type(arg1) == "string" then
            Radar.inspectEnemyUnit(arg1, false)
        end

    elseif event == "UNIT_TARGET" then
        if type(arg1) == "string" and arg1 ~= "player" and arg1 ~= "pet" then
            Radar.inspectEnemyUnit(arg1, true)
        end

    elseif event == "UNIT_HEALTH" then
        if type(arg1) == "string" and arg1 ~= "player" and arg1 ~= "pet" and (not H.isInBattleground()) then
            if H.safeCall(UnitIsPlayer, arg1) and H.safeCall(UnitIsEnemy, "player", arg1) then
                if H.safeCall(UnitIsDeadOrGhost, arg1) then
                    Radar.checkUnitDeathKill(arg1)
                else
                    Radar.inspectEnemyUnit(arg1, true)
                end
            end
        end

    elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" then
        if H.isInBattleground() then
            if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
            C_Timer.After(0.5, VG.RefreshBGForecast)
        elseif type(arg1) == "string" then
            Radar.handleHonorGainChat(arg1)
        end

    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        Radar.inspectEnemyUnit("mouseover", false)

    elseif event == "PLAYER_TARGET_CHANGED" then
        Radar.inspectEnemyUnit("target", false)

    elseif event == "PLAYER_DEAD" then
        if H.isInBattleground() then
            -- Immediately increment BG death counter (never secret) and request scoreboard refresh
            local m = BG.ensureActiveBGMatch()
            if m then
                m.eventDeaths = (m.eventDeaths or 0) + 1
                BG.syncBattlegroundRecord()
            end
            C_Timer.After(0.8, function()
                if H.isInBattleground() then
                    if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                    C_Timer.After(0.4, VG.RefreshBGForecast)
                end
            end)
        elseif not H.isInAnyInstance() then
            local killer = Radar.resolveWorldPvPKiller()
            if killer then
                if VG.db and VG.db.trackKD ~= false then -- World PvP K/D Logging breaker
                    Map.recordMapEvent("PVP_DEATH", killer.name, killer.classLabel, killer.isSkull and -1 or killer.level, killer.guild)
                    Radar.recordWorldPvPDeath(killer)
                end
                Radar.showLastAggressorPrompt(killer)
            else
                Map.recordMapEvent("PVE_DEATH", nil, nil, nil)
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
            if okU and (not H.isSecret(u)) and type(u) == "string" and u ~= "" then
                if (not UnitExists) or H.safeCall(UnitExists, u) then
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
        Traffic.VTraffic.Finish("logout")
        Traffic.VTraffic.ready = false
        if H.isInBattleground() then
            BG.syncBattlegroundRecord(true)
        end
        Traffic.flushSessionTrafficToDB()

    elseif event == "CHAT_MSG_BG_SYSTEM_NEUTRAL" or event == "CHAT_MSG_BG_SYSTEM_ALLIANCE"
        or event == "CHAT_MSG_BG_SYSTEM_HORDE" or event == "CHAT_MSG_SYSTEM" then
        if H.isInBattleground() and type(arg1) == "string" then
            local low = arg1:lower()
            if low:find("alliance wins", 1, true) or low:find("alliance is victorious", 1, true) then
                S.chatBGWinner = 1
                C_Timer.After(0.4, VG.RefreshBGForecast)
            elseif low:find("horde wins", 1, true) or low:find("horde is victorious", 1, true) then
                S.chatBGWinner = 0
                C_Timer.After(0.4, VG.RefreshBGForecast)
            end
        end

    elseif event == "UPDATE_BATTLEFIELD_SCORE" or event == "UPDATE_BATTLEFIELD_STATUS"
        or event == "PVP_MATCH_ACTIVE" or event == "PVP_MATCH_STATE_CHANGED"
        or event == "PVP_MATCH_COMPLETE" or event == "PLAYER_PVP_KILLS_CHANGED" then
        if H.isInBattleground() then
            BG.hookBGScoreboardFrames()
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
            w.kills or 0, w.deaths or 0, Radar.formatKD(w.kills, w.deaths),
            b.kills or 0, b.hks or 0, b.deaths or 0, Radar.formatKD(b.kills, b.deaths), b.wins or 0, b.losses or 0))
    elseif cmd == "bgdebug" then
        local inBG = H.isInBattleground()
        local nScores = (GetNumBattlefieldScores and H.safeCall(GetNumBattlefieldScores)) or 0
        local sc = BG.readMyBGScore()
        local done = BG.isBGMatchComplete()
        local w = BG.getBGWinnerFaction()
        local rawActiveW = (C_PvP and C_PvP.GetActiveMatchWinner) and H.safeCall(C_PvP.GetActiveMatchWinner) or nil
        local rawLegacyW = GetBattlefieldWinner and H.safeCall(GetBattlefieldWinner) or nil
        local lhk = BG.getLifetimeHKs()
        local skb = BG.getCareerKillingBlows()
        local myGuid = H.safeCall(UnitGUID, "player")
        local gInfo = (myGuid and C_PvP and C_PvP.GetScoreInfoByPlayerGuid) and select(2, pcall(C_PvP.GetScoreInfoByPlayerGuid, myGuid)) or nil
        local secFlags = ""
        if type(gInfo) == "table" then
            secFlags = string.format(" sec(kb=%s,hk=%s,d=%s,dmg=%s)",
                tostring(H.isSecret(gInfo.killingBlows)), tostring(H.isSecret(gInfo.honorableKills)),
                tostring(H.isSecret(gInfo.deaths)), tostring(H.isSecret(gInfo.damageDone)))
        end
        print(string.format("|cff38bdf8[Vigilance BG Debug]|r inBG=%s scores=%s done=%s win=%s(leg=%s,act=%s,chat=%s) lifeHK=%s statKB=%s%s",
            tostring(inBG), tostring(nScores), tostring(done), tostring(w), tostring(rawLegacyW), tostring(rawActiveW), tostring(S.chatBGWinner), tostring(lhk), tostring(skb), secFlags))
        if sc then
            print(string.format("  readScore: KB=%d HK=%d D=%d Dmg=%d Heal=%d", sc.kb, sc.hk, sc.deaths, sc.dmg, sc.heal))
        else
            print("  readScore: nil (myFull=" .. tostring(H.getFullPlayerName("player")) .. ", myShort=" .. tostring(H.safeCall(UnitName, "player")) .. ")")
        end
        if S.activeBGMatch then
            print(string.format("  activeMatch: %s [%s] KB=%d HK=%d D=%d evD=%d",
                tostring(S.activeBGMatch.bgName), tostring(S.activeBGMatch.result),
                S.activeBGMatch.kb or 0, S.activeBGMatch.hk or 0, S.activeBGMatch.deaths or 0, S.activeBGMatch.eventDeaths or 0))
        end
    elseif cmd == "brief" or cmd == "briefing" then
        S.lastBriefZone = nil
        S.lastBriefAt = 0
        -- Manual briefing always works, even with the Zone & BG Briefings breaker OFF
        if H.isInBattleground() then
            local m = BG.ensureActiveBGMatch()
            if m then S.lastBriefBGMatchID = nil; Radar.announceBGBriefing(m, true) end
        else
            Radar.announceZoneBriefing(true)
        end
    elseif cmd == "book" or cmd == "grudge" or cmd == "grudges" or cmd == "rivals" or cmd == "guilds" or cmd == "guild" or cmd == "history" or cmd == "kills" or cmd == "killlog" or cmd == "bglog" or cmd == "traffic" or cmd == "heat" or cmd == "matchups" or cmd == "matchup" then
        if cmd == "guilds" or cmd == "guild" then
            S.bookTab = "GUILDS"
        elseif cmd == "history" then
            S.bookTab = "HISTORY"
        elseif cmd == "kills" or cmd == "killlog" then
            S.bookTab = "KILLS"
        elseif cmd == "bglog" then
            S.bookTab = "BGLOG"
        elseif cmd == "traffic" or cmd == "heat" then
            S.bookTab = "TRAFFIC"
        elseif cmd == "matchups" or cmd == "matchup" then
            S.bookTab = "MATCHUPS"
        else
            S.bookTab = "GRUDGES"
        end
        local f = Book.buildBookFrame()
        if f:IsShown() and cmd == "book" then
            f:Hide()
        else
            if H.isInBattleground() then
                if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                if VG.RefreshBGForecast then VG.RefreshBGForecast() end
            end
            f:Show()
            Book.refreshBookFrame()
        end
    elseif cmd == "kill" then
        -- Manual kill log fallback (target enemy player, or most recent engaged/spotted enemy)
        local myLvl = H.safeCall(UnitLevel, "player") or 1
        if H.safeCall(UnitIsPlayer, "target") and H.safeCall(UnitIsEnemy, "player", "target") then
            local nm = H.getFullPlayerName("target")
            local lvl = H.safeCall(UnitLevel, "target")
            local cl, cf = H.safeCall(UnitClass, "target")
            local gd = H.safeCall(GetGuildInfo, "target")
            if nm and nm ~= "" then
                Radar.recordWorldPvPKill({
                    victim = nm, guild = gd or "", classFile = cf or "", classLabel = cl or "Unknown",
                    level = (type(lvl) == "number" and lvl > 0) and lvl or nil, isSkull = (lvl == -1),
                    myLevel = myLvl, zone = H.getCurrentZone(), subZone = H.getCurrentSubZone(),
                    hk = false, note = rest,
                })
                return
            end
        end
        local best = nil
        for _, e in pairs(S.engaged) do
            if not best or (e.seenAliveAt or 0) > (best.seenAliveAt or 0) then best = e end
        end
        local src = best or S.lastSpottedEnemy
        if src and src.name then
            Radar.recordWorldPvPKill({
                victim = src.name, guild = src.guild or "", classFile = src.classFile or "",
                classLabel = src.classLabel or "Unknown", level = src.level, isSkull = src.isSkull,
                myLevel = myLvl, zone = H.getCurrentZone(), subZone = H.getCurrentSubZone(),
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
            Radar.setPlayerGrudge(nm, "RIVAL", rest, cl, gd)
            Radar.renderThreats()
            Book.refreshBookFrame()
        end
    elseif cmd == "truce" or cmd == "chill" then
        local nm, cl, gd = resolveCommandTarget()
        if not nm then
            print("|cff38bdf8[Vigilance]|r Target an enemy player (or spot one first) to mark as TRUCE.")
        else
            Radar.setPlayerGrudge(nm, "TRUCE", rest, cl, gd)
            Radar.renderThreats()
            Book.refreshBookFrame()
        end
    elseif cmd == "guild" then
        local sub, note = rest:match("^(%S*)%s*(.-)%s*$")
        sub = (sub or ""):lower()
        local _, _, gd = resolveCommandTarget()
        if not gd or gd == "" then
            print("|cff38bdf8[Vigilance]|r Target an enemy player in a guild first.")
        elseif sub == "rival" or sub == "kos" then
            Radar.setGuildGrudge(gd, "RIVAL", note)
            Radar.renderThreats()
            Book.refreshBookFrame()
        elseif sub == "truce" or sub == "chill" then
            Radar.setGuildGrudge(gd, "TRUCE", note)
            Radar.renderThreats()
            Book.refreshBookFrame()
        elseif sub == "clear" then
            Radar.setGuildGrudge(gd, nil)
            Radar.renderThreats()
            Book.refreshBookFrame()
        else
            print("|cff38bdf8[Vigilance]|r Usage: /vig guild rival [note]  |  /vig guild truce [note]  |  /vig guild clear")
        end
    elseif cmd == "clear" then
        if rest ~= "" then
            Radar.setPlayerGrudge(rest, nil)
        else
            local nm = resolveCommandTarget()
            if nm then Radar.setPlayerGrudge(nm, nil) else print("|cff38bdf8[Vigilance]|r Usage: /vig clear [Player Name]") end
        end
        Radar.renderThreats()
        Book.refreshBookFrame()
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
        local myMeta = C.CLASS_META[H.getPlayerClassToken()]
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
