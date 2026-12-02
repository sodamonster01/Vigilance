# Vigilance

**Zero-CLEU World PvP threat radar, Grudge Book, World Map danger heatmap, separated World/BG PvP K/D tracker, and Battleground matchup analyzer for World of Warcraft: Forever (`1.60.1`).**

Zero external libraries, zero `COMBAT_LOG_EVENT_UNFILTERED`, and 100% ToS-compliant (no stealth detection, no coordinate/distance radar, no combat automation).

## Features
- **Minimap Ring Button (`VIG`):** Draggable crimson button opening the Grudge Book & PvP Record (`/vig book`), with hover readout of separated World PvP & Battleground K/D and Rival counts.
- **Universal 9×9 Class Matchup Engine (`/vig matchups`):** Auto-detects your class on login across all 9 Classic classes (`Warrior`, `Paladin`, `Hunter`, `Rogue`, `Priest`, `Shaman`, `Mage`, `Warlock`, `Druid`) with tuned matchup tiers (`MEAN`, `SLOG`, `GOOD`), tactical cues, live personal World PvP `W-L` vs. each class, and 1-click per-character spec overrides (`Reset Defaults` anytime).
- **World PvP Threat Radar:** Scans visible nameplates, targets, and mouseovers (secret-value & combat guarded) with full First + Last names, matchup tier badges (`[RUN]` +6 levels / Skull, `MEAN`, `SLOG`, `GOOD`), **`[TGT YOU!]`** escalation, **`[TWINK +XX%]`** HP-vs-curve alerts, subtle audio pings, and encounter memory — plus clickable Filter/Sound/Radar/Preview controls right inside `[BOOK]`.
- **Separated World PvP vs. Battleground K/D (`/vig kd`):**
  - **World PvP:** Zero-CLEU kill logging (`CHAT_MSG_COMBAT_HONOR_GAIN` + alive→dead engagement transitions with Feign Death guard) and PvP-only death attribution (never contaminated by PvE deaths), with a `KILLS | DEATHS` log inside `[BOOK]`.
  - **Battlegrounds:** Live BG match tracking (Killing Blows, Honorable Kills, Deaths, Damage, Healing, `WIN`/`LOSS`) fused across scoreboard APIs + non-secret career deltas + `PLAYER_DEAD`, surfaced live in the BG HUD footer and **`BG LOG`** tab.
- **Grudge Book & Rival W–L Score:** Mark individual players or `<Guilds>` as **`RIVAL`** (always alerts, tracks personal `W-L`) or **`TRUCE`** (quiet cyan). Includes a Last Aggressor death prompt for 1-click Rival tagging.
- **World Map PvP & Death Overlay (`/vig maptest`):** Plots open-world PvP kills, PvP/PvE deaths, and skirmish pins on zone maps (`FrameLevel 2520+`) and scaled zone danger bubbles on continent maps, plus **Zone Enemy Traffic** (`enemies/hr` by hour of day).
- **Class-Aware Battleground Forecast:** Scores the enemy BG roster against *your* class's counters (e.g., Mana Drainers, Hard Kiters, Anti-Stealth/Plate, Fear Breakers, Dispel/Lockout) with tailored tactical verdicts and known-Rival counts.

## Quick Start
1. Copy the `Vigilance` folder into `World of Warcraft/_forever_/Interface/AddOns/`.
2. Enable **Vigilance** at Character Select.
3. Click **`VIG`** on the minimap ring or run `/vig book` (`/vig` for all commands).

## Support
All features are 100% free and open source with no paywalls or in-game nags. If **Vigilance** saves you from a gank or tracks your rivalries and you'd like to support ongoing development of the Forever suite:

- **Patreon:** https://www.patreon.com/Vaehl

## Credits & Authors
**Authors:** **Vaehl & Vane (Gemini)**

Designed, directed, and field-tested by **Vaehl**, and co-authored in collaboration with **Vane** (Google Gemini / Antigravity). Part of the zero-library Forever suite alongside [Azeroth Meteorology](https://github.com/sodamonster01/BetaSoul) and [Chronometry](https://github.com/sodamonster01/Chronometry).
