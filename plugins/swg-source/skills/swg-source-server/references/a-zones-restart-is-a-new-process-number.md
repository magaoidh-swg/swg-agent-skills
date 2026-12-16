# A zone's restart is told by its process number

**The fact.** `game enumerate` on the console prints one row for each game server process:
`pid, ospid, address, scene`. The first number is not the operating system's: the central server
gives it to a process when the process connects, from a counter that only goes up. A zone that
went down and runs again is therefore listed under a number it never had before, for as long as
the central server keeps running. The second number is the operating system's process id, which
the system may reuse. The game gives no start time for a zone. A busy planet can have more than
one row.

**Source.**

- The rows: `src:engine/server/application/CentralServer/src/shared/ConsoleCommandParserGame.cpp`,
  the `enumerate` branch (line 102): `"%u, %u, %s, %s\n"` of `getProcessId()`,
  `getOsProcessId()`, `getRemoteAddress()`, `getSceneId()` (line 109). Nothing else is printed.
- The number: `src:engine/server/library/serverUtility/src/shared/ServerConnection.cpp`.
  `onConnectionOpened` sets `processId = makeProcessId()` (line 194), and `makeProcessId`
  (line 97) is `static unsigned long pid = 0; return ++pid;`: one counter in the central server's
  process. The central server tells the process its number (`CentralGameServerSetProcessId`,
  `CentralServer.cpp:905`).
- The operating system's id: the connecting process sends
  `SystemAssignedProcessId(Os::getProcessId())` (`ServerConnection.cpp:156`).
- A game server that stops is started again by its planet server after
  `gameServerRestartDelayTimeSeconds` (`src:engine/server/application/PlanetServer/src/shared/PlanetServer.cpp:470`;
  60 by default, `ConfigPlanetServer.cpp:56`), and a planet server by the central server
  (`src:engine/server/application/CentralServer/src/shared/PlanetManager.cpp:131`). Read in the
  source; how long a zone is away on a live game is *unverified*.

**What it means.**

- To notice that a zone restarted, keep the set of central-server pids for each zone and compare;
  a changed number means a new process, even if you never saw the zone away.
- Do not use the operating system's id: it can come round again.
- A pid from before a restart names no process: read `game enumerate` again before sending
  `game <pid> runScript …`.
- What the game held only in memory on that process is gone
  ([script variables](script-variables-and-objvars.md), unpersisted objects,
  [the planetary map](planetary-map-in-memory.md) is rebuilt as buildings load).
