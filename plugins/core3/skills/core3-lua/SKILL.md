---
name: core3-lua
description: SWGEmu Core3 (Pre-CU) Lua and engine pitfalls - custom_scripts load order, one Lua state per worker thread, wrapping stock screenplay functions, conversation templates registered twice, C++ exceptions that pass through pcall, unloaded container slots, the shared Lua object wrappers, object ids in Lua, server radial labels, client windows, droid templates, and link-dead sessions. Use when writing or debugging Core3 screenplays, conversation handlers, Lua bindings or templates, or anything that runs at login.
---

# Core3 Lua and engine pitfalls

Each of these has cost a server team real debugging time. Read the list before writing Lua for
Core3. Paths are in [swgemu/Core3](https://github.com/swgemu/Core3), branch `unstable`, under
`MMOCoreORB/` (`bin/scripts/…` is Lua, `src/…` is C++), unless they name
[swgemu/engine3](https://github.com/swgemu/engine3). Lines move: search for the named function.

## Loading

- **Stock scripts load first; `custom_scripts` loads last.** The last line of each category's
  index includes its custom twin: `bin/scripts/screenplays/screenplays.lua:734`,
  `bin/scripts/object/serverobjects.lua:89`, `bin/scripts/mobile/serverobjects.lua:50` (after the
  stock conversations) and `bin/scripts/loot/serverobjects.lua:5`, each
  `includeFile("../custom_scripts/<category>/…")`. `includeFile` paths are relative to the
  category folder, so a custom file names itself `../custom_scripts/<category>/...`. Put your
  own content in `bin/scripts/custom_scripts/` and leave stock files alone: merges from upstream
  stay clean.
- **One Lua state per worker thread.** The director keeps a `ThreadLocal<Lua*> localLua`
  (`src/server/zone/managers/director/DirectorManager.h:56`), and `reloadscreenplays`
  (console, `src/server/ServerCore.cpp:385`) raises a version number
  (`DirectorManager::reloadScreenPlays`, `DirectorManager.cpp:945`), so each state re-runs every
  screenplay file the next time its thread uses it (`DirectorManager.cpp:3461-3465`). A Lua table
  is not shared state: another thread sees another table, and a reload rebuilds it. Keep state in
  screenplay data (`readScreenPlayData` / `writeScreenPlayData`, saved with the player;
  `DirectorManager.cpp:505-506`) or in shared memory (`readData` / `writeData` /
  `readStringData` in `bin/scripts/screenplays/screenplay.lua:5-25`, over
  `readSharedMemory` and its kin, `DirectorManager.cpp:453-460`; lost at restart).
- **Wrapping stock behaviour.** Save the stock function, replace it, call through, and guard so
  the wrap happens once per Lua state (every state runs the file, and a reload runs it again):

  ```lua
  if (SomeConvoHandler == nil or SomeConvoHandler._wrapped) then return end
  local stock = SomeConvoHandler.runScreenHandlers
  function SomeConvoHandler:runScreenHandlers(...) --[[ yours ]] return stock(self, ...) end
  SomeConvoHandler._wrapped = true
  ```

  Several systems may wrap the same function; each must call through.
- **A conversation template registered twice: the last one wins, with an error.**
  `CreatureTemplateManager::addConversationTemplate`
  (`src/server/zone/managers/creature/CreatureTemplateManager.cpp:239`) logs
  `overwriting convoTemplate <name> with <file>`, sets `ERROR_CODE` to `DUPLICATE_CONVO` and then
  replaces the stored template (`conversations.put`, lines 252-263). Startup goes on:
  `ZoneServerImplementation.cpp:173` ignores what `loadTemplates` returns, and the file that
  registered it again is named in the log (`running file scripts/mobile/…`, line 196). The
  template is read when it is registered (line 265), so build it fully before you register it:
  screens added afterwards are not seen. A stock template replaced from `custom_scripts` this way
  logs errors at every start (read in the source, not tried in game); wrapping its handler
  (above) is the clean way to change a stock conversation.
- **`registerScreenPlay("Name", true)`** stores the flag
  (`DirectorManager::registerScreenPlay`, `DirectorManager.cpp:1317`), and
  `startGlobalScreenPlays` (`DirectorManager.cpp:353`) calls `Name:start()` for each one
  flagged true, after load. A screenplay is not running until the startup count has passed it
  (`Started N of M screenplays`, skill `core3-server`).
- **Manager configurations are not screenplays.** `bin/scripts/managers/*.lua` are run by their
  C++ manager in its own Lua state, so changing one of their globals from a screenplay does
  nothing. Where they are read and how a change applies: skill `core3-tuning`.
- **Screenplay tables can be retuned after they load**: set the field from a custom screenplay
  that loads later. A value already used at load (for example a server event scheduled at
  startup) keeps the old value until it is scheduled again.

## C++ from Lua

- **A C++ exception passes straight through `pcall`.** Seen in game: in a login hook
  (`PlayerTriggers.playerLoggedIn`, called from
  `src/server/zone/objects/player/PlayerObjectImplementation.cpp:1778`) a binding that threw
  aborted the login and left the character half logged in; the player saw "connecting" for
  ever. Validate arguments before you call a binding that can throw; `pcall` is not a guard.
- **Unloaded container slots.** With `Core3.UnloadContainers` (on by default,
  `src/conf/ConfigManager.h:280`) an offline character's datapad and inventory contents are
  unloaded. Seen in game: at login a slot can read as nil from `getContainerObject(i)` although
  `getContainerObjectsSize()` counts it. Do not find an object by scanning a container: store
  its object id in screenplay data and fetch it with `getSceneObject(oid)`, which loads it.
- **`SceneObject(p)`, `CreatureObject(p)` and the other wrappers return one shared object per
  type.** `bin/scripts/managers/object/object_manager.lua:89-97`: `SceneObject` points the
  global `_localLuaSceneObject` at `p` and returns it. The next call repoints every earlier
  result. Keep a wrapper only until the next call of the same kind (or use `SceneObject1` ...
  `SceneObject3` for a second and third), or make your own with `LuaSceneObject(p)`.
- **A wrapper of the wrong type is not a Lua error.** Seen in game: `CreatureObject(pInventory)`
  failed an assertion that stopped the server. Check what an object is (`isCreatureObject()`,
  `getGameObjectType()`) before you wrap it as a subclass.
- **engine3 `File::exists()` is false until the file is opened**: it tests the file descriptor
  (`MMOEngine/src/system/io/File.h:62-64` in engine3). To probe a path, open it, as stock code
  does through a `FileReader`, or use Lua's `io.open`.
- **Object ids are 64-bit numbers.** Lua prints a large one in exponent form; format with
  `string.format("%.0f", oid)` before using it as a key or in text.
- **`ConfigManager` flattens nested tables**: `Core3.Foo = { Bar = 1 }` is read as
  `"Core3.Foo.Bar"` (`ConfigManager::parseConfigData`, `src/conf/ConfigManager.cpp:164`). When a
  changed key takes effect: skill `core3-tuning`.

## Client windows

- **The server labels radial entries only for `SERVER_MENU1` to `SERVER_MENU10`**, ids 68 to 77
  (`src/server/zone/managers/radial/RadialOptions.h:83-92`). Other ids are stock entries the
  client labels itself. One object's radial therefore has at most ten server-labelled entries.
- **The character windows cannot show another character.** Seen in game: skills, character
  sheet, abilities, datapad and quest journal read the player's own objects only. To show
  another object, use the examine window (an attribute list for the object) or a SUI page.
- **Never send another character's waypoints to a player**: the client files them into the
  player's own datapad.

## Templates and objects

- **Crafted droid templates make a `DroidObject`.** `*_crafted.lua` templates have
  `gameObjectType = 1026` (`bin/scripts/object/mobile/3po_protocol_droid_crafted.lua:46`),
  which the object factory builds as a `DroidObject`
  (`src/server/zone/managers/object/ObjectManager.cpp:293`); such a droid talks only to its
  owner, through a personality chip. A conversable NPC droid uses the NPC template
  (`object/mobile/3po_protocol_droid.iff`).
- **A datapad entry that is not a pet control device**: a server template with
  `gameObjectType = 2054` (`DATA2`, `src/server/zone/objects/scene/SceneObjectType.h:83`) and a
  Lua menu component (`SceneObject:setObjectMenuComponent("MyMenuComponent")`). Set the menu
  component again at every login.

## Players and sessions

- **Logging out outside a safe area keeps the character in the world**, link dead, for
  `Core3.PlayerObject.LinkDeadDelay` seconds, 180 by default
  (`PlayerObjectImplementation.cpp:2566`). `PlayerDisconnectEvent` marks the player link dead
  (`src/server/zone/objects/player/events/PlayerDisconnectEvent.h:38`), and the dead session
  stays attached as its client until then: `getClient() != nullptr` does not mean someone is
  playing.

## Debugging from the console

`runLuaFunction <Module>:<function>:<arg>:…` and `reloadscreenplays`: skill `core3-server`.
