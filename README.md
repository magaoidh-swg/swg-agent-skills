# SWG server skills

Agent skills for people who run or develop a **Star Wars Galaxies private server**. They hold
what an AI coding agent needs to know about the two open server engines, so it does not have to
learn it again on every server:

| Plugin | Engine | What it knows |
|---|---|---|
| [`core3`](plugins/core3/) | [SWGEmu Core3](https://github.com/swgemu/Core3) (Pre-CU), C++ and Lua | Lua and engine pitfalls, where each gameplay rate and switch lives, the server console |
| [`swg-source`](plugins/swg-source/) | [SWG-Source](https://github.com/SWG-Source) (NGE), C++ and Java | Processes and zones, scripts and triggers, objvars, datatables, string ids, natives, the console, the game database |

Every fact names the file and line in the engine's public source that it comes from, or says how
it was seen in game. The skills are prose and citations: no engine code is copied here.

The skills use the open [Agent Skills](https://agentskills.io/specification) format, so any
harness that reads `SKILL.md` can use them. Install only the plugin of the engine you run.

## Install

### Claude Code

```sh
claude plugin marketplace add magaoidh-swg/swg-server-skills
claude plugin install core3@swg-server-skills        # or swg-source@swg-server-skills
```

To offer the plugin to everyone who opens a repository, add this to the repository's
`.claude/settings.json` (keys from the [settings reference](https://code.claude.com/docs/en/settings-reference);
Claude Code honours them after the folder is trusted):

```json
{
  "extraKnownMarketplaces": {
    "swg-server-skills": {
      "source": { "source": "github", "repo": "magaoidh-swg/swg-server-skills" }
    }
  },
  "enabledPlugins": {
    "core3@swg-server-skills": true
  }
}
```

Docs: [plugin marketplaces](https://code.claude.com/docs/en/plugin-marketplaces).

### Codex

```sh
codex plugin marketplace add magaoidh-swg/swg-server-skills
codex plugin add core3@swg-server-skills             # or swg-source@swg-server-skills
```

Codex reads the marketplace at [`.agents/plugins/marketplace.json`](.agents/plugins/marketplace.json)
and each plugin's root `plugin.json` ([Agent Plugins](https://agent-plugins.org/specification)
format). Docs: [build plugins](https://developers.openai.com/codex/plugins/build/).

### Any other harness (Cursor, Copilot, Gemini, opencode, Amp, and others)

The [`skills` CLI](https://github.com/vercel-labs/skills) copies skills into the folder each
harness reads, such as `.agents/skills/`:

```sh
npx skills add magaoidh-swg/swg-server-skills --list          # what is here
npx skills add magaoidh-swg/swg-server-skills --skill core3-lua
```

Or copy a skill folder (`plugins/<plugin>/skills/<skill>/`) into your harness's skills folder
by hand. Each skill folder stands alone.

### What is not here

- **Codex `.codex-plugin/plugin.json`.** The Codex guide calls it a compatibility fallback for the
  root `plugin.json`, which these plugins have. It is left out.
- **An in-session `/plugin` command line for Claude Code.** The commands above are the shell
  commands of the documentation; the in-session form was not checked.

## Layout

```
.claude-plugin/marketplace.json      Claude Code marketplace: the two plugins
.agents/plugins/marketplace.json     Codex marketplace: the same two plugins
plugins/<plugin>/
  .claude-plugin/plugin.json         Claude Code plugin manifest
  plugin.json                        Agent Plugins manifest (Codex)
  skills/<skill>/SKILL.md            one skill; detail in skills/<skill>/references/
scripts/validate.mjs                 the checks CI runs
```

## Contributing

Facts that hold for **any** Core3 or SWG-Source server are welcome. Read [AGENTS.md](AGENTS.md)
first: it is the house style for skills, and agents read it too. In short:

1. Each fact cites the engine's public source with a file and line (and the function, since
   lines move), or says it was seen in game and how. What you read somewhere and did not
   confirm is marked *unverified*.
2. Nothing about one server: no host names, addresses, paths on a machine, account, player or
   character names, or a team's own workflow.
3. No engine code beyond a short quoted line. Core3 is AGPL-3.0 and SWG-Source has its own terms;
   this repository is MIT and holds prose and citations.
4. Run `node scripts/validate.mjs` before you open a pull request. CI runs it, the Claude Code
   plugin validator, and `npx skills add . --list`.

## Licence

[MIT](LICENSE). The engines these skills describe keep their own licences.
