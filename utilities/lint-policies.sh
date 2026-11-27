#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Checks policy size, structure and references.

set -o pipefail

# Size budget for every policy file, the stub included.
readonly MAX_LINES=80
readonly MAX_COLS=175  # Ratchet down toward 160, the repo's yamllint line-length.
# Rules for every domain file: add a heading here to require it everywhere.
readonly REQUIRED_HEADINGS=('## Scope' '## Rules' '## Gates')
# Holds environment facts, not policy, so it skips REQUIRED_HEADINGS.
readonly FACTS_FILE="environment.md"

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"  # Determines where this script lives.
root="$(dirname "${here}")"                           # Obtains the root of the project directory.
src="$(dirname "${root}")"                            # ~/src, which router and pattern paths are relative to.
stub="${root}/global-AGENTS.md"                       # Points to the stub MD file.
status=0

fail() {
    printf '[!] %s\n' "$1" >&2
    status=1
}

# Every policy file stays within the line and column budgets.
check_size() {
    local file="$1" name lines number length
    name="$(basename "${file}")"
    lines="$(wc -l < "${file}")"
    (( lines <= MAX_LINES )) || fail "${name}: ${lines} lines (max ${MAX_LINES})"
    # awk prints "line:length" for each line over the column limit.
    while IFS=: read -r number length; do
        fail "${name}:${number}: ${length} characters (max ${MAX_COLS})"
    done < <(awk -v max="${MAX_COLS}" 'length($0) > max { print FNR ":" length($0) }' "${file}")
}

# Every policy file in the stub's router must exist, this confirms they do.
check_router() {
    local target
    # grep -o prints each match on its own line; sort -u drops repeats.
    while IFS= read -r target; do
        [[ -f "${src}/${target}" ]] || fail "router target missing: ${target}"
    done < <(grep -oE 'agent-configs/policy/[a-z-]+\.md' "${stub}" | sort -u)
}

# Every file listed under a file's "## Patterns" heading must exist.
check_patterns() {
    local file="$1" ref
    # awk keeps the lines between "## Patterns" and the next "## " heading; grep -o pulls out the
    # `code spans` containing a "/" (the paths); tr strips the backticks.
    # shellcheck disable=SC2016  # the backticks are literal Markdown to match, not command substitution
    while IFS= read -r ref; do
        [[ -e "${src}/${ref}" ]] || fail "$(basename "${file}"): pattern missing: ${ref}"
    done < <(awk '/^## Patterns/{p=1; next} /^## /{p=0} p' "${file}" | grep -oE '`[^`]+/[^`]+`' | tr -d '`')
}

check_headings() {
    local file="$1" heading
    for heading in "${REQUIRED_HEADINGS[@]}"; do
        grep -qxF "${heading}" "${file}" || fail "$(basename "${file}"): missing '${heading}'"
    done
}

# Begin the "main" functionality of this script.
check_size "${stub}"
check_router

count=0
for file in "${here}"/*.md; do
    count=$((count + 1))
    check_size "${file}"
    check_patterns "${file}"
    [[ "$(basename "${file}")" == "${FACTS_FILE}" ]] || check_headings "${file}"  # Skips fact files like environment.md
done

if (( status == 0 )); then
    printf '[*] policy checks passed (stub + %s domain files)\n' "${count}"
else
    printf '[!] policy checks failed\n' >&2
fi
exit "${status}"
