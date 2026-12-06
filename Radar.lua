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
-- GRUDGE BOOK & ENCOUNTER MEMORY HELPERS
-- =========================================================================
Radar.getStanding = function(name, guild)
    if not VG.db then return nil, nil, nil end
    local nk = H.normKey(name)
    if nk ~= "" and VG.db.grudges[nk] then
        local g = VG.db.grudges[nk]
        return g.tag, g.note, "PLAYER"
    end
    local gk = H.normKey(guild)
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
    if #list <= C.MAX_SEEN_ENTRIES then return end
    table.sort(list, function(a, b) return a.t > b.t end)
    for i = C.MAX_SEEN_ENTRIES + 1, #list do
        local key = list[i].k
        -- Never prune players who are in the Grudge Book
        if not (VG.db.grudges and VG.db.grudges[key]) then
            VG.db.seen[key] = nil
        end
    end
end

local function recordEncounter(name, level, classLabel, guild)
    if not VG.db or type(VG.db.seen) ~= "table" then return nil end
    local nk = H.normKey(name)
    if nk == "" then return nil end
    local now = time()
    local zone = H.getCurrentZone()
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

    local isNewEncounter = ((now - (rec.lastSeen or 0)) >= C.ENCOUNTER_GAP) or (rec.zone and rec.zone ~= zone)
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

function Radar.setPlayerGrudge(name, tag, note, classLabel, guild)
    if not VG.db then return end
    local nk = H.normKey(name)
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

function Radar.setGuildGrudge(guild, tag, note)
    if not VG.db then return end
    local gk = H.normKey(guild)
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
C.HEALER_CLASSES = { PRIEST = true, PALADIN = true, DRUID = true, SHAMAN = true }
S.bgActiveHealers = {}   -- [normName] = { name, classToken, classLabel, heal, dmg }
S.lastBriefZone = nil
S.lastBriefAt = 0
S.lastBriefBGMatchID = nil

function Radar.buildGuildRollup()
    if not VG.db then return {} end
    local byG = {}
    local function ensureG(guildName)
        if type(guildName) ~= "string" then return nil end
        local clean = guildName:match("^%s*(.-)%s*$")
        if not clean or clean == "" then return nil end
        local gk = H.normKey(clean)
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
            local pk = H.normKey(pName)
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

function Radar.announceZoneBriefing(force)
    if not VG.db then return end
    if VG.db.entryBriefing == false and force ~= true then return end
    if H.isInAnyInstance() then return end
    local zone = H.getCurrentZone()
    if not zone or zone == "" or C.NON_BG_CITIES[H.normKey(zone)] then return end
    local now = time()
    if S.lastBriefZone == zone and (now - S.lastBriefAt) < 600 then return end

    local zLow = H.normKey(zone)
    local rate, mins, sightings = nil, 0, 0
    if Traffic.getCombinedTrafficZones then
        for _, tr in ipairs(Traffic.getCombinedTrafficZones()) do
            if H.normKey(tr.zone) == zLow then
                rate = tr.ratePerHr
                mins = tr.totalMins or 0
                sightings = tr.totalEnemies or 0
                break
            end
        end
    end

    local zKills, zDeaths = 0, 0
    for _, kr in ipairs(VG.db.kills or {}) do
        if type(kr) == "table" and H.normKey(kr.zone or "") == zLow then zKills = zKills + 1 end
    end
    local dlog = VG.db.pvpRecord and VG.db.pvpRecord.world and VG.db.pvpRecord.world.deathLog or {}
    for _, dr in ipairs(dlog) do
        if type(dr) == "table" and H.normKey(dr.zone or "") == zLow then zDeaths = zDeaths + 1 end
    end

    local zRivals = 0
    for _, s in pairs(VG.db.seen or {}) do
        if type(s) == "table" and H.normKey(s.zone or "") == zLow then
            if Radar.getStanding(s.name, s.guild) == "RIVAL" then
                zRivals = zRivals + 1
            end
        end
    end

    local recentVisits = Traffic.VTraffic.Recent(zone)
    local hasPastVisit = #recentVisits > 1 or (#recentVisits == 1 and not recentVisits[1].ongoing)
    if (not rate or mins < 3) and not hasPastVisit and zKills == 0 and zDeaths == 0 and zRivals == 0 then
        return
    end
    S.lastBriefZone = zone
    S.lastBriefAt = now

    local parts = {}
    if rate and mins >= 3 then
        local rHex = (mins < 10) and "|cff94a3b8" or ((rate >= 4) and "|cfff87171" or ((rate >= 1) and "|cfff59e0b" or "|cff34d399"))
        local heatLbl = (mins < 10) and "low sample" or ((rate >= 4) and "Hot" or ((rate >= 1) and "Active" or "Low traffic"))
        table.insert(parts, string.format("All recorded: %s%.1f enemies/hr|r (%s; %d sightings in %dm)", rHex, rate, heatLbl, sightings, mins))
    else
        table.insert(parts, "Traffic unknown (<3m recorded)")
    end
    table.insert(parts, Traffic.VTraffic.Summary(zone))
    if zKills > 0 or zDeaths > 0 then
        table.insert(parts, string.format("Zone record: |cff34d399%dK|r-|cfff87171%dD|r", zKills, zDeaths))
    end
    if zRivals > 0 then
        table.insert(parts, string.format("|cffffd700%d Rival%s spotted here|r", zRivals, zRivals == 1 and "" or "s"))
    end
    print(string.format("|cff38bdf8[Vigilance]|r Entering |cffffffff%s|r — %s", zone, table.concat(parts, " · ")))
