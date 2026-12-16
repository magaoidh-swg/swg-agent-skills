# Text for the client is a string id, and a server cannot add one

**The fact.** Most text a player reads is not sent by the server. The server sends a string id,
a table and a key (`@table:key`, in a script `new string_id("table", "key")`), and the client
looks the text up in its own files. A string the client does not have shows as the bare id. So a
server that does not ship client files cannot add a string. Quest titles in the main journal,
mission text, item names and terminal headlines are all string ids.

**Source.**

- The server has its own copy of the string tables (`string/en/*.stf` in
  [SWG-Source/serverdata](https://github.com/SWG-Source/serverdata)). That the client shows its
  own copy and not the server's is seen in game; it is *unverified* in client code.
- `script/library/pgc_quests.java:2050`: the game's own use of
  `saga_system:holocron_string_message`, a string whose text is a parameter.

**What it means.** Free text reaches a player only through a channel that takes plain text, or
through a string that takes a parameter:

| Channel | How |
|---|---|
| A message window | `sui.msgbox(player, player, <text>, …)` takes plain text |
| A system message, spatial chat, a tell, mail | Plain text |
| A comm message | The string `saga_system:holocron_string_message` with the text as its `%TO` parameter, as `pgc_quests.java` does |
| A player-made quest (chronicle) | Title and text are free text kept on the quest object |
| An object's name | `setName` takes plain text |

Before proposing a feature that shows text, find which of these carries it. If none does, the
feature needs a client change.
