# Changelog

Notable changes to this role. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/).

## Unreleased

## 1.0.0 - 2026-11-30

### Added

- Vox Pupuli's repository for `openvox8` or `openvox9`, with the same files as the `openvoxN-release` packages and the signing key bundled and checked by fingerprint, and the `openvox-agent` package, with the agent's own service off for masterless use.
- Puppet modules from the Forge, each checked against its pinned SHA-256 before it is installed, and left alone when already at its version.
- An environment whose manifest includes the classes Hiera lists, a hierarchy with deployment data (`local.yaml`) on top of per-node, per-image-target and the image's own data, and external facts.
- `puppet apply` now (`openvox_apply_now`), on the first boot or every boot (`openvox_apply_at_boot`), and on an interval (`openvox_apply_interval`), ordered after cloud-init where it is installed, so deployment data it writes is there first.
- `openvox_generalise` and `tasks_from: generalise`, which remove what an apply leaves behind that identifies the machine, for images.
- Molecule scenarios on RHEL 9, Rocky 10, Debian 13, Ubuntu 24.04 and SLES 15.
