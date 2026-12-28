#!/usr/bin/env bash
# Lists third-party actions pinned in customer-facing snippets (README, examples/) whose major
# version is behind the action's latest major tag. Dependabot only updates .github/workflows and
# action.yml, so without this the snippets customers copy drift silently.
# Exits 1 when anything is behind, so the weekly run goes red and someone looks.
# Usage: scripts/check-pinned-majors.sh [paths...]   (default: README.md examples)
set -uo pipefail
paths=("$@"); [ ${#paths[@]} -eq 0 ] && paths=(README.md examples)
behind=0
pins="$(grep -rhoE 'uses: +[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(/[A-Za-z0-9_./-]+)?@v[0-9]+' "${paths[@]}" \
        | sed -E 's/uses: +//' | sort -u)"
while read -r pin; do
  [ -z "$pin" ] && continue
  repo="$(echo "${pin%@*}" | cut -d/ -f1-2)"; have="${pin##*@v}"
  [ "$repo" = "depproof/depproof-action" ] && continue   # our own; released by hand
  latest="$(git ls-remote --tags "https://github.com/${repo}" 2>/dev/null \
            | grep -oE 'refs/tags/v[0-9]+$' | sed 's#refs/tags/v##' | sort -n | tail -1)"
  if [ -z "$latest" ]; then echo "?  ${pin}: could not read tags"; continue; fi
  if [ "$have" -lt "$latest" ]; then
    echo "BEHIND  ${repo}: snippets pin v${have}, latest is v${latest}"; behind=1
  else
    echo "ok      ${repo}@v${have}"
  fi
done <<< "$pins"
exit $behind
