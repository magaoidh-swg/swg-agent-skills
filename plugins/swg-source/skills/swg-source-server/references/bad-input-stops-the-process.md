# Bad input can stop a game server

**The fact.** Many natives end the game server process when given bad input: a datatable
function on a file that is not a datatable, an object template that does not exist, an index past
the end of a fixed array. It is a fatal error in C++, not a Java exception, so a `try` in the
script does not catch it. Every player on that planet is disconnected.

**Source.**

- Seen in game: a datatable function called on a file next to a datatable, which was not one,
  stopped a planet's game server.
- The C++ side of the natives reports such cases with `FATAL` / `DEBUG_FATAL`, which end the
  process; search a native's function in `src:engine/server/library/serverScript/src/shared/ScriptMethods*.cpp`
  for them before you pass it a value from outside.
- *Unverified* for any one native until its function was read: check before relying on it.

**What it means.**

- Validate every argument that comes from outside (a console line, a player's text, a table you
  did not write) with a lookup that is safe on bad input, before the first native call. Never pass
  a caller's path to a loader.
- Explore the game's data by reading files, not by running code in the game.
- Try a new script with bad input on a test server with nobody else online.
