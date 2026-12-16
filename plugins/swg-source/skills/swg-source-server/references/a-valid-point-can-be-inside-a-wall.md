# A valid point can be inside a wall

**The fact.** A coordinate on a planet can be under water, on a cliff, inside a building or inside
a wall. The game can answer some of this exactly, some as an estimate, and some not at all.

| Question | Asked with | How good |
|---|---|---|
| Height, water, slope | `getHeightAtLocation`, `isBelowWater`, `getWaterTableHeight` | Exact |
| Something solid around the point | `getCoverAtLocation` at the point and 3 m away in eight directions (a fixed 4 m sphere) | An estimate: a street narrower than about 8 m reads as walled in |
| Which building's bounds reach it | `getNonCreaturesInRange`, `getObjectCollisionRadius` | An estimate: a bounding sphere is far wider than the walls (73 m for a cantina, 149 m for a hangar) |
| Inside a building's footprint | Nothing. `isValidLocation` and `getCollidesWithObject` are [stubs](natives-that-are-stubs.md) | Not available |
| Scenery that is not an object (the world's own geometry) | Nothing | Not seen at all |

`getGoodLocation` and its kin are about where a house may stand: they refuse every point within a
town building's no-build radius, so a plaza beside a palace fails. They fit the wilderness.

**Source.**

- The natives in `src:engine/server/library/serverScript/src/shared/ScriptMethodsWorldInfo.cpp`
  and their declarations in `script/base_class.java`.
- Seen in game, read-only: six points in a city. The checks told a building from open ground and
  refused a point below the edge of the city's platform. Two points believed to be inside a
  palace wall read exactly like the open plaza. Separately, a point a few metres to the side of a
  good one turned out to be inside a wall.

**What it means.**

- A check that passes means "nothing the game can see is wrong", not "a player can stand here".
- Place things relative to something known to be good (a map location, where a character
  stands), and look in game.
