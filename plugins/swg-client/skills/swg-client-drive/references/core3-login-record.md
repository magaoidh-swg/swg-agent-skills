# SWGEmu Core3: where a login and a logout are recorded

Paths are in [swgemu/Core3](https://github.com/swgemu/Core3), branch `unstable`, under
`MMOCoreORB/`. Taken from the source; the scripts were not run against a Core3 server in game
(*unverified* there: the exact delay between entering the world and the file changing).

## `log/who.json`: who is online now (stock)

Core3 rewrites `bin/log/who.json` (relative to where `core3` runs) with every client it holds:
`src/server/zone/managers/player/PlayerManagerImplementation.cpp`, `logOnlinePlayers` (line
7205). It is written to `who.json.next` and renamed over `who.json`, so a reader never sees half a
file. Each client entry has `accountID`, `ip`, `oid`, `firstName`, `zone` and the world position
while the character is online, and `"isOnline": false` while it is not (link-dead).

It is rewritten at each session start and end (`PlayerObjectImplementation::resetSessionStats`
and `logSessionStats` call `PlayerManager::updateOnlinePlayers`, lines 1943 and 1965 of
`src/server/zone/objects/player/PlayerObjectImplementation.cpp`), every
`Core3.OnlineLogSeconds` seconds (default 300, `src/conf/ConfigManager.h`
`getOnlineLogSeconds`; `OnlinePlayerLogTask.h:36`), and on `/server who`
(`ServerWhoCommand.h:57`). `log/online-players.log` gets a line at each timed rewrite, and at each
session start and end while `Core3.LogOnlineOnSessionChange` is true (the default,
`PlayerManagerImplementation.cpp:223`; `PlayerManager::updateOnlinePlayers`,
`PlayerManager.idl:654-656`). `/server who` rewrites `who.json` only, although its help text
says it updates both (`logOnlinePlayers(true)` returns before the log, line 7365).

Use it in **Poll** mode: the scripts read the snapshot again every second or two, and "in the
world" means an entry for the character's first name that is not marked offline. In the
settings file:

```powershell
Record = @{
  Poll  = $true
  Tail  = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'cat', '/srv/core3/bin/log/who.json')
  Login = '\{(?=[^{}]*"firstName":"{first}")(?![^{}]*"isOnline":false)[^{}]*\}'
}
```

**Privacy.** `who.json` and `core3.log` carry client IP addresses and every online player's
name. Read them on the machine that needs them; never quote them unredacted.

## Logging out on Core3

`/logout` starts a 30-second countdown in 5-second steps
(`src/server/zone/objects/player/events/LogoutTask.h`). The task **cancels itself unless the
character is sitting**, and also when it is bleeding, poisoned, diseased, on fire, or link-dead
(the check near line 51). Standing up cancels it too (`CreatureObjectImplementation.cpp`, the
posture change near line 873). So on Core3: `swg-logout.ps1 -Before "/sit"`.

## A headless client

Some Core3 teams test with a headless client (a program that speaks the game protocol without
graphics, logs in a test character and runs commands). Where you have one, prefer it for
anything it can do: it is faster, exact about positions and timing, and needs no desktop. Keep
the graphical client for what a player sees. Upstream Core3 does not ship one.

Related skill: `core3-server` (the console, the logs, when the server is ready).
