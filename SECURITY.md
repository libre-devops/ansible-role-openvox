# Security policy

## Reporting a vulnerability

Report vulnerabilities in this role privately, through [GitHub's private vulnerability reporting](https://github.com/libre-devops/ansible-role-openvox/security/advisories/new). Do not open a public issue.

Vulnerabilities in OpenVox itself go to the [OpenVox project](https://github.com/OpenVoxProject).

## What the role does that matters for security

- **Signing key.** The role ships Vox Pupuli's public key and imports it only when its fingerprint matches; apt sources are bound to it with `signed-by`, and every repository checks package signatures.
- **Modules.** Each Puppet module is checked against its pinned SHA-256 before it is installed, so a changed release archive on the Forge or a mirror is refused.
- **Secrets.** The role never needs one. Secrets belong in deployment data (`local.yaml`), written when a machine is made, in a data directory only root can read, so they are never in an image.
- **Images.** `openvox_generalise` removes the certificates, reports, state and caches an apply leaves behind, so machines made from an image share none of them.
