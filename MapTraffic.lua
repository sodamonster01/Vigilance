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
-- ENEMY TRAFFIC HEATMAP (Session-Buffered -> Flushed to SavedVariables on Logout)
-- =========================================================================
S.sessionTraffic = {}     -- [zone][hour 0..23] = { m = mins, e = uniqueEnemySightings }
local trafficSeenWindow = {}  -- ["zone|normName"] = timestamp (15m dedupe)
S.trafficTickAccum = 0

Traffic.VTraffic = { active = nil, ready = false }

function Traffic.VTraffic.Finish(reason)
    local v = Traffic.VTraffic.active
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
    Traffic.VTraffic.active = nil
end

function Traffic.VTraffic.Sync(partialStart)
    if not VG.db or not Traffic.VTraffic.ready then return end
    local enabled = VG.db.trackTraffic ~= false
    local zone = enabled and not H.isInAnyInstance() and H.getCurrentZone() or nil
    if zone == "" or zone == "Azeroth" then zone = nil end
    local active = Traffic.VTraffic.active
    if active and active.zone ~= zone then
        Traffic.VTraffic.Finish(enabled and zone and "zone" or "interrupted")
    end
    if zone and not Traffic.VTraffic.active then
        Traffic.VTraffic.active = {
            zone = zone, startedAt = time(), startedClock = GetTime(),
            sightings = 0, partialStart = partialStart and true or false,
        }
    end
end

