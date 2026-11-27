# CI

## Scope

Any change to `.github/workflows/**` or other CI configuration.

## Rules

- `ansible-lint` runs with the `safety` profile; resolve violations, and a `# noqa` needs a justification.
- `shellcheck` runs on every `.sh`; `yamllint` on every `.yml`.
- Molecule uses the `docker-configs` containers.
- Workflows set `permissions: {}` at workflow level and grant the minimum per job.
- Run Molecule as a per-platform matrix (`molecule test -p <name>`); a `<distro>-latest` job may use `continue-on-error: true`, pinned releases may not.

## Gates

| Gate | Pass | On failure |
|---|---|---|
| Workflow edit | the operator approves it (`ask` in managed settings) | BLOCKED until approved |
| Local equivalents | the lint and Molecule gates in `ansible.md` pass | fix, or report as a gap |
