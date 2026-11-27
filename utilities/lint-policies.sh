#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Checks policy size, structure and references.

# shellcheck disable=SC2329  # the check_* functions are called by name through run_check
set -o pipefail

# Size budget for every file in SIZE_TARGETS.
readonly MAX_LINES=80
readonly MAX_COLS=175  # Ratchet down toward 160, the repo's yamllint line-length.
# Rules for every domain file: add a heading here to require it everywhere.
readonly REQUIRED_HEADINGS=('## Scope' '## Rules' '## Gates')
# Holds environment facts, not policy, so it skips REQUIRED_HEADINGS.
readonly FACTS_FILE="environment.md"

# What each check covers, as globs relative to the repo root. Add a glob to widen the scope.
readonly STUB="templates/AGENTS.md"
readonly SIZE_TARGETS=("${STUB}" "policy/*.md")
readonly DOMAIN_TARGETS=("policy/*.md")  # Also checked for required headings and patterns.

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"  # Determines where this script lives.
root="$(dirname "${here}")"                           # Obtains the root of the project directory.
src="$(dirname "${root}")"                            # ~/src, which router and pattern paths are relative to.
status=0

fail() {
    printf '[!] %s\n' "$1" >&2
    status=1
}

# Prints each file under the repo root that matches a glob given relative to it.
expand() {
    find "${root}" -type f -path "${root}/$1" | sort
}

# Runs a check function on every file matching the given globs; a glob matching nothing is a failure.
run_check() {
    local check="$1" glob file matched
    shift
    for glob in "$@"; do
        matched=0
        while IFS= read -r file; do
            matched=1
            "${check}" "${file}"
        done < <(expand "${glob}")
        (( matched )) || fail "no files match: ${glob}"
    done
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
    done < <(grep -oE 'agent-configs/policy/[a-z-]+\.md' "${root}/${STUB}" | sort -u)
}

# Every repo path the stub names in backticks (utilities/, policy/, templates/) must exist, scripts included.
check_refs() {
    local ref
    # grep -o pulls out each `path`; the character class skips placeholders like `policy/<domain>.md`.
    # shellcheck disable=SC2016  # the backticks are literal Markdown to match, not command substitution
    while IFS= read -r ref; do
        [[ -e "${root}/${ref}" ]] || fail "stub reference missing: ${ref}"
    done < <(grep -oE '`(utilities|policy|templates)/[A-Za-z0-9._-]+`' "${root}/${STUB}" | tr -d '`' | sort -u)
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

check_domain() {
    check_patterns "$1"
    [[ "$(basename "$1")" == "${FACTS_FILE}" ]] || check_headings "$1"  # Skips fact files like environment.md
}

# Begin the "main" functionality of this script.
run_check check_size "${SIZE_TARGETS[@]}"
run_check check_domain "${DOMAIN_TARGETS[@]}"
check_router
check_refs

if (( status == 0 )); then
    printf '[*] policy checks passed (%s)\n' "${SIZE_TARGETS[*]}"
else
    printf '[!] policy checks failed\n' >&2
fi
exit "${status}"
