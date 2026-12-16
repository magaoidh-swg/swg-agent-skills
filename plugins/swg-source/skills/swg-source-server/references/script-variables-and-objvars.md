# Objvars are saved, script variables are memory

**The fact.** A script can keep a value on an object in two ways. An **objvar** (`setObjVar`,
`getIntObjVar`, …) is part of the object: it is saved with a persisted object and moves with the
object between game servers. A **script variable** (`utils.setScriptVar`,
`utils.getStringScriptVar`, …) lives in a dictionary on the Java `obj_id`, in the memory of the
game server that set it. It is gone when that server restarts, and another game server does not
see it.

**Source.**

- `script/obj_id.java:38` and `:202`: `private transient deltadictionary scriptVars`, made on
  first use by `getScriptVars()`.
- `script/library/utils.java`: `setScriptVar` (from line 3038), `hasScriptVar`,
  `removeScriptVar`, `getStringScriptVar` all work on that dictionary.
- The game keeps script variables on a planet object itself:
  `script/faction_perk/hq/planetary_base_register.java:35`.

**What it means.**

- State that must outlast a restart goes in an objvar on a persisted object, or outside the game.
- An object created and not persisted keeps its objvars only as long as it exists.
- A planet served by more than one game server has one set of script variables for each: a value
  set on one process is not on the others.
- An objvar on a player is saved with the player and travels with them; use a prefix of your own
  so yours can be told from the game's.
