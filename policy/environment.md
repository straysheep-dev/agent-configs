# Environment

Facts about this machine's agent setup, as of 2026-11. Not policy; update or delete when they change.

## Rules

- A sandbox or permission block is a gap to report with the exact restriction. Never work around it.
- Settings live in `agent-configs/claude-settings/`; the operator deploys them.

## Molecule

- Put the venv first on `PATH`; activating alone resolved to the wrong `ansible-playbook`: `export VIRTUAL_ENV=~/.venvs/molecule-dev PATH=~/.venvs/molecule-dev/bin:$PATH`.
- The sandbox must allow writes to `~/.ansible_async`; without it `create` and `destroy` fail with `could not find job`.
- Dockerfiles must sit at `molecule/default/docker-configs/` (a submodule); a plain copy is untracked and never committed.
- A full `molecule test` stops at the first failing platform; use `-p <name>` to isolate one.
- Fedora latest (45, Python 3.15) fails Ansible's `setup`; test `fedora-44` until it works.
