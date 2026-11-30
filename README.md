<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Ansible Role: OpenVox, masterless

Installs the OpenVox agent from Vox Pupuli's signed repository for masterless use: Puppet modules from the Forge, each checked against its pinned SHA-256, an environment whose manifest includes the classes Hiera lists, and `puppet apply` now, at boot and on an interval. Built for images: apply what needs no secrets while the image is built, and the rest on the first boot, from deployment data such as cloud-init writes.

[![CI](https://github.com/libre-devops/ansible-role-openvox/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/ansible-role-openvox/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/ansible-role-openvox?sort=semver&label=release)](https://github.com/libre-devops/ansible-role-openvox/releases/latest)
[![Galaxy](https://img.shields.io/badge/galaxy-libre__devops.openvox-EE0000?logo=ansible&logoColor=white)](https://galaxy.ansible.com/ui/standalone/roles/libre_devops/openvox/documentation/)
[![Licence](https://img.shields.io/github/license/libre-devops/ansible-role-openvox)](./LICENSE)

---

## What it does

| Step | What happens |
|---|---|
| Repository | Vox Pupuli's repository for the collection (`openvox8` or `openvox9`), with the same files as Vox Pupuli's `openvoxN-release` package and its signing key bundled and checked by fingerprint. |
| Agent | Installs `openvox-agent`, and stops and disables the agent's own service, which checks in to a Puppet server that masterless use does not have. |
| Modules | Downloads each module in `openvox_modules` from the Forge, checks it against its pinned SHA-256, and installs it without resolving dependencies, which are pinned in the list too. A module already at its version is left alone. |
| Environment | A manifest that includes every class Hiera lists under `classes`, a Hiera hierarchy, the image's own data from `openvox_hiera_files`, and external facts from `openvox_facts`. |
| Apply now | With `openvox_apply_now`, `puppet apply` once, `changed` when Puppet changed resources and failed when resources failed. |
| Apply at boot | `openvox-first-boot.service` applies on the first boot only, `openvox-apply.service` on every boot, and `openvox-apply.timer` on an interval after boot. |
| Generalise | With `openvox_generalise`, removes the certificates, reports, state and caches an apply leaves behind, so a machine made from the image starts clean. |

`absent` removes the units, the package and the repository definition.

It pairs with [`libre_devops.puppet_agent`](https://github.com/libre-devops/ansible-role-puppet-agent), which runs, disables and enables an agent that checks in to a Puppet server, where this role is for machines without one.

## Requirements

| What | Detail |
|---|---|
| Control node | `ansible-core` 2.16 or later. `community.general` for SUSE hosts only. |
| Managed nodes | RHEL 8, 9 and 10 and their rebuilds, Fedora, Amazon Linux 2023, Debian 12 and 13, Ubuntu 22.04, 24.04 and 26.04, or SLES 15, with systemd, and a Python your `ansible-core` supports. |
| Privileges | `become: true`. |
| Network | HTTPS to `yum.voxpupuli.org` or `apt.voxpupuli.org` (or your mirror), and to `forgeapi.puppet.com` for the modules. |

## Quick start

```yaml
- name: Defender for Endpoint, through OpenVox
  hosts: servers
  become: true
  roles:
    - role: libre_devops.openvox
      vars:
        openvox_modules:
          - name: libredevops-packages_microsoft_com
            version: 1.0.0
            sha256: "<file_sha256 from https://forgeapi.puppet.com/v3/releases/libredevops-packages_microsoft_com-1.0.0>"
          - name: libredevops-mde_linux
            version: 1.0.0
            sha256: "<file_sha256 from https://forgeapi.puppet.com/v3/releases/libredevops-mde_linux-1.0.0>"
        openvox_hiera_files:
          common.yaml:
            classes: [mde_linux]
            mde_linux::onboard: false
        openvox_apply_now: true
```

## In an image

Build the image with the role, apply what needs no secrets, and remove what identifies the build machine:

```yaml
openvox_apply_now: true
openvox_apply_at_boot: first
openvox_generalise: true
openvox_facts:
  image_name: my-image
  image_target: azure-arm
openvox_hiera_files:
  common.yaml:
    classes: [mde_linux]
    mde_linux::onboard: false
```

When a machine is made from the image, give it its secrets as deployment data, such as with cloud-init, and the first-boot unit applies them after cloud-init has finished:

```yaml
#cloud-config
write_files:
  - path: /etc/puppetlabs/code/environments/production/data/local.yaml
    owner: root:root
    permissions: "0600"
    content: |
      mde_linux::onboard: true
      mde_linux::onboarding_content: |
        { ...the onboarding package from the Defender portal... }
```

Nothing secret is ever in the image, and the same image serves every tenant and environment.

Deployment data is how a machine gets what is its own, but cloud-init keeps its user data on the machine (root only), and platforms keep it too, so keep secret values out of it where you can. With a secret store, the deployment data holds only a reference, such as a vault and a secret name, and a Puppet `Deferred` function fetches the value on the machine when Puppet applies: from Azure Key Vault with the machine's managed identity, or from HashiCorp Vault with [`puppet-vault_lookup`](https://forge.puppet.com/modules/puppet/vault_lookup). The class taking the secret must accept a `Deferred` value. For Puppet data kept in git, encrypt it with [hiera-eyaml](https://github.com/voxpupuli/hiera-eyaml); for Ansible variables, with Ansible Vault.

## The hierarchy

`openvox_hiera_hierarchy`, highest priority first:

| Level | Path | For |
|---|---|---|
| Deployment data | `local.yaml` | Each machine's own data, written when it is made, with secrets as references to a secret store where you can (see [In an image](#in-an-image)). |
| Per node | `nodes/%{trusted.certname}.yaml` | Data for one machine by name. |
| Per image target | `targets/%{facts.image_target}.yaml` | Data for one target of an image, from the `image_target` fact in `openvox_facts`. |
| The image's own data | `common.yaml` | The classes to apply and their settings. |

The data directory is readable by root only, and the role writes each file in `openvox_hiera_files` there with mode 0640.

## Role variables

Every variable is validated against [`meta/argument_specs.yml`](./meta/argument_specs.yml) when the role starts. Defaults are in [`defaults/main.yml`](./defaults/main.yml).

| Variable | Default | Description |
|---|---|---|
| `openvox_state` | `present` | `present` or `absent`. |
| `openvox_collection` | `openvox8` | `openvox8` or `openvox9`. |
| `openvox_package_state` | `present` | `present`, or `latest` to upgrade. |
| `openvox_version` | `""` | An exact `openvox-agent` version, as the package manager lists it. |
| `openvox_manage_repository` | `true` | Add Vox Pupuli's repository. `false` when a mirror or Satellite already serves the package. |
| `openvox_yum_repository_url`, `openvox_apt_repository_url` | Vox Pupuli's | Base URLs, for a mirror with the same layout. |
| `openvox_agent_service` | `false` | Run the agent's own service, which checks in to a Puppet server. |
| `openvox_modules` | `[]` | Modules from the Forge: `name`, `version` and `sha256` each. Dependencies are not resolved. |
| `openvox_forge_url` | `https://forgeapi.puppet.com` | The Forge API, or a mirror. |
| `openvox_environment` | `production` | The environment every apply uses. |
| `openvox_hiera_files` | `{}` | Hiera data files by path, such as `common.yaml` and `targets/qemu.yaml`. |
| `openvox_hiera_hierarchy` | [above](#the-hierarchy) | The hierarchy, as `name` and `path` entries. |
| `openvox_facts` | `{}` | External facts, such as `image_name` and `image_target`. |
| `openvox_apply_now` | `false` | Apply once as part of the role. |
| `openvox_apply_at_boot` | `first` | `first`, `every` or `never`. |
| `openvox_apply_interval` | `""` | Apply again on this interval after boot, such as `30min`. |
| `openvox_generalise` | `false` | Remove what an apply leaves behind that identifies the machine. |

### Facts set by the role

| Fact | Description |
|---|---|
| `openvox_apply_result` | After `openvox_apply_now`: `changed`, and `notices`, the resources Puppet changed. |

## Repository and signing key

| Package manager | Files written |
|---|---|
| dnf, yum or zypper | `/etc/pki/rpm-gpg/GPG-KEY-openvox-<collection>-release` and `/etc/yum.repos.d/<collection>-release.repo` (or `/etc/zypp/repos.d/`), repository ID `<collection>` |
| apt | `/etc/apt/keyrings/<collection>-release-keyring.gpg` and `/etc/apt/sources.list.d/<collection>-release.list` |

Vox Pupuli signs every collection with one key, `0E26 4299 8700 2418 F951 3F2A 5FB9 99C2 D62F F3D9` (Vox Pupuli <openvox@voxpupuli.org>), which [Foreman's provisioning templates](https://github.com/theforeman/foreman/tree/develop/app/views/unattended/provisioning_templates/provision) pin too. The key ships with the role, so nothing is downloaded on trust, `rpm_key` imports it only when the fingerprint matches, and `just check-keys` checks the bundled files in CI.

## Troubleshooting

| Symptom | What to check |
|---|---|
| `Each entry in openvox_modules needs ...` | A module lacks its version or SHA-256. Find the SHA-256 at `https://forgeapi.puppet.com/v3/releases/<module>-<version>`, as `file_sha256`. |
| A download fails its checksum | The pinned SHA-256 is not the release's, or a mirror serves a different archive. |
| `Could not find class` in an apply | A class in `classes` comes from a module that is not installed: add it, and its dependencies, to `openvox_modules`. |
| The first-boot unit did not run | It runs only when systemd finds no machine ID at boot, as on the first boot of a machine made from an image whose machine ID was reset. `journalctl -u openvox-first-boot.service` shows its output. |

## Developing

You need [uv](https://docs.astral.sh/uv/), [just](https://github.com/casey/just) and [podman](https://podman.io/). CI runs the same recipes.

| Recipe | What it does |
|---|---|
| `just deps` | Installs the pinned Python tools (`uv.lock`) and the collections in `requirements.yml` into `.ansible/`. |
| `just lint` | `yamllint`, `ansible-lint` on the production profile, and `zizmor` on the workflows. |
| `just test [scenario] [platform]` | Runs a Molecule scenario on one platform, or on all of them. |
| `just check-keys` | Checks the bundled key has the fingerprint the role trusts. |
| `just secrets` | Scans the git history with gitleaks. |

| Scenario | What it proves |
|---|---|
| `default` | The repository, key and package; a pinned module; a test module whose class writes its Hiera parameters to a file, which shows the image's data, the per-target level and deployment data on top all reach it; the agent's service off; the apply unit applying again; then a second run with no changes. |
| `remove` | `absent` removes the units, the package and the repository. |

## Releasing

1. Move the Unreleased entries in [`CHANGELOG.md`](./CHANGELOG.md) under the new version.
2. Run `just release 1.2.3`. It tags the commit and pushes the tag.
3. The Release workflow creates the GitHub release and imports the tag into Galaxy with the `GALAXY_API_KEY` secret.

## Licence

[MIT](./LICENSE).
