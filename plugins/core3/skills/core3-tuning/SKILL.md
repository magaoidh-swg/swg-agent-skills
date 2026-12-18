---
name: core3-tuning
description: Where gameplay rates and feature switches live in SWGEmu Core3 (Pre-CU) and how to change one - manager Lua globals (XP, buffs, loot tiers and skill mods, junk value, resources, travel, faction, starting credits, FRS), Core3.* config keys in config.lua and config-local.lua, screenplay tables (Jedi village phases), per-template values (loot drop chance), and how loot rolls really work. Use before changing how a Core3 server plays, when asked what can be tuned, or when a config change seems to have no effect.
---

# Tuning a Core3 server

Paths are in [swgemu/Core3](https://github.com/swgemu/Core3), branch `unstable`, under
`MMOCoreORB/`. Lines move: search for the named key.

## Four kinds of setting

1. **Manager Lua globals.** `bin/scripts/managers/*.lua` are run once by their C++ manager when
   it loads, and read as globals (for example `PlayerManagerImplementation::loadLuaConfig`,
   `src/server/zone/managers/player/PlayerManagerImplementation.cpp:237-254`;
   `LootManagerImplementation::loadConfigData`, `LootManagerImplementation.cpp:65`). Changing a
   global from a screenplay does nothing: the manager's Lua state is its own. Edit the file, or override it where the manager
   offers a custom file: `FactionManager` runs `scripts/custom_scripts/managers/faction_manager.lua`
   after the stock one (`src/server/zone/managers/faction/FactionManager.cpp:22`), and the
   schematic map loads `scripts/custom_scripts/managers/crafting/schematics.lua`
   (`src/server/zone/managers/crafting/schematicmap/SchematicMap.cpp:37`). Other managers have
   no such hook upstream. A change applies at restart (or at that manager's reload, where one
   exists).
2. **`Core3.*` config keys.** `bin/conf/config.lua`, then `bin/conf/config-local.lua` on top
   of it (`src/conf/ConfigManager.cpp:33-47`). Feature switches and limits. The files are read
   only at startup, so an edit applies at restart. Many getters cache the value on first read
   (the `cached…` statics in `src/conf/ConfigManager.h`) and read it again only when a value is
   set while the server runs (`configVersion`, `ConfigManager.h:180-196`; for example the
   console's `setpvpmode`).
3. **Screenplay tables.** Fields of a screenplay's table, such as
   `VillageJediManagerTownship.VILLAGE_PHASE_DURATION`
   (`bin/scripts/screenplays/village/village_jedi_manager_township.lua:12`). Retune from a
   custom screenplay that loads after it.
4. **Per-template values.** Set on each creature, loot group or schematic template, with no
   global multiplier: the corpse loot drop chance is the `lootChance` of each entry of a
   mobile's `lootGroups`, out of 10,000,000 (for example
   `bin/scripts/mobile/tatooine/canyon_krayt_dragon.lua:42`).

## Where things live

| Area | Setting | Kind | Notes |
|---|---|---|---|
| XP | `globalExpMultiplier`, `groupExpMultiplier` (`managers/player_manager.lua:57-60`) | Lua | Read at `PlayerManagerImplementation.cpp:254` |
| Entertainer and medic buffs | `performanceBuff`, `medicalBuff`, `performanceDuration`, `medicalDuration` (`player_manager.lua:51-54`) | Lua | |
| Datapad storage | `baseStoredCreaturePets`, `baseStoredFactionPets`, `baseStoredDroids`, `baseStoredVehicles`, `baseStoredShips` (`player_manager.lua:64-68`) | Lua | |
| Starting credits | `startingCash`, `startingBank` (`managers/player_creation_manager.lua:4-7`) | Lua | New characters only |
| Loot tiers | `levelChance`, `baseChance`, `yellowChance`, `exceptionalChance`, `legendaryChance` (`managers/loot_manager.lua:44-50`) | Lua | Not "1 in N": see below |
| Skill mods on loot | `skillModChance` (`loot_manager.lua:59`) | Lua | See below |
| Junk value | `junkValueModifier` (`loot_manager.lua:79`) | Lua | Multiplies a junk item's min and max value (`LootManagerImplementation.cpp:281`) |
| Resources | `averageShiftTime`, `aveduration`, `spawnThrottling`, `lowerGateOverride`, `randompoolsize` (`managers/resource_manager.lua:49-114`) | Lua | `spawnThrottling` 90 and `lowerGateOverride` 1000 are already the most generous ends of their ranges. Quality changes affect new spawns only |
| Travel | `shuttleportAwayTime`, `starportAwayTime` (`managers/planet/planet_manager.lua:44-45`) | Lua | Ticket prices are in the client's datatable |
| Faction per kill | `adjustFactor` per faction (`managers/faction_manager.lua`, described at line 10) | Lua | Override in `custom_scripts/managers/faction_manager.lua` |
| Spawn regions | `managers/planet/<planet>_regions.lua` | Lua | |
| Lair spawn pacing | `Core3.Regions.minimumLairSpawnInterval` (default 5000 ms), `Core3.Regions.spawnCheckRange` (64 m) (`src/conf/ConfigManager.h:742`, `:794`) | Config | Wild spawning happens as players move; nothing scales by player count |
| Force Sensitive village | `VillageJediManagerTownship.VILLAGE_PHASE_DURATION`, three weeks | Screenplay | The phase is scheduled as a server event at startup (`village_jedi_manager_township.lua:21`): an existing event keeps its time until it is scheduled again |
| FRS | `managers/jedi/frs_manager.lua` | Lua | |
| Jedi progression | `managers/jedi/jedi_manager.lua`, with `village_`, `hologrind_` and `custom_jedi_manager.lua` beside it | Lua | |
| Features | `Core3.PlayerManager.AdvancedWaypoints` (`WaypointCommand.h:18`), `Core3.PlayerManager.GalaxyWideGrouping` (`GroupManager.cpp:45`), `Core3.PlayerManager.WipeFillingOnClone` (`PlayerManagerImplementation.cpp:1880`), `Core3.StructureManager.EnhancedFurnitureRotate` (`RotateFurnitureCommand.h:30`), `Core3.PlayerObject.AlwaysSafeLogout` (`PlayerObjectImplementation.cpp:2347`), `Core3.PlayerCreationManager.EnableTutorial` (`PlayerCreationManager.cpp:379`), `Core3.SameAccountTipsAreFree` (`TipCommand.h:104`), `Core3.JTL.JTLEnabled` (`ConfigManager.h:841`) | Config | All default to off |
| Keep off | `Core3.PvpMode` (`ConfigManager.h:310`; also the console's `setpvpmode`), `Core3.Tweaks.StructureObject.DestoryOrphans` (sic; `StructureObjectImplementation.cpp:228`, deletes structures it takes for orphans), `Core3.AuctionManager.Startup.ExpireInvalid` (`AuctionManagerImplementation.cpp:440`, expires auctions at startup) | Config | |

## How loot rolls work

`System::random(n)` returns 0 to n. The roll is "random(N) ≤ chance", not "1 in N":

- **Tier.** `chance = getLevelRankValue(max(level - 50, 0), 0, 0.35) × levelChance`
  (`src/server/zone/managers/loot/LootManagerImplementation.cpp:401`). Legendary rolls first
  (`random(legendaryChance) <= chance`, line 404), then exceptional (line 406). Below creature
  level 50 the chance is 0, and the odds are then 1 in (N + 1).
- **Yellow and plain stats** per item: `random(yellowChance) <= chance`, else
  `random(baseChance) <= chance` (lines 1064-1066).
- **Skill mods**: `chance = getLevelRankValue(level, 0.2, 0.9) × modifier × levelChance`
  against `random(skillModChance)` (lines 579-580); the margin picks one to three mods
  (lines 583-594). A small `skillModChance` gives mods nearly always.
- **Whether a corpse drops loot at all**: each entry of the mobile's `lootGroups` rolls on its
  own, `random(10000000)` against the entry's `lootChance`; a won roll picks one group by the
  groups' `chance` values, which add up to 10,000,000
  (`LootManagerImplementation::createLootFromCollection`, lines 695-743).

Measure before you claim an effect: generate loot into a test inventory from the console and
count the tiers (skill `core3-server`).

## Traps

- **`config-local.lua` must run on its own, or no configuration is applied.** If it fails,
  `ConfigManager::loadConfigData` logs `ConfigManager failed to parse conf/config-local.lua` and
  returns before it reads any value (`ConfigManager.cpp:41-44`); `ServerCore::processConfig`
  logs `missing config file.. loading default values` (`src/server/ServerCore.cpp:1128-1131`)
  and the server starts with every `Core3.*` key at its compiled default, `config.lua`'s
  included. Create every table you index (`Core3.X = Core3.X or {}`), and check the file with
  `lua5.3 -e 'Core3 = {}' config-local.lua` before you restart. After a restart, grep the log
  for `failed to parse`.
- **Two settings are read but change nothing.**
  - `maxSpawnQuantity` (`managers/resource_manager.lua:80`) is read in
    `ResourceManagerImplementation::loadConfigData`
    (`src/server/zone/managers/resource/ResourceManagerImplementation.cpp:110`) and stored by
    `ResourceSpawner::setSpawningParameters` in `maxSpawnAmount` (`ResourceSpawner.cpp:109`),
    which no other code reads. To change how many resources spawn, use `spawnThrottling` and
    the pool sizes instead.
  - `bin/conf/features.lua` would be run by `Features::loadFeatures`
    (`src/server/features/Features.cpp:13`), but nothing calls `loadFeatures`: `ServerCore`
    declares a `features` member, sets it to `nullptr` (`src/server/ServerCore.cpp:94`) and never
    creates it. Feature switches are `Core3.*` config keys (the table above).
- Changing a value the client displays (a capacity, a cap) can confuse players; prefer slowing
  a timer to raising a cap.
