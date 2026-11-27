# Integrity

## Scope

Any task, script or workflow that downloads or installs an external key, package source, or artifact.

## Rules

- Verify with the strongest check the project offers: GPG or cosign signature, then build attestation, then pinned hash. Note when only a hash exists.
- Expected fingerprints, hashes and attestation IDs are operator-confirmed values in `defaults/main.yml`; never trust a freshly downloaded key or digest blindly.
- Inspect keys without touching a keyring: `gpg --no-keyring --with-colons --with-fingerprint <file>`.
- Extract fingerprints machine-readably, normalize, and `assert` every expected one is present.
- Attestations: `gh attestation verify --bundle` offline, pinning `--repo` and `--signer-workflow`, with no token.
- The bundle is evidence, not a trust anchor; an attestation proves origin, not that a release is benign.
- Pin version, hash and attestation ID by default; "latest" is an opt-in mode that documents what it gives up.
- Ship a bump script that verifies a new release and prints the values; it edits nothing.
- Reuse, and most importantly, maintain the patterns below; don't reimplement per role.

## Gates

| Gate | Pass | On failure |
|---|---|---|
| Hash or signature check | the task fails closed on any mismatch | fix; never bypass or skip |
| Attestation check | `gh attestation verify` exits 0 for the pinned repo and workflow | stop and report |
| Expected values | operator-confirmed | BLOCKED until confirmed |

## Patterns

- `ansible-role-install_gh/tasks/verify-signing-keys.yml`
- `ansible-role-install_uv/tasks/verify-attestation.yml`
- `ansible-role-install_uv/files/bump-version.sh`
