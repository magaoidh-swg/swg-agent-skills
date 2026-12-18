# /report takes no reason, and a stock server does nothing with it

**The fact.** `/report <name>` is a C++ command. It splits its text at `|`: the first part is the
reported name, and everything after the first `|` is kept as "Client sent data". With no `|` the
command answers "no name" (`system_msg:report_no_name`). The game then asks the chat server for the
reporter's recent chat log. The report is accepted only if the reported name said something in that
log, and only one report every ten seconds per reporter. An accepted report runs the trigger
`OnPlayerReportedChat(obj_id reported, String report)` on the reporter's scripts, with the chat
lines and the client's data as the text, and tells the reporter it was sent. No stock script
handles that trigger, and the line that would have written the report to the `CustomerService` log
is commented out: on a stock server a report goes nowhere.

**Source.** `src:` is a path in SWG-Source/src.

- `sku.0/sys.shared/compiled/game/datatables/command/command_table.tab:912`: the row `report`, a C++
  function.
- `src:engine/server/library/serverGame/src/shared/command/CommandCppFuncs.cpp`,
  `commandFuncReport` (line 6822): the throttle check (line 6828), the split at `|` (lines
  6849-6868), "no name" otherwise (line 6874).
- `src:engine/server/library/serverGame/src/shared/core/ReportManager.cpp`: the ten-second throttle
  (`s_throttleTime`, line 60), `addReport` (line 113) asks for the chat log (line 142);
  `handleMessage` (line 165) refuses a name not found among the senders
  (`system_msg:report_invalid_name`), appends "Client sent data", leaves `LOGU("CustomerService", …)`
  commented out and runs `TRIG_ON_PLAYER_REPORTED_CHAT` on the reporter (lines 295-354).
- `src:engine/server/library/serverScript/src/shared/ScriptFunctionTable.cpp:333`:
  `OnPlayerReportedChat`, arguments `Ou` (an object id and a string).
- No script under `script/` defines `OnPlayerReportedChat`.

*Unverified*: what the game client appends after a `|` by itself (its source is not public), what
the chat server returns as the log, and the trigger firing on a live server.

**What it means.**

- A reason, if a player gives one, is in the text after `|`, mixed with whatever the client adds.
  Ask the reporter separately if a reason matters.
- To act on reports, attach a script with `OnPlayerReportedChat` to players. A refused report
  (nothing said by that name in the log, or too soon) runs nothing.
