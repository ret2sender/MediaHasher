#!/usr/bin/env bash
#
# MediaHasher - release notes from the changelog.
#
# Prints the body of one version's section of CHANGELOG.md: the lines after
# its "## [x.y.z]" heading, up to the next version heading or the link
# definitions at the foot, without surrounding blank lines. The release
# workflow uses the output as the GitHub release description, so a tag whose
# version has no section fails there rather than publishing a blank release.
#
# Usage:
#   scripts/release-notes.sh <version>    e.g. 1.0.1; a leading "v" is ignored
#
# Exit status: 0 with the section on stdout, 1 if the section is missing or
# empty, 2 on a usage error.
#
# SPDX-License-Identifier: GPL-3.0-or-later

set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
    echo "usage: $0 <version>" >&2
    exit 2
fi

VERSION="${1#v}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CHANGELOG="$ROOT/CHANGELOG.md"

if [[ ! -f "$CHANGELOG" ]]; then
    echo "error: $CHANGELOG not found." >&2
    exit 1
fi

# Collect the section, then print it between its first and last non-blank
# lines. Plain POSIX awk, so macOS and the Ubuntu runner agree.
NOTES="$(awk -v heading="## [$VERSION]" '
    /^## \[/ {
        if (found) exit
        if (index($0, heading) == 1) found = 1
        next
    }
    found && /^\[[^]]*\]: / { exit }
    found { line[++n] = $0 }
    END {
        first = 1
        while (first <= n && line[first] ~ /^[[:space:]]*$/) first++
        last = n
        while (last >= first && line[last] ~ /^[[:space:]]*$/) last--
        for (i = first; i <= last; i++) print line[i]
    }
' "$CHANGELOG")"

if [[ -z "$NOTES" ]]; then
    echo "error: CHANGELOG.md has no release notes for $VERSION." >&2
    exit 1
fi

printf '%s\n' "$NOTES"
