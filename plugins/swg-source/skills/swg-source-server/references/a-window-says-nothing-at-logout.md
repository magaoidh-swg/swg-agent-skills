# A window says nothing when its player logs out

**The fact.** A SUI window a script opens for a player reports back only "closed with OK" or
"closed with Cancel". When the player logs out with the window open, the server deletes the page
and calls no handler: the script is never told.

**Source.** `src:engine/server/library/serverGame/src/shared/core/ServerUIManager.cpp`:
`onPlayerLogout` (line 61) only calls `deleteClientPages`; the OK and Cancel events are the ones
passed to the script (lines 362 and 401).

**What it means.** Whoever opens a window and waits for the answer keeps a clock: end the
question as "no answer" after a time, or ask again when the player is next seen.
