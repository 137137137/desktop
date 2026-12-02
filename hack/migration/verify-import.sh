#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

# verify-import.sh: check an imported history against ai-openshell/openshell.
#
# Usage: verify-import.sh <core-clone> <freeze-sha> <desktop-clone> <commit>
#
# <commit> is the tip of the imported history, before any adaptation commit.
# Checks, for the paths in paths.txt:
#   1. tree identity: each path at <commit> has the same tree or blob id as at
#      <freeze-sha> in core
#   2. completeness: the import has at least as many non-merge commits, distinct
#      authors, and Signed-off-by trailers as the history of the paths in core
#   3. references: no bare #N reference remains in any commit message
# Exits non-zero on any mismatch.
set -euo pipefail

if [ $# -ne 4 ]; then
  echo "usage: $0 <core-clone> <freeze-sha> <desktop-clone> <commit>" >&2
  exit 2
fi

core=$1
freeze=$2
desk=$3
commit=$4
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
paths=()
while read -r p; do [ -n "$p" ] && paths+=("$p"); done < "$here/paths.txt"
fail=0

for p in "${paths[@]}"; do
  want=$(git -C "$core" rev-parse "${freeze}:${p}")
  got=$(git -C "$desk" rev-parse "${commit}:${p}")
  if [ "$want" = "$got" ]; then echo "tree: match    ${got} ${p}"
  else echo "tree: MISMATCH ${got} (core ${want}) ${p}"; fail=1; fi
done
echo "root tree of the import: $(git -C "$desk" rev-parse "${commit}^{tree}")"

core_commits=$(git -C "$core" rev-list --count --no-merges "$freeze" -- "${paths[@]}")
import_commits=$(git -C "$desk" rev-list --count --no-merges "$commit")
core_authors=$(git -C "$core" log --format='%an <%ae>' "$freeze" -- "${paths[@]}" | sort -u | wc -l | tr -d ' ')
import_authors=$(git -C "$desk" log --format='%an <%ae>' "$commit" | sort -u | wc -l | tr -d ' ')
core_signoffs=$(git -C "$core" log --format=%B "$freeze" -- "${paths[@]}" | grep -c '^Signed-off-by:' || true)
import_signoffs=$(git -C "$desk" log --format=%B "$commit" | grep -c '^Signed-off-by:' || true)

echo "commits:   core ${core_commits}, import ${import_commits}"
echo "authors:   core ${core_authors}, import ${import_authors}"
echo "sign-offs: core ${core_signoffs}, import ${import_signoffs}"
[ "$import_commits" -ge "$core_commits" ] || { echo "commits: MISSING"; fail=1; }
[ "$import_authors" -ge "$core_authors" ] || { echo "authors: MISSING"; fail=1; }
[ "$import_signoffs" -ge "$core_signoffs" ] || { echo "sign-offs: MISSING"; fail=1; }

bare=$(git -C "$desk" log --format='--- %h%n%B' "$commit" | grep -nE '(^|[^A-Za-z0-9/#])#[0-9]+' || true)
if [ -n "$bare" ]; then
  echo "bare references: FOUND"
  echo "$bare" | head -20
  fail=1
else
  echo "bare references: none"
fi

[ "$fail" -eq 0 ] && echo "OK" || { echo "FAILED"; exit 1; }
