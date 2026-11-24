# desktop
OpenShell desktop drivers

## CI

`.github/workflows/branch-checks.yml` mirrors OpenShell's branch checks: license headers, `cargo fmt`, `cargo clippy` and `cargo test`, then the OpenShell conformance suite against the Docker driver built here.

The conformance job checks out ai-openshell/openshell at `OPENSHELL_REV` (for tmachine), takes OpenShell's packaged gateway, runtime images and `openshell-conformance` from a Branch E2E run of that revision, replaces the Docker and Podman drivers in its deb with the ones built from this repository, and runs `openshell-test-runner` with `--environment ubuntu-docker-rootful --installer deb --family conformance --gateway openshell`. The packaged gateway launches the replaced driver from `/usr/libexec/openshell`. To reproduce it locally, run those steps in a checkout of OpenShell at that revision; the guest has the host's architecture.
