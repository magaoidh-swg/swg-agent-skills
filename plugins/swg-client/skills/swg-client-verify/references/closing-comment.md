# The closing comment

Write it to a file and post it with `gh issue comment <n> -R owner/name --body-file <file>`.

~~~markdown
## Verified on the deployed server

**Deployed:** <image tag / commit / release the server runs>, on <date>.

**What was done:** <the steps, as a player or operator would do them: logged in with the test
character, went to ..., typed ..., opened the page ...>

**What was seen:** <the result, plainly: the quest appeared in the journal with 3 steps; the page
listed ...>

<images from publish-evidence.ps1, each with one line saying what it shows>

**Server record:**
```
<the few log or event lines that prove it, players' names and addresses redacted>
```

**Stubbed or forced for the test:** <everything set server-side to put the game in the state the
check needs, which is only a means to the check (placed the test character with a warp, granted
the item, made it invulnerable, spawned the creature at a known point), or "nothing">

**Not verified:** <what could not be checked and why, or "nothing". If anything is listed here
the issue stays open.>
~~~

Rules:

- "Deployed" names what the server runs, read from the server, not what was merged.
- "What was seen" is what happened, not what was expected. If the two differ, say so.
- Characters are placed server-side, never steered; exercise only the part of the game the change
  hooks into, and stub the rest.
- Combat, movement and timing behaviour seen only through a driven client goes under
  "Not verified" unless a server record proves it, or the state was forced and said so.
- Research and document-only issues link the merged document instead of pictures.
- Close the issue only when "Not verified" says "nothing".
