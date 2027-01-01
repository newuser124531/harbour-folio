#!/bin/sh
set -eu
umask 077

fail() { printf '%s\n' "$1" >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || fail 'Run the profile migration as your normal Sailfish user.'
if pidof harbour-folio harbour-officefish >/dev/null 2>&1; then
    fail 'Close Folio on the phone before copying its profile.'
fi

data=${XDG_DATA_HOME:-"$HOME/.local/share"}/newuser124531
config=${XDG_CONFIG_HOME:-"$HOME/.config"}/newuser124531
old="$data/harbour-officefish"
new="$data/harbour-folio"
[ ! -L "$old" ] && [ ! -L "$new" ] || fail 'A Folio profile path is a symbolic link.'
mkdir -p "$new"
stage=$(mktemp -d "$new/.profile-migration.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT

copy_missing() {
    from=$1
    to=$2
    [ ! -L "$from" ] && [ ! -L "$to" ] || fail "A profile entry is a symbolic link: ${to##*/}."
    [ -e "$from" ] || return 0
    if [ -e "$to" ]; then
        printf 'Kept existing %s\n' "${to##*/}"
        return 0
    fi
    special=$(find "$from" ! -type f ! -type d -print)
    [ -z "$special" ] || fail "Unexpected file type in ${to##*/}."
    cp -pR "$from" "$stage/entry"
    chmod -R go-rwx "$stage/entry"
    mv -nT "$stage/entry" "$to"
    if [ -e "$stage/entry" ]; then
        rm -rf -- "$stage/entry"
        printf 'Kept existing %s\n' "${to##*/}"
    else
        printf 'Copied %s\n' "${to##*/}"
    fi
}

copy_missing "$old/recent-files.ini" "$new/recent-files.ini"
copy_missing "$old/interface.ini" "$new/interface.ini"
copy_missing "$config/harbour-officefish.conf" "$new/interface.ini"
for group in recovery proofing; do
    [ ! -L "$old/$group" ] && [ ! -L "$new/$group" ] || fail "The $group directory is a symbolic link."
    [ -d "$old/$group" ] || continue
    mkdir -p "$new/$group"
    for entry in "$old/$group/"*; do
        copy_missing "$entry" "$new/$group/${entry##*/}"
    done
done
printf '%s\n' 'Folio profile migration complete. The previous profile remains available.'
