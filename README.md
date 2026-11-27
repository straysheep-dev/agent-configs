# agent-configs

![shellcheck workflow](https://github.com/straysheep-dev/agent-configs/actions/workflows/shellcheck.yml/badge.svg) ![yaml workflow](https://github.com/straysheep-dev/agent-configs/actions/workflows/yaml.yml/badge.svg) ![json workflow](https://github.com/straysheep-dev/agent-configs/actions/workflows/json.yml/badge.svg)

Harness-agnostic policy and bootstrap files for running coding agents against my codebase.

## Threat Model

Assume the harness's in-process controls can fail. Permission allow/deny lists, sandbox flags, seccomp/apparmor profiles; these are convenience guardrails maintained by fast-moving tooling, not an isolation boundary. They get bypassed by config bugs, race conditions, kernel/apparmor interaction issues, or scope creep the operator didn't notice. None of this needs an attacker; an agent's honest mistake with a destructive command or a bad playbook is enough, which is why a VM is the minimum boundary.

**This is intended for isolated VM use only, and the VM is the real boundary:** a Packer-built, monitored, disposable image with no real credentials or access to real assets. If the harness's controls hold, that's a bonus. If they don't, the blast radius stops at the VM's network and filesystem. This repo's job is to configure the harness as an additional layer for defense in depth.

**Within the harness, the sandbox's network egress policy is the first line of defense** (verified by [canary-test/](./canary-test/); `excludedCommands` run outside it). Still assume the agent can root the VM and undo any in-VM control, so enforce egress at the host or hypervisor and keep monitoring (EDR, Zeek/Suricata) out of the agent's reach.

This also covers agent authentication. Assume your agent's authentication token can be stolen. Monitor and rotate; additionally the type of authentication that exists within the harness environment should also be limited (e.g. no browser sessions to your Claude web account).

> [!WARNING]
> `WebFetch(domain:...)` allow rules are merged into the sandbox's network allowlist, so granting WebFetch access to a host also opens the Bash sandbox to it. See [anthropics/claude-code#31296](https://github.com/anthropics/claude-code/issues/31296) (closed as not planned; this is intended, documented behavior, not a bug).

## What's Here

| File / Directory | Purpose |
|-----------------|---------|
| `templates/` | Files `bootstrap.sh` places in `~/src/`: `AGENTS.md` (policy stub, deployed as `CLAUDE.md`), `SESSION.md`, `TODO.md`, and `untrusted-*` equivalents |
| `policy/` | Domain policy the stub's router points to (`ansible.md`, `integrity.md`, ...) |
| `utilities/` | Operator scripts: `monitor.sh` (out-of-band egress check for the harness VM), `lint-policies.sh`, `claude-resume.sh` |
| `CLAUDE.md` | Deltas for working in this repo |
| `claude-settings/` | Claude Code managed settings: shared base + one overlay per mode ([details](#managed-settings)) |
| `canary-test/` | Verifies whether the configured boundary actually holds |
| `outbox/` | Workflow handoff as format-patch series or scripting, for when the harness isn't available |

## How it Works

Policy cascades upward from the working directory. A single file at `~/src/AGENTS.md` (`~/src/CLAUDE.md` for Claude Code) means every repo under `~/src/` inherits it. Per-repo files contain **deltas only**, they extend or override, never duplicate.

## Bootstrap a New Harness VM

```bash
mkdir ~/src && cd ~/src
if [ ! -e ~/src/agent-configs ]; then
    git clone git@github.com:straysheep-dev/agent-configs.git
fi
cd agent-configs
bash ./bootstrap.sh [--trusted|--untrusted]
```

Defaults: `--trusted`.

`bootstrap.sh` installs the [managed settings](#managed-settings), requiring the sandbox (`failIfUnavailable`), and re-syncs them on every run: a live file that differs from the repo is replaced (diff printed, old copy kept as `*.prev`). Before that, it checks `kernel.apparmor_restrict_unprivileged_userns` and, if AppArmor is blocking bubblewrap from creating user namespaces (the default on Ubuntu 24.04+), installs the allow profile from the [Claude Code sandboxing docs](https://code.claude.com/docs/en/sandboxing#ubuntu-24-04-and-later-allow-bubblewrap-to-create-user-namespaces) and reloads AppArmor.

## Claude Settings

Claude Code merges `/etc/claude-code/managed-settings.json`, then `managed-settings.d/*.json` alphabetically (lists combine, objects merge, later scalars win). `claude-settings/` mirrors that layout:

| Installed at | Contents | Mode |
|--------------|----------|------|
| `managed-settings.json` | Shared: MCP/hook/plugin/skill lockdown, sandbox required, network allowlist, credential masks, denies on credential paths, agent/git config and anything that writes back to a remote | both |
| `managed-settings.d/10-trusted.json` | IaC work on a disposable VM with no real credentials, so `gh`, `sudo`, `curl` etc. are not denied: sandboxed Bash auto-approved, `molecule`/`packer`/`docker` run outside the sandbox, Unix sockets allowed | `--trusted` |
| `managed-settings.d/10-untrusted.json` | Review of code you didn't write: managed-only permission rules, pinned env, Bash prompts by default, denies on shell/wrapper execution, installers, build tools, network, cloud CLI, privilege and persistence tools (`curl`, `gh`, `sudo`, `systemctl`, ...) and auto-executing files (`.vscode`, etc.); only analysis tools allowed, `gdb`/`capa`/`cutter`, interpreters and archive extraction ask | `--untrusted` |

- Lists only grow and a deny beats an allow, so the base holds only what is true in both modes. `bootstrap.sh` refuses to mix overlays: one profile per VM.
- `allowUnsandboxedCommands: false` and `allowManagedDomainsOnly: true` make the sandbox admin-required: a repo's `.claude/settings.json` can't add `excludedCommands` or `allowAllUnixSockets`, so those live in the overlay.
- `excludedCommands` run with no sandbox (no filesystem limits, no network proxy). Trusted mode excludes `molecule`, `packer` and `docker` (effectively root), so for those the controls are diff review, the EDR and the VM; alert on writes to `/etc/claude-code/`.
- Unverified on Linux: `sandbox.filesystem` patterns with a wildcard before the last path segment (e.g. `//**/.git/**`); the docs say `denyWrite` only honors a trailing `/**`. Treat as intent until [canary-test/](./canary-test/) shows otherwise.

Edit the repo copies, re-run `bootstrap.sh`, restart running sessions.

## Related Repos

| Repo | Role |
|------|------|
| [`packer-configs`](https://github.com/straysheep-dev/packer-configs) | Packer templates (HCL2), the actual sandbox boundary; monitored, disposable |
| [`ansible-configs`](https://github.com/straysheep-dev/ansible-configs) | Ansible mono repo; consumed as submodule by packer-configs |
| [`ansible-role-template`](https://github.com/straysheep-dev/ansible-role-template) | Canonical scaffolding for new role repos |
| [`docker-configs`](https://github.com/straysheep-dev/docker-configs) | Molecule test containers per distro |
| [`linux-configs`](https://github.com/straysheep-dev/linux-configs) | Linux utilities useful in Ansible roles |
| [`windows-configs`](https://github.com/straysheep-dev/windows-configs) | Windows utilities useful in CI/CD and system configuration |

## License

[MIT](./LICENSE)

## Author Information

[straysheep-dev](https://github.com/straysheep-dev/)

Credit to the following sources for the ideas put into motion here:

- [BHIS: AI Security Ops](https://aisecurityops.transistor.fm/)
- [Anthropic Agent Harness Design](https://www.anthropic.com/engineering/harness-design-long-running-apps)
- [Daniel Miessler](https://danielmiessler.com/blog/)

> [!NOTE]
> **AI-assisted Authorship**
>
> This project adheres to the [Linux Kernel developer guidance on using AI coding assistants](https://docs.kernel.org/process/coding-assistants.html).
>
> Assisted-by: Claude:claude-fable-5
>
> Assisted-by: Claude:claude-opus-4-8
>
> Assisted-by: Claude:claude-sonnet-4-6, claude-sonnet-5
