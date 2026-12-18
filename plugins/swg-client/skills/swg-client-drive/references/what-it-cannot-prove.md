# What this method is and is not accurate enough for

Driving a client by keyboard, mouse and screenshots is good at **"does the player see it"** and
poor at **"did it happen exactly so"**. Every failure below was seen, on an NGE client playing on
an SWG-Source server.

## Good enough for

- Logging in and out, with the server's record as the proof.
- Chat, tells, emotes, slash commands, and reading the answers in the chat window.
- Opening a window, a terminal, a conversation, a loot or quest window, and reading what it
  shows.
- Turning the camera, standing where the server placed the character and looking at what is
  there.
- Seeing that something placed by the server (an NPC, a prop, weather, a holiday decoration) is
  visible to a player.

## Not good enough for

- **Combat.** A test character's attacks with a pistol landed no hit in 40 seconds on a level-3
  creature that hit it for 10 to 46 each time; why was never found (*unverified*: range, facing,
  the weapon, or the target being under the reticle). Whether damage, hit chance or a
  special attack works cannot be judged this way.
- **Movement and position.** Walking is a key held for a time; the distance depends on frame
  rate, terrain and lag. Turning is a mouse move whose angle depends on the client's settings.
  Seen: a client kept auto-running after movement input and ran into walls; neither a movement
  key nor a mouse click stopped it. So do not steer at all: place the character
  server-side (an admin warp, a game master tool, the console) and read its position from the
  server.
- **Line of sight.** Whether a point can be seen depends on where the character and the camera
  really stand. A point that looked hidden behind a building's facade on a map was in plain view
  from the plaza in game, and a check of what can be seen from a point gave wrong answers behind
  that facade.
- **A held button or a drag.** The scripts click and type; they have no press-and-hold and no
  drag. Seen in the 64-bit NGE client: a press, moves and a release sent with `mouse_event`
  (relative and absolute, and as posted window messages) arrived as clicks only. So an object's
  radial menu in the world and moving an item (into a trade window, a container, onto a
  player) cannot be done this way: a trade was made with typed credits, not with an item.
- **Timing.** Each step takes seconds, and the capture shows the screen a moment after the
  input. Cooldowns, countdowns, buffs that expire and anything measured in less than a few
  seconds cannot be timed.
- **Anything the screen shows ambiguously**: a number that scrolls by, a message that fades, a
  window under another.

## The rule

- **The proof that something happened is a server-side record**: the game's event log, the
  service's page or database, a reply from the server's bridge or console. Read it read-only.
- **A screenshot is the evidence that a player would see it.** Attach it beside the record, not
  instead of it.
- **Do not close combat, movement or timing behaviour on this method alone.** Either force the
  state with an admin command (make the test character invulnerable, set the value, spawn the
  thing at a known point) and **say so in the evidence**, or leave the check to a person at a
  client.

## Failures seen while driving, and what they taught

- **A system prompt dimmed the screen and swallowed the mouse.** A Windows Firewall prompt for
  an unrelated program put a full-screen overlay (window class `Shell_SystemDim`) over the
  desktop. Every click and wheel turn went to it, so the camera could not zoom and the chat box
  could not be clicked; focus then moved to a hidden window of another program. The keyboard
  still reached the game once it had focus. The prompt was left for the machine's owner; the
  scripts now refuse mouse input when the point is not the game's, and keys when the game does
  not have focus.
- **Enter landed on an open window's button.** A login reward window with a default button was
  open: the first Enter pressed it instead of opening chat, and the letters typed next acted as
  hotkeys (one opened the character sheet, another the datapad). Clicking the chat box avoids
  it; with the mouse blocked, close windows with Esc first.
- **A character created itself.** With the auto-login character setting removed and
  auto-connect left on, the client went through character creation by itself with a random
  name: [character-creation.md](character-creation.md).
- **The character stayed in the world after the client left.** A client idle for about ten
  minutes dropped to character selection; the server kept the character in the world and
  wrote no logout, and a restart guard that read only the chat server thought nobody was on. The
  stuck character was released by logging in again and typing `/logout`.
- **A logout that never came.** Anything that moves the mouse or presses a key during the
  countdown cancels `/logout` (a keepalive, another agent). The logout script stops keepalives
  first and touches nothing until the record arrives.
