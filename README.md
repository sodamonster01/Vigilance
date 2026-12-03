# Vigilance

**Zero-CLEU World PvP threat radar, Grudge Book, World Map danger heatmap, separated World/BG PvP K/D tracker, and Battleground matchup analyzer for World of Warcraft: Forever (`1.60.1`).**

Zero external libraries, zero `COMBAT_LOG_EVENT_UNFILTERED`, and 100% ToS-compliant (no stealth detection, no coordinate/distance radar, no combat automation).

## Features
- **Minimap Ring Button (`VIG`):** Circular crimson badge opening the Grudge Book & PvP Record (`/vig book`), with hover readout of separated World PvP & Battleground K/D and Rival counts.
- **Universal 9×9 Class Matchup Engine (`/vig matchups`):** Auto-detects your class on login across all 9 Classic classes (`Warrior`, `Paladin`, `Hunter`, `Rogue`, `Priest`, `Shaman`, `Mage`, `Warlock`, `Druid`) with tuned matchup tiers (`MEAN`, `SLOG`, `GOOD`), tactical cues, live personal World PvP `W-L` vs. each class, and 1-click per-character spec overrides (`Reset Defaults` anytime).
- **World PvP Threat Radar & BG Healer Watch:** Scans visible nameplates, targets, and mouseovers (secret-value & combat guarded) with full First + Last names, matchup tier badges (`[RUN]` +6 levels / Skull, `MEAN`, `SLOG`, `GOOD`), **`[TGT YOU!]`** escalation, **`[TWINK +XX%]`** HP-vs-curve alerts, **`[HEAL]`** active Battleground healer spotter, Rival gold proximity flash + chat alert, subtle audio pings, and Zone & BG Entry Briefings (`/vig brief`).
- **Separated World PvP vs. Battleground K/D (`/vig kd`):**
  - **World PvP:** Zero-CLEU kill logging (`CHAT_MSG_COMBAT_HONOR_GAIN` + alive→dead engagement transitions with Feign Death guard) and PvP-only death attribution (never contaminated by PvE deaths), with a `KILLS | DEATHS` log inside `[BOOK]`.
  - **Battlegrounds:** Live BG match tracking (Killing Blows, Honorable Kills, Deaths, Damage, Healing, `WIN`/`LOSS`) surfaced live in the BG HUD footer and **`BG LOG`** tab.
- **Grudge Book & Enemy Guild Vendetta Rollup (`RIVALS` & `GUILDS` tabs):** Mark individual players or `<Guilds>` as **`RIVAL`** (gold alert, tracks personal `W-L`) or **`TRUCE`** (quiet cyan). Dedicated **`GUILDS`** rollup aggregates Kills, Deaths, Sightings, members, and roaming zones per enemy guild.
- **World Map PvP, Death & Rival Pin Overlay (`/vig maptest`):** Plots open-world PvP kills, PvP/PvE deaths, and skirmish pins on zone maps (`FrameLevel 2520+`) with gold **`R`** borders & Grudge W-L tooltips on Rival pins, scaled zone danger bubbles on continent maps, and **Zone Enemy Traffic** (`enemies/hr` by hour of day).
- **Class-Aware Battleground Forecast:** Scores the enemy BG roster against *your* class's counters, flags active enemy healers (`Healers (N)`), counts known Rivals, and tailors tactical verdicts.

## Quick Start
1. Copy the `Vigilance` folder into `World of Warcraft/_forever_/Interface/AddOns/`.
2. Enable **Vigilance** at Character Select.
3. Click the circular **`VIG`** icon on the minimap ring or run `/vig book` (`/vig` for all commands).

## Support
All features are 100% free and open source with no paywalls or in-game nags. If **Vigilance** saves you from a gank or tracks your rivalries and you'd like to support ongoing development of the Forever suite:

- **Patreon:** https://www.patreon.com/Vaehl

## Credits & Authors
**Authors:** **Vaehl & Vane (Gemini)**

Designed, directed, and field-tested by **Vaehl**, and co-authored in collaboration with **Vane** (Google Gemini / Antigravity). Part of the zero-library Forever suite alongside [Azeroth Meteorology](https://github.com/sodamonster01/BetaSoul), [Chronometry](https://github.com/sodamonster01/Chronometry), and [Census and Excise](https://github.com/sodamonster01/censusandexcise).
