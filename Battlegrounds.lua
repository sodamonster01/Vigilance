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
-- 4. BATTLEGROUND ENEMY COMPOSITION FORECAST (Universal Class Matchup Analyzer)
-- =========================================================================
S.bgFrame = nil
S.lastBGData = nil
S.cachedBGEnemies = nil
S.cachedBGMatchID = nil

local function buildBGFrame()
    if S.bgFrame then return S.bgFrame end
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
    H.styleBox(f, C.COLORS.bg, C.COLORS.cyan)

    local hdr = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    hdr:SetPoint("TOPLEFT", 10, -7)
    hdr:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    hdr:SetTextColor(C.COLORS.cyan[1], C.COLORS.cyan[2], C.COLORS.cyan[3], 1)
    hdr:SetText("VIGILANCE // BG MATCHUP")
    f._hdr = hdr

    local closeBtn = CreateFrame("Button", nil, f)
    closeBtn:SetSize(16, 16)
    closeBtn:SetPoint("TOPRIGHT", -4, -4)
    local ct = closeBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ct:SetPoint("CENTER")
    ct:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    ct:SetText("×")
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    local refBtn = H.makeButton(f, "Refresh", 48, 16, function()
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
    footer:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
    f._footer = footer

    f:SetScript("OnEnter", function(self)
        local d = S.lastBGData
        if not d or d.total == 0 then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        local prof = H.getBGProfile()
        local myMeta = C.CLASS_META[H.getPlayerClassToken()]
        GameTooltip:AddLine("Vigilance — Enemy BG Roster (" .. d.total .. ") · vs. " .. (myMeta and myMeta.label or "You"), 0.22, 0.74, 0.97)
        GameTooltip:AddDoubleLine((prof.counterFull or "Key Counters") .. ":", tostring(d.drainers), 0.85, 0.90, 0.95, 0.96, 0.36, 0.36)
        if d.healers and #d.healers > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("ACTIVE HEALERS — Kill Priority (" .. #d.healers .. "):", 0.20, 0.83, 0.60)
            for hi = 1, math.min(#d.healers, 6) do
                local h = d.healers[hi]
                GameTooltip:AddDoubleLine("  [HEAL] " .. tostring(h.name),
                    string.format("%s · %s healed", tostring(h.classLabel or "?"), H.formatHP(h.heal or 0)),
                    0.89, 0.91, 0.94, 0.20, 0.83, 0.60)
            end
        end
        local function addGroup(title, list, r, g, b)
            if #list == 0 then return end
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(title .. " (" .. #list .. "):", r, g, b)
            for i = 1, math.min(#list, 10) do
                local p = list[i]
                local rivalMark = (Radar.getStanding(p.name, nil) == "RIVAL") and "|cffffd700* |r" or ""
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
    S.bgFrame = f
    return f
end

local function readEnemyBGRoster()
    local myFactionStr = H.safeCall(UnitFactionGroup, "player") or "Alliance"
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
                dmgDone = (type(info.damageDone) == "number" and not H.isSecret(info.damageDone)) and info.damageDone or 0
                healDone = (type(info.healingDone) == "number" and not H.isSecret(info.healingDone)) and info.healingDone or 0
            end
        end
        if (not name) and GetBattlefieldScore then
            local ok, bName, _, _, _, _, bFaction, _, bClass, bToken, bDmg, bHeal = pcall(GetBattlefieldScore, i)
            if ok then
                name = bName
                faction = bFaction
                classLoc = bClass
                classToken = bToken
                dmgDone = (type(bDmg) == "number" and not H.isSecret(bDmg)) and bDmg or 0
                healDone = (type(bHeal) == "number" and not H.isSecret(bHeal)) and bHeal or 0
            end
        end
        if name and (not H.isSecret(name)) and faction == enemyFactionID then
            local cleanName = tostring(name):gsub("%s*%-%s*[^%s]+$", "")
            local m = H.getMatchup(classToken or classLoc)
            local normTok = H.normalizeClassToken(classToken or classLoc)
            local isHealer = (C.HEALER_CLASSES[normTok] == true)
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
            newHealers[H.normKey(e.name)] = {
                name = e.name,
                classToken = e.classFile,
                classLabel = e.classLabel,
                heal = e.heal or 0,
                dmg = e.dmg or 0,
            }
        end
    end
    S.bgActiveHealers = newHealers
    return enemies
end

-- =========================================================================
-- BATTLEGROUND K/D & MATCH LOG (Exact Delta Sync from Live BG Scoreboard)
-- =========================================================================
S.activeBGMatch = nil
S.chatBGWinner = nil -- 1 = Alliance, 0 = Horde (parsed from BG win chat announcement)

local function safeNum(v)
    if v == nil or H.isSecret(v) then return 0 end
    local ok, n = pcall(tonumber, v)
    return (ok and type(n) == "number") and n or 0
end

function BG.getLifetimeHKs()
    if type(GetPVPLifetimeStats) ~= "function" then return nil end
    local hk = H.safeCall(GetPVPLifetimeStats)
    return (type(hk) == "number" and hk >= 0) and hk or nil
end

local function getStatNumber(statID)
    if type(GetStatistic) ~= "function" then return nil end
    local raw = H.safeCall(GetStatistic, statID)
    if type(raw) == "number" then return raw end
    if type(raw) == "string" then
        local cleaned = raw:gsub(",", ""):gsub("%s+", "")
        local n = tonumber(cleaned)
        if type(n) == "number" and n >= 0 then return n end
    end
    return nil
end

function BG.getCareerKillingBlows()
    -- 1491 = Battleground Killing Blows, 1487 = Total Killing Blows
    return getStatNumber(1491) or getStatNumber(1487)
end

function BG.readMyBGScore()
    local myFull = H.normKey(H.getFullPlayerName("player") or "")
    local myShort = H.normKey(H.safeCall(UnitName, "player") or "")
    local myGuid = H.safeCall(UnitGUID, "player")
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
    local n = (GetNumBattlefieldScores and H.safeCall(GetNumBattlefieldScores)) or 0
    if type(n) == "number" and n > 0 then
        for i = 1, n do
            if C_PvP and C_PvP.GetScoreInfo then
                local ok, info = pcall(C_PvP.GetScoreInfo, i)
                if ok and type(info) == "table" then
                    local guid = info.guid
                    local name = info.name
                    local matched = false
                    if guid and (not H.isSecret(guid)) and myGuid and guid == myGuid then
                        matched = true
                    elseif name and (not H.isSecret(name)) then
                        local cleaned = H.normKey(tostring(name):gsub("%s*%-%s*[^%s]+$", ""))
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
                if ok and bName and (not H.isSecret(bName)) then
                    local cleaned = H.normKey(tostring(bName):gsub("%s*%-%s*[^%s]+$", ""))
                    if cleaned ~= "" and (cleaned == myFull or cleaned == myShort) then
                        mergeScore(bKB, bHK, bDeaths, bDmg, bHeal)
                    end
                end
            end
        end
    end
    return best
end

function BG.isBGMatchComplete()
    if S.chatBGWinner == 0 or S.chatBGWinner == 1 then return true end
    if GetBattlefieldWinner then
        local w = H.safeCall(GetBattlefieldWinner)
        if w == 0 or w == 1 then return true end
    end
    if C_PvP and C_PvP.IsMatchComplete then
        local done = H.safeCall(C_PvP.IsMatchComplete)
        if done ~= nil then return done == true end
    end
    if C_PvP and C_PvP.GetActiveMatchState and Enum and Enum.PvPMatchState then
        local st = H.safeCall(C_PvP.GetActiveMatchState)
        if st ~= nil then
            return st == Enum.PvPMatchState.Complete or st == Enum.PvPMatchState.PostRound
        end
    end
    return false
end

function BG.getBGWinnerFaction()
    if not BG.isBGMatchComplete() then return nil end
    if S.chatBGWinner == 0 or S.chatBGWinner == 1 then return S.chatBGWinner end
    -- Prefer legacy GetBattlefieldWinner() (Forever 1.60.1 C_PvP.GetActiveMatchWinner() always returns 0!)
    if GetBattlefieldWinner then
        local w = H.safeCall(GetBattlefieldWinner)
        if w == 0 or w == 1 then return w end
    end
    return nil
end

function BG.ensureActiveBGMatch()
    if not H.isInBattleground() or not VG.db or not VG.db.pvpRecord or not VG.db.pvpRecord.bg then
        return nil
    end
    local bgName = H.getBattlegroundName()
    if not bgName then return nil end
    local bg = VG.db.pvpRecord.bg
    local log = bg.matchLog
    local now = time()

    if S.activeBGMatch and S.activeBGMatch.bgName == bgName then
        return S.activeBGMatch
    end

    -- Resume live match across mid-BG /reload if same BG within 40 min
    if #log > 0 then
        local last = log[#log]
        if type(last) == "table" and last.result == "LIVE" and last.bgName == bgName
            and (now - (last.updatedAt or last.t or 0)) <= 2400 then
            S.activeBGMatch = last
            return S.activeBGMatch
        end
    end

    local myName = H.getFullPlayerName("player") or H.safeCall(UnitName, "player") or "Player"
    local mrec = {
        id = string.format("%s:%d", H.normKey(bgName), now),
        t = now,
        updatedAt = now,
        bgName = bgName,
        kb = 0,
        hk = 0,
        deaths = 0,
        eventDeaths = 0,
        dmg = 0,
        heal = 0,
        startLifetimeHK = BG.getLifetimeHKs(),
        startStatKB = BG.getCareerKillingBlows(),
        result = "LIVE",
        char = myName,
    }
    table.insert(log, mrec)
    while #log > 200 do
        table.remove(log, 1)
    end
    bg.matches = (bg.matches or 0) + 1
    S.activeBGMatch = mrec
    return S.activeBGMatch
end

local bgSyncInProgress = false
function BG.syncBattlegroundRecord(skipBookRefresh)
    if bgSyncInProgress then return S.activeBGMatch end
    if not H.isInBattleground() or not VG.db or not VG.db.pvpRecord or not VG.db.pvpRecord.bg then
        return nil
    end
    bgSyncInProgress = true

    local m = BG.ensureActiveBGMatch()
    if not m then
        bgSyncInProgress = false
        return nil
    end

    local bg = VG.db.pvpRecord.bg
    local score = BG.readMyBGScore() or { kb = 0, hk = 0, deaths = 0, dmg = 0, heal = 0 }
    local now = time()

    -- Fuse scoreboard values with non-secret career deltas + PLAYER_DEAD counter
    local curHK = BG.getLifetimeHKs()
    local deltaLifeHK = 0
    if curHK then
        if m.startLifetimeHK == nil then m.startLifetimeHK = curHK end
        deltaLifeHK = math.max(0, curHK - m.startLifetimeHK)
    end
    local curStatKB = BG.getCareerKillingBlows()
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

    if m.result == "LIVE" and BG.isBGMatchComplete() then
        local winner = BG.getBGWinnerFaction()
        if winner == 0 or winner == 1 then
            local myFactionStr = H.safeCall(UnitFactionGroup, "player") or "Alliance"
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
                m.bgName or "Battleground", resCol, m.kb, m.hk, m.deaths, Radar.formatKD(m.kb, m.deaths)))
        end
    end

    bgSyncInProgress = false
    if (not skipBookRefresh) and Book.refreshBookFrame then Book.refreshBookFrame() end
    return m
end

function BG.hookBGScoreboardFrames()
    local targets = { _G.PVPMatchScoreboard, _G.PVPMatchResults, _G.WorldStateScoreFrame }
    for _, fr in ipairs(targets) do
        if fr and not fr._vigBGWatcher then
            local w = CreateFrame("Frame", nil, fr)
            w:SetSize(1, 1)
            w:SetPoint("TOPLEFT", fr, "TOPLEFT", 0, 0)
            w:Show()
            w:SetScript("OnShow", function()
                if H.isInBattleground() then
                    if RequestBattlefieldScoreData then pcall(RequestBattlefieldScoreData) end
                    BG.syncBattlegroundRecord()
                    C_Timer.After(0.4, VG.RefreshBGForecast)
                end
            end)
            fr._vigBGWatcher = w
        end
    end
end

function BG.summarizeAndRenderBG(enemies, isPreview)
    local f = buildBGFrame()
    local byTier = { MEAN = {}, SLOG = {}, GOOD = {} }
    local healers = {}
    local drainers = 0
    local rivalCount = 0
    for _, e in ipairs(enemies) do
        table.insert(byTier[e.tier] or byTier.SLOG, e)
        if e.drainer then drainers = drainers + 1 end
        if e.isHealer then table.insert(healers, e) end
        if Radar.getStanding(e.name, nil) == "RIVAL" then rivalCount = rivalCount + 1 end
    end
    table.sort(healers, function(a, b) return (a.heal or 0) > (b.heal or 0) end)

    local total = #enemies
    local nMean, nSlog, nGood = #byTier.MEAN, #byTier.SLOG, #byTier.GOOD
    S.lastBGData = {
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
        H.styleBox(f, C.COLORS.bg, C.COLORS.border)
        f._verdict:SetTextColor(C.COLORS.muted[1], C.COLORS.muted[2], C.COLORS.muted[3], 1)
        f._verdict:SetText("WAITING FOR ENEMY ROSTER...")
        f._counts:SetText("|cff64748bClick Refresh or open Scoreboard (Shift+Space)|r")
        f._line1:SetText("")
        f._line2:SetText("")
        if f._lineHeal then f._lineHeal:SetText("") end
        f._footer:SetText("Shift-Drag to move · Hover for enemy breakdown")
        f:Show()
        return
    end

    local prof = H.getBGProfile()
    local meanPct = (nMean / total) * 100
    local goodPct = (nGood / total) * 100
    local vCol, vTxt
    if meanPct >= 50 then
        vCol = C.COLORS.crimson
        vTxt = prof.hardVerdict or "TOUGH LOBBY — Hug Pillars & Peel"
    elseif goodPct >= 45 and nGood > nMean then
        vCol = C.COLORS.emerald
        vTxt = prof.goodVerdict or "FAVORABLE LOBBY — Push Tempo!"
    else
        vCol = C.COLORS.amber
        vTxt = prof.mixedVerdict or "MIXED SKIRMISH — Pick Your Targets"
    end

    H.styleBox(f, C.COLORS.bg, vCol)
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
                table.insert(hParts, string.format("%s (%s)", healers[hi].name, H.formatHP(healers[hi].heal or 0)))
            end
            if #healers > 2 then table.insert(hParts, "+" .. (#healers - 2)) end
            f._lineHeal:SetText("|cff34d399Healers (" .. #healers .. "):|r " .. table.concat(hParts, ", "))
        else
            f._lineHeal:SetText("|cff64748bHealers: watching scoreboard...|r")
        end
    end
    if (not isPreview) and S.activeBGMatch then
        f._footer:SetText(string.format("You: |cff34d399%d KB|r · %d HK · |cfff87171%d D|r  |cff64748b(%d foes · Hover)|r",
            S.activeBGMatch.kb or 0, S.activeBGMatch.hk or 0, S.activeBGMatch.deaths or 0, total))
    else
        f._footer:SetText(string.format("Enemy team: %d scanned · Hover for roster · Shift-Drag", total))
    end
    f:Show()
end

function VG.RefreshBGForecast()
    if not H.isInBattleground() then
        if not S.previewActive then
            S.cachedBGEnemies = nil
            S.cachedBGMatchID = nil
            if S.bgFrame then S.bgFrame:Hide() end
        end
        return
    end
    BG.syncBattlegroundRecord()
    -- BG Forecast & HUD breaker OFF: match log / BG K/D keep syncing above, but the HUD,
    -- roster forecast and [HEAL] healer spotter stand down.
    if VG.db and VG.db.bgForecast == false then
        S.bgActiveHealers = {}
        S.lastBGData = nil
        if S.bgFrame then S.bgFrame:Hide() end
        return
    end
    local enemies = readEnemyBGRoster()
    local curMatchID = (S.activeBGMatch and S.activeBGMatch.id) or H.getCurrentZone()
    if #enemies > 0 then
        S.cachedBGEnemies = enemies
        S.cachedBGMatchID = curMatchID
    elseif S.cachedBGEnemies and #S.cachedBGEnemies > 0 and S.cachedBGMatchID == curMatchID then
        -- Scoreboard faction filter is likely set to our own team (e.g. Alliance tab on Shift+Space):
        -- preserve cached enemy roster for this match and re-evaluate live matchup tiers.
        local refreshed = {}
        for _, e in ipairs(S.cachedBGEnemies) do
            local m = H.getMatchup(e.classFile or e.classLabel)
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
        S.cachedBGEnemies = refreshed
        enemies = refreshed
    end
    BG.summarizeAndRenderBG(enemies, false)
end

