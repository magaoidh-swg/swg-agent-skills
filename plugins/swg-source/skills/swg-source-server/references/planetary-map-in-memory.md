# The planetary map lives in memory

**The fact.** The map a player opens in game (banks, cantinas, starports, trainers, points of
interest, player cities) is not in any file. Each planet's game server keeps the list in memory:
a building adds itself when it loads, and a player city when it is founded. So the list can be
read only from a running game server of that planet, and it changes while the game runs.

**Source.**

- `src:engine/server/library/serverGame/src/shared/core/PlanetMapManagerServer.h`: the class that
  holds it.
- `script/base_class.java:18281`: `getPlanetaryMapLocations(String category, String subCategory)`,
  the native that reads it; `:18229`: `_addPlanetaryMapLocation(...)`, what a building's script
  calls.
- Seen in game: reading the map of a running planet with a script returned its locations; a
  planet that had not started returned nothing.

**What it means.**

- Read a planet's map from a script running on that planet's process, and keep your own copy
  with the time it was read.
- A planet that has not started has no map
  ([planets start when first visited](planets-start-when-first-visited.md)).
- A map location is where players are sent, beside the building, not inside it.
- An entry you add with `addPlanetaryMapLocation` is gone when that game server restarts.
