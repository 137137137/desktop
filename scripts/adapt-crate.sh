#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0
#
# Make an imported crate resolve its dependencies in this repo. Idempotent;
# re-run after every import.
#
#   scripts/adapt-crate.sh <crate-name>
#
# Path dependencies on crates that stay in OpenShell (driver-sdk, otel,
# otel-test-support, and crates not yet moved) become `workspace = true`, which
# the root Cargo.toml pins as git dependencies. Path dependencies on crates that
# live here (openshell-container-runtime) also become `workspace = true`,
# pointing at their local path in the root Cargo.toml.
set -euo pipefail
crate=${1:?usage: $0 <crate-name>}
f=crates/$crate/Cargo.toml
sed -i.bak -E \
  -e 's#^(openshell-[a-z-]+) = \{ path = "\.\./[^"]*" \}#\1 = { workspace = true }#' \
  -e 's#^(openshell-[a-z-]+) = \{ path = "\.\./[^"]*", #\1 = { workspace = true, #' \
  "$f"
rm -f "$f.bak"

if [ "$crate" = openshell-container-runtime ]; then
  # Local crate: point the workspace dependency at this repo instead of the pinned git rev.
  sed -i.bak -E 's#^openshell-container-runtime = \{ git = [^}]*\}#openshell-container-runtime = { path = "crates/openshell-container-runtime" }#' Cargo.toml
  rm -f Cargo.toml.bak
  grep -q '^rustls = ' Cargo.toml || sed -i.bak -E 's#^url = "2"$#url = "2"\nrustls = { version = "0.23", default-features = false, features = ["std", "logging", "tls12"] }#' Cargo.toml
  rm -f Cargo.toml.bak
fi
