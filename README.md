# opentide skills

<p align="center">
  <img src="docs/opentide-logo.svg" alt="opentide" width="280">
</p>

[![skills.sh](https://skills.sh/b/opentidehq/skills)](https://skills.sh/opentidehq/skills)

Canonical home for opentide detection skills. The plugin `opentide` teaches agents to model threats, define what to detect, and write the rules and queries. The machine-readable catalogue for `opentide setup skills` is [`manifest.json`](manifest.json).

## Install

Install the opentide MCP server once. The plugin starts it as `opentide mcp start` on `PATH`.

```bash
pip install --upgrade opentide
```

The same command moves to the latest release. Then use the command for your agent. Each one installs this repository.

| | Agent | Command |
| --- | --- | --- |
| <img src="docs/marketplace-skills-sh.png" width="36" height="36" alt="skills.sh"> | **skills.sh** | `npx skills add opentidehq/skills` |
| | **GitHub CLI** | `gh skill install opentidehq/skills --all` (gh 2.90 or later) |
| <img src="docs/marketplace-cursor.svg" width="36" height="36" alt="Cursor"> | **Cursor** | `/add-plugin opentidehq/skills` |
| <img src="docs/marketplace-claude.svg" width="36" height="36" alt="Claude Code"> | **Claude Code** | `/plugin marketplace add opentidehq/skills` then `/plugin install opentide@opentide` |
| <img src="docs/marketplace-vscode.svg" width="36" height="36" alt="Visual Studio Code"> | **VS Code** | Command Palette → **Chat: Install Plugin From Source** → `opentidehq/skills` |
| <img src="docs/marketplace-copilot.svg" width="36" height="36" alt="GitHub Copilot"> | **Copilot CLI** | `copilot plugin marketplace add opentidehq/skills` then `copilot plugin install opentide@opentide` |
| <img src="docs/marketplace-codex.svg" width="36" height="36" alt="OpenAI Codex"> | **Codex** | In this repo, run `/plugins` and install **opentide** |
| <img src="docs/marketplace-kiro.svg" width="36" height="36" alt="Kiro"> | **Kiro** | Powers → **Add Custom Power** → **Import from GitHub** → `https://github.com/opentidehq/skills` |

Copy [`AGENTS.md`](AGENTS.md) into a detection project when the agent reads project instructions from the workspace root.

VS Code needs `chat.plugins.enabled`. A conforming client starts `opentide mcp start` in this plugin root. Point the server at the detection content repository when that working directory is this skills repository. See the [opentide MCP configuration](https://github.com/opentidehq/opentide/blob/development/docs/mcp/configuration.md).

[`skills.sh.json`](skills.sh.json) groups the [skills.sh repository page](https://skills.sh/opentidehq/skills). skills.sh reads that file from the default branch on the next `npx skills add`.

Longer notes for each harness: [docs/install.md](docs/install.md).

## Architecture

Skills live once under `skills/`. Harness manifests at the repository root point at that tree.

```
plugin.json                      # Agent Plugins 1.0.0 manifest
mcp.json                         # opentide MCP server (opentide mcp start, stdio)
skills.sh.json                   # skills.sh repository page groups
coverage.json                    # opentide platform → skill map, checked against the engine
skills/                          # Canonical skills (only copy in git)
AGENTS.md                        # Unified agents.md entrypoint
POWER.md                         # Kiro Power (legacy activation; plugin.json is preferred)
steering/                        # Kiro workflow routing (points at skills/)
.cursor-plugin/plugin.json       # Cursor compatibility manifest
.claude-plugin/plugin.json       # Claude Code manifest (mcpServers → ./mcp.json)
.codex-plugin/plugin.json        # OpenAI Codex compatibility manifest
rules/                           # Cursor rules (optional)
```

Install-time caching may copy files into a local plugin cache on the user's machine. That cache is platform behaviour, and this repository keeps a single copy.

## Still to publish

These installs work from GitHub today. Each listing below needs the maintainer's account; what to enter is in [docs/publishing.md](docs/publishing.md), and [#19](https://github.com/opentidehq/skills/issues/19) tracks them.

| Catalogue | Where to submit |
| --- | --- |
| Claude plugin directory | [claude.ai/directory/manage](https://claude.ai/directory/manage), as a **Plugin bundle** |
| Cursor Marketplace | [cursor.com/marketplace/publish](https://cursor.com/marketplace/publish) |
| Awesome Copilot | [External plugin submission](https://github.com/github/awesome-copilot/issues/new?template=external-plugin.yml) issue |
| ChatGPT and Codex directory | [platform.openai.com/plugins](https://platform.openai.com/plugins), as a ZIP without the MCP server |
| Kiro registry | [kiro.dev/registry/submit](https://kiro.dev/registry/submit/?type=power) |

GitHub skill search already finds these skills: `gh skill search opentide --owner opentidehq`.

When this plugin starts the MCP server in its own directory, the server serves the host's project ([opentide#431](https://github.com/opentidehq/opentide/issues/431)).

## Contributing

1. Edit skills under `skills/<skill-name>/SKILL.md`.
2. Run `./scripts/validate-skills.sh` (frontmatter, manifest drift, plugin versions and `coverage.json`).
3. Regenerate the catalogue: `./scripts/build-manifest.sh` (commits `manifest.json`).
4. With the latest opentide installed, run `./scripts/check-opentide-coverage.sh --engine`.
5. Open a pull request. CI runs the same checks, and daily checks the latest opentide release.

Skills track opentide releases: every platform opentide deploys to has a skill, and each release is reviewed for skill impact. The process is in [AGENTS.md](AGENTS.md#keeping-skills-in-step-with-opentide).

`manifest.json` is the catalogue source for `opentide setup skills discover|show|install`. Harness plugin manifests at the repo root still point at `./skills/`.

See [`skills/README.md`](skills/README.md) for authoring conventions.

The opentide mark is copied from [opentidehq/.github](https://github.com/opentidehq/.github/tree/main/assets/svg) (`logo-normal.svg`, `icon-normal.svg`). Marketplace marks in this README identify install targets and belong to their respective owners.

## Privacy

This plugin distributes instructions, not a service. The skills, steering files, and manifests here are text your agent reads on your own machine. There is no telemetry, no analytics, and no callback: installing or using this plugin sends nothing to opentidehq, and we collect, store, and process no data about you, your repositories, or your detections.

The MCP server declared in [`mcp.json`](mcp.json) is stdio. It runs locally, against repositories you already control. When a skill has your agent query a security platform, that request goes straight from your environment to that vendor under credentials you configured yourself — this plugin is not an intermediary and adds no collection of its own. Each vendor's own terms govern that traffic.

## Support

| Need | Where |
| --- | --- |
| Bug, question, or a skill you want added | [GitHub issues](https://github.com/opentidehq/skills/issues) |
| Security disclosure | `digit-ec-opentide@ec.europa.eu` — please do not open a public issue |
| Maintainer | opentidehq · [opentide.org](https://opentide.org) |

## License

Licensed under the [European Union Public Licence v. 1.2](LICENSE) (EUPL-1.2).
