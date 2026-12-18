# SPDX-License-Identifier: MIT
# Settings for the swg-*.ps1 scripts. Copy this file to %APPDATA%\swg-client\swg-client.psd1
# (or anywhere, and point the environment variable SWG_CLIENT_CONFIG at it), then fill it in.
# Keep the copy OUTSIDE any repository: it names your server's host and your test character.
# Values are literals only (a PowerShell data file runs no code).
@{
  # The folder that holds the client, and the client's executable in it.
  ClientDir    = 'C:\Games\SWG'
  Exe          = 'SwgClient_r.exe'

  # Optional: a regex on the window title, when several processes share the executable name.
  WindowTitle  = ''

  # The TEST character, never a real player's. Leave empty to read avatarName from the client's
  # auto-login file below ([ClientGame] avatarName).
  Character    = 'Testchar Example'
  AutoLoginCfg = 'user.cfg'

  # Where pictures go. Empty: %TEMP%\swg-client-shots. Never inside a repository's working tree.
  ShotsDir     = ''

  # The chat input box, in game-window pixels ("x,y"). Measure it on a shot of your own client:
  # it depends on the window size, the UI scale and where the chat window sits.
  ChatAt       = '260,667'

  # The key (virtual-key code) that toggles a mouse pointer when the client is in mouse-look
  # (a reticle, no pointer; the NGE client's default in the world). swg-say and swg-logout tap
  # it before clicking the chat box when no pointer shows. 0x12 = Alt; 0 = never tap it.
  PointerKey   = 0x12

  # Mouse-wheel notches to zoom out after entering the world (the default camera is too close).
  ZoomOut      = 12

  # Crash reports the client writes beside itself. Empty: "<Exe>-*.txt".
  CrashReports = ''

  # Where the SERVER records that the character entered or left the world. This is the proof;
  # a picture is not. Pick ONE way to read it and delete the others. {first} is the character's
  # first name, {name} the full name, {lines} the number of lines to read.
  Record       = @{
    # A) A JSON-lines events file on the server host, read over ssh (key authentication, no
    #    prompt), with one line per login and logout. Commands are arrays: program, arguments.
    #    No double quotes inside them: Windows PowerShell 5.1 mangles them for native programs.
    #    A server in a container: put 'timeout', '900' before 'tail' inside the 'docker exec' of
    #    Follow. Ending ssh does not end a 'tail -F' started by 'docker exec', and one is left
    #    running in the container for every start and logout.
    Tail   = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'tail', '-n', '{lines}', '/srv/swg/logs/events.jsonl')
    Follow = @('ssh', '-o', 'BatchMode=yes', '-o', 'ServerAliveInterval=15', 'game-host', 'tail', '-n', '0', '-F', '/srv/swg/logs/events.jsonl')
    Login  = '"type":"login".*"player":"{first}"'
    Logout = '"type":"logout".*"player":"{first}"'

    # B) The same, when the file is readable from this machine (a local server, a share):
    # Path   = '\\game-host\logs\events.jsonl'

    # C) A snapshot of who is online (SWGEmu Core3's log/who.json), polled:
    # Poll   = $true
    # Tail   = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'cat', '/srv/core3/bin/log/who.json')
    # Login  = '\{(?=[^{}]*"firstName":"{first}")(?![^{}]*"isOnline":false)[^{}]*\}'
  }
}