end

function Radar.announceBGBriefing(matchRec, force)
    if not VG.db or not matchRec or not matchRec.bgName then return end
    if VG.db.entryBriefing == false and force ~= true then return end
    if S.lastBriefBGMatchID == matchRec.id then return end
    S.lastBriefBGMatchID = matchRec.id

    local bgName = matchRec.bgName
    local bgLow = H.normKey(bgName)
    local log = VG.db.pvpRecord and VG.db.pvpRecord.bg and VG.db.pvpRecord.bg.matchLog or {}
    local cnt, wins, losses, totKB, totHK, totD = 0, 0, 0, 0, 0, 0
    for _, m in ipairs(log) do
        if type(m) == "table" and m.id ~= matchRec.id and H.normKey(m.bgName or "") == bgLow then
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
S.threats = {}           -- [key] = threat record
S.engaged = {}           -- [key] = recently engaged living enemy players (for zero-CLEU kill log)
S.lastPingByKey = {}     -- [key] = timestamp
S.lastTargetPingByKey = {}
S.lastRivalChatByKey = {}
local rivalFlashUntil = 0
S.lastSpottedEnemy = nil -- fallback target for `/vig rival` right after spotting someone
local lastAggressor = nil    -- last enemy targeting you (for Last Aggressor death prompt)
local aggPromptFrame = nil
S.previewActive = false
S.threatFrame = nil

local function buildThreatFrame()
    if S.threatFrame then return S.threatFrame end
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
    H.styleBox(f, C.COLORS.bg, C.COLORS.crimson)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hdr:SetPoint("TOPLEFT", 10, -7)
    hdr:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    hdr:SetTextColor(C.COLORS.crimson[1], C.COLORS.crimson[2], C.COLORS.crimson[3], 1)
    f._hdr = hdr

    local closeBtn = CreateFrame("Button", nil, f)
    closeBtn:SetSize(16, 16)
    closeBtn:SetPoint("TOPRIGHT", -4, -4)
    local ct = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ct:SetPoint("CENTER")
    ct:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    ct:SetText("×")
    closeBtn:SetScript("OnClick", function()
        S.previewActive = false
        S.threats = {}
        f:Hide()
    end)

    local bookBtn = H.makeButton(f, "Book", 40, 16, function()
        VG.ToggleBook()
    end)
    bookBtn:SetPoint("TOPRIGHT", -24, -4)

    local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("RIGHT", bookBtn, "LEFT", -8, 0)
    hint:SetFont(STANDARD_TEXT_FONT, 9, "")
    hint:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 0.85)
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
    S.threatFrame = f
    return f
end

