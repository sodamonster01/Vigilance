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
-- 2. GRUDGE BOOK, KILL LOG, BG LOG, TRAFFIC & ENCOUNTER HISTORY (/vig book)
-- =========================================================================
S.bookFrame = nil
S.bookTab = "GRUDGES" -- GRUDGES | KILLS | BGLOG | TRAFFIC | MATCHUPS | HISTORY
local killSubTab = "KILLS" -- KILLS | DEATHS

local NEXT_TIER = { MEAN = "SLOG", SLOG = "GOOD", GOOD = "MEAN" }

local function tallyWorldClassRecord()
    local stats = {}
    for _, tok in ipairs(C.CLASS_ORDER) do
        stats[tok] = { w = 0, l = 0 }
    end
    if not VG.db then return stats end
    for _, kr in ipairs(VG.db.kills or {}) do
        if type(kr) == "table" then
            local tok = H.normalizeClassToken(kr.classFile or kr.classLabel)
            if tok and stats[tok] then
                stats[tok].w = stats[tok].w + 1
            end
        end
    end
    local dlog = VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog
    for _, dr in ipairs(dlog or {}) do
        if type(dr) == "table" then
            local tok = H.normalizeClassToken(dr.classFile or dr.classLabel)
            if tok and stats[tok] then
                stats[tok].l = stats[tok].l + 1
            end
        end
    end
    return stats
end

local function applyMatchupChangeToLiveHUD()
    for _, rec in pairs(S.threats) do
        if type(rec) == "table" and rec.classFile then
            local m = H.getMatchup(rec.classFile)
            rec.matchupTier = m.tier
            rec.note = m.note
            if not rec.isRun then
                rec.tier = m.tier
            end
        end
    end
    Radar.renderThreats()
    if H.isInBattleground() and VG.RefreshBGForecast then
        VG.RefreshBGForecast()
    elseif S.previewActive and VG.ShowPreview then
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
        self:SetBackdropBorderColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 1)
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
        self:SetBackdropBorderColor(C.COLORS.border[1], C.COLORS.border[2], C.COLORS.border[3], 1)
    end
    GameTooltip:Hide()
end

