#!/bin/bash
# Read-only: compare installed versions of the local PKGBUILD packages with the
# latest upstream GitHub release/tag. Needs curl and jq. Does not install anything.
set -u
cd "$(dirname "$0")"
declare -A repo=(
  [omasnap]=omacom/omasnap [omaview]=omacom/omaview [gliff]=omacom/gliff
  [owe]=omacom/owe [owe-lockfeed]=omacom/owe [aether]=omacom/aether
  [hyprland-preview-share-picker]=WhySoBad/hyprland-preview-share-picker
)
# Uses gh when logged in (unauthenticated API calls are rate limited), else curl.
gh_api() { gh api "$1" 2>/dev/null || curl -fsS "https://api.github.com/$1" 2>/dev/null; }
printf '%-32s %-24s %-14s %s\n' package installed upstream-tag PKGBUILD
for p in "${!repo[@]}"; do
  inst=$(pacman -Q "$p" 2>/dev/null | cut -d' ' -f2); inst=${inst:--}
  tag=$(gh_api "repos/${repo[$p]}/tags?per_page=1" | jq -r '.[0].name // empty' 2>/dev/null)
  pk=$(sed -n 's/^pkgver=//p' "$p/PKGBUILD" 2>/dev/null | head -1)
  printf '%-32s %-24s %-14s %s\n' "$p" "$inst" "${tag:-?}" "${pk:--}"
done | sort