function Radar.renderThreats()
    local f = buildThreatFrame()
    -- Threat Radar HUD breaker: OFF hides the frame and skips all rendering (manual preview still allowed)
    if (not S.previewActive) and VG.db and not VG.db.enabled then
        f:Hide()
        return
    end
    local now = time()
    local active = {}
    local tgtOn = not (VG.db and VG.db.targetAlert == false)
    local twinkOn = not (VG.db and VG.db.twinkAlerts == false)
    local healOn = not (VG.db and VG.db.bgForecast == false)
    for k, rec in pairs(S.threats) do
        if (not S.previewActive) and (now - (rec.seenAt or 0)) > C.THREAT_TTL then
            S.threats[k] = nil
        else
            -- Refresh live standing in case user tagged Rival/Truce while visible
            local tag, note, src = Radar.getStanding(rec.name, rec.guild)
            rec.standing = tag
            rec.grudgeNote = note
            rec.grudgeSrc = src
            -- Re-apply Target-You / Twink breakers live from the raw scan flags
            if rec._rawTgt == nil then rec._rawTgt = rec.targetingYou and true or false end
            if rec._rawTwink == nil then rec._rawTwink = rec.isTwink and true or false end
            rec.targetingYou = rec._rawTgt and tgtOn
            rec.isTwink = rec._rawTwink and twinkOn
            local hInfo = (healOn and H.isInBattleground()) and S.bgActiveHealers[H.normKey(rec.name)] or nil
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
        local ta = C.TIER_ORDER[a.tier] or 2
        local tb = C.TIER_ORDER[b.tier] or 2
        if ta ~= tb then return ta < tb end
        if (a.isSkull and 1 or 0) ~= (b.isSkull and 1 or 0) then
            return a.isSkull
        end
        return (a.level or 0) > (b.level or 0)
    end)

    local top = active[1]
    local bc
    if top.targetingYou then
        bc = C.COLORS.gold
    elseif top.standing == "RIVAL" then
        bc = C.COLORS.gold
    elseif top.standing == "TRUCE" then
        bc = C.COLORS.cyan
    else
        bc = C.TIER_COLOR[top.tier] or C.COLORS.crimson
    end
    H.styleBox(f, (rivalFlashUntil and GetTime() < rivalFlashUntil) and { 0.16, 0.12, 0.03, 0.97 } or C.COLORS.bg, bc)
    f._hdr:SetTextColor(bc[1], bc[2], bc[3], 1)

    local prefix = S.previewActive and "PREVIEW · " or ""
    local enemyFaction = (H.safeCall(UnitFactionGroup, "player") == "Horde") and "ALLIANCE" or "HORDE"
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
                badge = (C.TIER_HEX[rec.tier] or "|cfff59e0b") .. "[" .. tostring(rec.tier) .. "]|r"
            end

            local lvlStr = rec.isSkull and "|cffff2a2a?? SKULL|r" or ("L" .. tostring(rec.level or "?"))
            local healTag = rec.isBGHealer and " |cff34d399[HEAL]|r" or ""
            local twinkTag = (rec.isTwink and rec.hpPctAbove)
                and string.format(" |cffd946ef[TWINK +%.0f%%]|r", rec.hpPctAbove) or ""
            local tail
            if rec.isBGHealer and (rec.bgHealDone or 0) > 0 then
                tail = string.format("|cff34d399Healer (%s healed)|r", H.formatHP(rec.bgHealDone))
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
                    GameTooltip:AddLine("ACTIVE BG HEALER (" .. H.formatHP(rec.bgHealDone or 0) .. " healed) — Priority stun/interrupt!", 0.20, 0.83, 0.60, true)
                end
                local lTxt = rec.isSkull and "?? Skull" or ("Level " .. tostring(rec.level or "?"))
                local tierLabel = rec.isRun and ("RUN / " .. tostring(rec.matchupTier or "MEAN")) or tostring(rec.tier)
                local rc = C.TIER_COLOR[rec.tier] or bc
                GameTooltip:AddDoubleLine(lTxt .. " " .. tostring(rec.classLabel or ""), tierLabel .. " · " .. tostring(rec.note or ""),
                    0.89, 0.91, 0.94, rc[1], rc[2], rc[3])
                if rec.isRun then
                    local diffTxt = rec.isSkull and "?? Skull" or ("+" .. tostring(rec.lvlDiff or C.RUN_LEVEL_DIFF) .. " levels above you")
                    GameTooltip:AddLine("RUN: " .. diffTxt .. " — disengage / mount up!", 1.00, 0.18, 0.18)
                end
                if rec.maxHP and rec.baseHP then
                    local hr, hg, hb = rec.isTwink and 0.85 or 0.75, rec.isTwink and 0.27 or 0.82, rec.isTwink and 0.94 or 0.90
                    local tNote = rec.isTwink and "  [TWINK ALERT!]" or ""
                    GameTooltip:AddDoubleLine("Max HP vs Class Avg:",
                        string.format("%s (%+.0f%% vs %s)%s", H.formatHP(rec.maxHP), rec.hpPctAbove or 0, H.formatHP(rec.baseHP), tNote),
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
                if not S.previewActive then
                    GameTooltip:AddLine("Right-Click: cycle RIVAL -> TRUCE -> Clear  ·  /vig rival <note>", 0.50, 0.58, 0.68)
                end
                GameTooltip:Show()
            end)
            rb:SetScript("OnLeave", function() GameTooltip:Hide() end)
            rb:SetScript("OnClick", function(_, btn)
                if btn == "RightButton" and not S.previewActive then
                    local curTag = VG.db and VG.db.grudges and VG.db.grudges[H.normKey(rec.name)] and VG.db.grudges[H.normKey(rec.name)].tag
                    if not curTag then
                        Radar.setPlayerGrudge(rec.name, "RIVAL", "", rec.classLabel, rec.guild)
                    elseif curTag == "RIVAL" then
                        Radar.setPlayerGrudge(rec.name, "TRUCE", "", rec.classLabel, rec.guild)
                    else
                        Radar.setPlayerGrudge(rec.name, nil)
                    end
                    Radar.renderThreats()
                    if Book.refreshBookFrame then Book.refreshBookFrame() end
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
    local hit = H.safeCall(UnitIsUnit, tgt, "player")
    return hit == true
end

-- =========================================================================
-- WORLD PVP KILL LOG (Zero CLEU; exports cleanly via VigilanceDB.kills)
-- =========================================================================
local function isUnitFeignDeath(unit)
    if type(UnitIsFeignDeath) ~= "function" then return false end
    return H.safeCall(UnitIsFeignDeath, unit) == true
end

function Radar.formatRelLevel(rel, isSkull)
    if isSkull then return "??" end
    if type(rel) ~= "number" then return "?" end
    if rel > 0 then return "+" .. tostring(rel) end
    if rel == 0 then return "=0" end
    return tostring(rel)
end

function Radar.recordWorldPvPKill(info)
    if not VG.db or type(VG.db.kills) ~= "table" then return nil end
    if H.isInBattleground() then return nil end
    if type(info) ~= "table" or not info.victim or info.victim == "" then return nil end

    local now = time()
    local nk = H.normKey(info.victim)
    local kills = VG.db.kills

    -- Deduplicate/merge if both UNIT_HEALTH and CHAT_MSG_COMBAT_HONOR_GAIN fire for the same kill
    for i = #kills, math.max(1, #kills - 8), -1 do
        local prev = kills[i]
        if type(prev) == "table" and (now - (prev.t or 0)) <= C.KILL_DEDUPE_WINDOW then
            local pnk = H.normKey(prev.victim)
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
                if Book.refreshBookFrame then Book.refreshBookFrame() end
                return prev, false
            end
        end
    end

    local myLvl = info.myLevel or H.safeCall(UnitLevel, "player") or 1
    local lvl = (type(info.level) == "number" and info.level > 0) and info.level or nil
    local isSkull = info.isSkull and true or false
    local rel = (lvl and myLvl) and (lvl - myLvl) or nil
    local zone = (info.zone and info.zone ~= "") and info.zone or H.getCurrentZone()
    local subZone = (info.subZone and info.subZone ~= "") and info.subZone or H.getCurrentSubZone()
    local myName = H.getFullPlayerName("player") or H.safeCall(UnitName, "player") or "Player"
    local standing = info.standing or Radar.getStanding(info.victim, info.guild) or ""
    local m = H.getMatchup(info.classFile or info.classLabel)
    local isRun = isSkull or (lvl and lvl >= (myLvl + C.RUN_LEVEL_DIFF)) or false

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
    while #kills > C.MAX_KILL_LOG do
        table.remove(kills, 1)
    end
    if VG.db.pvpRecord and VG.db.pvpRecord.world then
        VG.db.pvpRecord.world.kills = (VG.db.pvpRecord.world.kills or 0) + 1
    end
    Map.recordMapEvent("PVP_KILL", entry.victim, entry.classLabel, entry.isSkull and -1 or entry.level, entry.guild)

    -- Auto-increment W score if victim is a tagged RIVAL in Grudge Book
    local rivalMsg = ""
    local grec = VG.db.grudges and VG.db.grudges[nk]
    if grec and grec.tag == "RIVAL" then
        grec.wins = (grec.wins or 0) + 1
        rivalMsg = string.format(" · |cffffd700RIVAL %dW-%dL|r", grec.wins or 0, grec.losses or 0)
    end

    local lvlStr = isSkull and "??" or ("L" .. tostring(lvl or "?"))
    local relStr = Radar.formatRelLevel(rel, isSkull)
    print(string.format("|cff34d399[Vigilance]|r Kill logged: |cffffffff%s|r (%s %s · %s vs your L%d) in %s%s",
        entry.victim, lvlStr, entry.classLabel, relStr, myLvl, zone, rivalMsg))

    if Book.refreshBookFrame then Book.refreshBookFrame() end
    return entry, true
end

function Radar.formatKD(kills, deaths)
    kills = tonumber(kills) or 0
    deaths = tonumber(deaths) or 0
    if deaths <= 0 then
        return (kills > 0) and string.format("%.1f", kills) or "0.0"
    end
    return string.format("%.2f", kills / deaths)
end

function Radar.recordWorldPvPDeath(aggressor)
    if not VG.db or not VG.db.pvpRecord or not VG.db.pvpRecord.world then return end
    if H.isInAnyInstance() then return end
    local w = VG.db.pvpRecord.world
    w.deaths = (w.deaths or 0) + 1
    local entry = {
        t          = time(),
        killer     = (aggressor and aggressor.name) or "Enemy Player",
        guild      = (aggressor and aggressor.guild) or "",
        classLabel = (aggressor and aggressor.classLabel) or "Unknown",
        level      = (aggressor and type(aggressor.level) == "number" and aggressor.level > 0) and aggressor.level or nil,
        isSkull    = (aggressor and aggressor.isSkull) and true or false,
        zone       = (aggressor and aggressor.zone and aggressor.zone ~= "") and aggressor.zone or H.getCurrentZone(),
        subZone    = H.getCurrentSubZone(),
        char       = H.getFullPlayerName("player") or H.safeCall(UnitName, "player") or "Player",
    }
    table.insert(w.deathLog, entry)
    while #w.deathLog > 300 do
        table.remove(w.deathLog, 1)
    end
    local kStr = entry.killer
    print(string.format("|cfff87171[Vigilance]|r World PvP death logged (vs |cffffffff%s|r) · World K/D: |cff34d399%d|r-|cfff87171%d|r (%s)",
        kStr, w.kills or 0, w.deaths or 0, Radar.formatKD(w.kills, w.deaths)))
    if Book.refreshBookFrame then Book.refreshBookFrame() end
end

function Radar.resolveWorldPvPKiller()
    local now = time()
    if lastAggressor and (now - (lastAggressor.t or 0)) <= 30 then
        return lastAggressor
    end
    local best, bestT = nil, -1
    for _, e in pairs(S.engaged) do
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
            zone = H.getCurrentZone(),
            t = best.seenAliveAt or now,
        }
    end
    return nil