function Book.buildBookFrame()
    if S.bookFrame then return S.bookFrame end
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
    H.styleBox(f, C.COLORS.bg, C.COLORS.cyan)
    tinsert(UISpecialFrames, "VigilanceBookFrame")

    local hdr = CreateFrame("Frame", nil, f, "BackdropTemplate")
    hdr:SetHeight(28)
    hdr:SetPoint("TOPLEFT", 1, -1)
    hdr:SetPoint("TOPRIGHT", -1, -1)
    H.styleBox(hdr, C.COLORS.panel, C.COLORS.border)

    local title = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", 10, 0)
    title:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    title:SetTextColor(C.COLORS.cyan[1], C.COLORS.cyan[2], C.COLORS.cyan[3], 1)
    title:SetText("VIGILANCE  |cff64748b// GRUDGE BOOK, MATCHUPS & PVP RECORD|r")

    local closeBtn = H.makeButton(hdr, "×", 20, 18, function() f:Hide() end)
    closeBtn:SetPoint("RIGHT", -5, 0)

    -- Breaker Panel gear: 22x20, 4px left of the close button (title is LEFT-anchored, no overlap)
    local gearBtn = CreateFrame("Button", nil, hdr, "BackdropTemplate")
    gearBtn:SetSize(22, 20)
    gearBtn:SetPoint("RIGHT", closeBtn, "LEFT", -4, 0)
    H.styleBox(gearBtn, C.COLORS.panel, C.COLORS.border)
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

    local tabGrudges = H.makeButton(f, "RIVALS", 52, 20, function()
        S.bookTab = "GRUDGES"
        Book.refreshBookFrame()
    end)
    tabGrudges:SetPoint("TOPLEFT", 10, -35)
    H.attachTooltip(tabGrudges, {
        title = "Rivals & Truces (Grudge Book)",
        lines = {
            "Your personal Kill-on-Sight (Rival) and friendly (Truce) list.",
            "Rivals trigger a bright gold alert + chime whenever they appear near you.",
            "Tip: Right-click any enemy on your radar HUD or use /vig rival <note>.",
        },
    })
    f._tabGrudges = tabGrudges

    local tabGuilds = H.makeButton(f, "GUILDS", 54, 20, function()
        S.bookTab = "GUILDS"
        Book.refreshBookFrame()
    end)
    tabGuilds:SetPoint("LEFT", tabGrudges, "RIGHT", 4, 0)
    H.attachTooltip(tabGuilds, {
        title = "Enemy Guild Vendetta Rollup",
        lines = {
            "Aggregates every enemy guild across your Kills, Deaths, and Sightings.",
            "Ranks repeat-offender gank guilds at the top so you can spot hostile clans and 1-click Rival the whole guild!",
        },
    })
    f._tabGuilds = tabGuilds

    local tabKills = H.makeButton(f, "WORLD", 82, 20, function()
        S.bookTab = "KILLS"
        Book.refreshBookFrame()
    end)
    tabKills:SetPoint("LEFT", tabGuilds, "RIGHT", 4, 0)
    H.attachTooltip(tabKills, {
        title = "World PvP Kills & Deaths",
        lines = {
            "Open-world PvP history (Kills / Deaths).",
            "Strictly separated from Battlegrounds — and PvE mob deaths never count.",
            "Use the top-right toggle button to switch between Kills and Deaths.",
        },
    })
    f._tabKills = tabKills

    local tabBG = H.makeButton(f, "BG LOG", 66, 20, function()
        S.bookTab = "BGLOG"
        Book.refreshBookFrame()
    end)
    tabBG:SetPoint("LEFT", tabKills, "RIGHT", 4, 0)
    H.attachTooltip(tabBG, {
        title = "Battleground Match Log",
        lines = {
            "Match-by-match record for Warsong Gulch, Arathi Basin, and Alterac Valley.",
            "Tracks Killing Blows (KB), Honorable Kills (HK), Deaths, Damage, Healing, and W-L.",
        },
    })
    f._tabBG = tabBG

    local tabTraffic = H.makeButton(f, "TRAFFIC", 56, 20, function()
        S.bookTab = "TRAFFIC"
        Book.refreshBookFrame()
    end)
    tabTraffic:SetPoint("LEFT", tabBG, "RIGHT", 4, 0)
    H.attachTooltip(tabTraffic, {
        title = "Zone Enemy Traffic Forecast",
        lines = {
            "Measures enemy sightings per hour across all recorded time in each zone.",
            "Time-of-day totals combine visits. Recent visits are tracked separately from now on; low traffic does not mean safe.",
        },
    })
    f._tabTraffic = tabTraffic

    local tabMatchups = H.makeButton(f, "MATCHUPS", 72, 20, function()
        S.bookTab = "MATCHUPS"
        Book.refreshBookFrame()
    end)
    tabMatchups:SetPoint("LEFT", tabTraffic, "RIGHT", 4, 0)
    H.attachTooltip(tabMatchups, {
        title = "Class 1v1 Matchup Ratings",
        lines = {
            "Shows how tough each enemy class is for your current character.",
            "MEAN = dangerous counter  ·  SLOG = even/long fight  ·  GOOD = favorable for you.",
            "Click any class's tier button to customize ratings for your specific spec.",
        },
    })
    f._tabMatchups = tabMatchups

    local tabHist = H.makeButton(f, "SEEN", 46, 20, function()
        S.bookTab = "HISTORY"
        Book.refreshBookFrame()
    end)
    tabHist:SetPoint("LEFT", tabMatchups, "RIGHT", 4, 0)
    H.attachTooltip(tabHist, {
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
    helpLbl:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    helpLbl:SetText("/vig rival <note>")
    f._helpLbl = helpLbl

    local killSubBtn = H.makeButton(f, "DEATHS (0)", 78, 18, function()
        killSubTab = (killSubTab == "KILLS") and "DEATHS" or "KILLS"
        Book.refreshBookFrame()
    end)
    killSubBtn:SetPoint("RIGHT", f, "TOPRIGHT", -10, -45)
    killSubBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(killSubBtn, function()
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

    local resetMatchBtn = H.makeButton(f, "Reset Defaults", 86, 18, function()
        if VG.db and type(VG.db.matchupOverrides) == "table" then
            VG.db.matchupOverrides[H.getPlayerCharKey()] = nil
        end
        applyMatchupChangeToLiveHUD()
        Book.refreshBookFrame()
    end)
    resetMatchBtn:SetPoint("RIGHT", f, "TOPRIGHT", -10, -45)
    resetMatchBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(resetMatchBtn, {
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
    H.styleBox(recBar, C.COLORS.panel, C.COLORS.border)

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
            string.format("%d Kills - %d Deaths (%s K/D)", w.kills or 0, w.deaths or 0, Radar.formatKD(w.kills, w.deaths)),
            0.85, 0.90, 0.95, 0.20, 0.83, 0.60)
        GameTooltip:AddDoubleLine("Battlegrounds (KB / HK - D):",
            string.format("%d KB · %d HK · %d Deaths (%s K/D)", b.kills or 0, b.hks or 0, b.deaths or 0, Radar.formatKD(b.kills, b.deaths)),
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
    emptyLbl:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    emptyLbl:Hide()
    f._empty = emptyLbl

    -- Bottom Quick-Settings Bar (zero slash commands required for new users!)
    local cfgBar = CreateFrame("Frame", nil, f, "BackdropTemplate")
    cfgBar:SetHeight(24)
    cfgBar:SetPoint("BOTTOMLEFT", 10, 8)
    cfgBar:SetPoint("BOTTOMRIGHT", -10, 8)
    H.styleBox(cfgBar, C.COLORS.panel, C.COLORS.border)

    local clsHit = CreateFrame("Frame", nil, cfgBar)
    clsHit:SetPoint("LEFT", 4, 0)
    clsHit:SetSize(215, 22)
    clsHit:EnableMouse(true)

    local clsLbl = clsHit:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    clsLbl:SetPoint("LEFT", 4, 0)
    clsLbl:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
    cfgBar._cls = clsLbl

    H.attachTooltip(clsHit, function()
        local myTok = H.getPlayerClassToken()
        local myMeta = C.CLASS_META[myTok]
        local prof = H.getBGProfile(myTok)
        GameTooltip:AddLine("Active Character Profile: " .. ((myMeta and myMeta.label) or myTok), 0.22, 0.74, 0.97)
        if prof and prof.counterShort and prof.counterShort ~= "" then
            GameTooltip:AddDoubleLine("Primary Threat Archetype:", prof.counterShort, 0.75, 0.82, 0.90, 0.96, 0.84, 0.30)
        end
        GameTooltip:AddLine("Vigilance automatically adapts Matchup tiers and Radar danger badges to whichever character you are playing.", 0.82, 0.88, 0.94, true)
    end)

    local previewBtn = H.makeButton(cfgBar, "Preview HUD", 76, 18, function()
        if VG.ShowPreview then VG.ShowPreview() end
    end)
    previewBtn:SetPoint("RIGHT", -4, 0)
    previewBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(previewBtn, {
        title = "Preview Radar HUD",
        lines = {
            "Shows sample enemy threat cards on screen so you can see how alerts look and drag the HUD wherever you want.",
        },
    })

    local radarBtn = H.makeButton(cfgBar, "Radar: ON", 68, 18, function()
        if not VG.db then return end
        VG.db.enabled = not VG.db.enabled
        if VG.ApplyBreakers then VG.ApplyBreakers() else Book.refreshBookFrame() end
    end)
    radarBtn:SetPoint("RIGHT", previewBtn, "LEFT", -4, 0)
    radarBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(radarBtn, function()
        local on = VG.db and VG.db.enabled
        GameTooltip:AddLine("Enemy Radar: " .. (on and "ON" or "OFF"), on and 0.20 or 0.96, on and 0.83 or 0.36, on and 0.60 or 0.36)
        GameTooltip:AddLine("Toggles the live nearby-enemy radar HUD and its alerts. Traffic, K/D logging and briefings have their own switches in the Breaker Panel (gear icon).", 0.82, 0.88, 0.94, true)
    end)
    cfgBar._radarBtn = radarBtn

    local soundBtn = H.makeButton(cfgBar, "Sound: ON", 68, 18, function()
        if not VG.db then return end
        VG.db.sound = not VG.db.sound
        if VG.ApplyBreakers then VG.ApplyBreakers() else Book.refreshBookFrame() end
    end)
    soundBtn:SetPoint("RIGHT", radarBtn, "LEFT", -4, 0)
    soundBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(soundBtn, function()
        local on = VG.db and VG.db.sound
        GameTooltip:AddLine("Alert Sound: " .. (on and "ON" or "OFF"), on and 0.20 or 0.96, on and 0.83 or 0.36, on and 0.60 or 0.36)
        GameTooltip:AddLine("Plays an audio chime when a dangerous enemy, Twink, or Rival enters your radar.", 0.82, 0.88, 0.94, true)
    end)
    cfgBar._soundBtn = soundBtn

    local filterBtn = H.makeButton(cfgBar, "Filter: >=Lvl", 82, 18, function()
        if not VG.db then return end
        VG.db.onlyAtOrAbove = not VG.db.onlyAtOrAbove
        if VG.ApplyBreakers then VG.ApplyBreakers() else Book.refreshBookFrame() end
    end)
    filterBtn:SetPoint("RIGHT", soundBtn, "LEFT", -4, 0)
    filterBtn._label:SetFont(STANDARD_TEXT_FONT, 8, "")
    H.attachTooltip(filterBtn, function()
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
    S.bookFrame = f
    return f
end

Book.refreshBookFrame = function()
    if not S.bookFrame or not S.bookFrame:IsShown() or not VG.db then return end
    local f = S.bookFrame
    local killList = (type(VG.db.kills) == "table") and VG.db.kills or {}
    local pr = VG.db.pvpRecord or {}
    local wRec = pr.world or { kills = 0, deaths = 0, deathLog = {} }
    local bRec = pr.bg or { kills = 0, hks = 0, deaths = 0, matches = 0, wins = 0, losses = 0, matchLog = {} }
    local deathList = (type(wRec.deathLog) == "table") and wRec.deathLog or {}
    local bgLog = (type(bRec.matchLog) == "table") and bRec.matchLog or {}

    f._tabGrudges:SetActive(S.bookTab == "GRUDGES")
    if f._tabGuilds then f._tabGuilds:SetActive(S.bookTab == "GUILDS") end
    f._tabKills:SetActive(S.bookTab == "KILLS")
    if f._tabBG then
        f._tabBG:SetActive(S.bookTab == "BGLOG")
        f._tabBG._label:SetText(#bgLog > 0 and string.format("BG LOG (%d)", #bgLog) or "BG LOG")
    end
    if f._tabTraffic then f._tabTraffic:SetActive(S.bookTab == "TRAFFIC") end
    if f._tabMatchups then f._tabMatchups:SetActive(S.bookTab == "MATCHUPS") end
    f._tabHist:SetActive(S.bookTab == "HISTORY")
    f._tabKills._label:SetText(string.format("WORLD (%d/%d)", wRec.kills or 0, wRec.deaths or 0))

    if f._cfgBar then
        local myTok = H.getPlayerClassToken()
        local myMeta = C.CLASS_META[myTok]
        local prof = H.getBGProfile(myTok)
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
            wRec.kills or 0, wRec.deaths or 0, Radar.formatKD(wRec.kills, wRec.deaths)))
        local wlStr = ((bRec.wins or 0) > 0 or (bRec.losses or 0) > 0)
            and string.format(" · %dW-%dL", bRec.wins or 0, bRec.losses or 0) or ""
        f._recBar._bg:SetText(string.format("|cfff59e0bBG:|r |cff34d399%dKB|r |cff94a3b8(%dHK)|r - |cfff87171%dD|r |cff94a3b8(%s%s)|r",
            bRec.kills or 0, bRec.hks or 0, bRec.deaths or 0, Radar.formatKD(bRec.kills, bRec.deaths), wlStr))
    end

    if f._killSubBtn then
        f._killSubBtn:SetShown(S.bookTab == "KILLS")
        if S.bookTab == "KILLS" then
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
        f._resetMatchBtn:SetShown(S.bookTab == "MATCHUPS")
    end
    f._helpLbl:SetShown(S.bookTab ~= "KILLS" and S.bookTab ~= "MATCHUPS")

    for _, r in ipairs(f._rows) do r:Hide() end
    local items = {}

    if S.bookTab == "GRUDGES" then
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
    elseif S.bookTab == "GUILDS" then
        local glist = Radar.buildGuildRollup()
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
    elseif S.bookTab == "KILLS" then
        if killSubTab == "DEATHS" then
            for idx = #deathList, 1, -1 do
                local drec = deathList[idx]
                if type(drec) == "table" then
                    local tag = Radar.getStanding(drec.killer, drec.guild)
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
                    local tag = Radar.getStanding(krec.victim, krec.guild)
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
    elseif S.bookTab == "BGLOG" then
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
    elseif S.bookTab == "TRAFFIC" then
        local zlist = Traffic.getCombinedTrafficZones()
        local totM = 0
        for _, z in ipairs(zlist) do
            totM = totM + (z.totalMins or 0)
            table.insert(items, { kind = "TRAFFIC", rec = z, name = z.zone })
        end
        f._helpLbl:SetText(string.format("%d zones · %.1fh", #zlist, totM / 60))
    elseif S.bookTab == "MATCHUPS" then
        local classWL = tallyWorldClassRecord()
        for _, tok in ipairs(C.CLASS_ORDER) do
            local m = H.getMatchup(tok)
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
            local ta = C.TIER_ORDER[a.matchup.tier] or 2
            local tb = C.TIER_ORDER[b.matchup.tier] or 2
            if ta ~= tb then return ta < tb end
            return a.name < b.name
        end)
    else
        f._helpLbl:SetText("Capped 300 · R-Click HUD")
        for k, s in pairs(VG.db.seen or {}) do
            if type(s) == "table" then
                local tag = Radar.getStanding(s.name, s.guild)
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
        if S.bookTab == "GRUDGES" then
            f._empty:SetText("No Rivals or Truces yet.\nTarget an enemy and run /vig rival <note> or Right-Click them on the HUD.")
        elseif S.bookTab == "GUILDS" then
            f._empty:SetText("No enemy guilds logged yet.\nRoam contested zones — Vigilance automatically tracks guilds from sightings, kills, and deaths.")
        elseif S.bookTab == "KILLS" then
            if killSubTab == "DEATHS" then
                f._empty:SetText("No World PvP deaths logged yet.\nOnly PvP deaths attributed to an enemy player are counted (never PvE).")
            else
                f._empty:SetText("No World PvP kills logged yet.\nFight an opposing-faction player to get started, or use /vig kill [note].")
            end
        elseif S.bookTab == "BGLOG" then
            f._empty:SetText("No Battleground matches logged yet.\nQueue up for WSG / AB / AV — Vigilance tracks KB, HK, Deaths & W-L automatically.")
        elseif S.bookTab == "TRAFFIC" then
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
    local curZoneNow = H.getCurrentZone()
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
            r._bot:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
            r._win = H.makeButton(r, "+W", 24, 20, nil)
            r._win:SetPoint("RIGHT", -114, 0)
            r._loss = H.makeButton(r, "+L", 24, 20, nil)
            r._loss:SetPoint("RIGHT", -86, 0)
            r._act = H.makeButton(r, "Rival", 52, 20, nil)
            r._act:SetPoint("RIGHT", -30, 0)
            r._del = H.makeButton(r, "×", 20, 20, nil)
            r._del:SetPoint("RIGHT", -6, 0)
            f._rows[i] = r
        end

        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -(i - 1) * (rowH + 3))
        r:SetScript("OnEnter", nil)
        r:SetScript("OnLeave", nil)
        local isRival = (it.tag == "RIVAL")
        local isTruce = (it.tag == "TRUCE")
        local bc = isRival and C.COLORS.gold or (isTruce and C.COLORS.cyan or C.COLORS.border)
        if S.bookTab == "KILLS" and it.kind == "WDEATH" then
            bc = C.COLORS.crimson
        elseif S.bookTab == "KILLS" and it.rec then
            local rel = it.rec.relLevel
            if it.rec.isSkull or (type(rel) == "number" and rel >= 2) then
                bc = C.COLORS.gold
            elseif type(rel) == "number" and rel >= 0 then
                bc = C.COLORS.emerald
            else
                bc = C.COLORS.border
            end
        elseif S.bookTab == "BGLOG" and it.rec then
            if it.rec.result == "WIN" then
                bc = C.COLORS.emerald
            elseif it.rec.result == "LOSS" then
                bc = C.COLORS.crimson
            else
                bc = C.COLORS.amber
            end
        elseif S.bookTab == "TRAFFIC" and it.rec then
            if it.rec.zone == curZoneNow then
                bc = C.COLORS.cyan
            elseif it.rec.lowSample then
                bc = C.COLORS.border
            elseif (it.rec.ratePerHr or 0) >= 4 then
                bc = C.COLORS.crimson
            elseif (it.rec.ratePerHr or 0) >= 1 then
                bc = C.COLORS.amber
            else
                bc = C.COLORS.emerald
            end
        elseif S.bookTab == "MATCHUPS" and it.matchup then
            bc = C.TIER_COLOR[it.matchup.tier] or C.COLORS.border
        elseif S.bookTab == "GUILDS" and it.rec then
            if it.rec.tag == "RIVAL" then
                bc = C.COLORS.gold
            elseif it.rec.tag == "TRUCE" then
                bc = C.COLORS.cyan
            elseif (it.rec.losses or 0) >= 2 then
                bc = C.COLORS.crimson
            elseif (it.rec.losses or 0) >= 1 then
                bc = C.COLORS.amber
            else
                bc = C.COLORS.border
            end
        end
        H.styleBox(r, C.COLORS.panel, bc)
        H.attachTooltip(r._win, nil)
        H.attachTooltip(r._loss, nil)
        H.attachTooltip(r._act, nil)
        H.attachTooltip(r._del, nil)

        if S.bookTab == "GRUDGES" then
            local badge = isRival and "|cffffd700[RIVAL]|r " or "|cff38bdf8[TRUCE]|r "
            local grec = (it.kind == "PLAYER") and VG.db.grudges[it.key] or nil
            local w, l = (grec and grec.wins) or 0, (grec and grec.losses) or 0
            local scoreStr = (it.kind == "PLAYER" and (w > 0 or l > 0))
                and string.format("  |cff34d399%dW|r-|cfff87171%dL|r", w, l) or ""
            r._top:SetText(badge .. it.name .. scoreStr .. (it.sub ~= "" and ("  |cff64748b" .. it.sub .. "|r") or ""))
            r._bot:SetText((it.note ~= "" and ("\"" .. it.note .. "\"  ·  ") or "") .. "Added " .. H.formatAgo(it.ts))
            if it.kind == "PLAYER" and isRival then
                r._win:Show()
                r._loss:Show()
                r._win:SetScript("OnClick", function()
                    if VG.db.grudges[it.key] then
                        VG.db.grudges[it.key].wins = (VG.db.grudges[it.key].wins or 0) + 1
                        Book.refreshBookFrame()
                    end
                end)
                H.attachTooltip(r._win, {
                    title = "Add +1 Win",
                    lines = { "Manually record a victory against this rival (auto-increments on World PvP kills too)." },
                })
                r._loss:SetScript("OnClick", function()
                    if VG.db.grudges[it.key] then
                        VG.db.grudges[it.key].losses = (VG.db.grudges[it.key].losses or 0) + 1
                        Book.refreshBookFrame()
                    end
                end)
                H.attachTooltip(r._loss, {
                    title = "Add +1 Loss",
                    lines = { "Manually record a loss against this rival (auto-increments when they kill you too)." },
                })
            else
                r._win:Hide()
                r._loss:Hide()
            end
            r._act:Show()
            r._act._label:SetText(isRival and "Truce" or "Rival")
            H.attachTooltip(r._act, {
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
                Radar.renderThreats()
                Book.refreshBookFrame()
            end)
            r._del:Show()
            H.attachTooltip(r._del, {
                title = "Remove Entry",
                lines = { "Deletes this player or guild from your Grudge Book." },
            })
            r._del:SetScript("OnClick", function()
                if it.kind == "GUILD" then
                    VG.db.guildGrudges[it.key] = nil
                else
                    VG.db.grudges[it.key] = nil
                end
                Radar.renderThreats()
                Book.refreshBookFrame()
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
        elseif S.bookTab == "GUILDS" and it.rec then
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
            H.attachTooltip(r._act, {
                title = (gr.tag == "RIVAL") and "Clear Guild Rival Tag" or "Mark Entire Guild as Rival",
                lines = {
                    (gr.tag == "RIVAL")
                        and "Removes the guild-wide Rival alert for <" .. tostring(gr.guild) .. ">."
                        or "Flags EVERY member of <" .. tostring(gr.guild) .. "> as a Kill-on-Sight Rival on your Radar HUD!",
                },
            })
            r._act:SetScript("OnClick", function()
                if gr.tag == "RIVAL" then
                    Radar.setGuildGrudge(gr.guild, nil)
                else
                    Radar.setGuildGrudge(gr.guild, "RIVAL", "Hostile guild rollup")
                end
                Radar.renderThreats()
                Book.refreshBookFrame()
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
                        local mk = (Radar.getStanding(mn, nil) == "RIVAL") and " |cffffd700[RIVAL]|r" or ""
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
        elseif S.bookTab == "KILLS" and it.kind == "WDEATH" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            local dr = it.rec
            local lvlStr = dr.isSkull and "??" or (dr.level and ("L" .. tostring(dr.level)) or "?")
            local rivalTag = isRival and " |cffffd700[RIVAL]|r" or ""
            r._top:SetText(string.format("|cfff87171[DEATH]|r vs %s  |cff94a3b8(%s %s)|r%s",
                dr.killer or "Enemy Player", lvlStr, dr.classLabel or "?", rivalTag))
            local locStr = (dr.subZone and dr.subZone ~= "" and dr.subZone ~= dr.zone)
                and (tostring(dr.zone or "Azeroth") .. " — " .. dr.subZone) or tostring(dr.zone or "Azeroth")
            r._bot:SetText(string.format("%s · %s", locStr, H.formatAgo(dr.t)))
            r._act:Show()
            r._act._label:SetText(isRival and "Clear" or "Rival")
            H.attachTooltip(r._act, {
                title = isRival and "Clear Rival Tag" or "Add to Rivals",
                lines = { isRival and "Removes this player from your Grudge Book." or "Flags this killer as a Kill-on-Sight Rival on your Radar HUD." },
            })
            r._act:SetScript("OnClick", function()
                if isRival then
                    Radar.setPlayerGrudge(dr.killer, nil)
                else
                    Radar.setPlayerGrudge(dr.killer, "RIVAL", "Killed me in " .. tostring(dr.zone or "World"), dr.classLabel, dr.guild)
                end
                Radar.renderThreats()
                Book.refreshBookFrame()
            end)
            r._del:Show()
            H.attachTooltip(r._del, {
                title = "Delete Death Entry",
                lines = { "Removes this death from your log and decrements your World PvP death count by 1." },
            })
            r._del:SetScript("OnClick", function()
                if VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog then
                    table.remove(VG.db.pvpRecord.world.deathLog, it.deathIdx)
                    VG.db.pvpRecord.world.deaths = math.max(0, (VG.db.pvpRecord.world.deaths or 1) - 1)
                end
                Book.refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine("World PvP Death — " .. tostring(dr.killer or "Enemy Player"), 0.96, 0.36, 0.36)
                if dr.guild and dr.guild ~= "" then
                    GameTooltip:AddLine("<" .. dr.guild .. ">", 0.58, 0.64, 0.72)
                end
                GameTooltip:AddDoubleLine("Killer:", lvlStr .. " " .. tostring(dr.classLabel or "?"), 0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddDoubleLine("Location:", locStr, 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                GameTooltip:AddDoubleLine("When:", H.formatAgo(dr.t), 0.75, 0.82, 0.90, 0.72, 0.80, 0.88)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif S.bookTab == "BGLOG" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            local mr = it.rec
            local resTag = (mr.result == "WIN") and "|cff34d399[WIN]|r"
                or ((mr.result == "LOSS") and "|cfff87171[LOSS]|r" or "|cfff59e0b[LIVE]|r")
            local kb, hk, dd = mr.kb or 0, mr.hk or 0, mr.deaths or 0
            r._top:SetText(string.format("%s %s  |cff34d399%d KB|r · |cff38bdf8%d HK|r · |cfff87171%d D|r  |cff94a3b8(%s K/D)|r",
                resTag, mr.bgName or "Battleground", kb, hk, dd, Radar.formatKD(kb, dd)))
            local dmgStr = (mr.dmg and mr.dmg > 0) and ("Dmg " .. H.formatHP(mr.dmg)) or ""
            local healStr = (mr.heal and mr.heal > 0) and ("Heal " .. H.formatHP(mr.heal)) or ""
            local statsSep = (dmgStr ~= "" and healStr ~= "") and " · " or ""
            local extra = (dmgStr ~= "" or healStr ~= "") and (dmgStr .. statsSep .. healStr .. " · ") or ""
            r._bot:SetText(string.format("%s%s · %s", extra, mr.char or "Player", H.formatAgo(mr.updatedAt or mr.t)))
            r._act:Show()
            r._act._label:SetText((mr.result == "WIN") and "->Loss" or "->Win")
            H.attachTooltip(r._act, {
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
                Book.refreshBookFrame()
            end)
            r._del:Show()
            H.attachTooltip(r._del, {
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
                Book.refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tostring(mr.bgName or "Battleground") .. " (" .. tostring(mr.result or "LIVE") .. ")", 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Killing Blows (KB):", tostring(kb), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                GameTooltip:AddDoubleLine("Honorable Kills (HK):", tostring(hk), 0.75, 0.82, 0.90, 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Deaths:", tostring(dd), 0.75, 0.82, 0.90, 0.96, 0.36, 0.36)
                GameTooltip:AddDoubleLine("Match K/D:", Radar.formatKD(kb, dd), 0.75, 0.82, 0.90, 1, 0.84, 0)
                if mr.dmg and mr.dmg > 0 then
                    GameTooltip:AddDoubleLine("Damage Done:", H.formatHP(mr.dmg), 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
                end
                if mr.heal and mr.heal > 0 then
                    GameTooltip:AddDoubleLine("Healing Done:", H.formatHP(mr.heal), 0.75, 0.82, 0.90, 0.20, 0.83, 0.60)
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("KB = final killing blows · HK = all team kills you participated in.", 0.55, 0.65, 0.75, true)
                GameTooltip:Show()
            end)
            r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        elseif S.bookTab == "KILLS" and it.rec then
            r._win:Hide()
            r._loss:Hide()
            local kr = it.rec
            local relStr = Radar.formatRelLevel(kr.relLevel, kr.isSkull)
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
            r._bot:SetText(string.format("%s%s · %s", locStr, noteStr, H.formatAgo(kr.t)))
            r._act:Show()
            r._act._label:SetText(isRival and "Clear" or "Rival")
            H.attachTooltip(r._act, {
                title = isRival and "Clear Rival Tag" or "Add to Rivals",
                lines = { isRival and "Removes this player from your Grudge Book." or "Flags this enemy as a Kill-on-Sight Rival on your Radar HUD." },
            })
            r._act:SetScript("OnClick", function()
                if isRival then
                    Radar.setPlayerGrudge(kr.victim, nil)
                else
                    Radar.setPlayerGrudge(kr.victim, "RIVAL", "", kr.classLabel, kr.guild)
                end
                Radar.renderThreats()
                Book.refreshBookFrame()
            end)
            r._del:Show()
            H.attachTooltip(r._del, {
                title = "Delete Kill Entry",
                lines = { "Removes this kill from your World PvP kill list." },
            })
            r._del:SetScript("OnClick", function()
                table.remove(VG.db.kills, it.killIdx)
                Book.refreshBookFrame()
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
        elseif S.bookTab == "TRAFFIC" and it.rec then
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
            H.attachTooltip(r._del, {
                title = "Clear Zone Traffic",
                lines = { "Clears aggregate traffic and recorded visits for " .. tostring(tr.zone) .. "." },
            })
            r._del:SetScript("OnClick", function()
                if VG.db and VG.db.traffic then VG.db.traffic[tr.zone] = nil end
                if VG.db and VG.db.trafficVisits then VG.db.trafficVisits[tr.zone] = nil end
                S.sessionTraffic[tr.zone] = nil
                if Traffic.VTraffic.active and Traffic.VTraffic.active.zone == tr.zone then
                    Traffic.VTraffic.active = nil
                    Traffic.VTraffic.Sync(true)
                end
                Book.refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tr.zone .. " — Enemy Traffic", 0.22, 0.74, 0.97)
                GameTooltip:AddDoubleLine("Recorded Rate:", string.format("%.1f enemies/hr (%d sightings in %s)", rate, tr.totalEnemies or 0, durStr),
                    0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddLine("Aggregate traffic has no visit dates. Low traffic does not mean safe. Aggregate sightings may credit a minimum of 1 minute.", 0.58, 0.64, 0.72, true)
                Traffic.VTraffic.AddTooltip(tr.zone)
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
        elseif S.bookTab == "MATCHUPS" and it.matchup then
            r._win:Hide()
            r._loss:Hide()
            r._del:Hide()
            local m = it.matchup
            local tHex = C.TIER_HEX[m.tier] or "|cfff59e0b"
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
            H.attachTooltip(r._act, {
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
                local ov = H.getCharMatchupOverrides(true)
                if ov then
                    if nextT == m.defaultTier then
                        ov[it.classToken] = nil
                    else
                        ov[it.classToken] = nextT
                    end
                end
                applyMatchupChangeToLiveHUD()
                Book.refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                local myMeta = C.CLASS_META[H.getPlayerClassToken()]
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
            r._bot:SetText(string.format("Seen %dx · %s%s · %s", it.count, it.zone, pz, H.formatAgo(it.ts)))
            r._act:Show()
            r._act._label:SetText(isRival and "Clear" or "Rival")
            H.attachTooltip(r._act, {
                title = isRival and "Clear Rival Tag" or "Mark as Rival",
                lines = { isRival and "Removes this player from your Grudge Book." or "Flags this enemy as a Kill-on-Sight Rival on your Radar HUD." },
            })
            r._act:SetScript("OnClick", function()
                if isRival then
                    Radar.setPlayerGrudge(it.name, nil)
                else
                    Radar.setPlayerGrudge(it.name, "RIVAL", "", it.classLabel, it.guild)
                end
                Radar.renderThreats()
                Book.refreshBookFrame()
            end)
            r._del:Show()
            H.attachTooltip(r._del, {
                title = "Forget Sighting",
                lines = { "Removes this enemy from your recently spotted list." },
            })
            r._del:SetScript("OnClick", function()
                VG.db.seen[it.key] = nil
                Book.refreshBookFrame()
            end)
            r:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(tostring(it.name), 0.22, 0.74, 0.97)
                if it.guild and it.guild ~= "" then
                    GameTooltip:AddLine("<" .. it.guild .. ">", 0.58, 0.64, 0.72)
                end
                GameTooltip:AddDoubleLine("Identity:", lvl .. tostring(it.classLabel or "?"), 0.75, 0.82, 0.90, 1, 1, 1)
                GameTooltip:AddDoubleLine("Last Seen:", tostring(it.zone or "?") .. " (" .. H.formatAgo(it.ts) .. ")", 0.75, 0.82, 0.90, 0.89, 0.92, 0.96)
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
    local f = Book.buildBookFrame()
    if f:IsShown() then
        f:Hide()
    else
        if H.isInBattleground() then
            if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
            if VG.RefreshBGForecast then VG.RefreshBGForecast() end
        end
        f:Show()
        Book.refreshBookFrame()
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
    if not okU or H.isSecret(unit) or type(unit) ~= "string" or unit == "" then return end

    if not H.safeCall(UnitIsPlayer, unit) then return end
    if not H.safeCall(UnitIsEnemy, "player", unit) then return end

    local name = H.getFullPlayerName(unit)
    if not name or name == "" then return end
    local guild = H.safeCall(GetGuildInfo, unit)
    local lvl = H.safeCall(UnitLevel, unit)
    local myLvl = H.safeCall(UnitLevel, "player") or 1
    local isSkull = (lvl == -1)
    local isRun = isSkull or (type(lvl) == "number" and lvl >= (myLvl + C.RUN_LEVEL_DIFF))
    local tag, note, src = Radar.getStanding(name, guild)
    local seenRec = VG.db.seen and VG.db.seen[H.normKey(name)]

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
        tooltip:AddLine(string.format("Vigilance: Seen %dx%s (%s)", seenRec.count, prev, H.formatAgo(seenRec.lastSeen)), 0.58, 0.64, 0.72)
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, onUnitTooltip)
elseif GameTooltip and GameTooltip.HookScript then
    GameTooltip:HookScript("OnTooltipSetUnit", onUnitTooltip)
end

