# A character on leave has no faction, as the scripts report it

**The fact.** For a player, `factions.getFaction` answers the faction's name only while the
character is covert or declared; for a neutral one it answers `null`, whether the character never
joined a side or is on leave from one. On leave is neutral with a faction still aligned, which
`factions.isOnLeave` tells. For a creature that is not a player, `getFaction` reads its `faction`
objvar instead.

**Source.**

- `script/library/factions.java:266-280` (`getFaction`: `null` when `pvpGetType` is
  `PVPTYPE_NEUTRAL`, otherwise the name of `pvpGetAlignedFaction`).
- `script/library/factions.java:1489-1492` (`isOnLeave`: `pvpGetAlignedFaction != 0` and
  `PVPTYPE_NEUTRAL`).

**What it means.** To tell on leave from never joined, call `isOnLeave` (or read
`pvpGetAlignedFaction`); `getFaction` alone cannot. Count a character on leave as neutral where the
game itself does.
