# Planets start when first visited

**The fact.** An SWG-Source cluster is several processes: a central server, a planet server and
one or more game servers for each zone, and others (login, connection, chat, database). Not every
zone has to start at boot. A zone that is listed in the configuration but not running is started
when a character first logs in to it or travels there. Until then the planet has no game server:
no map to read, nothing to place, and a console line sent to it has no process to go to.

**Source.**

- `src:engine/server/application/CentralServer/src/shared/CentralServer.cpp`,
  `CentralServer::handleRequestGameServerForLoginMessage` (line 3242): when no game server holds
  the scene and the scene is known, it logs "Starting planet server for login", calls
  `startPlanetServer(...)` (near line 3307) and the login waits. A scene that is not in the
  `startPlanet=` list is refused with a warning (near line 3313).
- At boot, `launchStartingPlanetServers` starts each configured start planet (lines 816-851).
- The list: `startPlanet=<scene>` lines under `[CentralServer]` in the game's configuration
  (`linux/localOptions.cfg` in [SWG-Source/configs](https://github.com/SWG-Source/configs)).
- Which zones a given server starts at boot depends on its own configuration.

**What it means.**

- `game enumerate` on the console lists the processes that run, with a pid for each planet.
  Treat a planet that is not listed as "not started", not as an error.
- Anything a tool wants to place or read on a planet waits until the planet is up.
- In a test, travel to the planet with the test character first.