end

local function findBestEnemyMeta(rawName)
    local nk = H.normKey(rawName)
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

    return pickFromTable(S.engaged, "seenAliveAt")
        or pickFromTable(S.threats, "seenAt")
        or pickFromTable(VG.db and VG.db.seen, "lastSeen")
end

function Radar.handleHonorGainChat(msg)
    if H.isInBattleground() or type(msg) ~= "string" or msg == "" then return end
    if VG.db and VG.db.trackKD == false then return end -- World PvP K/D Logging breaker
    local rawName = msg:match("^(.+)%s+dies[,%.!]") or msg:match("^(.+)%s+dies%s")
    if not rawName or rawName == "" then return end
    rawName = rawName:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):match("^%s*(.-)%s*$")
    if not rawName or rawName == "" then return end

    local meta = findBestEnemyMeta(rawName)
    local victimName = (meta and meta.name) or rawName
    local nk = H.normKey(victimName)
    local myLvl = H.safeCall(UnitLevel, "player") or 1

    Radar.recordWorldPvPKill({
        victim     = victimName,
        guild      = meta and meta.guild or "",
        classFile  = meta and meta.classFile or "",
        classLabel = meta and meta.classLabel or "Unknown",
        level      = meta and meta.level or nil,
        isSkull    = meta and meta.isSkull or false,
        myLevel    = myLvl,
        zone       = (meta and meta.zone and meta.zone ~= "") and meta.zone or H.getCurrentZone(),
        subZone    = H.getCurrentSubZone(),
        tier       = meta and meta.tier or nil,
        isTwink    = meta and meta.isTwink or false,
        hk         = true,
        standing   = meta and meta.standing or Radar.getStanding(victimName, meta and meta.guild),
    })

    S.engaged[nk] = nil
    if S.threats[nk] then
        S.threats[nk] = nil
        Radar.renderThreats()
    end
