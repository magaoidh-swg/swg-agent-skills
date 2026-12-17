# Preconditions

## A desktop session that draws

The client renders through the session's graphics adapter. A **disconnected** remote-desktop
session has none: the client starts and then cannot draw, and captures are black. Seen on a
Windows virtual machine reached over remote desktop: with the viewer closed, nothing drew.

- `swg-status.ps1` prints the session (`query session`) and `sessionAttached`.
- **Fix:** attach the session to the console, elevated, on that machine:
  `tscon <session id> /dest:console` (the id is in `swg-status.ps1`'s `session` line). The
  remote-desktop viewer disconnects, and the session keeps running on the console with a display.
  The console is then **unlocked**: on a virtual machine that is the hypervisor's console, on a
  physical machine it is the monitor. Decide whether that is acceptable where the machine is.
- An **active** remote-desktop session draws while its viewer stays connected; closing the
  viewer disconnects it.
- `query session` is missing on Windows Home, and prints localised state names on other
  languages: the scripts then say they could not read the state and carry on.
- The screen must not be locked, and nothing may sit on top of the game window: a capture is
  what the screen shows.

## A test account and character of their own

- Make a test account for the agent, and a character on it. Never a real player's, never the
  server owner's.
- Many private servers create an account at the first login with any name (SWG-Source does
  when no external authentication is configured). Use one name and keep reusing it.
- The account name and password stay in the client's own settings file on that machine (the
  auto-login keys: [character-creation.md](character-creation.md)). The scripts never read the
  password; the settings file only names the character.
- A test character with admin rights can force state for a test (see
  [what-it-cannot-prove.md](what-it-cannot-prove.md)); give those rights on purpose, and say so
  in the evidence.

## The server, and reading its record

- The server must be up. If it is down or restarting the client stops at the login screen:
  report it; starting the server is not part of a check.
- The machine needs read access to the server's login and logout record: ssh with a key and no
  prompt (`ssh -o BatchMode=yes`), or a file it can read. Use an account that can only read
  where you can. If the only account is an administrator, run only read commands with it
  (`tail`, `cat`, `docker logs`), and never anything that writes.

## One agent at a time

The keyboard, the mouse and the screen are shared by everything on that desktop. Two agents
sending input to one client undo each other (a mouse move cancels the other's `/logout`). The
start script refuses when a client already runs.
