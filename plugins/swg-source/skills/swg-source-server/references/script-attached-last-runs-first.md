# A script attached last runs first

**The fact.** A trigger or a message goes through the scripts on an object in the order of the
object's script list in Java, and stops at the first script that does not answer
`SCRIPT_CONTINUE`. A newly attached script is put at the *front* of that list. So the script
attached last gets a trigger first, and it can end the trigger for all the others by answering
`SCRIPT_OVERRIDE`. A template's scripts are attached in the order the template lists them, so the
one listed last runs first.

**Source.**

- `script/obj_id.java`, `attachScript(String)`: `m_scripts.add(0, script);` (line 838; the array
  form at 885 does the same).
- `script/script_entry.java`, `runScripts` (lines 625 and 640):
  `if (result != base_class.SCRIPT_CONTINUE)` ends the loop.
- `script/base_class.java:79` and `:81`: `SCRIPT_OVERRIDE = 0`, `SCRIPT_CONTINUE = 1`.
- A template's scripts: `src:engine/server/library/serverGame/src/shared/object/ServerObject.cpp:2599-2602`,
  a loop from 0 over `newTemplate->getScripts(i)`. The C++ list appends
  (`src:engine/server/library/serverScript/src/shared/GameScriptObject.cpp`,
  `m_scriptList.push_back`, lines 282 and 303); the order that decides a trigger is the Java one.
- Seen in game: a script listed last in a terminal's template got the terminal's radial
  selection before the game's own script, and could override it.

Reading only the C++ gives the opposite answer, because the C++ list appends.

**What it means.**

- A script you attach to watch something runs before the game's scripts on that object. It must
  answer `SCRIPT_CONTINUE`, or the game's own handling of that trigger does not happen.
- To take a trigger over on purpose, attach last (or list last in the template) and answer
  `SCRIPT_OVERRIDE` only in the case you mean.
- A watcher that needs the result of the game's handler cannot read it in the same trigger: the
  game's script has not run yet. Look a moment later (`messageTo` with a delay).
- Where an object gets scripts from two places (a template and a buildout row), check the order in
  game before relying on it: *unverified* which is attached first.
