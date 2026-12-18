# An engine theater's master is made at height zero

**The fact.** `createTheater(table, location, …)` places every row of a theater table under one
hidden master object, `object/intangible/theater/base_theater.iff`. Read in the source:

- **The master is made at height 0**, whatever the height of the point given, and is not saved.
- **Each row's object is made at the master's position plus the row's offset** (`x`, `y`, `z` of
  the table), a few per server frame, and is not saved either.
- **An object is moved onto the ground only if its shared template snaps to the terrain.** The
  static base does not (`snapToTerrain = false`), so gravestones, fire pits and particle effects
  would not; the tangible base does.
- **Destroying the master destroys every object it made.**

**Seen in game, and it does not match the reading.** On a test server, `createTheater` of
`datatables/theater/event_perk/crashed_xwing.iff` with `TLT_none` at a point where the ground was
at height 5.0, then heights read on the server:

| Object | Row `y` | Height read | Ground |
|---|---|---|---|
| the master, `base_theater.iff` | | 0.0 | 5.0 |
| `object/static/structure/general/xwing.iff` | 0 | 5.0 | 5.0 |
| `pt_sparks_small.iff` | 3.02 | 8.02 | 5.0 |
| `pt_lair_med_burn.iff`, `pt_poi_broken_electronics.iff` | 2.82 | 7.82 | 5.0 |

The master was at 0, but every object stood at the ground plus its row's offset, although all four
are statics that do not snap. Why is *unverified* (one table, one flat point, no client looking).
All five objects were unsaved, and five seconds after `destroyObject` of the master none existed.
Not seen: a table of statics only (`graveyard`, `fire_pit`), a slope, and what a client draws.

**Source.** `src:` is a path in SWG-Source/src.

- `src:engine/server/library/serverScript/src/shared/ScriptMethodsObjectCreate.cpp`, the
  namespace function `createTheater` (line 196): the place is found by `TLT_getGoodLocation` or
  `TLT_flatten` (lines 262-286), then the master is made at `(x, 0, z)` with `persisted` false
  (lines 293-294).
- `src:engine/server/library/serverGame/src/shared/object/IntangibleObject.cpp`,
  `IntangibleObject::alter` (line 205): each object at the master's position plus its row
  (lines 236-238), unsaved, until `[GameServer] theaterCreationLimitMilliseconds` (default 25,
  `ConfigServerGame.cpp:340`) is spent in a frame (lines 230-234);
  `IntangibleObject::onPermanentlyDestroyed` (lines 356-382) destroys them.
- `src:engine/server/library/serverGame/src/shared/object/ServerObject.cpp:1356-1364`: placed on
  the terrain only when `getSharedTemplate()->getSnapToTerrain()`.
- `sku.0/sys.shared/compiled/game/object/static/base/shared_static_base.tpf:16`
  (`snapToTerrain = false`), `object/tangible/base/shared_tangible_base.tpf:21` (`true`).
- The natives: `script/base_class.java:6764-6814`. A game use:
  `script/systems/event_perk/event_perk_deed.java:206`.
- Not the same thing: `script/library/theater.java` builds lair camps, chosen in
  `script/systems/npc_lair/npc_lair.java:33-44` for a lair type whose name holds `theater`.

**What it means.** Before offering a theater table to anyone, place it on a test server where the
ground is well above 0, and read each object's height on the server. Do not rely on either the
reading or the one measurement above for a table that was not measured.
