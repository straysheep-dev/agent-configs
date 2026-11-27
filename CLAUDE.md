# CLAUDE.md - agent-configs

Deltas for working in this repo; global policy is `~/src/CLAUDE.md`.

- `templates/AGENTS.md` is the deployed policy stub: keep it small, and put domain detail in `policy/`.
- Run `utilities/lint-policies.sh` after any edit to `templates/` or `policy/`.
- `claude-settings/` governs the harness itself: draft changes for the operator to deploy, never widen permissions beyond what was asked.
- `bootstrap.sh` places `templates/` files, overwriting any that exist.