end

function Radar.checkUnitDeathKill(unit)
    if H.isInBattleground() or type(unit) ~= "string" or unit == "" then return end
    if unit == "player" or unit == "pet" then return end
    if not H.safeCall(UnitIsPlayer, unit) then return end
    if not H.safeCall(UnitIsEnemy, "player", unit) then return end
    if not H.safeCall(UnitIsDeadOrGhost, unit) then return end
    if isUnitFeignDeath(unit) then return end

    local name = H.getFullPlayerName(unit)
    if not name or name == "" then return end
    local nk = H.normKey(name)
    local now = time()

    -- Remove dead enemy from live radar right away
    if S.threats[nk] then
        S.threats[nk] = nil
        Radar.renderThreats()
    end

    local eng = S.engaged[nk]
    if not eng then return end
    S.engaged[nk] = nil

    if VG.db and VG.db.trackKD == false then return end -- World PvP K/D Logging breaker
    if (now - (eng.seenAliveAt or 0)) > C.ENGAGED_TTL then return end
    local inCombatNow = H.safeCall(UnitAffectingCombat, "player") == true
    if not (eng.wasTarget or eng.wasTargetingYou or eng.inCombat or inCombatNow) then return end

    local lvl = H.safeCall(UnitLevel, unit)
    local classLoc, classFile = H.safeCall(UnitClass, unit)
    local guildName = H.safeCall(GetGuildInfo, unit)
    local isSkull = (lvl == -1) or eng.isSkull
    local numLvl = (type(lvl) == "number" and lvl > 0) and lvl or eng.level

    Radar.recordWorldPvPKill({
        victim     = name,
        guild      = guildName or eng.guild or "",
        classFile  = classFile or eng.classFile or "",
        classLabel = classLoc or eng.classLabel or "Unknown",
        level      = numLvl,
        isSkull    = isSkull,
        myLevel    = H.safeCall(UnitLevel, "player") or eng.myLevel or 1,
        zone       = H.getCurrentZone(),
        subZone    = H.getCurrentSubZone(),
        tier       = eng.tier,
        isTwink    = eng.isTwink,
        hk         = false,
        standing   = eng.standing or Radar.getStanding(name, guildName or eng.guild),
    })
