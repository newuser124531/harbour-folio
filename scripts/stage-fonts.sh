#!/usr/bin/env bash
set -euo pipefail

project=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cache=$1
staging=$2
fonts=$3
notices=$4
inventory="$project/packaging/bundled-fonts.tsv"

input_path() {
    case "$1" in
        core-fonts/*|noto-fallback/*) printf '%s/%s\n' "$cache" "$1" ;;
        liberation-fonts-ttf-2.1.5/*) printf '%s/%s\n' "$staging" "$1" ;;
        folio/*) printf '%s/packaging/font-notices/%s\n' "$project" "${1#folio/}" ;;
        *) printf 'Unknown font input: %s\n' "$1" >&2; return 1 ;;
    esac
}

install -D -m 0644 "$inventory" "$notices/bundled-fonts.tsv"
install -D -m 0644 "$project/docs/Font-licences.md" "$notices/Font-licences.md"
install -D -m 0644 "$staging/liberation-fonts-ttf-2.1.5/AUTHORS" \
    "$notices/liberation-fonts-ttf-2.1.5/AUTHORS"
{
    read -r header
    while IFS=$'\t' read -r font licence; do
        source_font=$(input_path "$font")
        source_licence=$(input_path "$licence")
        [[ -s "$source_font" && -s "$source_licence" ]] || {
            printf 'Missing font or licence: %s (%s)\n' "$font" "$licence" >&2
            exit 1
        }
        install -D -m 0644 "$source_font" "$fonts/$font"
        if [[ ! -f "$notices/$licence" ]]; then
            install -D -m 0644 "$source_licence" "$notices/$licence"
        fi
    done
} < "$inventory"
