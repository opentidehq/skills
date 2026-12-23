#!/usr/bin/env bash
# Build the ZIP the ChatGPT and Codex plugin directory takes, from the committed files.
#
# The directory accepts a local (stdio) MCP server only from partners OpenAI has approved, so the
# package leaves out mcp.json and carries the skills alone. The Codex manifest stays out too: the root
# plugin.json holds the listing details (extensions."com.openai".interface).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REF="${1:-HEAD}"
VERSION="$(git -C "${ROOT}" show "${REF}:plugin.json" | python3 -c 'import json, sys; print(json.load(sys.stdin)["version"])')"
OUT="${2:-opentide-openai-${VERSION}.zip}"
[[ "${OUT}" == /* ]] || OUT="${PWD}/${OUT}"

git -C "${ROOT}" archive --format=zip --output="${OUT}" "${REF}" \
  plugin.json assets skills LICENSE README.md

echo "wrote ${OUT}"