end

-- Scanning feeds three independent breakers: Threat Radar HUD (`enabled`), K/D logging
-- (`trackKD`, needs engagement memory) and Enemy Traffic (`trackTraffic`).
local function isEnemyScanNeeded()
    if not VG.db then return false end
    return (VG.db.enabled and true or false) or (VG.db.trackKD ~= false) or (VG.db.trackTraffic ~= false)
end

function Radar.inspectEnemyUnit(unit, isSweep)
    if not isEnemyScanNeeded() then return end
    if H.isInBattleground() then return end
    if type(unit) ~= "string" or unit == "" then return end

    local isPlayer = H.safeCall(UnitIsPlayer, unit)
    if not isPlayer then return end
    local isEnemy = H.safeCall(UnitIsEnemy, "player", unit)
    if not isEnemy then return end
    local isDead = H.safeCall(UnitIsDeadOrGhost, unit)
    if isDead then
        Radar.checkUnitDeathKill(unit)
        return
    end

    local name = H.getFullPlayerName(unit)
    local lvl = H.safeCall(UnitLevel, unit)
    local classLoc, classFile = H.safeCall(UnitClass, unit)
    local guildName = H.safeCall(GetGuildInfo, unit)
    if not name or name == "" then return end

    local standing, grudgeNote, grudgeSrc = Radar.getStanding(name, guildName)
    local targetingYou = isUnitTargetingPlayer(unit)
    local myLvl = H.safeCall(UnitLevel, "player") or 1
    local isSkull = (lvl == -1)
    local numLvl = (type(lvl) == "number" and lvl > 0) and lvl or nil
    local key = H.normKey(name)
    local now = time()

    -- Always record lightweight encounter memory & hourly enemy traffic even on lower-level passersby
    local seenRec = recordEncounter(name, numLvl, classLoc, guildName)
    Traffic.recordTrafficEnemy(name, H.getCurrentZone())

    -- Always track live engagement BEFORE the HUD level filter so lower-level kills (e.g. L33 vs L35) still log accurately!
    local inCombat = H.safeCall(UnitAffectingCombat, "player") == true
    local curHP = H.safeCall(UnitHealth, unit)
    local maxHPCheck = H.safeCall(UnitHealthMax, unit)
    local wounded = (type(curHP) == "number" and type(maxHPCheck) == "number" and maxHPCheck > 0 and curHP < maxHPCheck)
    if (unit == "target") or targetingYou or inCombat or wounded then
        local mEng = H.getMatchup(classFile)
        local prevEng = S.engaged[key]
        local _, _, _, engTwink = H.evaluateTwinkHP(unit, classFile, numLvl)
        if VG.db.twinkAlerts == false then engTwink = false end
        S.engaged[key] = {
            name            = name,
            guild           = guildName or (prevEng and prevEng.guild) or (seenRec and seenRec.guild) or "",
            level           = numLvl or (prevEng and prevEng.level),
            isSkull         = isSkull,
            classFile       = classFile or (prevEng and prevEng.classFile) or "",
            classLabel      = classLoc or mEng.label,
            tier            = (isSkull or (numLvl and numLvl >= (myLvl + C.RUN_LEVEL_DIFF))) and "RUN" or mEng.tier,
            isTwink         = engTwink or (prevEng and prevEng.isTwink) or false,
            standing        = standing,
            myLevel         = myLvl,
            zone            = H.getCurrentZone(),
            seenAliveAt     = now,
            wasTarget       = (unit == "target") or (prevEng and prevEng.wasTarget) or false,
            wasTargetingYou = targetingYou or (prevEng and prevEng.wasTargetingYou) or false,
            inCombat        = inCombat or (prevEng and prevEng.inCombat) or false,
        }
        -- Drop 1 skirmish pin per enemy per 2-minute window during live PvP combat
        if inCombat and (targetingYou or unit == "target" or wounded) then
            local lastF = S.lastFightPinByKey[key] or 0
            if (now - lastF) >= C.FIGHT_PIN_COOLDOWN then
                S.lastFightPinByKey[key] = now
                Map.recordMapEvent("PVP_FIGHT", name, classLoc or mEng.label, isSkull and -1 or numLvl, guildName)
            end
        end
    end

    local isRun = isSkull or (numLvl and numLvl >= (myLvl + C.RUN_LEVEL_DIFF)) or false
    local m = H.getMatchup(classFile)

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
            zone = H.getCurrentZone(),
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

    if S.previewActive then
        S.threats = {}
        S.previewActive = false
    end

    local maxHP, baseHP, hpPctAbove, rawTwink = H.evaluateTwinkHP(unit, classFile, numLvl)
    local isTwink = rawTwink and (VG.db.twinkAlerts ~= false)
    local lvlDiff = numLvl and (numLvl - myLvl) or nil
    local prev = S.threats[key]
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
    S.threats[key] = rec
    S.lastSpottedEnemy = rec
    if unit == "target" then
        lastAggressor = {
            name = rec.name,
            guild = rec.guild,
            level = rec.level,
            isSkull = rec.isSkull,
            classLabel = rec.classLabel,
            tier = rec.tier,
            zone = H.getCurrentZone(),
            t = now,
        }
    end

    -- Rival proximity visual flash + 60s anti-spam chat ping
    if standing == "RIVAL" and (now - (S.lastRivalChatByKey[key] or 0)) >= 60 then
        S.lastRivalChatByKey[key] = now
        rivalFlashUntil = GetTime() + 2.6
        if C_Timer and C_Timer.After then
            C_Timer.After(2.7, Radar.renderThreats)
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
        if newlyTargeting and (now - (S.lastTargetPingByKey[key] or 0)) >= 8 then
            S.lastTargetPingByKey[key] = now
            if PlaySound and SOUNDKIT then
                pcall(PlaySound, SOUNDKIT.READY_CHECK or 8960, "Master")
            end
        elseif standing ~= "TRUCE" and (not isSweep or isNew) and (isNew or (now - (S.lastPingByKey[key] or 0)) >= C.SOUND_COOLDOWN) then
            S.lastPingByKey[key] = now
            if PlaySound and SOUNDKIT then
                local highPri = (standing == "RIVAL") or isRun or isTwink or (m.tier == "MEAN")
                local kit = highPri and (SOUNDKIT.READY_CHECK or 8960) or (SOUNDKIT.IG_QUEST_LIST_OPEN or 875)
                pcall(PlaySound, kit, "Master")
            end
        end
    end

    Radar.renderThreats()
