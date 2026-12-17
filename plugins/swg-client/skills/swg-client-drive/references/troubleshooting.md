# What goes wrong, and the fix

| Sign | Cause | Fix |
|---|---|---|
| `swg-start.ps1`: NOT STARTED, session disconnected | A disconnected remote-desktop session has no display | `tscon <id> /dest:console`, elevated, on that machine; then start again ([preconditions.md](preconditions.md)) |
| Captures are black or show the wrong window | The screen is locked, the session is disconnected, or another window is on top | Unlock; attach the session; the shot script brings the game to the front before capturing |
| Client exits at once; a crash report beside the executable | Usually the renderer or the client's data | Read the report's first lines (printed by `swg-start.ps1`). On 64-bit 2.0 clients a renderer that draws nothing in a window is a known trap: pin the one that works in the client's settings |
| TIMED OUT, client running, no login record | Server down or restarting, a login error, character selection or creation, or the record is not where the settings say | Look at `swg-shot.ps1`. Check the record by hand (`swg-status.ps1`). Server down: report, do not start it. Close the client (it is not in the world) |
| The client dials the wrong server | The login screen reads the address at its first occurrence | Edit it where it first appears ([character-creation.md](character-creation.md)) |
| A character with a random name appeared | Auto-connect on, `avatarName` empty or unknown | [character-creation.md](character-creation.md) |
| "The game window does not have focus" (no keys sent) | Another window holds focus; Windows refuses to hand it to a background process | The scripts take focus with `AttachThreadInput`; if it still fails, report what holds focus. Never answer the other window |
| "Something covers the game window ... Shell_SystemDim" | A Windows security prompt dims the whole screen and swallows every click and wheel turn; the keyboard still works | Leave the prompt for the machine's owner. Keyboard-only steps: `swg-say.ps1 -Enter`, `swg-logout.ps1 -Enter`, `swg-input.ps1 -Keys`. The camera cannot zoom until it is gone |
| Typed text opens windows or moves the character | Enter went to an open window with a default button, so chat never opened and the letters acted as hotkeys | Close windows first (`swg-input.ps1 -Keys "{ESC}"`, one per window), look, then say again. Clicking the chat box (the default) avoids it |
| Clicks do nothing in the world | The client is in mouse-look: the reticle picks, not the pointer | Tap Alt (`swg-input.ps1 -Vk 0x12`) for a pointer; tap it again before turning the camera |
| `swg-say.ps1` typed into the world: windows opened, the character stood up | Mouse-look hid the pointer, so the click on the chat box reached nothing (before `PointerKey`) | The scripts now tap `PointerKey` when no pointer shows. If yours toggles with another key, set it; close the opened windows with `{ESC}` |
| A wheel turn scrolls a window instead of zooming | The pointer is over an open window | Close it, or the camera script's centre point is covered by it |
| `/logout` countdown starts but no logout record | Something moved the mouse or pressed a key and cancelled it; or the server wants the character seated | Run `swg-logout.ps1` again; it stops keepalives first. Core3: `-Before "/sit"` |
| Character in the world per the server, client at character selection or gone | Idle drop, or a killed client; the server wrote no logout | `swg-start.ps1` (logs in again), then `swg-logout.ps1` |
| The client logs in again seconds after a logout | Auto-connect logs in whenever it reaches the login screen | `swg-logout.ps1` closes the client the moment the logout is recorded; never leave it at the login screen |
| The shot shows the camera inside the character's head | The default camera is too close | `swg-camera.ps1 -Zoom -12` (blocked while a system prompt dims the screen) |
| Git Bash turns `/` arguments into Windows paths | MSYS path conversion | Run the scripts from PowerShell, or prefix `MSYS_NO_PATHCONV=1` |
| ssh in the settings fails with a mangled argument | Windows PowerShell 5.1 strips double quotes from native arguments | No double quotes inside Record commands; split them into separate array items |
