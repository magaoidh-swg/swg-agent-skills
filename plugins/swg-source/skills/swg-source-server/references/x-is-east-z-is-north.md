# x is east, z is north

**The fact.** On the ground a position is `x` and `z`, with `y` the height: `x` grows to the east
and `z` to the north. A heading of 0 faces `+z`.

**Source.**

- `utils.getHeadingToLocation` (`script/library/utils.java:1998-2009`):
  `atan2(-dx, dz)` with `dx = there.x - here.x`, `dz = there.z - here.z`, in degrees.
- `utils.getStringCardinalDirection` (`script/library/utils.java:5391`) names that heading: -22.5
  to 22.5 "north", -67.5 to -22.5 (east and north of here) "northeast", -112.5 to -67.5 "east",
  and so on round.
- The planetary map keeps a location's `z` as its `y`: `script/library/planetary_map.java:299`
  builds `new location(mapLoc.getX(), 0, mapLoc.getY())` to name the direction to it.

Core3 names its axes differently: there `z` is the height and `y` the second ground axis
(swgemu/Core3 `MMOCoreORB/src/server/zone/managers/planet/PlanetManagerImplementation.cpp:1275`,
`Vector3 targetPos(x, y, zone->getHeight(x, y))`).

**What it means.**

- Work a direction out from the numbers with the game's own rule, or call
  `utils.getStringCardinalDirection`; do not leave it to a guess (a model given two positions has
  swapped north and south).
- A planetary map entry's second number is the world `z`.
