# Installation guide

This repository ships **one** skill tree and **multiple harness manifests** at the repo root. Pick the method for your agent.

## Universal — `.agents/skills/`

Works across Cursor, Copilot, Codex, Kiro, Claude Code, Gemini CLI, and other [Agent Skills clients](https://agentskills.io/clients).

```bash
git clone https://github.com/opentidehq/skills.git
cd skills
mkdir -p /path/to/project/.agents/skills
cp -r skills/* /path/to/project/.agents/skills/
cp AGENTS.md /path/to/project/
```

Or:

```bash
cd /path/to/project
npx skills add opentidehq/skills
cp AGENTS.md .
```

`npx skills add` is also the listing path for the [skills.sh leaderboard](https://skills.sh/opentidehq/skills). The repository page groups come from [`skills.sh.json`](../skills.sh.json) on the default branch, refreshed when the CLI installs from this repo.

With the GitHub CLI (2.90 or later), find and install the same skills:

```bash
gh skill search opentide --owner opentidehq
gh skill install opentidehq/skills --all               # every skill
gh skill install opentidehq/skills sysdig-secure       # one skill
```

## Agent Plugins

Root [`plugin.json`](../plugin.json) and [`mcp.json`](../mcp.json) follow [Agent Plugins 1.0.0](https://agent-plugins.org/specification). Clients discover skills from `skills/` and MCP servers only from `mcp.json`. The opentide server is:

```json
{
  "type": "stdio",
  "command": "opentide",
  "args": ["mcp", "start"]
}
```

Install the server with `pip install opentide` so `opentide` is on `PATH`; it ships the MCP server and every platform SDK, and has no extras. When the client starts that process in this skills repository, point it at the detection content repository using the [opentide MCP configuration](https://github.com/opentidehq/opentide/blob/development/docs/mcp/configuration.md).

Claude Code reads MCP servers from the harness manifest. [`.claude-plugin/plugin.json`](../.claude-plugin/plugin.json) sets `"mcpServers": "./mcp.json"` so it uses the same Agent Plugins entry. VS Code 1.140 selects the root `plugin.json` when `$schema` is the Agent Plugins 1.0.0 identifier, then loads `skills/` and `mcp.json`.

## Cursor

In Cursor chat:

```text
/add-plugin opentidehq/skills
```

Manifest: [`.cursor-plugin/plugin.json`](../.cursor-plugin/plugin.json) → `"skills": "./skills/"`

Marketplace: [`.cursor-plugin/marketplace.json`](../.cursor-plugin/marketplace.json)

The plugin is not in the public Cursor Marketplace yet ([publishing.md](publishing.md)).

## Claude Code

```text
/plugin marketplace add opentidehq/skills
/plugin install opentide@opentide
```

Manifest: [`.claude-plugin/plugin.json`](../.claude-plugin/plugin.json)

Skills are namespaced: `/opentide:<skill-name>`

This is the repository's own marketplace. The plugin is not in Anthropic's plugin directory yet ([publishing.md](publishing.md)).

The plugin's MCP server is local (stdio). Claude Code and Cowork sessions on your computer start it; chat on claude.ai, Claude Desktop and mobile do not load a plugin's local MCP servers.

## GitHub Copilot (VS Code / CLI)

**VS Code** — Command Palette → **Chat: Install Plugin From Source** → `opentidehq/skills`. Enable `chat.plugins.enabled`.

**Copilot CLI:**

```bash
copilot plugin marketplace add opentidehq/skills
copilot plugin install opentide@opentide
```

Copilot CLI reads the root [`plugin.json`](../plugin.json) and discovers `skills/` from it — no harness-specific manifest is needed. It reads the marketplace at [`.claude-plugin/marketplace.json`](../.claude-plugin/marketplace.json). The plugin is not in the default Awesome Copilot marketplace yet ([publishing.md](publishing.md)).

## OpenAI Codex

Open this repository in Codex CLI, then:

```text
/plugins
```

Install **opentide** from the **opentide** marketplace.

Repo marketplace: [`.agents/plugins/marketplace.json`](../.agents/plugins/marketplace.json)

Manifest: [`.codex-plugin/plugin.json`](../.codex-plugin/plugin.json)

Outside this repository, add the marketplace by its GitHub name, then install from `/plugins`:

```bash
codex plugin marketplace add opentidehq/skills
```

The git marketplace is the way to get the skills with the opentide MCP server. The public ChatGPT and Codex directory takes local MCP servers only from partners OpenAI has approved, so a listing there would carry the skills alone ([publishing.md](publishing.md)).

## Kiro

Kiro has two complementary mechanisms — both supported from this repo without duplicating skill content.

### Kiro Power (recommended)

The power is this repository's Agent Plugin: Kiro reads [`plugin.json`](../plugin.json) (its `keywords` activate the power), `skills/` and `mcp.json`. `POWER.md` and `steering/` remain for the older format. It activates on detection-engineering keywords and routes workflows via `steering/` files that point at canonical `skills/`.

1. Kiro IDE → **Powers** panel (👻⚡) → **Add Custom Power**
2. **Import power from GitHub** → `https://github.com/opentidehq/skills`
3. Install `opentide` first (`pip install opentide`), so Kiro can start the MCP server

Docs: [Create powers](https://kiro.dev/docs/powers/create/) · [Install powers](https://kiro.dev/docs/powers/installation/)

### Kiro Agent Skills (à la carte)

Import individual skills from GitHub URLs:

`https://github.com/opentidehq/skills/tree/main/skills/kusto-query-language`

Or copy into the project:

```bash
mkdir -p .kiro/skills
cp -r skills/* .kiro/skills/   # from cloned repo root
cp AGENTS.md .
```

Kiro also reads `AGENTS.md` from the workspace root.

## More harnesses

Tools without a native plugin manifest (Gemini CLI, Antigravity, OpenCode, Junie, Roo Code, Goose, Amp, and [40+ others](https://agentskills.io/clients)) use **Tier 2** install: `.agents/skills/` + `AGENTS.md`. See [docs/harnesses.md](harnesses.md).

## Why one tree?

Agent platforms copy plugins into a local cache on install. They cannot reliably reference files outside the plugin root (`../` paths are rejected). The standard pattern is:

1. **One canonical `skills/` directory** in git (this repo).
2. **Harness manifests** at the same root, each with `"skills": "./skills/"`.
3. **No per-harness copies** in the repository — platforms handle caching at install time.

See also: [Claude Code plugin caching](https://code.claude.com/docs/en/plugins-reference#plugin-caching-and-file-resolution), [Cursor plugins reference](https://cursor.com/docs/reference/plugins).
