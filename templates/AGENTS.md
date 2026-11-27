# AGENTS.md - Infrastructure as Code

<!-- VERSION=0.7 -->
<!-- Policy, not state: state is TODO.md, notes are SESSION.md, domain details are in agent-configs/policy/*.md. -->

Governs agent behavior across `~/src`, deployed under the name each harness expects (`CLAUDE.md`, `AGENTS.md`).

Per-repo policy files hold **deltas only**. Everything here is public: never commit secrets.

```
~/src/
\u251c\u2500\u2500 CLAUDE.md               # This file, deployed from agent-configs
\u251c\u2500\u2500 SESSION.md              # Handoff notes, one dated block per agent
\u251c\u2500\u2500 TODO.md                 # Open items and build-time debt
\u251c\u2500\u2500 outbox/                 # Format-patch series + apply scripts
\u251c\u2500\u2500 agent-configs/          # This file, policy/, claude-settings/
\u251c\u2500\u2500 packer-configs/         # Packer templates (ansible-configs is a submodule)
\u251c\u2500\u2500 ansible-configs/        # Ansible mono repo: inline roles, role submodules, examples
\u251c\u2500\u2500 ansible-role-*/         # Standalone role repos (molecule/default/docker-configs submodule)
\u251c\u2500\u2500 ansible-role-template/  # Canonical layout for new roles
\u2514\u2500\u2500 docker-configs/         # Molecule container Dockerfiles, one directory per distro as a submodule
```

Edit the standalone repo of a component, never a submodule path inside a parent; give the operator the necessary submodule sync commands.

## Invariants

- **No write path to the remote**: no `gh`, `git push`, webhooks or outbound calls. Draft; the operator reviews, edits, and applies.
- **No submodule plumbing** (`init`, `update`, `sync`, `add`, pointer bumps): give the operator the commands and stop.
- **Ask first** before destructive actions (delete, expire, overwrite).
- **Validate all input** in tasks, scripts and workflows.
- **Dev fixtures** (`vault.example.txt`, `pwfile`) never appear in production paths, are here for development use.
- **Enforce mechanically** via code and system confguration (permissions, hooks, CI), never via MD directions.
- **Identify efficiency gaps** in workflows if you see them, and propose improvements for operator review.

## Router

Read the file before acting.

| Trigger | File |
|---|---|
| Working with `ansible-role-*/` or `ansible-configs/` | `agent-configs/policy/ansible.md` |
| Working with `packer-configs/` or `*.pkr.hcl` | `agent-configs/policy/packer.md` |
| Downloading or installing any external binary, key, package source or archive | `agent-configs/policy/integrity.md` |
| Working with `.github/workflows/**` | `agent-configs/policy/ci.md` |
| A tool, sandbox or permission behaves unexpectedly | `agent-configs/policy/environment.md` |

## End states

Every report names one:

- **DONE**: every gate for the relevant domain(s) passed; cite command and result.
- **DONE-WITH-GAPS**: work complete but a gate couldn't run; name the gate and why.
- **BLOCKED**: stop and ask (ambiguity, destructive action, operator decision, sandbox restriction).

## Workflow

- **Start:** read `SESSION.md`, `TODO.md`, the repo's `README.md` and relevant files; always ask clarifying questions rather than infer.
- **Reuse:** adapt existing local files before adding new ones; new roles follow `ansible-role-template` exactly.
- **Tool check:** if the task needs non-trivial custom code for a problem a purpose-built tool solves, name the tool and stop.
- **Finish:** run the gates, then append one dated block to `SESSION.md` (changed, validated, needs operator eyes, policy gaps hit); never edit another agent's block.
- **Handoff:** draft in the working tree; for substantial rework add per-repo commits, `git format-patch` into `~/src/outbox/<repo>-<topic>-<yyyymmdd>/`, and an `apply.sh`.
- `TODO.md` holds open items only; this file holds no state.

## Style

Write as the operator does: modular, succinct, easy to read later.

- Prefer a sentence to a paragraph; comments say why, never what.
- If there's room for interpretation, ask for a local repo to reference before proceeding.
- Before handoff, cut anything whose removal loses no fact.

## Growing policy

Safety invariant: here. Domain procedure: `policy/<domain>.md`. Environment fact: `policy/environment.md`. Open item: `TODO.md`. One-off: `SESSION.md`.

Every rule needs a trigger and a check. Keep text to the fewest words that preserve the meaning. `policy/check-policy.sh` enforces size, structure and references.
