# Provenance

## Scope

Any tracked file an agent creates or materially edits.

## Rules

- Add `# Assisted-by: Claude:<model-id>` directly below the SPDX line, in the file's own comment syntax (shebang and `---` placement don't change this).
- `<model-id>` is the model actually running (e.g. `claude-sonnet-5-5`); never copy it from another file.
- A different model that later edits a file materially adds its own line; never alter an existing one.
- Typo and formatting fixes need no line.
- Files that can't carry comments (`.json`, `LICENSE`) are exempt; Markdown keeps the line in its closing note, as in `ansible-role-install_uv/README.md`.

## Gates

| Gate | Pass | On failure |
|---|---|---|
| Presence | every file the agent created or materially edited this session has the line | add it |
| Format | `git grep -n 'Assisted-by:' | grep -vE ':[0-9]+:(# |> )Assisted-by: [A-Za-z]+:[a-z0-9.-]+$'` prints nothing | fix the line |