end

-- =========================================================================
-- LAST AGGRESSOR DEATH PROMPT (Zero CLEU; tracks last enemy targeting you)
-- =========================================================================
function Radar.showLastAggressorPrompt(agg)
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
        H.styleBox(f, C.COLORS.bg, C.COLORS.gold)

        local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        hdr:SetPoint("TOPLEFT", 10, -7)
        hdr:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        hdr:SetTextColor(C.COLORS.gold[1], C.COLORS.gold[2], C.COLORS.gold[3], 1)
        f._hdr = hdr

        local sub = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        sub:SetPoint("TOPLEFT", 10, -23)
        sub:SetPoint("RIGHT", -10, 0)
        sub:SetJustifyH("LEFT")
        sub:SetFont(STANDARD_TEXT_FONT, 10, "")
        sub:SetTextColor(C.COLORS.text[1], C.COLORS.text[2], C.COLORS.text[3], 1)
        f._sub = sub

        local btnRival = H.makeButton(f, "+ Mark Rival & Log Loss", 148, 20, nil)
        btnRival:SetPoint("BOTTOMLEFT", 10, 8)
        btnRival:SetActive(true)
        f._btnRival = btnRival

        local btnDismiss = H.makeButton(f, "Dismiss", 62, 20, function() f:Hide() end)
        btnDismiss:SetPoint("LEFT", btnRival, "RIGHT", 6, 0)

        local closeBtn = H.makeButton(f, "×", 18, 18, function() f:Hide() end)
        closeBtn:SetPoint("TOPRIGHT", -5, -5)

        aggPromptFrame = f
    end

    local f = aggPromptFrame
    local nk = H.normKey(agg.name)
    local existing = VG.db and VG.db.grudges and VG.db.grudges[nk]
    local lvlTxt = agg.isSkull and "?? Skull" or (agg.level and ("L" .. agg.level) or "")
    f._hdr:SetText("VIGILANCE // LAST AGGRESSOR")
    f._sub:SetText(string.format("%s (%s %s) · %s", agg.name, lvlTxt, agg.classLabel or "Enemy", agg.zone or H.getCurrentZone()))
    if existing and existing.tag == "RIVAL" then
        f._btnRival._label:SetText("Log Loss (+1 L)")
    else
        f._btnRival._label:SetText("+ Mark Rival & Log Loss")
    end
    f._btnRival:SetScript("OnClick", function()
        if not (existing and existing.tag == "RIVAL") then
            Radar.setPlayerGrudge(agg.name, "RIVAL", "Jumped me in " .. (agg.zone or H.getCurrentZone()), agg.classLabel, agg.guild)
        end
        local rec = VG.db and VG.db.grudges and VG.db.grudges[nk]
        if rec then
            rec.losses = (rec.losses or 0) + 1
            print(string.format("|cff38bdf8[Vigilance]|r Score vs %s: %dW-%dL", agg.name, rec.wins or 0, rec.losses or 0))
        end
        Radar.renderThreats()
        if Book.refreshBookFrame then Book.refreshBookFrame() end
        f:Hide()
    end)
    f:Show()
    print(string.format("|cffffd700[Vigilance]|r Last Aggressor: %s (%s %s) in %s.",
        agg.name, lvlTxt, agg.classLabel or "Enemy", agg.zone or H.getCurrentZone()))
end

function Radar.sweepVisibleNameplates()
    if not isEnemyScanNeeded() or H.isInBattleground() then return end
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    local ok, plates = pcall(C_NamePlate.GetNamePlates)
    if not ok or type(plates) ~= "table" then return end
    for _, plate in ipairs(plates) do
        local u = plate and (plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit))
        if type(u) == "string" and u ~= "" then
            Radar.inspectEnemyUnit(u, true)
        end
    end
end

