---
name: core3-server
description: Building and running a SWGEmu Core3 (Pre-CU) server to test a change - the CMake build and when to re-run cmake, checking Lua syntax, the server console (runLuaFunction, reloadscreenplays, reloadmanager, save, shutdown, dumpcfg), what the startup log says and when the server is really ready, and which log holds what. Use when building Core3, testing a Lua or C++ change on a test server, calling Lua from the console, or reading Core3 logs.
---

# Building, running and the console

Paths are in [swgemu/Core3](https://github.com/swgemu/Core3), branch `unstable`, under
`MMOCoreORB/`. How to set up a build machine is in the repository's own `README.md` and the
`docker/`, `linux/` and `wsl2/` folders beside it; this skill holds what those do not say.

## Build

- `make` in `MMOCoreORB/` runs CMake with the IDL compiler as part of the build
  (`cmake -DBUILD_IDL=ON`), then builds into `build/unix` (`Makefile`: the default target `all`
  is `build-cmake-with-idl`, lines 58 and 119-121). After that you can build from the generated build
  directory directly. The binary is `core3`; it runs from `bin/`.
- **Files added or removed: run `cmake .` in the build directory first.** Seen in builds: without
  it the link fails with undefined references, because the source list is collected when CMake
  runs.
- **A header that many files include** (a manager's `.h`, `ConfigManager.h`) rebuilds most of the
  server. Change a `.cpp` where you can.
- **Lua needs no build**: `bin/scripts` is read at startup. Check syntax first with
  `luac5.3 -p <file>` (run it from a writable directory; it writes `luac.out` otherwise).
- Build options: `option(...)` lines in `MMOCoreORB/CMakeLists.txt:52` onwards.

## Start and ready

- The server loads configuration (`bin/conf/config.lua`, then `config-local.lua`), then the
  managers, then the screenplays. Startup logs `Started N of M screenplays` every five seconds
  (`DirectorManager::startGlobalScreenPlays`, `src/server/zone/managers/director/DirectorManager.cpp:353`).
  Seen in game: logging in before that count stops changing can time out the first login
  ("Zone scene timeout"). Wait for it.
- After every start, grep the console output for `failed to parse` (a broken
  `config-local.lua`: then no configuration is applied at all, skill `core3-tuning`) and
  `attempt to` (Lua errors).

## The console

The server reads commands on its standard input (`src/server/ServerCore.cpp`, the
`addCommand` calls from line 110). Useful ones:

| Command | Does |
|---|---|
| `runLuaFunction <Module>:<function>:<arg>:…` | Calls `Module:function` in a director Lua state with the remaining `:`-separated values as string arguments (`ServerCore.cpp:533`). Prints `runLuaFunction M:f: result=[…]` with the returned string, or `Failed to runLuaFunction M:f: <error>`. The usual way to call Lua from outside |
| `reloadscreenplays` | Re-runs every screenplay file (line 385). Right after startup it can take a minute while screenplays are still starting, and a function "not defined" then may only be not loaded yet |
| `reloadmanager name` | The only manager it reloads is the name manager (line 391). Other managers' Lua is read at startup only |
| `save` | Saves the world to the database (line 196) |
| `shutdown <minutes>` | Timed shutdown with in-game warnings (line 315); `fast` and `json` are flags. A graceful shutdown of a populated world takes many minutes |
| `dumpcfg` | Prints the configuration as loaded, after `config-local.lua` (line 514) |
| `chars`, `info`, `help` | Online characters, server info, the list of commands |

A throwaway function is the quickest way to measure something: a screenplay in
`custom_scripts` with a function that, say, generates loot into a test character's inventory and
counts the tiers, or prints a skill's training cost. Include it, `reloadscreenplays`, call it
with `runLuaFunction`, and remove it afterwards.

## Logs

- The console (standard output): startup, console replies, `runLuaFunction` results.
- `bin/log/core3.log` (`LogFile` in `bin/conf/config.lua:217`): everything, including logins.
- `bin/log/player.log`: one file for all players, one JSON object per line
  (`PlayerManagerImplementation.cpp:128`, `writePlayerLogEntry` lines 482-486), moved aside to
  `log/player-<milliseconds>.log` after `Core3.MaxLogLines` lines (`config.lua:224`). Seen in game: a C++ exception thrown during a player's command or login is
  logged there and nowhere else.

## Testing honestly

A test character on a test server, never a real player's. Say what was tried in game and what was
only built: a step that was not exercised is "not tested", not "works". Logging out outside a
safe area leaves the character in the world, link dead, for a while (skill `core3-lua`).
