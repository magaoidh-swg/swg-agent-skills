# Line of sight to a point is cached by its x

**The fact.** `canSee(obj_id, location)` does not answer for the point you give it. It answers
for a 5 m strip of x, for 1.5 seconds, with the first answer anyone got there:

- The game keeps one answer per looker and target, the target's x, y and z rounded toward zero to
  5 m. But the map's key compares the scene, the cell and **x only**, so for one looker every point
  with the same rounded x, anywhere along z and at any height, is the same entry.
- The entry lives 1.5 s from the start of the frame that made it, and is removed only at the start
  of a later frame. Every call made in one frame (one script, one console command) shares it.
- Rounding is `fmod`, toward zero: the strip touching x = 0 is 10 m wide (-5 to 5).
- A location with no cell is a point of the open world, even inside a building. The ray is tested
  against the cell's extent, the collision extents of objects in that cell, and portals; going
  through a door into a cell other than the target's counts as a miss.
- Terrain is not tested: `ignoreTerrainLos` is true unless the config sets it. Hills never hide a
  point.
- It looks from the looker's head: the centre of its collision extent plus 1.5 times its radius for
  an upright player, at least 0.8 m above its feet. It answers **yes** when the looker does not
  exist or the location cannot be read.

So a script that asks several points near each other, behind a wall and in front of it, gets the
answer of whichever it asked first for all of them.

**Source.** In [SWG-Source/dsrc](https://github.com/SWG-Source/dsrc) and
[SWG-Source/src](https://github.com/SWG-Source/src):

- `script/base_class.java:17763`, `canSee(obj_id, location)` → `_canSee`, registered in
  `src:engine/server/library/serverScript/src/shared/ScriptMethodsWorldInfo.cpp:144`;
  `ScriptMethodsWorldInfoNamespace::canSeeLocation` (`:1606-1633`) returns true for a missing
  looker or an unreadable location, else calls `ServerObject::checkLOSTo(Location)`
  (`src:engine/server/library/serverGame/src/shared/object/ServerObject.cpp:1702`).
- `src:engine/server/library/serverGame/src/shared/object/LineOfSightCache.cpp`:
  - `LineOfSightCacheNamespace` (`:34-36`): the cache is a
    `std::map<std::pair<Object const *, Location>, bool>`.
  - `LineOfSightCache::checkLOS(Object const &, Location const &)` (`:284`): rounding with `fmod`
    (`:292-299`), insert (`:300`), expiry at frame start time plus the duration (`:304-308`), no cell
    means the world cell (`:314-320`), the looker's head (`:342-396`), `CollisionWorld::queryInteraction`
    both ways with terrain only if `!getIgnoreTerrainLos()` (`:403-431`).
  - `LineOfSightCache::update` (`:53-71`): expiry, called once a frame from
    `src:engine/server/library/serverGame/src/shared/core/ServerWorld.cpp:2946`.
- `src:engine/shared/library/sharedUtility/src/shared/Location.cpp:95-102`, `Location::operator<`:
  scene, cell, then `m_coordinates.x`; y and z are never compared.
- `src:engine/server/library/serverGame/src/shared/core/ConfigServerGame.cpp:342-344`:
  `lineOfSightCacheDurationMs` 1500, `lineOfSightCacheMinHeight` 0.8,
  `lineOfSightLocationRoundValue` 5.
- `src:engine/shared/library/sharedCollision/src/shared/core/ConfigSharedCollision.cpp:59`
  (`ms_ignoreTerrainLos = true`), `:68` (`ms_losUprightScale = 1.5`), `:129` (registered as the
  debug flag `SharedCollision/ignoreTerrainLos`, which `DebugFlags::config` reads from the config
  file, `src:engine/shared/library/sharedDebug/src/shared/DebugFlags.cpp:26-43`).
- Object to object (`canSee(obj_id, obj_id)`, `LineOfSightCache.cpp:77`) is cached per pair of
  objects, and is not affected by the rounding.

Read in the source; *unverified* in game: how often a point behind a wall inherits "seen", and
which outer walls of a building are collision extents in the open world.

**What it means.**

- Treat `canSee` to a location as trusted only for the first point of each 5 m strip of x for that
  looker within about 3 s (twice the duration, since expiry waits for a frame's start), and only
  outside every building's bounds. Say "not known" for the others instead of yes or no.
- Asking the same exact point again in the same frame returns its own answer; a different point in
  the strip does not.
- To check many points, give each its own 5 m strip of x, or wait 3 s between points that share
  one.
- Do not use it for terrain, or to tell inside a building from outside: see
  [a valid point can be inside a wall](a-valid-point-can-be-inside-a-wall.md).
