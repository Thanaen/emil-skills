#!/usr/bin/env bash
# Copy the upstream plugin into plugins/emil without its pinned version. See README.
# Prints needs_review=true|false, and appends it to $GITHUB_OUTPUT when set.
set -euo pipefail

root="$(git rev-parse --show-toplevel)"
catalog="$root/.claude-plugin/marketplace.json"
dest="$root/plugins/emil"
entry='.plugins[] | select(.name == "emil")'
upstream="$(jq -er "$entry.metadata.upstream" "$catalog")"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
git clone --quiet --depth 1 "$upstream" "$work/src"
sha="$(git -C "$work/src" rev-parse HEAD)"

rm -rf "$dest"
mkdir -p "$dest"
git -C "$work/src" archive HEAD | tar -x -C "$dest"
rm -f "$dest/.claude-plugin/marketplace.json" "$dest/.gitignore" "$dest/.gitattributes"

manifest="$dest/.claude-plugin/plugin.json"
jq -e 'type == "object"' "$manifest" >/dev/null
jq 'del(.version)' "$manifest" >"$work/plugin.json"
mv "$work/plugin.json" "$manifest"
jq --arg sha "$sha" "($entry.metadata.upstreamSha) = \$sha" "$catalog" >"$work/marketplace.json"
mv "$work/marketplace.json" "$catalog"

# Skills are Markdown. Anything that can run code on install (hooks, servers,
# monitors, binaries, shell lines in a skill, tool grants) waits for a human.
cd "$dest"
reasons="$(
  find . -type f | grep -vE '^\./(LICENSE|[^/]+\.md|\.claude-plugin/(plugin\.json|icon\.png)|skills/.+\.md)$' | sed 's/^/unexpected file: /'
  jq -r 'keys - ["name", "displayName", "description", "author", "homepage", "repository", "license", "keywords", "icon"] | .[] | "manifest key: " + .' .claude-plugin/plugin.json
  # shellcheck disable=SC2016 # literal backticks: the !`command` skill syntax
  grep -rlE '^(allowed-tools|hooks|shell):|(^|[[:space:]])!`|^```!' --include='*.md' . | sed 's/^/shell or tool grant: /'
)" || true

if [[ -n "$reasons" ]]; then
  echo "$reasons"
  needs_review=true
else
  needs_review=false
fi
echo "needs_review=$needs_review" | tee -a "${GITHUB_OUTPUT:-/dev/null}"
