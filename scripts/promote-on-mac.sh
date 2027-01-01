#!/usr/bin/env bash
set -euo pipefail

export OFFICEFISH_HARBOUR=1
source "$(dirname "${BASH_SOURCE[0]}")/project-info.sh"
repo=newuser124531/harbour-folio
tag="v$version"
fail() { printf '%s\n' "$1" >&2; exit 1; }

[[ -s "$output/harbour-validated.sha256" ]] || fail "The local Harbour validation manifest is missing."
work=$(mktemp -d "$output/.promote.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
(cd "$output" && shasum -a 256 "$rpm" "$source_archive") > "$work/SHA256SUMS"
cmp -s "$work/SHA256SUMS" "$output/harbour-validated.sha256" || fail "The local RPM or source differs from the validated build."

release_id=$(gh api "repos/$repo/releases/tags/$tag" --jq 'select(.draft == false) | .id')
[[ -n "$release_id" ]] || fail "Publish the verified $tag prerelease before promoting it."
gh api "repos/$repo/releases/$release_id" --jq \
    '.assets[] | select(.state == "uploaded") | [.name, .digest] | @tsv' > "$work/assets"
for file in "$output/$rpm" "$output/$source_archive" "$work/SHA256SUMS"; do
    checksum=$(shasum -a 256 "$file")
    entry="${file##*/}"$'\t'"sha256:${checksum%% *}"
    grep -Fxq "$entry" "$work/assets" || fail "The release asset ${file##*/} differs from the verified local file."
done

upload=$(mktemp -d "$project/out/harbour-upload.XXXXXX")
cp "$output/$rpm" "$project/packaging/harbour-folio.png" "$project/screenshots/folio/"*.png "$upload/"
printf 'Harbour upload folder: %s\n' "$upload"

gh release edit "$tag" --repo "$repo" --verify-tag --prerelease=false --latest \
    --notes "Stable ARM64 release for Sailfish OS. The app cover shows a still of the open document and provides Open and Create actions. The attached source archive and SHA256SUMS match the validated RPM. [Licences and upstream sources](https://github.com/$repo/blob/$tag/UPSTREAM.md)."
for delay in 1 2 4 8; do
    if [[ "$(gh api "repos/$repo/releases/latest" --jq '.id' 2>/dev/null)" == "$release_id" ]]; then
        printf 'Stable release: https://github.com/%s/releases/tag/%s\n' "$repo" "$tag"
        exit 0
    fi
    sleep "$delay"
done
fail "GitHub has yet to confirm $tag as the latest release. Check the release page."
