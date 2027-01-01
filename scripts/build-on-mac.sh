#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/project-info.sh"
image=${OFFICEFISH_SDK_IMAGE:-sha256:3238a8434d0c678a3865ea38f2e55c78cca1d86e8deb9a07c0603cb314787008}
container_project="/work/$archive_root"
mounts=(--mount "type=bind,src=$project,dst=$container_project")

mkdir -p "$output" "$project/.build"
if [[ -n ${OFFICEFISH_BUILD_CACHE:-} ]]; then
    host_cache=$(cd "$OFFICEFISH_BUILD_CACHE" && pwd)
    [[ -d "$host_cache/vendor" ]] || { printf '%s\n' 'The cache must contain a vendor directory.' >&2; exit 2; }
    mounts+=(--mount "type=bind,src=$host_cache,dst=$container_project/.build")
elif [[ ! -d "$project/.build/vendor" ]]; then
    for prior_build in Newuser-Folio-1.0.5-buildfix1 Newuser-Folio-1.0.5 Newuser-Folio-1.0.3 Newuser-Folio-1.0.2 Newuser-Folio-1.0.1 Newuser-Folio-1.0.0 Newuser-Folio-0.2.35 Newuser-Folio-0.2.34 Newuser-Folio-0.2.33 Newuser-Folio-0.2.32 Newuser-Folio-0.2.31 Newuser-Folio-0.2.30 Newuser-Folio-0.2.29 Newuser-Folio-0.2.28 Newuser-Folio-0.2.27-2 Newuser-Folio-0.2.27 Newuser-Folio-0.2.26 Newuser-Folio-0.2.25 Newuser-Folio-0.2.24 Newuser-Folio-0.2.23 Newuser-Folio-0.2.22 OfficeFish-0.2.21 OfficeFish-0.2.20 OfficeFish-0.2.19 OfficeFish-0.2.18 \
        OfficeFish-0.2.17 OfficeFish-0.2.16-2 OfficeFish-0.2.16 OfficeFish-0.2.15 OfficeFish-0.2.14 \
        OfficeFish-0.2.13 OfficeFish-0.2.12 OfficeFish-0.2.11 OfficeFish-0.2.10 OfficeFish-0.2.9-2 \
        OfficeFish-0.2.9 OfficeFish-0.2.8 OfficeFish-0.2.7 OfficeFish-0.2.6 OfficeFish-0.2.5-reading-controls \
        OfficeFish-0.2.5 OfficeFish-0.2.4-4 OfficeFish-0.2.4-3 OfficeFish-0.2.4-2 OfficeFish-0.2.4 \
        OfficeFish-0.2.3 OfficeFish-0.2.2 OfficeFish-0.2.1 OfficeFish-0.2.0 OfficeFish-0.1.9 \
        OfficeFish-0.1.8 OfficeFish-0.1.7 OfficeFish-0.1.6 OfficeFish-0.1.5 OfficeFish-0.1.4 \
        OfficeFish-0.1.3 OfficeFish-0.1.2 OfficeFish-0.1.1 OfficeFish-0.1.0; do
        previous_cache="$HOME/Developer/$prior_build/.build"
        if [[ "$previous_cache" != "$project/.build" && -d "$previous_cache/vendor" ]]; then
            mounts+=(--mount "type=bind,src=$previous_cache,dst=$container_project/.build")
            break
        fi
    done
fi

docker image inspect "$image" >/dev/null
docker run --rm --pull=never --platform linux/arm64 --user 0 --env OFFICEFISH_DEBUG_SMOKE \
    --env "OFFICEFISH_HARBOUR=$mode" \
    "${mounts[@]}" --workdir "$container_project" --entrypoint /bin/bash \
    "$image" scripts/build-in-sdk.sh 2>&1 | tee "$output/build.log"
