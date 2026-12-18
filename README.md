# SWG agent skills

Agent skills for people who run or develop a **Star Wars Galaxies private server** and its game
client. They hold what an AI coding agent needs to know about the two open server engines, and
how to drive a game client and check work in game, so it does not have to learn it again on
every server:

| Plugin | For | What it knows |
|---|---|---|
| [`core3`](plugins/core3/) | [SWGEmu Core3](https://github.com/swgemu/Core3) (Pre-CU), C++ and Lua | Lua and engine pitfalls, where each gameplay rate and switch lives, the server console |
| [`swg-source`](plugins/swg-source/) | [SWG-Source](https://github.com/SWG-Source) (NGE), C++ and Java | Processes and zones, scripts and triggers, objvars, datatables, string ids, natives, the console, the game database, and building the 64-bit client from source with the patch archive it needs |
| [`swg-client`](plugins/swg-client/) | Either engine, with a game client on Windows | Driving a game client from an agent (start, chat, camera, screenshots, a clean logout confirmed by the server), what that can and cannot prove, and verifying deployed work with evidence on the issue. Carries PowerShell and Node scripts |

Every fact names the file and line in the engine's public source that it comes from, or says how
it was seen in game. The engine skills are prose and citations: no engine code is copied here.
The `swg-client` skills also carry their own scripts, written for this repository (MIT).

The skills use the open [Agent Skills](https://agentskills.io/specification) format, so any
harness that reads `SKILL.md` can use them. Install the plugin of the engine you run, and
`swg-client` if an agent should check work in game.

This repository was called `swg-server-skills` until December 2026. GitHub redirects the old
address, but the marketplace is now named `swg-agent-skills`: where a settings file enables
`core3@swg-server-skills`, change both the marketplace's name and the name after the `@`.

## Install

### Claude Code

```sh
claude plugin marketplace add magaoidh-swg/swg-agent-skills
claude plugin install core3@swg-agent-skills        # or swg-source@swg-agent-skills
claude plugin install swg-client@swg-agent-skills
```

To offer the plugin to everyone who opens a repository, add this to the repository's
`.claude/settings.json` (keys from the [settings reference](https://code.claude.com/docs/en/settings-reference);
Claude Code honours them after the folder is trusted):

```json
{
  "extraKnownMarketplaces": {
    "swg-agent-skills": {
      "source": { "source": "github", "repo": "magaoidh-swg/swg-agent-skills" }
    }
  },
  "enabledPlugins": {
    "core3@swg-agent-skills": true
  }
}
```

Docs: [plugin marketplaces](https://code.claude.com/docs/en/plugin-marketplaces).

### Codex

```sh
codex plugin marketplace add magaoidh-swg/swg-agent-skills
codex plugin add core3@swg-agent-skills             # or swg-source@swg-agent-skills
codex plugin add swg-client@swg-agent-skills
```

Codex reads the marketplace at [`.agents/plugins/marketplace.json`](.agents/plugins/marketplace.json)
and each plugin's root `plugin.json` ([Agent Plugins](https://agent-plugins.org/specification)
format). Docs: [build plugins](https://developers.openai.com/codex/plugins/build/).

### Any other harness (Cursor, Copilot, Gemini, opencode, Amp, and others)

The [`skills` CLI](https://github.com/vercel-labs/skills) copies skills into the folder each
harness reads, such as `.agents/skills/`:

```sh
npx skills add magaoidh-swg/swg-agent-skills --list          # what is here
npx skills add magaoidh-swg/swg-agent-skills --skill core3-lua
npx skills add magaoidh-swg/swg-agent-skills --skill 'swg-client-*'
```

Or copy a skill folder (`plugins/<plugin>/skills/<skill>/`) into your harness's skills folder
by hand. Each skill folder stands alone, its scripts included.

### Is `swg-client` safe to point at my live server?

It is meant for the live server, because work is proved where it runs, and it is built to touch
as little as possible there. Decide these before you let an agent use it:

- **A test account and character of their own.** The scripts act only as the character in your
  settings file. Never give an agent a real player's login, or the owner's.
- **Reading, not writing, on the server.** The scripts read the server's login record and logs
  with commands that print; `server-logs.ps1` refuses commands that change things. Give the
  machine an account that can only read where you can.
- **What the character does is real.** A line said in chat is seen by players nearby; a GM or
  admin command changes the game. The skills tell the agent to use none unless the task asks.
- **One agent at a time, and always log out.** A test character left in the world counts as
  online and can hold up a restart. The logout script waits for the server's own record.
- **Pictures leave the machine only after a look.** Publishing to a public repository needs an
  explicit `-Reviewed`, after crop and blur. The settings files stay outside any repository.

### What is not here

- **Codex `.codex-plugin/plugin.json`.** The Codex guide calls it a compatibility fallback for the
  root `plugin.json`, which these plugins have. It is left out.
- **Scripts for Linux or macOS.** The game client is a Windows program; the `swg-client` scripts
  run in Windows PowerShell 5.1 and PowerShell 7 on Windows.
- **An in-session `/plugin` command line for Claude Code.** The commands above are the shell
  commands of the documentation; the in-session form was not checked.

## Layout

```
.claude-plugin/marketplace.json      Claude Code marketplace: the three plugins
.agents/plugins/marketplace.json     Codex marketplace: the same three plugins
plugins/<plugin>/
  .claude-plugin/plugin.json         Claude Code plugin manifest
  plugin.json                        Agent Plugins manifest (Codex)
  skills/<skill>/SKILL.md            one skill; detail in skills/<skill>/references/,
                                     its own scripts in skills/<skill>/scripts/
scripts/validate.mjs                 the checks CI runs: skills, manifests, links, privacy
scripts/check-scripts.ps1            the PowerShell parser, PSScriptAnalyzer and node --check
                                     over the skills' scripts
```

## Contributing

Facts that hold for **any** Core3 or SWG-Source server are welcome. Read [AGENTS.md](AGENTS.md)
first: it is the house style for skills, and agents read it too. In short:

1. Each fact cites the engine's public source with a file and line (and the function, since
   lines move), or says it was seen in game and how. What you read somewhere and did not
   confirm is marked *unverified*.
2. Nothing about one server: no host names, addresses, paths on a machine, account, player or
   character names, or a team's own workflow. In scripts, every such value is a setting.
3. No engine code beyond a short quoted line. Core3 is AGPL-3.0 and SWG-Source has its own terms;
   this repository is MIT and holds prose, citations and its own scripts.
4. Run `node scripts/validate.mjs`, and `pwsh -File scripts/check-scripts.ps1` if you changed a
   script, before you open a pull request. CI runs both, the Claude Code plugin validator, and
   `npx skills add . --list`.

## Licence

[MIT](LICENSE). The engines these skills describe keep their own licences.
