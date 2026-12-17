# SPDX-License-Identifier: MIT
# Log sources for server-logs.ps1. Copy to %APPDATA%\swg-client\server-logs.psd1 (or point
# SWG_SERVER_LOGS_CONFIG at your copy) and fill it in. Keep the copy OUTSIDE any repository.
# Each source is a command that PRINTS lines: program, then arguments. {lines} = -Lines.
# No shell operators (; | > &), no double quotes, nothing that writes. `game-host` is an ssh host
# alias in your ~/.ssh/config, with a key and, where you can, an account that can only read.
@{
  Sources = @{
    # SWG-Source in a container: every server process's console, and a stationchat log.
    'game'       = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'docker', 'logs', '--tail', '{lines}', 'swg-game')
    'chat'       = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'docker', 'exec', 'swg-game', 'tail', '-n', '{lines}', '/srv/swg/chat/var/log/swgchat.log')

    # SWGEmu Core3: the main log and the who-is-online snapshot, in the server's bin/log folder.
    'core3'      = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'tail', '-n', '{lines}', '/srv/core3/bin/log/core3.log')
    'core3-who'  = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'cat', '/srv/core3/bin/log/who.json')

    # A web application of your own, in a container.
    'web'        = @('ssh', '-o', 'BatchMode=yes', 'game-host', 'docker', 'logs', '--tail', '{lines}', 'my-web-app')
  }
}
