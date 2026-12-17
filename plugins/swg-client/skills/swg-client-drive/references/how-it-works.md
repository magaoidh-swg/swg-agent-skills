# How an agent drives the client without a computer-use model

**The idea.** A computer-use model is one way to act on a screen. It is not needed here, because
the agent already has the two things such a model provides: a way to send input, and a way to
see. An agent with a shell can call Windows directly, and a model that reads images can read a
screenshot. What is left is a loop:

1. **Act.** Bring the game window to the front and send an input: a key, a line of text, a
   click at a point, a mouse-wheel turn, a relative mouse move.
2. **Capture.** Copy the window's picture (its client area, without the title bar) to a PNG.
3. **Look.** The agent opens the PNG and reads it: chat lines, windows, the HUD, the world.
4. **Decide** the next input, or stop.

Each turn takes a few seconds (the input, a short wait for the game to draw, the capture, and the
model reading the image). That is fast enough to log in, talk to an NPC, open a terminal, use a
slash command or look around; it is far too slow to play anything that needs reactions, and it
must not steer a character (see the hard rules in SKILL.md).

**The Windows calls.** All from `user32.dll`, through a small C# type the module compiles with
`Add-Type`; nothing is installed.

| Step | Call | Why this one |
|---|---|---|
| Find the window | `Get-Process` by executable name, its `MainWindowHandle` | The client has one main window |
| Bring it to the front | `SetForegroundWindow`; if Windows refuses, `AttachThreadInput` to the foreground window's thread, then `BringWindowToTop`, `SetActiveWindow`, `SetFocus` | Windows refuses focus to a background process while another window holds it; joining the input queues lifts that lock. The other window is not answered or closed |
| Keys | `keybd_event` with a **scan code** from `MapVirtualKey` | The client reads the keyboard through DirectInput, which reads scan codes; a virtual-key-only event is not seen. Shifted characters press Shift around the key (`VkKeyScan`) |
| Mouse | `SetCursorPos`, then `mouse_event` (a 1-pixel move first, then down and up) | The game notices the pointer arrive before the click. Wheel turns are `mouse_event` with 120 per notch |
| Capture | `GetClientRect` + `ClientToScreen`, then `Graphics.CopyFromScreen` | The picture as drawn on the screen: what a player sees. It needs the window on top and a session that draws |
| DPI | `SetProcessDPIAware` | Without it the coordinates are scaled on a high-DPI screen and clicks land in the wrong place |

**Guards, because input goes where Windows sends it, not where you meant.** Keys go to the
focused window, so the scripts refuse to type unless the game has focus. Mouse input goes to the
window under the pointer, so the scripts check `WindowFromPoint` belongs to the game before a
click or a wheel turn. Both refusals were added after real failures (see
[troubleshooting.md](troubleshooting.md)).

**The server is the clock, not a timer.** "In the world" is the server's login record for the
character, followed as it is written (`tail -F` over ssh, or a file the machine can read). The
start script waits for that line; it never sleeps a fixed time and hopes. The world finishes
drawing a few seconds after the line, so the script waits about 8 s before its first picture.
Seen on an SWG-Source server: the login line came about 25 s after the client started, and the
logout line about 36 s after `/logout` (30 s countdown).
