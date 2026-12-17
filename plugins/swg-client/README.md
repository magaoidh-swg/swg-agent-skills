# swg-client

Skills for checking server work **in game**, and for proving it on the issue. They hold what was
learned driving a Star Wars Galaxies client from a coding agent: how it works without a
computer-use model, what it is and is not accurate enough for, and the failures actually seen.
They work with either engine (SWG-Source or SWGEmu Core3); the engine-specific parts (which
server record proves a login or a logout) are in each skill's `references/`.

| Skill | What it does | Scripts |
|---|---|---|
| [`swg-client-drive`](skills/swg-client-drive/SKILL.md) | Start the client and wait for the server's login record, chat and slash commands, camera, screenshots with crop and blur, clean logout confirmed by the server | `swg-start`, `swg-status`, `swg-shot`, `swg-say`, `swg-input`, `swg-camera`, `swg-keepalive`, `swg-logout` (PowerShell, one settings file) |
| [`swg-client-verify`](skills/swg-client-verify/SKILL.md) | Verify deployed work in game, in a web page or in the server's logs (read only), redact pictures, attach them to the issue, write the closing comment | `publish-evidence`, `redact-image`, `server-logs` (PowerShell), `web-shot` (Node, playwright-core) |

The scripts are Windows-only (the client is a Windows program). They were used on Windows 11 with
Windows PowerShell 5.1 and PowerShell 7.6, and on 2026-12-17 run against a live SWG-Source
server and its client. Every host, path, account, character and repository
is a setting you fill in; the examples in `*.example.psd1` name nothing real.

Install and contribution notes: the [repository README](../../README.md).
