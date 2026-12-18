# A native can be a stub

**The fact.** `script/base_class.java` lists every native a script can call. A name there is a
promise, not a fact. Two that sound like "can a player stand here" do nothing:

- `isValidLocation(location, radius)` always returns true.
- `getCollidesWithObject(location, radius)` always returns false.

A third answers a constant: `getLocalDayLength()` always returns 0.5 (0 with no terrain). So
`utils.isNightTime()`, which is `getLocalTime() >= getLocalDayLength()`, is simply the second half
of each planet's environment cycle; no planet has a longer or shorter day than night.

`getValidLocation` rests on the same call as the first. `getCoverAtLocation(x, z)` is the one
script native that runs a real collision query: a sphere of 4 m at ground level, whose size cannot
be chosen.

**Source.** In `src:engine/server/library/serverScript/src/shared/ScriptMethodsWorldInfo.cpp`:

- `ScriptMethodsWorldInfoNamespace::isValidLocation` (line 1441): the whole body is
  `return true;`.
- `ScriptMethodsWorldInfoNamespace::getCollidesWithObject` (line 1524):
  `CollisionWorld::query(Sphere(location, radius), nullptr)`. It passes no list for the results,
  and the query then tests nothing.
- In `src:engine/server/library/serverScript/src/shared/ScriptMethodsTerrain.cpp`:
  `ScriptMethodsTerrainNamespace::getLocalDayLength` (line 569) returns `0.5f` whenever a
  terrain exists; `getLocalTime` (line 548) is the game time modulo the planet's environment
  cycle, as a fraction from 0 to 1. `utils.isNightTime` is
  `dsrc:sku.0/sys.server/compiled/game/script/library/utils.java:2496`.
- The declarations: `script/base_class.java:17730` (`isValidLocation`), `:5317`
  (`_getCollidesWithObject`), `:18949` (`getCoverAtLocation`), `:19033` (`getLocalDayLength`).

**What it means.** Before a design builds on a native, read its C++: find the name in the
`JF(...)` table of a `ScriptMethods*.cpp` file, then read the function. Then run it against a test
server before you claim it works. What the game can and cannot tell about a point:
[a valid point can be inside a wall](a-valid-point-can-be-inside-a-wall.md).
