# Publishing the plugin

What each catalogue asks for, checked against its own documentation on 23 December 2026. Every submission needs the maintainer's account. Submit only after a release has passed the checks below.

## Before any submission

```bash
./scripts/validate-skills.sh
claude plugin validate .
gh skill publish --dry-run        # gh 2.90 or later
npx @microsoft/vally-cli lint skills
```

Then cut the release: bump `version` in every manifest, merge, and run `gh skill publish --tag vX.Y.Z` from `main`.

## Values every form asks for

| Field | Value |
| --- | --- |
| Name | `opentide` |
| Repository | `opentidehq/skills` |
| Description | Detection skills for opentide repositories. Agents model threats, define what to detect, and write the rules and queries, with the platform and internals context each detection depends on. |
| License | `EUPL-1.2` |
| Author, URL | `opentidehq`, `https://opentide.org` |
| Homepage | `https://github.com/opentidehq/skills` |
| Support | `https://github.com/opentidehq/skills/issues` |
| Privacy | `https://github.com/opentidehq/skills#privacy` |
| Keywords | opentide, detection-engineering, threat-hunting, detection-as-code, mitre-attack, kql, splunk, sentinel, edr, security |
| Logo | [`docs/opentide-icon.svg`](opentide-icon.svg), or [`assets/icon.png`](../assets/icon.png) (1024 × 1024) |

## Claude plugin directory

[Guide](https://claude.com/docs/plugins/submit) · [pre-submission checklist](https://claude.com/docs/plugins/pre-submission-checklist)

1. Sign in with a paid Claude plan (on Team and Enterprise, as an Owner) and connect a GitHub account that can push to this repository.
2. Open [claude.ai/directory/manage](https://claude.ai/directory/manage) → **Submit new** → **Plugin bundle**. Repository `opentidehq/skills`, no plugin path. Leave the branch empty to follow `main`, so that later versions are picked up without a new submission. Select **Validate**.
3. Answer the data handling questions from the [Privacy section](../README.md#privacy): the plugin itself collects and sends nothing.
4. Submit for review, and select **Publish** once the version passes.

Expect a reviewer hold, which is not a rejection: the MCP server runs `opentide` from `PATH`, which the validator cannot read, and the README shows bundled images with HTML tags. An unpinned `uvx opentide` would be blocked.

A submission made earlier through the Claude Console form blocks this one until it is withdrawn at [platform.claude.com/plugins/submissions](https://platform.claude.com/plugins/submissions).

## Cursor Marketplace

[Checklist](https://cursor.com/docs/reference/plugins). Submit the repository link at [cursor.com/marketplace/publish](https://cursor.com/marketplace/publish). Each plugin, and each update, is reviewed by hand.

## Awesome Copilot

Open an [external plugin submission](https://github.com/github/awesome-copilot/issues/new?template=external-plugin.yml) with the release tag and its full commit SHA. Pull requests that edit `plugins/external.json` are refused. A bot runs the checks, then a maintainer approves. [#4946](https://github.com/github/awesome-copilot/issues/4946) passed every check at v2.1.0 before we withdrew it; a withdrawn submission needs a new issue. The bot's warning that `EUPL-1.2` is not an SPDX identifier is wrong and does not block.

## ChatGPT and Codex directory

[Guide](https://developers.openai.com/plugins/deploy/submission) · [local MCP servers](https://developers.openai.com/plugins/deploy/desktop-only)

A plugin with a local MCP server needs OpenAI to allowlist the organisation first, and must bundle the server. Ours runs an installed `opentide`, so the listing carries the skills alone:

1. `./scripts/build-openai-zip.sh vX.Y.Z` writes the package without `mcp.json`.
2. In the OpenAI Platform organisation, complete individual or business verification. An organisation owner, or a member with **Apps Management Write**, submits.
3. Open [platform.openai.com/plugins](https://platform.openai.com/plugins) → **Upload new or existing plugin**, choose the ZIP, clear any findings, and submit for review.

The skills tell the agent to run the `opentide` command, but most of their guidance works without it, so the package does not set OpenAI's `requires_local_executor` flag, which would limit it to the desktop app. Set it in `plugin.json` under `extensions."com.openai"` if the review asks.

An MCP server cannot be added later to a plugin listed with skills only. If a hosted opentide server is planned, wait for it.

## Kiro registry

GitHub import works without a listing. To be listed, fill in the form at [kiro.dev/registry/submit](https://kiro.dev/registry/submit/?type=power): resource type **Power**, your name and email, the use case "Detection engineering as code", the repository URL, the logo, and the description above. Organization is optional (`opentidehq`). If the form asks for an MCP server config, paste [`mcp.json`](../mcp.json). Kiro gets in touch if it is a fit.

## GitHub skill search

Done: the repository has the `agent-skills` topic and `gh skill search opentide --owner opentidehq` returns the skills. `gh skill publish` on each release keeps the published version current.
