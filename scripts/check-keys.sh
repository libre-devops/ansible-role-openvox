#!/usr/bin/env bash
#
# Check the Vox Pupuli signing key bundled in files/ has the fingerprint the role trusts, in both
# the armoured key for rpm and the apt keyring. Needs gpg. Used by `just check-keys` and CI.

set -Eeuo pipefail

readonly EXPECTED="0E26429987002418F9513F2A5FB999C2D62FF3D9"

primary() {
  gpg --batch --quiet --show-keys --with-colons "$1" | awk -F: '$1 == "pub" { getline; print $10 }' | sort -u
}

cleanup() {
  [[ -n "${GNUPGHOME:-}" ]] && rm -rf "${GNUPGHOME}"
}

main() {
  GNUPGHOME="$(mktemp -d)"
  export GNUPGHOME
  trap cleanup EXIT

  grep -q "${EXPECTED}" vars/main.yml || { echo "vars/main.yml does not trust ${EXPECTED}" >&2; exit 1; }
  local file actual
  for file in files/GPG-KEY-openvox.pub files/openvox-keyring.gpg; do
    actual="$(primary "${file}")"
    if [[ "${actual}" != "${EXPECTED}" ]]; then
      echo "${file}: expected ${EXPECTED}, found ${actual:-nothing}" >&2
      exit 1
    fi
    echo "${file}: ${actual}"
  done
}

main "$@"
