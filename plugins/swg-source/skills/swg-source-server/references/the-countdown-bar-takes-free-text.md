# The countdown bar takes free text, counts by itself, and does not close at zero

**The fact.** The client's countdown bar (`Script.CountdownTimerBar`) can be opened by a script with
a prompt of free text. The library helpers take a string id; building the page directly takes any
text and stores nothing on the character:

```java
int pid = createSUIPage(sui.SUI_COUNTDOWNTIMER, player, player, "noHandler");
setSUIProperty(pid, sui.COUNTDOWNTIMER_PROMPT, sui.PROP_TEXT, text);
setSUIProperty(pid, sui.THIS, sui.COUNTDOWNTIMER_TIMEVALUE, elapsed + "," + seconds);
showSUIPage(pid);
```

Seen in game (a test server, a 64-bit 2.0 client looking; bars of 30, 600 and 3600 seconds):

- **The prompt is drawn as written, then a colon and the seconds left**: "Reach the shuttle: 24".
  The number is plain seconds, also for an hour ("…: 1773"), never minutes.
- **It counts by itself**: the server sends nothing while it runs. `1800,3600` opens a bar half
  empty that counts on from 1800.
- **A title (`sui.CTRL_TITLE`) is not drawn.**
- **It does not close at zero.** It stays, empty, reading "…: 0", until the server closes it with
  `forceCloseSUIPage(pid)`, which takes it away at once.
- **A second bar is drawn over the first**, in the same place; the first goes on counting under it
  and shows again when the second is closed. Keep the page id and close the old bar before opening
  another.

Not seen: the bar across a planet change or a logout, and a prompt wider than the bar.

**Source.**

- `script/library/sui.java:58-67`: `SUI_COUNTDOWNTIMER` (`Script.CountdownTimerBar`),
  `COUNTDOWNTIMER_PROMPT` (`comp.text`), `COUNTDOWNTIMER_TIMEVALUE`, `COUNTDOWNTIMER_MAXTIMEVALUE`
  (86400).
- `sui.countdownTimerSUI` (line 202) and `sui.smartCountdownTimerSUI` (line 268) take a `string_id`
  prompt (default `@sui:countdowntimer_default_prompt`, lines 210 and 276) and set the same three
  properties (lines 246-254 and 317-325). The smart one also stores the page id in the objvar
  `countdown_sui.sui_pid`, sets script variables and attaches `player.player_countdown`
  (lines 346-350).
- `forceCloseSUIPage`: `script/base_class.java:18487`.

**What it means.**

- A countdown needs no ticking from the server and no client string, but the script that opened it
  must close it: when the time is over, and at once when what it counts for ends early.
- The number is seconds: say in the prompt what it counts ("seconds until the convoy leaves"), or
  keep the bar to the last minutes.
