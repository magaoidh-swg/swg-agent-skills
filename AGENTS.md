# Working in swg-server-skills

This repository holds agent skills about the SWG private-server engines, for any server. It is
public and MIT licensed. It holds prose and citations, not engine code.

## Layout

- `plugins/core3/` covers SWGEmu Core3 (Pre-CU). `plugins/swg-source/` covers SWG-Source (NGE).
- A skill is `plugins/<plugin>/skills/<skill>/SKILL.md`. Longer notes it links go in the same
  folder's `references/`. Installers copy one skill folder at a time, so a skill links only to
  files inside its own folder, and to other skills by name.
- Each plugin has two manifests that must agree: `.claude-plugin/plugin.json` (Claude Code) and
  `plugin.json` (Agent Plugins, read by Codex). Each plugin is listed in both marketplaces,
  `.claude-plugin/marketplace.json` and `.agents/plugins/marketplace.json`.

## Writing a skill

- Front matter: only `name` and `description` (the Agent Skills keys `license`,
  `compatibility`, `metadata` and `allowed-tools` are allowed too). `name` is lowercase with
  hyphens and equals the folder name. Skill names start with their engine (`core3-`,
  `swg-source-`).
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

## What does not belong here

- Anything about one server or team: host names, addresses, machine paths, deployment layout,
  accounts, players, characters, a team's issue numbers or branching rules.
- Features of a fork. If a fact needs a fork's code, it belongs in that fork's own docs.
- Engine code beyond a short quoted line.

## Before a pull request

Run `node scripts/validate.mjs`. It checks front matter, manifests, links, and that no address or
machine path slipped in. CI also runs `claude plugin validate` and `npx skills add . --list`.
