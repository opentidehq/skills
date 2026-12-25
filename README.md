[![opentide skills: Detection engineering for your coding agent.](https://raw.githubusercontent.com/opentidehq/.github/main/assets/readme/skills.svg)](https://opentide.org)

# opentide skills

What a coding agent should know before it writes a detection: how to model a threat, decide what to detect, and write the rule and its query for each platform. One plugin, `opentide`, for every agent below.

[Install](#install) · [All the skills](skills/README.md) · [skills.sh](https://skills.sh/opentidehq/skills) · [opentide.org](https://opentide.org)

[![skills.sh](https://skills.sh/b/opentidehq/skills)](https://skills.sh/opentidehq/skills)

## Install

First install opentide. The plugin starts its MCP server, `opentide mcp start`, from your `PATH`.

```bash
pip install --upgrade opentide
```

Then use the command for your agent:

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

For VS Code, turn on `chat.plugins.enabled` first. The notes for each agent are in [docs/install.md](docs/install.md).

If the MCP server starts in this plugin's folder instead of your project, point it at your detection repository: [MCP configuration](https://opentide.org/docs/mcp/configuration/). An agent that reads its instructions from the project can also use a copy of [`AGENTS.md`](AGENTS.md).

## What your agent learns

| | Skills |
| --- | --- |
| **opentide objects** | [Threats](skills/opentide-threat/SKILL.md), [objectives](skills/opentide-objective/SKILL.md), [rules](skills/opentide-rule/SKILL.md) and [the telemetry they depend on](skills/opentide-visibility/SKILL.md) |
| **Detection practice** | [Detection engineering](skills/detection-engineering/SKILL.md), [backtesting](skills/backtest/SKILL.md), [lint findings](skills/lint/SKILL.md), [threat hunting](skills/threat-hunting/SKILL.md) and [MITRE ATT&CK](skills/mitre-attack/SKILL.md) |
| **Platforms** | [KQL](skills/kusto-query-language/SKILL.md), [Sentinel](skills/microsoft-sentinel/SKILL.md), [Defender](skills/microsoft-defender/SKILL.md), [Splunk](skills/splunk-spl-processing/SKILL.md), [CrowdStrike](skills/crowdstrike-falcon/SKILL.md), [Elastic](skills/elastic-security/SKILL.md), [SentinelOne](skills/sentinelone-singularity/SKILL.md), [Carbon Black](skills/carbon-black-cloud/SKILL.md), [HarfangLab](skills/harfanglab/SKILL.md), [Sysdig](skills/sysdig-secure/SKILL.md), [Bitdefender](skills/bitdefender-gravityzone/SKILL.md), [Graylog](skills/graylog/SKILL.md), [Exabeam](skills/exabeam-siem/SKILL.md), [Google SecOps](skills/google-secops/SKILL.md) and [Datadog](skills/datadog-cloud-siem/SKILL.md) |
| **Cloud and identity** | [AWS](skills/amazon-web-services/SKILL.md), [Azure](skills/microsoft-azure/SKILL.md), [Google Cloud](skills/google-cloud-platform/SKILL.md), [Entra ID](skills/entra-id/SKILL.md), [Okta](skills/okta-identity/SKILL.md) and [identity providers](skills/identity-providers/SKILL.md) |
| **How systems work** | [Windows](skills/windows-internals/SKILL.md) and [its event logs](skills/windows-event-logs/SKILL.md), [Active Directory](skills/active-directory/SKILL.md), [Linux](skills/linux-internals/SKILL.md), [macOS](skills/macos-internals/SKILL.md), [networks](skills/network-protocols/SKILL.md) and [email](skills/email-and-collaboration/SKILL.md) |

## Contributing

1. Edit skills under `skills/<skill-name>/SKILL.md`.
2. Run `./scripts/validate-skills.sh` (frontmatter, manifest drift, plugin versions and `coverage.json`).
3. Regenerate the catalogue: `./scripts/build-manifest.sh` (commits `manifest.json`).
4. With the latest opentide installed, run `./scripts/check-opentide-coverage.sh --engine`.
5. Open a pull request. CI runs the same checks, and daily checks the latest opentide release.

Skills track opentide releases: every platform opentide deploys to has a skill, and each release is reviewed for skill impact. The process is in [AGENTS.md](AGENTS.md#keeping-skills-in-step-with-opentide).

`manifest.json` is the catalogue source for `opentide setup skills discover|show|install`. Harness plugin manifests at the repo root still point at `./skills/`.

See [`skills/README.md`](skills/README.md) for authoring conventions.

<details>
<summary>How the repository is laid out</summary>

Each skill is kept once, under `skills/`. The manifests at the root point every agent at that folder.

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

[`manifest.json`](manifest.json) is the catalogue `opentide setup skills` reads, and [`skills.sh.json`](skills.sh.json) groups the page on skills.sh.

</details>

The marketplaces the plugin is not listed on yet, and how to submit it, are in [docs/publishing.md](docs/publishing.md) ([#19](https://github.com/opentidehq/skills/issues/19)).

## Privacy

This plugin distributes instructions, not a service. The skills, steering files, and manifests here are text your agent reads on your own machine. There is no telemetry, no analytics, and no callback: installing or using this plugin sends nothing to opentidehq, and we collect, store, and process no data about you, your repositories, or your detections.

The MCP server declared in [`mcp.json`](mcp.json) is stdio. It runs locally, against repositories you already control. When a skill has your agent query a security platform, that request goes straight from your environment to that vendor under credentials you configured yourself — this plugin is not an intermediary and adds no collection of its own. Each vendor's own terms govern that traffic.

## Support

| Need | Where |
| --- | --- |
| Bug, question, or a skill you want added | [GitHub issues](https://github.com/opentidehq/skills/issues) |
| Security disclosure | `digit-ec-opentide@ec.europa.eu` — please do not open a public issue |
| Maintainer | opentidehq · [opentide.org](https://opentide.org) |

## The opentide project

| Repository | What it is |
| --- | --- |
| [opentide](https://github.com/opentidehq/opentide) | The CLI, the MCP server, the language server and the SDKs |
| [specifications](https://github.com/opentidehq/specifications) | What a threat, an objective, a rule and each platform's block mean |
| [library](https://github.com/opentidehq/library) | Threats, objectives and rules anyone can reuse |
| [explorer](https://github.com/opentidehq/explorer) | An app to read a detection library and see its gaps |
| [vscode-extension](https://github.com/opentidehq/vscode-extension) | The workbench for VS Code, Cursor and other editors |
| [website](https://github.com/opentidehq/website) | [opentide.org](https://opentide.org): the docs, the blog and the changelog |

## Licence

[EUPL-1.2](LICENSE). The marks in the install table belong to their owners.
