# Ansible

## Scope

Any change under `ansible-role-*/` or `ansible-configs/`.

## Rules

- New roles start from `ansible-role-template`; propose template improvements before changing it.
- Built-in and collection modules only; document any gap.
- On an `ansible-lint` conflict: try `command:`/`shell:`, then `molecule-notest` / `molecule-idempotence-notest` tags, then flag it.
- Shell needs an inline comment citing the module docs for why, and `set -o pipefail` when multiline.
- `changed_when` and `failed_when` on every `command:` and `shell:`.
- `no_log: true` where output could hold secrets; no plaintext credentials (use `ansible-vault` or `vars_prompt`).
- No `group_vars/all` that silently overrides role defaults.
- Scope sudoers entries narrowly, never `NOPASSWD: ALL`.
- `meta/main.yml` dependencies need operator confirmation; tags are consistent and documented there.
- Every `defaults/main.yml` variable has an inline comment; the README says the file is self-documenting.
- `vars/main.yml` holds internal constants only.
- Split structurally different data into distinct variables (`user_list`, `delete_user_list`) so shape mismatches can't be destructive.
- Use `default()` instead of paired `is defined` / `is not defined` tasks.
- One focus per task file, named for what it does (`create-users.yml`); prefer one variable-driven task over per-OS copies.
- Reusable verification tasks are end to end: fetch, verify, clean up, with generic variable names.
- All roles use the template's `.ansible-lint`; note per-role changes for the operator.

### Molecule

- Every role has `molecule/default/`.
- Platforms build from local `docker-configs` Dockerfiles only: no registries, no third-party images. For a missing or broken image, draft the Dockerfile change.
- Keep `<distro>-latest` and pin a previous release beside it as `<distro>-<ver>.Dockerfile` (as Rocky does), with a warning in the distro README if latest fails.
- `verify.yml` asserts only what a successful converge doesn't prove.

## Gates

| Gate | Command | Pass | On failure |
|---|---|---|---|
| Lint | `ansible-lint` (safety profile) | 0 failures | fix; `# noqa` needs a justification |
| YAML | `yamllint .` | clean | fix |
| JSON | `jq` on every `.json` | clean | fix |
| Shell | `shellcheck` on every `.sh` | clean | fix |
| Molecule | `molecule test -p <platform>` per platform | exit 0, idempotence `changed=0` | fix the role |
| Docs | README and `defaults/main.yml` agree | no drift | fix |

A platform that fails before the role runs (image, interpreter, `prepare`) is a gap to report, not a role bug. See `environment.md` for running Molecule.

## Patterns

- `ansible-role-install_gh/tasks/verify-signing-keys.yml`: GPG key fingerprints.
- `ansible-role-install_uv/tasks/verify-attestation.yml`: GitHub build attestations.
