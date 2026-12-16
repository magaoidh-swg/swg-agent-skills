# A console handler has no self

**The fact.** `game any runScript <script> <method> <text>` calls a public method of a script
class on a game server with no object behind it: `getSelf()` has nothing to return. Every script
helper that uses `getSelf()` fails there. That includes `messageTo`, `LOG`, and `create.object`,
so a creature cannot be created from a console handler.

**Source.**

- `src:engine/server/library/serverGame/src/shared/console/CentralCommandParserGame.cpp:64`:
  `runScript` calls `GameScriptObject::callScriptConsoleHandler(scriptName, methodName, "u", params)`
  with one string parameter and no object.
- `script/library/create.java:92-105`: `create.object` calls `getSelf()` for its log line and for
  the `spawnedBy` script variable of the creature.
- Seen in game: `messageTo` from a console handler fails; `remoteMessageTo` to a named object
  works.

**What it means.**

- A console handler does only what static calls with an explicit object can do: look a player up,
  create a plain object (`createObject`), set objvars, and send a message to an object with
  `remoteMessageTo`.
- Work about a player is handed to a script attached to that player: the handler sends the
  message, and the player's script does the work on the player's own game server.
- To spawn creatures with no player, place an object and let that object's script spawn them.
- `any` in the console line means any game server. Work about a place goes to the process that
  runs the planet (`game <pid> runScript …`, the pid from `game enumerate`).
