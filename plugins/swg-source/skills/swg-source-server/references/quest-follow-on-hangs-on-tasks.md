# A shipped quest's follow-on hangs on its tasks

**The fact.** For the ground quests the game ships, the quest that follows and the signals other
scripts wait for are attached to the quest's tasks, not to the quest. Completing the quest object
alone skips them: the journal shows the quest done and the next quest never starts.

**Source.** Seen in game: completing a quest for a character did not start its follow-on.
Completing each active task first (a completed task can activate the next) and then the quest if
it was still open did, and that was confirmed in game.

**What it means.**

- To complete a quest for a player, complete its active tasks first, then the quest.
- A follow-on can start in three ways: from a task, from an NPC conversation, or as a
  prerequisite. Read the quest's tables to see which.
- Resolve a quest name with `questGetQuestId`, which returns 0 for an unknown name, and refuse an
  unknown name before any other quest call.
- After a fix, read it back: is the next quest active?
- Space quests are a different system and are not covered.