function Traffic.VTraffic.Recent(zone)
    local result = {}
    local visits = VG.db and VG.db.trafficVisits and VG.db.trafficVisits[zone]
    if type(visits) == "table" then
        for i = math.max(1, #visits - 1), #visits do
            if type(visits[i]) == "table" then table.insert(result, visits[i]) end
        end
    end
    local active = Traffic.VTraffic.active
    if active and active.zone == zone then
        table.insert(result, {
            startedAt = active.startedAt, seconds = math.max(0, GetTime() - active.startedClock),
            sightings = active.sightings, partialStart = active.partialStart, ongoing = true,
        })
    end
    while #result > 2 do table.remove(result, 1) end
    return result
end

function Traffic.VTraffic.Summary(zone)
    local visits = Traffic.VTraffic.Recent(zone)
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
    local when = latest.ongoing and "ongoing" or H.formatAgo(latest.endedAt)
    return string.format("Last %d visit%s: %s (%s; %d sightings in %.1fm%s; %s)",
        #visits, #visits == 1 and "" or "s", rate and string.format("%.1f/hr", rate) or "rate unavailable",
        label, sightings, seconds / 60, partial and "; partial" or "", when)
end

function Traffic.VTraffic.AddTooltip(zone)
    GameTooltip:AddLine(Traffic.VTraffic.Summary(zone), 0.85, 0.90, 0.95, true)
    for _, v in ipairs(Traffic.VTraffic.Recent(zone)) do
        local state = v.ongoing and "ongoing" or H.formatAgo(v.endedAt)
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
    local zt = S.sessionTraffic[zone]
    if not zt then
        zt = {}
        S.sessionTraffic[zone] = zt
    end
    local b = zt[hour]
    if not b then
        b = { m = 0, e = 0 }
        zt[hour] = b
    end
    return b
end

function Traffic.tickTrafficMinute()
    if not VG.db or VG.db.trackTraffic == false then return end
    Traffic.VTraffic.Sync(true)
    if H.isInAnyInstance() then return end
    local zone = H.getCurrentZone()
    if not zone or zone == "" or zone == "Azeroth" then return end
    local b = ensureSessionBucket(zone, getCurrentHour())
    if b then
        b.m = (b.m or 0) + 1
    end
end

function Traffic.recordTrafficEnemy(name, zone)
    if not VG.db or VG.db.trackTraffic == false then return end
    if H.isInAnyInstance() then return end
    Traffic.VTraffic.Sync(true)
    local nk = H.normKey(name)
    if nk == "" or not zone or zone == "" or zone == "Azeroth" then return end
    local now = time()
    local dKey = zone .. "|" .. nk
    local prevT = trafficSeenWindow[dKey]
    if prevT and (now - prevT) < C.TRAFFIC_DEDUPE_SEC then
        return
    end
    trafficSeenWindow[dKey] = now
    if Traffic.VTraffic.active and Traffic.VTraffic.active.zone == zone then
        Traffic.VTraffic.active.sightings = Traffic.VTraffic.active.sightings + 1
    end
    local b = ensureSessionBucket(zone, getCurrentHour())
    if b then
        b.e = (b.e or 0) + 1
    end
end

function Traffic.flushSessionTrafficToDB()
    if not VG.db then return end
    if type(VG.db.traffic) ~= "table" then VG.db.traffic = {} end
    for zone, hours in pairs(S.sessionTraffic) do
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
    S.sessionTraffic = {}
end

-- =========================================================================
-- WORLD MAP DEATH & PVP HEATMAP OVERLAY (Taint-Free Canvas Pins + Continent Bubbles)
-- =========================================================================
S.mapOverlay = nil
S.mapToolbar = nil
local mapPins = {}
local mapBubbles = {}
local mapHooked = false
local mapPreviewEvents = nil
S.lastFightPinByKey = {}

local function getPlayerMapCoords()
    if H.isInAnyInstance() then return nil, nil, nil end
    if not C_Map or not C_Map.GetBestMapForUnit or not C_Map.GetPlayerMapPosition then
        return nil, nil, nil
    end
    local okM, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not okM or H.isSecret(mapID) or type(mapID) ~= "number" or mapID <= 0 then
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

function Map.recordMapEvent(kind, who, classLabel, level, guild)
    if not VG.db or type(VG.db.mapEvents) ~= "table" then return nil end
    if H.isInAnyInstance() then return nil end
    local mapID, x, y = getPlayerMapCoords()
    if not mapID or not x or not y then return nil end

    local ev = {
        t       = time(),
        kind    = kind, -- "PVP_KILL" | "PVP_DEATH" | "PVE_DEATH" | "PVP_FIGHT"
        mapID   = mapID,
        x       = x,
        y       = y,
        zone    = H.getCurrentZone(),
        subZone = H.getCurrentSubZone(),
        who     = (type(who) == "string" and who ~= "") and who or nil,
        guild   = (type(guild) == "string" and guild ~= "") and guild or nil,
        class   = (type(classLabel) == "string" and classLabel ~= "") and classLabel or nil,
        level   = (type(level) == "number") and level or nil,
        myLvl   = H.safeCall(UnitLevel, "player") or 1,
        char    = H.getFullPlayerName("player") or H.safeCall(UnitName, "player") or "Player",
    }
    table.insert(VG.db.mapEvents, ev)
    while #VG.db.mapEvents > C.MAX_MAP_EVENTS do
        table.remove(VG.db.mapEvents, 1)
    end
    if Map.refreshMapOverlay and WorldMapFrame and WorldMapFrame:IsShown() then
        Map.refreshMapOverlay()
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

    if not S.mapOverlay then
        local ov = CreateFrame("Frame", "VigilanceMapOverlay", canvas)
        ov:SetAllPoints(canvas)
        ov:SetFrameLevel(2520)
        ov:EnableMouse(false)
        S.mapOverlay = ov
    end

    if not S.mapToolbar then
        local host = WorldMapFrame.ScrollContainer or WorldMapFrame
        local bar = CreateFrame("Frame", "VigilanceMapToolbar", host, "BackdropTemplate")
        bar:SetSize(372, 24)
        bar:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 10, 10)
        bar:SetFrameStrata("HIGH")
        bar:SetFrameLevel(200)
        bar:EnableMouse(true)
        H.styleBox(bar, C.COLORS.bg, C.COLORS.cyan)

        local lbl = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        lbl:SetPoint("LEFT", 7, 0)
        lbl:SetFont(STANDARD_TEXT_FONT, 9, "OUTLINE")
        lbl:SetTextColor(C.COLORS.cyan[1], C.COLORS.cyan[2], C.COLORS.cyan[3], 1)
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
            local b = H.makeButton(bar, m.label, m.w, 16, function()
                if VG.db then VG.db.mapMode = m.key end
                if Map.refreshMapOverlay then Map.refreshMapOverlay() end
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
        stat:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
        bar._stat = stat

        S.mapToolbar = bar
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
        GameTooltip:AddDoubleLine("Character:", string.format("%s (L%d) · %s", tostring(ev.char or "You"), ev.myLvl, H.formatAgo(ev.t)),
            0.75, 0.82, 0.90, 0.58, 0.64, 0.72)
    end
    GameTooltip:Show()
end

local function onMapPinLeave()
    GameTooltip:Hide()
end

Map.refreshMapOverlay = function()
    if not VG.db or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    if VG.db.mapOverlay == false then
        -- Breaker OFF: overlay (pins + continent bubbles are its children) and toolbar stay hidden
        if S.mapOverlay then S.mapOverlay:Hide() end
        if S.mapToolbar then S.mapToolbar:Hide() end
        return
    end
    if not ensureMapOverlayFrames() then return end

    local mode = VG.db.mapMode or "ALL"
    if S.mapToolbar and S.mapToolbar._btns then
        for k, b in pairs(S.mapToolbar._btns) do b:SetActive(k == mode) end
        S.mapToolbar:Show()
    end

    for _, pin in ipairs(mapPins) do pin:Hide() end
    for _, bub in ipairs(mapBubbles) do bub:Hide() end

    if mode == "OFF" then
        S.mapOverlay:Hide()
        if S.mapToolbar and S.mapToolbar._stat then
            S.mapToolbar._stat:SetText("Overlay hidden")
        end
        return
    end

    local canvas = WorldMapFrame:GetCanvas()
    local cw = canvas and canvas:GetWidth() or 0
    local ch = canvas and canvas:GetHeight() or 0
    if cw <= 10 or ch <= 10 then return end

    local viewedMapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID() or nil
    if not viewedMapID then return end

    local mapInfo = C_Map and C_Map.GetMapInfo and H.safeCall(C_Map.GetMapInfo, viewedMapID)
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
    for _, tr in ipairs(Traffic.getCombinedTrafficZones()) do
        trafficByZone[tr.zone] = tr
    end

    S.mapOverlay:SetFrameLevel(2520)
    S.mapOverlay:Show()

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
                    local sRec = VG.db.seen[H.normKey(ev.who)]
                    if type(sRec) == "table" and sRec.guild then gGuess = sRec.guild end
                end
                standing, gNote, gSrc = Radar.getStanding(ev.who, gGuess)
            end
            local isRivalPin = (standing == "RIVAL")
            local pGrudge = (isRivalPin and ev.who and VG.db and VG.db.grudges) and VG.db.grudges[H.normKey(ev.who)] or nil

            local pin = mapPins[idx]
            if not pin then
                pin = CreateFrame("Button", nil, S.mapOverlay, "BackdropTemplate")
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
            pin:SetPoint("CENTER", S.mapOverlay, "TOPLEFT", (ev.x or 0.5) * cw, -((ev.y or 0.5) * ch))
            pin:SetFrameLevel(isRivalPin and 2528 or 2525)

            if ev.kind == "PVP_DEATH" then
                pin:SetSize(isRivalPin and 18 or 16, isRivalPin and 18 or 16)
                if isRivalPin then
                    H.styleBox(pin, { 0.12, 0.04, 0.04, 0.85 }, C.COLORS.gold)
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
                H.styleBox(pin, { 0.16, 0.85, 0.55, 0.95 }, isRivalPin and C.COLORS.gold or { 0.04, 0.18, 0.12, 1 })
            else -- PVP_FIGHT
                pin:SetSize(isRivalPin and 12 or 10, isRivalPin and 12 or 10)
                pin._skull:Hide()
                H.styleBox(pin, { 0.96, 0.62, 0.04, 0.92 }, isRivalPin and C.COLORS.gold or { 0.25, 0.14, 0.02, 1 })
            end
            if pin._rivalTag then
                pin._rivalTag:SetShown(isRivalPin)
            end

            pin:Show()
        end

        if S.mapToolbar and S.mapToolbar._stat then
            local tr = trafficByZone[viewedName]
            local trStr = tr and string.format(" · all %.1f/hr%s", tr.ratePerHr or 0, tr.lowSample and " low sample" or "")
                or " · traffic unknown"
            local prevTag = mapPreviewEvents and " [TEST]" or ""
            S.mapToolbar._stat:SetText(string.format("%dK · %dD · %dF%s%s", kCnt, pdCnt + pveCnt, fCnt, trStr, prevTag))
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
                    bub = CreateFrame("Button", nil, S.mapOverlay, "BackdropTemplate")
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
                bub:SetPoint("CENTER", S.mapOverlay, "TOPLEFT", cx * cw, -(cy * ch))
                bub:SetFrameLevel(2525)

                local deaths = g.pvpDeaths + g.pveDeaths
                local fill, border, txtCol
                if mode == "DEATHS" then
                    fill = (g.pvpDeaths > 0) and { 0.85, 0.14, 0.14, 0.42 } or { 0.55, 0.62, 0.72, 0.38 }
                    border = (g.pvpDeaths > 0) and C.COLORS.danger or C.COLORS.muted
                    txtCol = (g.pvpDeaths > 0) and { 1.0, 0.45, 0.45 } or C.COLORS.text
                elseif mode == "PVP" then
                    if g.kills >= g.pvpDeaths and g.kills > 0 then
                        fill, border, txtCol = { 0.12, 0.68, 0.46, 0.40 }, C.COLORS.emerald, C.COLORS.emerald
                    elseif g.pvpDeaths > 0 then
                        fill, border, txtCol = { 0.85, 0.14, 0.14, 0.42 }, C.COLORS.danger, { 1.0, 0.45, 0.45 }
                    else
                        fill, border, txtCol = { 0.85, 0.54, 0.04, 0.40 }, C.COLORS.amber, C.COLORS.amber
                    end
                else
                    if deaths > g.kills and deaths > g.fights then
                        fill, border, txtCol = { 0.85, 0.14, 0.14, 0.40 }, C.COLORS.danger, { 1.0, 0.45, 0.45 }
                    elseif g.kills >= g.fights and g.kills > 0 then
                        fill, border, txtCol = { 0.12, 0.68, 0.46, 0.38 }, C.COLORS.emerald, C.COLORS.emerald
                    else
                        fill, border, txtCol = { 0.85, 0.54, 0.04, 0.38 }, C.COLORS.amber, C.COLORS.amber
                    end
                end
                H.styleBox(bub, fill, border)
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
                    Traffic.VTraffic.AddTooltip(g.zone)
                    if #g.recent > 0 then
                        GameTooltip:AddLine(" ")
                        GameTooltip:AddLine("Recent Events:", 0.58, 0.64, 0.72)
                        for rIdx = #g.recent, math.max(1, #g.recent - 3), -1 do
                            local re = g.recent[rIdx]
                            local tag = (re.kind == "PVP_KILL" and "Kill") or (re.kind == "PVP_DEATH" and "PvP Death") or (re.kind == "PVE_DEATH" and "PvE Death") or "Skirmish"
                            local detail = re.who and (tag .. " vs " .. re.who) or tag
                            GameTooltip:AddDoubleLine("  " .. detail, H.formatAgo(re.t), 0.85, 0.90, 0.95, 0.58, 0.64, 0.72)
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
        if S.mapToolbar and S.mapToolbar._stat then
            local prevTag = mapPreviewEvents and " [TEST]" or ""
            S.mapToolbar._stat:SetText(string.format("%d zones · %d events%s", bIdx, totalShown, prevTag))
        end
    else
        if S.mapToolbar and S.mapToolbar._stat then
            S.mapToolbar._stat:SetText("0 events here")
        end
    end
end

function Map.hookWorldMap()
    if mapHooked or not WorldMapFrame then return end
    mapHooked = true
    WorldMapFrame:HookScript("OnShow", function()
        C_Timer.After(0.05, Map.refreshMapOverlay)
    end)
    if hooksecurefunc and WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
            C_Timer.After(0.05, Map.refreshMapOverlay)
        end)
    end
end

function VG.ToggleMapPreview()
    if mapPreviewEvents then
        mapPreviewEvents = nil
        print("|cff38bdf8[Vigilance]|r Map preview cleared.")
        if Map.refreshMapOverlay then Map.refreshMapOverlay() end
        return
    end
    local mapID, px, py = getPlayerMapCoords()
    mapID = mapID or 1455 -- Stranglethorn Vale fallback
    px = px or 0.38
    py = py or 0.32
    local z = H.getCurrentZone()
    local me = H.safeCall(UnitName, "player") or "You"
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
    if Map.refreshMapOverlay then Map.refreshMapOverlay() end
end

Traffic.getCombinedTrafficZones = function()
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
    addTable(S.sessionTraffic)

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

