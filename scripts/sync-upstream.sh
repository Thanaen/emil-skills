#!/usr/bin/env bash
# Copy the latest emilkowalski/skills into plugins/emil.
#
# Upstream pins "version": "1.0.0" in its plugin.json, so Claude Code never
# sees a new version when it installs from that repository directly. This
# copy drops the field: Claude Code then versions the plugin by the commit
# that last changed plugins/emil, and auto-update picks up each sync.
#
# Writes changed=true|false and needs_review=true|false to $GITHUB_OUTPUT
# when it is set. FORCE=1 re-copies even when the upstream commit is known.
set -euo pipefail

UPSTREAM="${UPSTREAM:-https://github.com/emilkowalski/skills.git}"
ROOT="$(git rev-parse --show-toplevel)"
DEST="$ROOT/plugins/emil"
CATALOG="$ROOT/.claude-plugin/marketplace.json"

output() { [[ -n "${GITHUB_OUTPUT:-}" ]] && echo "$1" >>"$GITHUB_OUTPUT"; echo "$1"; }

remote_sha="$(git ls-remote "$UPSTREAM" HEAD | cut -f1)"
known_sha="$(jq -r '.plugins[] | select(.name == "emil") | .metadata.upstreamSha // ""' "$CATALOG")"

if [[ "$remote_sha" == "$known_sha" && -d "$DEST" && -z "${FORCE:-}" ]]; then
  output changed=false
  exit 0
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git clone --quiet --depth 1 "$UPSTREAM" "$work/src"
sha="$(git -C "$work/src" rev-parse HEAD)"

rm -rf "$DEST"
mkdir -p "$DEST"
git -C "$work/src" archive HEAD | tar -x -C "$DEST"
rm -f "$DEST/.claude-plugin/marketplace.json"

manifest="$DEST/.claude-plugin/plugin.json"
jq 'del(.version)' "$manifest" >"$work/plugin.json" && mv "$work/plugin.json" "$manifest"

jq --arg sha "$sha" '(.plugins[] | select(.name == "emil") | .metadata.upstreamSha) = $sha' \
  "$CATALOG" >"$work/marketplace.json" && mv "$work/marketplace.json" "$CATALOG"

# Skills are Markdown. Hooks, MCP/LSP servers, monitors and binaries run code
# on every machine that installs the plugin, so a human merges those.
needs_review=false
for path in hooks bin monitors .mcp.json .lsp.json; do
  [[ -e "$DEST/$path" ]] && needs_review=true
done
if jq -e 'has("hooks") or has("mcpServers") or has("lspServers")' "$manifest" >/dev/null; then
  needs_review=true
fi

if git -C "$ROOT" diff --quiet -- "$DEST" "$CATALOG" && [[ -z "$(git -C "$ROOT" ls-files --others --exclude-standard -- "$DEST")" ]]; then
  output changed=false
else
  output changed=true
fi
output "needs_review=$needs_review"
output "sha=$sha"
