# Working in swg-agent-skills

This repository holds agent skills about the SWG private-server engines, and about driving a game
client and checking work in game, for any server. It is public and MIT licensed. It holds prose, citations and the
skills' own scripts, not engine code.

## Layout

- `plugins/core3/` covers SWGEmu Core3 (Pre-CU). `plugins/swg-source/` covers SWG-Source (NGE).
  `plugins/swg-client/` covers driving a game client from an agent and verifying work with
  evidence, for either engine.
- A skill is `plugins/<plugin>/skills/<skill>/SKILL.md`. Longer notes it links go in the same
  folder's `references/`, and scripts it runs in its own `scripts/`. Installers copy one skill
  folder at a time, so a skill links only to files inside its own folder, and to other skills by
  name.
- Each plugin has two manifests that must agree: `.claude-plugin/plugin.json` (Claude Code) and
  `plugin.json` (Agent Plugins, read by Codex). Each plugin is listed in both marketplaces,
  `.claude-plugin/marketplace.json` and `.agents/plugins/marketplace.json`.

## Writing a skill

- Front matter: only `name` and `description` (the Agent Skills keys `license`,
  `compatibility`, `metadata` and `allowed-tools` are allowed too). `name` is lowercase with
  hyphens and equals the folder name. Skill names start with their plugin (`core3-`,
  `swg-source-`, `swg-client-`).
- `description` says what the skill covers and when to use it ("Use when ..."), precisely enough
  that an agent loads it for the right task and not for others. 1,024 characters at most.
- Keep `SKILL.md` under 500 lines; move detail into `references/`.

## Writing a fact

- Cite the engine's public source: the repository, the path, the line, and the function name
  (lines move). For SWG-Source, `script/…` means
  `sku.0/sys.server/compiled/game/script/…` in [SWG-Source/dsrc](https://github.com/SWG-Source/dsrc),
  and `src:…` a path in [SWG-Source/src](https://github.com/SWG-Source/src). For Core3, paths
  are in [swgemu/Core3](https://github.com/swgemu/Core3) (branch `unstable`) unless they name
  [swgemu/engine3](https://github.com/swgemu/engine3).
- A fact seen in game says so, and how. What was not confirmed in a file or in game is marked
  *unverified*.
- Say what the fact means for someone changing a server: the trap, and what to do instead.

## Writing a script

- Every host, path, account, character, repository and window name is a parameter or a setting
  in a small settings file the user fills in, with an `*.example.psd1` (or similar) beside the
  script that names nothing real: the host `game-host`, paths under `C:\Games\` or `/srv/`.
  Settings files live outside any repository.
- A first line `# SPDX-License-Identifier: MIT` (after a shebang), then the usage.
- Scripts that touch a live server only read, and say so; scripts that send input to a game
  refuse when the input would land somewhere else.
- Say in the skill which Windows, PowerShell or Node versions the scripts were used on.

## What does not belong here

- Anything about one server or team: host names, addresses, machine paths, deployment layout,
  accounts, players, characters, a team's issue numbers or branching rules.
- Features of a fork. If a fact needs a fork's code, it belongs in that fork's own docs.
- Engine code beyond a short quoted line.

## Before a pull request

Run `node scripts/validate.mjs`. It checks front matter, manifests, links, and that no address,
private host name, share, machine path or key slipped in, in prose and in scripts. If you changed
a script, run `pwsh -File scripts/check-scripts.ps1` (the PowerShell parser, PSScriptAnalyzer,
`node --check`). CI also runs both, `claude plugin validate` and `npx skills add . --list`.
