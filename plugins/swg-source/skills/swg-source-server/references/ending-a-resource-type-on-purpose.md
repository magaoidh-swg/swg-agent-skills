# Ending a resource type on purpose

**The fact.** A resource type ends when the game's clock passes one number, the type's
`depleted_timestamp`, which was fixed when it spawned (7 to 21 days ahead: a random whole number
between the class's `Pool Size Min` and `Pool Size Max` in
`datatables/resource/resource_distribution.tab`, all 7 to 21 upstream, times
`[GameServer] resourceTimeScale`, one day by default; `src:…/serverGame/src/shared/object/ResourceTypeObject.cpp:43`,
`ServerResourceClassObject.cpp:499-500`, `ConfigServerGame.cpp:203`). Nothing writes that
number again except the game's own `deplete`, and that is reached only from the console command
`resource deplete <resource type oid>`, typed by a god-mode client. Without a client, a test can
still make the game end a type itself:

1. Stop the game; let it save ("Cluster saved and stopped").
2. In the game database, set that type's `resource_types.depleted_timestamp` to
   `clock.last_save_time` plus a few hundred seconds.
3. Start the game. It loads the type with the new moment, and its clock (which stood still while
   it was down) passes it after that many seconds of running.

From then on the game treats the type as ended everywhere (`isDepleted`, so a density read of it is
0), and the row keeps the moment. Two more things keep a reader of the database waiting:

- **The clock in the database moves only with a save that has data.** In an empty galaxy nothing
  changes, no save is written, and `clock.last_save_time` stands still. A query of the form
  `depleted_timestamp > last_save_time` then still lists the type. Make any persisted change (an
  objvar on a persisted object, an object created and persisted), and the next save writes the
  clock.
- **The type that replaces it comes at the universe's next check,** at most an hour later by
  default (`universeCheckFrequencySeconds`, 3600), unless the console `deplete` asked for an
  immediate one.

**Source.** In [SWG-Source/src](https://github.com/SWG-Source/src):

- Ended is computed, not stored: `ResourceTypeObject::isDepleted`,
  `src:engine/server/library/serverGame/src/shared/object/ResourceTypeObject.cpp:194`
  (`m_depletedTimestamp <= getGameTimeSeconds()`). The moment is fixed in the constructor (`:43`),
  and the only writer is `ResourceTypeObject::deplete` (`:262`).
- The console command: `{"deplete", 1, "<resource type oid>", …}` and its handler,
  `src:engine/server/library/serverGame/src/shared/console/ConsoleCommandParserResource.cpp:47`
  and `:350`. It refuses unless the caller is a player object with a god client (`:70-79`).
  `ServerUniverse::manualDepleteResource` (`src:…/serverGame/src/shared/core/ServerUniverse.cpp:1005`)
  sets `m_doImmediateCheck`.
- Only types that changed are sent to the database: `ServerUniverse::update`, the block after
  `m_nextCheckTimer.updateZero` (`ServerUniverse.cpp:791-818`) sends `m_resourcesToSend`. On the
  database side, `ResourceTypeBuffer::handleAddResourceTypeMessage`
  (`src:game/server/application/SwgDatabaseServer/src/shared/buffers/ResourceTypeBuffer.cpp:40`)
  makes rows only from those messages, so a row changed by hand is not written back.
- The check's period: `KEY_INT (universeCheckFrequencySeconds, 60 * 60)`,
  `src:engine/server/library/serverGame/src/shared/core/ConfigServerGame.cpp:316`.
- The clock is saved with a snapshot only when there is one: `Persister::startSave`,
  "pick an arbitrary snapshot to save the clock"
  (`src:engine/server/library/serverDatabase/src/shared/Persister.cpp:328`), and
  `Snapshot::saveTimestamp` (`…/serverDatabase/src/shared/Snapshot.cpp:197`), which calls
  `persister.set_clock`.

**Seen** on an SWG-Source test server with nobody online: a type's moment was set to the clock
plus 600 with the game stopped, and the game was started. Ten minutes later a density read of that
type answered 0 (it had answered 0.89 before). The database's clock stayed where it was for twelve
minutes, until an object was created and persisted; then the next save wrote it past the moment.
No replacement type had come within twenty minutes.

**What it means.**

- To test something that waits for a type to end, move the moment in the database with the game
  stopped, never while it runs: the running game keeps its own copy. Do it on a test server only.
  It is the game's own end that follows; only its date was moved.
- A reader of the database (a report, a tool) sees the end only after a save that had data. Give
  the save something.
- Do not wait for the replacement type unless the test needs it: it can be up to an hour away.
- With a god-mode client, `resource deplete <oid>` does all of this at once, including the
  replacement.
