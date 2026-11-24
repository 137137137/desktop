#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0
#
# Import a driver crate from ai-openshell/openshell together with its git history.
#
#   scripts/import-driver-history.sh <openshell-checkout-or-url> <rev> [path...]
#
# Defaults to the Docker driver paths. The source is cloned into a scratch
# directory, filtered to <path...> with git-filter-repo (paths are kept, so the
# layout here matches OpenShell), then merged into the current branch with
# --allow-unrelated-histories. The merge commit records the source rev.
#
# To redo after the OpenShell stack merges: start a new branch from the scaffolding commit
# (the one before the previous import), then run this with the merge commit on main as <rev>.
# Afterwards re-apply the adaptation (see scripts/adapt-crate.sh <crate>).
#
# git-filter-repo is taken from $FILTER_REPO, else `git filter-repo`, else uvx.
set -euo pipefail

SRC=${1:?usage: $0 <openshell-checkout-or-url> <rev> [path...]}
REV=${2:?usage: $0 <openshell-checkout-or-url> <rev> [path...]}
shift 2
PATHS=("$@")
if [ ${#PATHS[@]} -eq 0 ]; then
  PATHS=(crates/openshell-driver-docker e2e/configs/gateway/docker.toml)
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "working tree must be clean" >&2; exit 1
fi

if [ -n "${FILTER_REPO:-}" ]; then FR=("$FILTER_REPO")
elif git filter-repo --version >/dev/null 2>&1; then FR=(git filter-repo)
else FR=(uvx --from git-filter-repo git-filter-repo); fi

WORK=$(mktemp -d)
# the scratch clone carries its own mise.toml; do not let a mise shim refuse to run in it
export MISE_TRUSTED_CONFIG_PATHS="$WORK"
trap 'rm -rf "$WORK"' EXIT
git clone --no-local --quiet "$SRC" "$WORK/clone"
# also fetch the source's remote-tracking refs and tags so <rev> resolves on unmerged branches
git -C "$WORK/clone" fetch --quiet "$SRC" '+refs/remotes/*:refs/src/remotes/*' '+refs/heads/*:refs/src/heads/*' 2>/dev/null || true
(
  cd "$WORK/clone"
  git checkout --quiet --detach "$REV"
  FULL=$(git rev-parse HEAD)
  args=()
  for p in "${PATHS[@]}"; do args+=(--path "$p"); done
  "${FR[@]}" --force "${args[@]}" --refs HEAD >/dev/null 2>&1 || "${FR[@]}" --force "${args[@]}"
  git branch -f import-tip HEAD
  echo "$FULL" > "$WORK/full-rev"
)
FULL=$(cat "$WORK/full-rev")

git fetch --quiet "$WORK/clone" import-tip
git merge --allow-unrelated-histories --no-ff FETCH_HEAD -m "Import ${PATHS[*]} with history from OpenShell@${FULL}

Source: ${SRC} @ ${FULL}
Filtered to: ${PATHS[*]}"
