#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025-2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0
#
# Rewrite the imported crates/openshell-driver-docker/Cargo.toml so workspace
# and path dependencies resolve in this repo. Idempotent; re-run after every import.
set -euo pipefail
f=crates/openshell-driver-docker/Cargo.toml
sed -i.bak -E \
  -e 's#^(openshell-container-runtime) = \{ path = "[^"]*" \}#\1 = { workspace = true }#' \
  -e 's#^(openshell-otel) = \{ path = "[^"]*" \}#\1 = { workspace = true }#' \
  -e 's#^(openshell-otel-test-support) = \{ path = "[^"]*" \}#\1 = { workspace = true }#' \
  -e 's#^(openshell-driver-sdk) = \{ path = "[^"]*", #\1 = { workspace = true, #' \
  "$f"
rm -f "$f.bak"
