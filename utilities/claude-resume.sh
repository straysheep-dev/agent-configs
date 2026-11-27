#!/usr/bin/env bash

# SPDX-License-Identifier: MIT
# Assisted-by: Claude:claude-sonnet-5-5

# usage: claude-resume [-n N] [name...]
#   no names: resume the N (default 10) most recent titled sessions for $DIR, by session ID
#   names:    resume those sessions by name (falls back to a new session with that name)
# env: SESS (tmux session, default claude), DIR (project dir, default ~/src),
#      NO_ATTACH=1 (don't attach), DRY_RUN=1 (print what would run, touch nothing)

set -o pipefail
SESS=${SESS:-claude}; DIR=${DIR:-$HOME/src}; N=10

while getopts n: opt; do
  case $opt in n) N=$OPTARG ;; *) echo "usage: claude-resume [-n N] [name...]" >&2; exit 1 ;; esac
done
shift $((OPTIND - 1))
[[ $N =~ ^[0-9]+$ ]] || { echo "N must be a number" >&2; exit 1; }

# Prints "<session-id><TAB><title>" for the N newest titled sessions in $DIR's project store.
# Last title entry wins (renames append), custom-title > ai-title; untitled sessions skipped.
recent_sessions() {
  local pdir f id title
  pdir="$HOME/.claude/projects/$(printf '%s' "$DIR" | sed 's/[/.]/-/g')"
  [[ -d $pdir ]] || { echo "no sessions dir: $pdir" >&2; return 1; }
  # shellcheck disable=SC2012  # ls -t for mtime order; names are validated as UUIDs below
  ls -t -- "$pdir"/*.jsonl 2>/dev/null | while IFS= read -r f; do
    title=$(jq -rs '(map(select(.type=="custom-title"))|last|.customTitle)
                    // (map(select(.type=="ai-title"))|last|.aiTitle)
                    // empty | gsub("[\\t\\n\\r]"; " ")' "$f" 2>/dev/null)
    [[ -n $title ]] || continue
    id=$(basename "$f" .jsonl)
    [[ $id =~ ^[0-9a-f-]{36}$ ]] || continue   # only well-formed session IDs
    printf '%s\t%s\n' "$id" "$title"
  done | head -n "$N"
}

labels=(); cmds=()
if [ $# -gt 0 ]; then
  for name in "$@"; do
    printf -v q '%q' "$name"
    labels+=("$name"); cmds+=("claude --resume $q --rc || claude -n $q")
  done
else
  mapfile -t rows < <(recent_sessions)
  for row in "${rows[@]}"; do
    labels+=("${row#*$'\t'}"); cmds+=("claude --resume ${row%%$'\t'*} --rc")
  done
fi
[ ${#cmds[@]} -gt 0 ] || { echo "no resumable sessions found for $DIR" >&2; exit 1; }

if [ -n "$DRY_RUN" ]; then
  for i in "${!cmds[@]}"; do printf '[%s] %s\n' "${labels[i]}" "${cmds[i]}"; done
  exit 0
fi

if ! tmux has-session -t "$SESS" 2>/dev/null; then
  for i in "${!cmds[@]}"; do
    if tmux has-session -t "$SESS" 2>/dev/null; then
      w=$(tmux new-window -P -F '#{window_id}' -t "$SESS" -n "${labels[i]}" -c "$DIR")
    else
      w=$(tmux new-session -d -P -F '#{window_id}' -s "$SESS" -n "${labels[i]}" -c "$DIR")
    fi
    tmux send-keys -t "$w" "${cmds[i]}" Enter
  done
fi
if [ -z "${NO_ATTACH:-}" ]; then
  if [ -n "${TMUX:-}" ]; then
    exec tmux switch-client -t "$SESS"
  fi
  exec tmux attach -t "$SESS"
fi

