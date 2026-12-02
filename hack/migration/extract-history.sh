#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

# extract-history.sh: filter the history of the paths in paths.txt out of an
# ai-openshell/openshell clone at the freeze commit.
#
# Usage: extract-history.sh <core-clone> <freeze-sha> <out-dir>
#
# <out-dir> must not exist. Afterwards it is a standalone repository with one
# branch, main, whose tip has the paths of paths.txt as they are at <freeze-sha>
# (the paths keep their location). Every commit that touched them keeps its
# author, date and trailers. Bare #N references in commit messages become
# ai-openshell/openshell#N (see message-rules.txt). The last output line is
# the resulting HEAD.
#
# git-filter-repo is taken from $FILTER_REPO, else `git filter-repo`, else uvx.
set -euo pipefail

if [ $# -ne 3 ]; then
  echo "usage: $0 <core-clone> <freeze-sha> <out-dir>" >&2
  exit 2
fi

core=$1
freeze=$2
out=$3
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rules="$here/message-rules.txt"
paths="$here/paths.txt"

if [ -n "${FILTER_REPO:-}" ]; then FR=("$FILTER_REPO")
elif git filter-repo --version >/dev/null 2>&1; then FR=(git filter-repo)
else FR=(uvx --from git-filter-repo git-filter-repo); fi

for f in "$rules" "$paths"; do
  [ -f "$f" ] || { echo "ERROR: $f is missing" >&2; exit 1; }
done
[ ! -e "$out" ] || {
  echo "ERROR: $out exists; pass a path that does not exist yet" >&2
  exit 1
}
git -C "$core" cat-file -e "${freeze}^{commit}" 2>/dev/null || {
  echo "ERROR: $freeze is not a commit in $core" >&2
  exit 1
}
freeze=$(git -C "$core" rev-parse "${freeze}^{commit}")

# A real copy (no hardlinks, no tags, no checkout) that filter-repo may rewrite.
git clone --quiet --no-local --no-checkout --no-tags "$core" "$out"
# A freeze commit that only a remote-tracking ref reaches is not cloned.
git -C "$out" cat-file -e "${freeze}^{commit}" 2>/dev/null ||
  git -C "$out" fetch --quiet --no-tags "$core" "$freeze" || {
    echo "ERROR: $freeze is not reachable from a branch of $core" >&2
    exit 1
  }
git -C "$out" remote remove origin

# Keep exactly one branch, main, at the freeze commit.
git -C "$out" branch --force main "$freeze"
git -C "$out" symbolic-ref HEAD refs/heads/main
git -C "$out" for-each-ref --format='%(refname)' refs/heads |
  { grep -v '^refs/heads/main$' || true; } |
  while read -r ref; do git -C "$out" update-ref -d "$ref"; done
git -C "$out" checkout --quiet main

args=()
while read -r p; do
  [ -n "$p" ] && args+=(--path "$p")
done < "$paths"

# --force: <out-dir> is a throwaway copy without an origin, so filter-repo's
# fresh-clone check does not apply. The global and system config are hidden
# because filter-repo parses `git config --list` and chokes on keys without a
# value. The scratch clone carries a mise.toml; do not let a mise shim refuse
# to run in it.
(
  cd "$out"
  export MISE_TRUSTED_CONFIG_PATHS="$PWD" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
  "${FR[@]}" --force "${args[@]}" --replace-message "$rules"
) >&2

echo "commits: $(git -C "$out" rev-list --count HEAD)"
echo "authors: $(git -C "$out" log --format='%an <%ae>' | sort -u | wc -l | tr -d ' ')"
echo "tree:    $(git -C "$out" rev-parse 'HEAD^{tree}')"
git -C "$out" rev-parse HEAD
