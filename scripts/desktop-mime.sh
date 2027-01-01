#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
desktop="$root/packaging/harbour-folio.desktop"
mime=$(awk -F '\t' 'NR>1 { n=split($7,a,";"); for (i=1;i<=n;i++) if (!seen[a[i]]++) printf "%s;",a[i] }' "$root/packaging/formats.tsv")
if [[ ${1:-} == --check ]]; then
    if ! grep -Fxq 'Exec=harbour-folio %u' "$desktop" ||
            ! grep -Fxq 'X-Nemo-Single-Instance=no' "$desktop" ||
            grep -Eq '^((X-)?DBusActivatable=true[[:space:]]*$|X-Maemo-Service=)' "$desktop"; then
        printf '%s\n' 'The launcher must pass file arguments directly to Folio.' >&2
        exit 1
    fi
    for key in MimeType Capabilities; do
        [[ $(sed -n "s/^${key}=//p" "$desktop") == "$mime" ]]
    done
else
    awk -v mime="$mime" '/^MimeType=/ {$0="MimeType=" mime} /^Capabilities=/ {$0="Capabilities=" mime} {print}' \
        "$desktop"
fi
