# desktop

The OpenShell desktop compute drivers: Docker, Podman and VM, with the code they share
(`openshell-container-runtime`) and the VM runtime build scripts. They were moved from
[ai-openshell/openshell](https://github.com/ai-openshell/openshell) with their history, from the
v0.1.11 release; `hack/migration/FREEZE` records the commit.

The crates depend on OpenShell's platform crates (`openshell-core`, `openshell-driver-sdk`,
`openshell-driver-launch` and others) through git dependencies pinned to one OpenShell commit in the
root `Cargo.toml`. The gateway launches the drivers as separate processes (see each driver's README).

```sh
cargo build --workspace
cargo test --workspace
```

The VM driver's tests build ext4 images and need `mke2fs` (e2fsprogs 1.43 or newer).
