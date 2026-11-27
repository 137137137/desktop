# desktop
OpenShell desktop drivers

## CI

`.github/workflows/branch-checks.yml` mirrors OpenShell's branch checks: license headers, `cargo fmt`, `cargo clippy` and `cargo test`, then the OpenShell conformance suite against the Docker driver built here.

The conformance job checks out ai-openshell/openshell at `OPENSHELL_REV` (for tmachine), takes OpenShell's packaged gateway, runtime images and `openshell-conformance` from its published test-inputs bundle (`ghcr.io/ai-openshell/openshell/test-inputs:<sha>`, which does not expire; the token needs read access to that package), replaces the Docker and Podman drivers in its deb and rpm with the ones built from this repository, and runs `openshell-test-runner --family conformance --gateway openshell` for `ubuntu-docker-rootful` with the deb and for `fedora-podman-rootful` and `fedora-podman-rootless` with the rpm. The packaged gateway launches the replaced driver from `/usr/libexec/openshell`. To reproduce it locally, run those steps in a checkout of OpenShell at that revision; the guest has the host's architecture.
