# A quest signal wakes every step that listens for it

**The fact.** A ground quest step of type `wait_for_signal` waits for a signal: a name sent by
another script when the player talks to someone, uses an object or reaches a place. The sender
calls `groundquests.sendSignal(player, name)`, which only sends the message `questSignal` to the
player with the name; it checks nothing. The one handler, in the step's script, walks **every**
waiting step of **every** quest of that player and counts the signal on each step whose
`SIGNAL_NAME` lists the name. So one signal can move several quests at once.

**Source.**

- `script/library/groundquests.java`, `sendSignal`: a dictionary with `signal` and
  `messageTo(player, "questSignal", …)`.
- `script/quest/task/ground/wait_for_signal.java`:
  - `OnTaskActivated` records the step on the player as the objvar
    `quest.wait_for_signal.<quest name>.<task id>` (the quest name as `questGetQuestName`
    returns it); `cleanup` removes it when the step completes, fails or is cleared.
  - `questSignal` walks that objvar list. For each step it reads `SIGNAL_NAME` from the quest's
    task table, splits it on commas, compares each name exactly (no trim, case-sensitive), counts
    it in `<that objvar>.<signal>.count`, and completes the step when the count reaches
    `NUM_REQUIRED` (a missing column reads -1: one signal is enough).
- Senders often do more than signal: a conversation that sends one may also count a collection
  slot or spawn an enemy in the same action.

**What it means.**

- To list what a player's quests wait for, read that objvar list: it is exactly what the handler
  will wake. Looping over a quest's 16 task ids and its table is not needed.
- Before sending a signal for a player, check that only the step you mean listens for the name;
  otherwise you also move another quest, possibly one the player has not reached.
- A signal name must not contain a dot: the handler builds an objvar path from it.
- Completing the step fires the task's own follow-ups (`SIGNALS_ON_COMPLETE`,
  `GRANT_QUEST_ON_COMPLETE`), which can wake further listeners.
- Find the sender (search the scripts for the name) before standing in for it: a signal alone
  does not give what the sender also gives.
