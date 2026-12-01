# Vigilance — HANDOFF (v0.7.0)

**Target Client:** World of Warcraft: Forever (`1.60.1`, `## Interface: 16001`)  
**Live Workspace Path:** `World of Warcraft/_forever_/Interface/AddOns/Vigilance/`  
**SavedVariables:** `VigilanceDB` (live-exported to Waystone via `wow_bridge.py` at `/vigilance.json`)  
**Footprint:** 1 standalone Lua module (`Vigilance.lua`, ~3,440 lines, zero external libraries, zero `COMBAT_LOG_EVENT_UNFILTERED`).

---

## Purpose & Matchup Charter (Tuned for Vaehl's Shockadin Paladin — Vigil Andorhal, L37)
- **RUN (Danger Red — Level Gap Override):** Any enemy player **+6 levels or higher** above you up through **`??` Skull** (overrides class tier on HUD sort, border, chime, and tooltips)
- **MEAN (Crimson — Kite / Mana Drain / Dispel):** `Warlock`, `Mage`, `Hunter`, `Priest`
- **SLOG (Amber — Even / Attrition):** `Druid`, `Shaman`
- **GOOD (Emerald — Favorable Brawl):** `Rogue`, `Warrior`, `Paladin`

---

## Features (v0.7.0)
0. **Minimap Ring Button (`VIG`) & Separated World PvP vs. Battleground K/D Record (`VigilanceDB.pvpRecord`):**
   - Draggable crimson **`VIG`** minimap ring button (`28×28`, default angle `144°` directly below AzMet's `AM` button at `115°`, toggleable via `/vig minimap`). Left-click opens `[BOOK]`, right-click jumps straight to `BG LOG` (in BG) or `WORLD PVP` (open world), hover displays live separated World PvP K/D, Battleground KB/HK-D & W-L, and Grudge counts.
   - **Separated PvP Kill/Death Tracking:**
     - **World PvP (`pvpRecord.world`):** Auto-backfilled from existing `kills` & `PVP_DEATH` map events; records every open-world PvP kill and every open-world PvP death attributed to an enemy player (via `lastAggressor` / `engaged` fallback — PvE deaths never contaminate PvP totals), browsable in `[BOOK] -> WORLD PVP` with a `KILLS | DEATHS` toggle.
     - **Battlegrounds (`pvpRecord.bg`):** Exact delta sync from `C_PvP.GetScoreInfo` / `GetBattlefieldScore` (`killingBlows`, `honorableKills`, `deaths`, `damageDone`, `healingDone`) + `GetBattlefieldWinner()` (`WIN`/`LOSS`), reload-safe mid-match, surfaced live in the BG HUD footer, in the persistent `[BOOK]` Scoreboard Strip, in the dedicated **`BG LOG`** tab (`/vig bglog`), and via `/vig kd`.
1. **World Map Death & PvP Heatmap Overlay (`VigilanceDB.mapEvents`, `/vig maptest`):**
   - Taint-free overlay parented to `WorldMapFrame:GetCanvas()` (`FrameLevel 2520+` so pins stay cleanly above Blizzard explored-map overlay patches) + unzoomed `BOTTOMLEFT` corner toolbar (`ALL | PVP | DEATHS | OFF`) on `WorldMapFrame.ScrollContainer` hooked via `OnShow` + `hooksecurefunc(WorldMapFrame, "OnMapChanged", ...)`.
   - Records exact `(uiMapID, x, y)` coordinates on open-world **PvP Kills** (emerald pin), **PvP Deaths** (crimson skull), **PvE Deaths** (silver skull), and **PvP Skirmishes** (amber pin, 120s per-enemy cooldown).
   - **Zone Maps:** plots exact `(x, y)` pins with hover stories (opponent, level, spot, time ago).
   - **Continent / World Maps:** uses `C_Map.GetMapRectOnMap` to automatically project scaled, color-coded **zone heat bubbles** over every active zone (hover for kills, PvP/PvE deaths, skirmishes, and Enemy Traffic `/hr`; click a bubble to zoom straight into that zone).
2. **Nearby Enemy Threat Banner (World PvP):**
   - Watches `NAME_PLATE_UNIT_ADDED`, `UNIT_TARGET`, `UPDATE_MOUSEOVER_UNIT`, `PLAYER_TARGET_CHANGED`, plus a lightweight 2s visible-nameplate sweep (all guarded with `pcall` + `issecretvalue()`).
   - Flags unstealthed enemy players at or above your level (plus `??` skulls, any tagged `RIVAL`, and anyone actively targeting you) with full **First + Last** names (`GetUnitName(unit, true)`), Shockadin matchup tier, and subtle chime (18s per-player cooldown). Auto-fades 14s after leaving view.
   - Right-click any HUD row to cycle `RIVAL -> TRUCE -> Clear`; hover any row for `<Guild>`, HP vs class average, Grudge note, and encounter history.
   - Automatically suppressed inside Battlegrounds.
3. **Zone Enemy Traffic Heatmap (`VigilanceDB.traffic`, `/vig traffic` — Waystone Ready):**
   - Buffers open-world minutes spent and unique enemy-only sightings (15-minute per-enemy per-zone dedupe so AFK players don't skew counts) per `(zone, localHour 0–23)` in session memory, then flushes into `VigilanceDB.traffic` on `PLAYER_LOGOUT` (logout or `/reload`).
   - Normalizes sightings into **`enemies / hr`** across `Night` (00–05), `Morn` (06–11), `Aftn` (12–17), and `Prime` (18–23) plus busiest/quietest hours on hover in the **`TRAFFIC`** tab of `/vig book` (and exported via `/vigilance.json` on `wow_bridge.py`).
4. **World PvP Kill Log (`VigilanceDB.kills`, `/vig kills`, `/vig kill [note]` — Waystone Ready):**
   - Zero `COMBAT_LOG_EVENT_UNFILTERED`: combines `CHAT_MSG_COMBAT_HONOR_GAIN` parsing + `UNIT_HEALTH` alive→dead transitions on engaged enemies (with `UnitIsFeignDeath` Hunter guard and 20s deduplication/merging) + `/vig kill [note]` manual fallback.
   - Tracks engagement *before* the HUD level filter so lower-level kills (e.g. L33 vs L35) still capture full metadata.
   - Records `id`, `t`, `victim`, `guild`, `classFile`, `classLabel`, `level`, `isSkull`, `myLevel`, `relLevel` (`level - myLevel`), `zone`, `subZone`, `char`, `tier`, `isTwink`, `hk`, `standing`, and `note` (capped at 500 entries).
   - Auto-increments `wins` on matching `RIVAL` entries in the Grudge Book.
   - Viewed in the **`KILL LOG`** tab of `/vig book` (or directly via `/vig kills`) and served over Tailscale by `wow_bridge.py` at **`/vigilance.json`** for automatic Waystone import.
5. **Twink Alert (`[TWINK +XX%]`):**
   - Compares enemy player max HP (`UnitHealthMax`) against a Classic Vanilla class-by-level expected quest-green HP curve (Cloth / Medium / Heavy, plus a `1.45x` Bear Form adjustment for Rage-bar Druids).
   - Flags any Level 15+ enemy sitting **`>= +30%` above expected class/level HP** with a bright **`[TWINK +XX%]`** tag, sharper alert chime, and exact HP-vs-baseline receipt on hover.
6. **Last Aggressor Death Prompt & Personal `W–L` Rivalry Score:**
   - Zero `COMBAT_LOG_EVENT_UNFILTERED` — remembers the last enemy player who targeted you (or was your active hostile target) within 30s before `PLAYER_DEAD`.
   - On death in World PvP, pops a compact **`VIGILANCE // LAST AGGRESSOR`** card with 1-click **`+ Mark Rival & Log Loss`** (or **`Log Loss (+1 L)`** if already a Rival).
   - `/vig book` displays personal **`W–L`** scores (`2W-1L`) on Rivals with inline **`+W`** and **`+L`** buttons.
7. **Grudge Book (`RIVAL` / `TRUCE` + `<Guild>` Tags) (`/vig book`):**
   - Persistent `VigilanceDB.grudges` and `VigilanceDB.guildGrudges` with custom notes.
   - `RIVAL` players/guilds always bypass the level filter, sort to the top with a gold `[RIVAL]` badge, and highlight in World PvP, enemy unit tooltips, and Battleground rosters.
   - `TRUCE` players/guilds show quietly in cyan `[TRUCE]` without triggering alert chimes.
8. **"Targeting YOU!" Escalation (`[TGT YOU!]`):**
   - Detects `UnitIsUnit(unit .. "target", "player")` on visible enemy nameplates/targets and immediately escalates that row to gold `[TGT YOU!]` at the top of the HUD with a sharper alert chime.
9. **Lightweight Encounter Memory (`VigilanceDB.seen`, capped at 300 entries):**
   - Quietly tracks every spotted enemy player's `<Guild>`, last level, last zone, previous zone, and encounter count (10-minute gap or zone change increments count).
10. **Battleground Enemy Composition Forecast:**
    - Reads the enemy BG roster via `C_PvP.GetScoreInfo` (with `GetBattlefieldScore` fallback) on `UPDATE_BATTLEFIELD_SCORE`.
    - Classifies the lobby into **`BRAWL LOBBY`**, **`MIXED SKIRMISH`**, or **`KITE / DRAIN HELL`**, counts mana drainers (`Hunter`/`Warlock`/`Priest`) and known `RIVAL`s, and shows the full enemy class roster on hover.

## Forever 1.60.1 Safety Rules
- Never register `COMBAT_LOG_EVENT_UNFILTERED`.
- Always wrap `GetUnitName`, `UnitPVPName`, `UnitName`, `UnitLevel`, `UnitClass`, `UnitHealthMax`, `UnitPowerType`, `UnitIsPlayer`, `UnitIsEnemy`, `UnitIsDeadOrGhost`, `UnitIsUnit`, and `GetGuildInfo` in `pcall` + `issecretvalue()` checks.
- **First + Last Names on Forever 1.60.1:** `UnitName(unit)` returns only the first name (`"Vigil"`), while `GetUnitName(unit, true)` returns the full name (`"Vigil Andorhal"`). Always prefer `GetUnitName(unit, true)` for player display names.
- **World Map Overlay `FrameLevel >= 2500`:** Explored map patches draw around `FrameLevel ~2000`, so always keep `VigilanceMapOverlay` and pins at `2520+` and anchor toolbars to `WorldMapFrame.ScrollContainer` (`BOTTOMLEFT`, opposite AzMet's `BOTTOMRIGHT` node toolbar).
- Strictly ToS-compliant: no stealth detection, no enemy coordinate/distance radar, no combat automation, no SecureActionButton combat taint.

---

## Future Roadmap
- [ ] **Rival Proximity Ping:** Subtle audio + visual flash when a marked `RIVAL` crosses target/mouseover/nameplate range (zero CLEU).
- [ ] **Rival-Tagged Map Pins & Zone Danger Entry Banner:** Stamp Rival names/W-L scores directly on PvP map pins and display a brief zone-entry enemy traffic summary (`enemies/hr`) on entering contested zones.
