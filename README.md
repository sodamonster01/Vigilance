# Vigilance

**Zero-CLEU World PvP threat radar, Grudge Book, Rival-tagged World Map danger overlay, separated World/BG PvP K/D tracker, and Battleground matchup analyzer for World of Warcraft: Forever (`1.60.1`).**

Zero external libraries, zero `COMBAT_LOG_EVENT_UNFILTERED`, and 100% ToS-compliant (no stealth detection, no coordinate/distance radar, no combat automation).

**Links:** [CurseForge](https://www.curseforge.com/wow/addons/vigilance) · [GitHub](https://github.com/sodamonster01/Vigilance) · [Patreon](https://www.patreon.com/Vaehl)

## Features
- **Modular Breaker Panel (Top-Right Gear Icon / `/vig breakers` / `Esc -> Options -> AddOns`):** Fully modular — flip modules ON (green) or OFF (grey) immediately (Threat Radar HUD, Audio Pings, Target-You Escalation, Twink Alerts, Rival Chat Pings, Zone/BG Briefings, World Map Pins, Enemy Traffic, K/D Logging, BG HUD, Tooltips, live **Shift-Only Tooltips**, opt-in **Login Chat Banner**, Minimap Icon) with hover descriptions plus **`ALL ON`**, **`MINIMAL`**, **`DEFAULTS`**, and **`RESET POS`** controls. Quiet on login by default.
- **Minimap Ring Button (`VIG`):** Circular crimson badge opening the Grudge Book & PvP Record (`/vig book`), with hover readout of separated World PvP & Battleground K/D and Rival counts.
- **Universal 9×9 Class Matchup Engine (`/vig matchups`):** Auto-detects your class on login across all 9 Classic classes (`Warrior`, `Paladin`, `Hunter`, `Rogue`, `Priest`, `Shaman`, `Mage`, `Warlock`, `Druid`) with tuned matchup tiers (`MEAN`, `SLOG`, `GOOD`), tactical cues, live personal World PvP `W-L` vs. each class, and 1-click per-character spec overrides (`Reset Defaults` anytime).
- **World PvP Threat Radar & BG Healer Watch:** Scans visible nameplates, targets, and mouseovers (secret-value & combat guarded) with full First + Last names, matchup tier badges (`[RUN]` +6 levels / Skull, `MEAN`, `SLOG`, `GOOD`), **`[TGT YOU!]`** escalation, **`[TWINK +XX%]`** HP-vs-curve alerts, **`[HEAL]`** active Battleground healer spotter, Rival gold proximity flash + toggleable chat alert (`/vig rivalping`), subtle audio pings, and Zone & BG Entry Briefings (`/vig brief`).
- **Separated World PvP vs. Battleground K/D (`/vig kd`):**
  - **World PvP:** Zero-CLEU kill logging (`CHAT_MSG_COMBAT_HONOR_GAIN` + alive-to-dead engagement transitions with Feign Death guard) and PvP-only death attribution (never contaminated by PvE deaths), with a `KILLS | DEATHS` log inside `[BOOK]`.
  - **Battlegrounds:** Live BG match tracking (Killing Blows, Honorable Kills, Deaths, Damage, Healing, `WIN`/`LOSS`) surfaced live in the BG HUD footer and **`BG LOG`** tab.
- **Grudge Book & Enemy Guild Vendetta Rollup (`RIVALS` & `GUILDS` tabs):** Mark individual players or `<Guilds>` as **`RIVAL`** (gold alert, tracks personal `W-L`) or **`TRUCE`** (quiet cyan). Dedicated **`GUILDS`** rollup aggregates Kills, Deaths, Sightings, members, and roaming zones per enemy guild.
- **World Map PvP, Death & Rival Pin Overlay (`/vig maptest`):** Plots open-world PvP kills, PvP/PvE deaths, and skirmish pins on zone maps (`FrameLevel 2520+`) with gold **`R`** borders & Grudge W-L tooltips on Rival pins, scaled zone danger bubbles on continent maps, and **Zone Enemy Traffic** (`enemies/hr` by hour of day — also read by **Chronometry** for route danger warnings).
- **Traffic evidence:** Zone briefings and traffic/map tooltips show a time-weighted rate for up to the last two prospectively recorded visits, with sighting counts, duration, recency and partial/low-sample labels. Tracking starts on zone entry; login, reload or re-enabling tracking starts a partial visit, and leaving, entering an instance, logout/reload or disabling tracking ends one. Interrupted visits are marked partial. Only open-world time is recorded, with sightings deduplicated per enemy and zone for 15 minutes across visits. Visits are saved on normal logout/reload; an abrupt disconnect may lose visits since the last save. Older aggregate zone/hour data has no visit dates and is not backfilled. Under 10 minutes is a low sample; missing or low traffic does not mean safe. Aggregate sightings can credit a minimum of one minute.
- **Class-Aware Battleground Forecast:** Scores the enemy BG roster against *your* class's counters, flags active enemy healers (`Healers (N)`), counts known Rivals, and tailors tactical verdicts.

## Quick Start
1. Install via [CurseForge](https://www.curseforge.com/wow/addons/vigilance) or copy the `Vigilance` folder from [GitHub](https://github.com/sodamonster01/Vigilance) into `World of Warcraft/_forever_/Interface/AddOns/`.
2. Enable **Vigilance** at Character Select.
3. Click the circular **`VIG`** icon on the minimap ring or run `/vig book` (`/vig` for all commands).

## The Forever Zero-Library Suite
All four addons are 100% standalone, zero-library, zero-CLEU, and share a unified circular minimap ring (`AM` · `VIG` · `CHR` · `CEN`) with optional read-only cross-addon synergies:

| Addon | Focus | Links |
| :--- | :--- | :--- |
| **Azeroth Meteorology** | AH economy, DE snipes, craft profit, gathering pins & live Farm Heatmap | [CurseForge](https://www.curseforge.com/wow/addons/azeroth-meteorology) · [GitHub](https://github.com/sodamonster01/BetaSoul) |
| **Vigilance** | Zero-CLEU World PvP radar, Grudge Book, Rival map pins & BG forecast | [CurseForge](https://www.curseforge.com/wow/addons/vigilance) · [GitHub](https://github.com/sodamonster01/Vigilance) |
| **Chronometry** | Flight/boat router, cross-alt FP matrix, tempo tracker & AM Farm Hotspots | [CurseForge](https://www.curseforge.com/wow/addons/chronometry) · [GitHub](https://github.com/sodamonster01/Chronometry) |
| **Census and Excise** | Passive organic realm demographics, guild charters & BG roster clipboard | [CurseForge](https://www.curseforge.com/wow/addons/census-and-excise) · [GitHub](https://github.com/sodamonster01/censusandexcise) |

## Support
Every addon in the Forever suite is **100% free and open source** — no paywalls, no locked features, and no in-game nags. If **Vigilance** saves you from a gank or tracks your rivalries and you'd like to fuel ongoing development across all four addons:

- **Patreon:** https://www.patreon.com/Vaehl

## Credits & Authors
**Authors:** **Vaehl & Vane (Gemini)**

Designed, directed, and field-tested by **Vaehl**, and co-authored in collaboration with **Vane** (Google Gemini / Antigravity).
