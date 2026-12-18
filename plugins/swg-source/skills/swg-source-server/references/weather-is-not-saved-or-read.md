# The weather is not saved, and no script can read it

**The fact.** `setWeatherData(int index, float windX, float windZ)` sets the weather of the planet
whose game server runs the script: 0 clear, 1 mild, 2 heavy, 3 severe. A game server that is not
authoritative for the planet object forwards it to the one that is. Players get it at their next
time sync, every 30 seconds, and only when the index changed: a change of wind alone is not sent.
It is **not saved**, so every planet starts clear after a restart. **No script can read it**: the
C++ `PlanetObject::getWeather` has no native. **Nothing in the stock game changes it by itself**:
the only callers are the god command `/admin setWeather` and a beta test script.

**Source.** `src:` is a path in SWG-Source/src.

- The native: `script/base_class.java:19043`; `src:engine/server/library/serverScript/src/shared/ScriptMethodsTerrain.cpp:583-600`
  (`setWeatherData`, on `ServerUniverse::getCurrentPlanet()`).
- `src:engine/server/library/serverGame/src/shared/object/PlanetObject.cpp:331-346`
  (`PlanetObject::setWeather`: set when authoritative, otherwise `CM_setWeather` to the
  authoritative server).
- `src:engine/server/library/serverGame/src/shared/controller/PlayerCreatureController.cpp:1878-1902`:
  every 30 seconds the time sync sends `ServerWeatherMessage` only if the index differs from the
  last one sent to that player.
- `src:engine/server/library/codegen/package_data.txt:213`: `m_weatherIndex` is `server_np`, not
  persisted.
- The callers: `script/gm/cmd.java:4409-4440` (`/admin setWeather clear|mild|heavy|severe`, which
  tells the god "It will take a minute to appear"), `script/beta/weather_test.java`.

How each index looks on each planet is *unverified* here.

**What it means.**

- Weather a script sets must be set again after every restart of the planet's game server, by
  whatever remembers it.
- Wait up to half a minute before judging, in game, whether a change shows.
