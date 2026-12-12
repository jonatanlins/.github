#!/usr/bin/env bash

# Creates or updates GitHub branch rulesets across non-archived public source repositories.

set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RULESET="$DIR/public-repo-standards.json"

apply() {
  local repo="$1" file="$2" existing="$3"
  local name id method="POST" path="repos/$repo/rulesets"

  name=$(jq -r '.name' "$file")
  id=$(jq -r --arg name "$name" '[.[] | select(.name == $name) | .id][0] // empty' <<< "$existing")
  [[ -n "$id" ]] && method="PUT" && path="repos/$repo/rulesets/$id"

  if gh api --method "$method" "$path" --input "$file" >/dev/null; then
    echo "  [$method] $name"
  else
    echo "  [ERRO] $name" >&2
  fi
}

gh repo list --limit 1000 --source --no-archived --visibility public --json nameWithOwner --jq '.[].nameWithOwner' |
while IFS= read -r repo; do
  echo "Repositório: $repo"
  existing=$(gh api "repos/$repo/rulesets?per_page=100" 2>/dev/null) || existing="[]"
  apply "$repo" "$RULESET" "$existing"
done
