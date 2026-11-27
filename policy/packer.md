# Packer

## Scope

Any change to `packer-configs/` or `*.pkr.hcl` / packer JSON templates.

## Rules

- New templates are HCL2; keep an HCL mirror of each historical JSON template.
- Official plugins only; note any new plugin for the operator and don't install it. Pin `required_plugins` versions.
- Pin ISO checksums, never `none` or a floating URL. The operator confirms them; never modify them.
- `sensitive = true` on secret variables.
- `execute_command` scripts begin with `set -o pipefail`.
- Prefer `ssh_private_key_file` over `ssh_password`.
- `headless` is `var.headless`, default `true`.
- `qemuargs` only for flags native fields can't express, each with an inline comment; check for duplicate or conflicting flags.
- Ubuntu and Rocky server templates are the baselines. Desktop templates build from server ISOs with Ansible.
- Don't duplicate role logic in Packer shell provisioners; `ansible-configs` is consumed as a submodule.
- Suggest consolidation or optimization for operator review.

## Gates

| Gate | Command | Pass | On failure |
|---|---|---|---|
| Format | `packer fmt -check -recurse .` | no diff | run `packer fmt` |
| Validate | `packer validate` | exit 0 | fix |
