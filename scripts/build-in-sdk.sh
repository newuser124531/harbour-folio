#!/usr/bin/env bash
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/project-info.sh"
cache="$project/.build/vendor"
case "$mode" in
    0)
        installed_runtime="/usr/libexec/$name/engine"
        runtime_libraries="$installed_runtime"
        ;;
    1)
        installed_runtime="/usr/share/$name/libexec/engine"
        runtime_libraries="/usr/share/$name/lib"
        ;;
esac

[[ $(uname -m) == aarch64 ]] || { echo "This build requires the ARM64 Sailfish SDK." >&2; exit 1; }
[[ $EUID == 0 ]] || { echo "Run inside the disposable SDK container as root." >&2; exit 1; }
unset GIT_SSL_NO_VERIFY

qt_modules=(sailfishapp Qt5Core Qt5DBus Qt5Gui Qt5Network Qt5Qml Qt5Quick)
qt_packages=()
for module in "${qt_modules[@]}"; do
    qt_packages+=("pkgconfig($module)")
done
zypper --non-interactive install --no-recommends \
    gcc-c++ cmake ninja make rpm-build git ca-certificates curl tar gzip xz unzip \
    pkgconfig binutils libatomic zlib-devel libjpeg-turbo-static "${qt_packages[@]}"
pkg-config --exists --print-errors "${qt_modules[@]}"
if [[ $mode == 1 ]]; then
    mkdir -p "$output"
    rm -f -- "$output/harbour-validated.sha256"
    zypper --non-interactive install --no-recommends cpio file desktop-file-utils
fi
if [[ ${OFFICEFISH_DEBUG_SMOKE:-0} == 1 ]]; then
    zypper --non-interactive install --no-recommends gdb
fi

# Keep RPM work on the container filesystem. The mounted project supplies the
# dependency cache and receives the completed package.
rpm_top=$(mktemp -d /var/tmp/officefish-rpm.XXXXXX)
trap 'rm -rf -- "$rpm_top"' EXIT
mkdir -p "$cache" "$output" "$rpm_top"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}
export GIT_CONFIG_GLOBAL="$cache/gitconfig"
# Fetch only the pinned commit for each component.
checkout() {
    local remote=$1 commit=$2 directory=$3
    mkdir -p "$directory"
    if ! git config --file "$GIT_CONFIG_GLOBAL" --get-all safe.directory | grep -Fxq "$directory"; then
        git config --file "$GIT_CONFIG_GLOBAL" --add safe.directory "$directory"
    fi
    if [[ ! -d "$directory/.git" ]]; then
        git -C "$directory" init -q
    fi
    if [[ $(git -C "$directory" rev-parse HEAD 2>/dev/null || true) != "$commit" ]]; then
        git -C "$directory" fetch --quiet --depth=1 "$remote" "$commit"
        git -C "$directory" checkout --quiet --detach "$commit"
    fi
    [[ $(git -C "$directory" rev-parse HEAD) == "$commit" ]]
    git -C "$directory" diff --quiet HEAD --
}

sailfish_source_revision() {
    local component=$1 tag=$2 revision
    [[ $tag =~ ^[0-9]+[.][0-9]+[.][0-9]+([+]git[0-9]+)?$ ]] || return 1
    revision=$(git ls-remote --exit-code --tags "https://github.com/sailfishos/$component.git" \
        "refs/tags/$tag" "refs/tags/$tag^{}" |
        awk 'NR == 1 { tag = $1 } /\^\{\}$/ { peeled = $1 } END { print (peeled ? peeled : tag) }') || return 1
    [[ $revision =~ ^[0-9a-f]{40}$ ]] || return 1
    printf '%s\n' "$revision"
}

download() {
    local url=$1 sha=$2 path=$3
    local pending="$path.download"
    if [[ -f "$path" ]] && printf '%s  %s\n' "$sha" "$path" | sha256sum -c -s; then
        return
    fi
    if [[ ! -f "$pending" ]] || ! printf '%s  %s\n' "$sha" "$pending" | sha256sum -c -s; then
        curl --fail --location --retry 3 --connect-timeout 20 "$url" -o "$pending" || return
    fi
    printf '%s  %s\n' "$sha" "$pending" | sha256sum -c || return
    mv -f "$pending" "$path"
}

# The MobileEditors commit ced15ba48c035ce4b5901961e44ac49604989b98 pins these components.
core=19b0e394daeaa21457ccdc5d8ebfaaa91449b725
core_tree=03922a199b8faa5171454ebfe7a40e1784b7741d
engine=10d091199fe1449378a691ac5b6a5ddbd1b4f4a4
sdk=052ea87a23667d98541df4f5ed28e6b016d6fcca
forms=114db448704965637c17a9c381e0e7d062a1187c
fonts=038caeb8d884ad0ef9805afee1074b41f0f630ca
templates=7cb6934e648d6d4dacd12aa260286e030cc0883c
hunspell=8a2fdfe5a6bb1cbafc04b0c8486abcefd17ad903
upstream=https://github.com/Euro-Office
checkout "$upstream/core.git" "$core" "$cache/core-source"
[[ $(git -C "$cache/core-source" rev-parse 'HEAD^{tree}') == "$core_tree" ]]
checkout "$upstream/editors-engine.git" "$engine" "$cache/editors-engine"
hunspell_url=$(git config --file "$cache/editors-engine/.gitmodules" --get submodule.third_party/hunspell.url)
case "$hunspell_url" in https://github.com/*) ;; *) echo "Unexpected Hunspell source" >&2; exit 1 ;; esac
checkout "$hunspell_url" "$hunspell" "$cache/editors-engine/third_party/hunspell"
checkout "$upstream/sdkjs.git" "$sdk" "$cache/sdkjs"
checkout "$upstream/sdkjs-forms.git" "$forms" "$cache/sdkjs-forms"
checkout "$upstream/core-fonts.git" "$fonts" "$cache/core-fonts"
checkout "$upstream/document-templates.git" "$templates" "$cache/document-templates"

download "https://s3.eu-central-4.ionoscloud.com/eo-build-assets/core/main/linux-arm64/desktop/$core_tree.tar.gz" \
    e68aacd94b8f383ef2000ed73b80fa25e0a0602fd54872e507cc241932716adc "$cache/core-arm64.tar.gz"
mkdir -p "$cache/core"
tar -xzf "$cache/core-arm64.tar.gz" -C "$cache/core"
readelf -h "$cache/core/bin/x2t" | grep -q 'AArch64'
ldd "$cache/core/bin/x2t" > "$cache/x2t-ldd.log"
if grep 'not found' "$cache/x2t-ldd.log"; then
    echo "The Euro-Office converter has missing SDK libraries." >&2
    exit 1
fi

# Node builds the architecture-independent editor assets and stays in the build workspace.
node_version=24.24.0
node_dir="$cache/node-v$node_version-linux-arm64"
download "https://nodejs.org/dist/v$node_version/node-v$node_version-linux-arm64.tar.xz" \
    1d72b6c0f94bed300f455af7a57c373b1b899cf6768c51176b336a200db5de31 "$cache/node-arm64.tar.xz"
if [[ ! -x "$node_dir/bin/node" ]]; then
    tar -xJf "$cache/node-arm64.tar.xz" -C "$cache"
fi
export PATH="$node_dir/bin:$PATH"
export npm_config_cache="$cache/npm"
node --version
# Keep the security-reviewed lock separate from the pinned SDK checkout.
npm_build="$rpm_top/sdkjs-build"
sdk_build="$cache/sdkjs/build"
npm_lock="$project/packaging/sdkjs-build-shrinkwrap.json"
mkdir -p "$npm_build"
cp "$sdk_build/package.json" "$npm_build/"
cp "$npm_lock" "$npm_build/npm-shrinkwrap.json"

# npm ci only reports its automatic audit. The explicit audit gates both cold
# builds and reuse of previously compiled editor assets.
audit_report="$output/npm-audit.json"
if ! (cd "$npm_build" && npm audit --json --audit-level=low --include=dev --include=optional \
        --registry=https://registry.npmjs.org) > "$audit_report"; then
    printf '%s\n' 'Asset build dependency audit failed. See the npm-audit.json in the output directory.' >&2
    exit 1
fi
printf '%s\n' 'Asset build dependency audit passed.'

asset_marker="$cache/sdkjs-native.pinned"
asset_signature="$sdk $forms $node_version $(sha256sum "$npm_lock" "$project/scripts/sdk-webpack.cjs" | awk '{print $1}')"
if [[ ! -s "$asset_marker" || $(cat "$asset_marker") != "$asset_signature" ]]; then
    (cd "$npm_build" && npm ci --ignore-scripts --include=dev --include=optional)
    # This directory is generated by npm in the SDK cache.
    rm -rf -- "$sdk_build/node_modules"
    mv "$npm_build/node_modules" "$sdk_build/node_modules"
    (
        staging=$(mktemp -d "$cache/sdk-out.XXXXXX")
        trap 'rm -rf -- "$staging"' EXIT
        cd "$sdk_build"
        export BUILD_ROOT="$staging" SDK_ADDONS="$cache/sdkjs-forms"
        export GOMAXPROCS=2
        node scripts/deploy-assets.cjs
        # OfficeFish installs these three editors. Compile each chunk in its own process.
        for editor in word cell slide; do
            for chunk in min all; do
                printf '\nCompiling Euro-Office %s:%s\n' "$editor" "$chunk"
                ./node_modules/.bin/webpack --config "$project/scripts/sdk-webpack.cjs" \
                    --env bundle="$editor:$chunk"
            done
            test -s "$staging/sdkjs/$editor/sdk-all-min.js"
            test -s "$staging/sdkjs/$editor/sdk-all.js"
        done
        rm -rf -- "$cache/sdk-out"
        mv -- "$staging" "$cache/sdk-out"
    )
    printf '%s\n' "$asset_signature" > "$asset_marker"
fi

# The generated font index records absolute font paths. Make these the installed
# RPM paths, using the disposable build container as the staging environment.
mkdir -p "$installed_runtime"/{empty,fonts,bundled-fonts,sdkjs} "$runtime_libraries"
# Link the SDK's static JPEG archive into QPDF for Harbour.
jpeg_static=$(rpm -ql libjpeg-turbo-static | awk '/\/libjpeg[.]a$/ { print; exit }')
test -s "$jpeg_static"
jpeg_source_rpm=$(rpm -q --qf '%{SOURCERPM}' libjpeg-turbo-static)
test "$jpeg_source_rpm" = "$(rpm -q --qf '%{SOURCERPM}' libjpeg-turbo)"
jpeg_source_ref=$(sailfish_source_revision libjpeg-turbo "$(rpm -q --qf '%{VERSION}' libjpeg-turbo-static)")

qpdf_ref=007cd91a12f33407b403da68f8610afaf9eefca5
checkout https://github.com/qpdf/qpdf.git "$qpdf_ref" "$cache/qpdf-source"
qpdf_build="$cache/qpdf-build-$qpdf_ref-$archive_root"
cmake -S "$cache/qpdf-source" -B "$qpdf_build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=OFF -DBUILD_STATIC_LIBS=ON -DBUILD_DOC=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DSTATIC_JPEG=ON -DLIBJPEG_STATIC_PATH:FILEPATH="$jpeg_static"
cmake --build "$qpdf_build" --target qpdf --parallel 2
qpdf_needed=$(LC_ALL=C readelf -d "$qpdf_build/qpdf/qpdf")
if [[ "$qpdf_needed" == *'[libjpeg.so'* ]]; then
    printf '%s\n' 'QPDF still links to a shared libjpeg. Check the static JPEG build.' >&2
    exit 1
fi
install -m 0755 "$qpdf_build/qpdf/qpdf" "$installed_runtime/qpdf"
cp -a "$cache/core/bin/"*.so* "$runtime_libraries/"
cp -a "$cache/core/bin/cmap.bin" "$cache/core/bin/x2t" "$installed_runtime/"
harbour_args=()
if [[ $mode == 1 ]]; then
    patcher=0.18.0
    download "https://github.com/NixOS/patchelf/releases/download/$patcher/patchelf-$patcher-aarch64.tar.gz" \
        ae13e2effe077e829be759182396b931d8f85cfb9cfe9d49385516ea367ef7b2 "$cache/patchelf-$patcher-aarch64.tar.gz"
    tar -xzf "$cache/patchelf-$patcher-aarch64.tar.gz" -C "$rpm_top" ./bin/patchelf
    patchelf="$rpm_top/bin/patchelf"
    # The SDK's runtime is needed by the pinned ARM64 core. Bundle the exact
    # binary privately and retain its corresponding Sailfish GCC source tag.
    atomic=$(rpm -ql libatomic | awk '/\/libatomic\.so\.1$/ { print; exit }')
    test -f "$atomic"
    install -m 0755 "$atomic" "$runtime_libraries/libatomic.so.1"
    "$patchelf" --force-rpath --set-rpath '$ORIGIN/../../lib' "$installed_runtime/x2t"

    # RPM must expose system requirements. Exclude only SONAMEs actually provided
    # by the staged private libraries and by the Folio engine target.
    private_sonames=libeoengine.so
    while IFS= read -r -d '' library; do
        "$patchelf" --force-rpath --set-rpath '$ORIGIN' "$library"
        soname=$("$patchelf" --print-soname "$library")
        if [[ -n $soname ]]; then private_sonames+=$'\n'"$soname"; fi
    done < <(find "$runtime_libraries" -type f -name '*.so*' -print0)
    private_requires=$(printf '%s\n' "$private_sonames" | LC_ALL=C sort -u |
        sed 's/\./[.]/g' | paste -sd '|' -)
    harbour_args=(--with harbour
        --define "_officefish_runtime_libraries $runtime_libraries"
        --define "_officefish_private_requires ^($private_requires)([(]|$)")
fi
liberation_archive="$cache/liberation-fonts-ttf-2.1.5.tar.gz"
download 'https://github.com/liberationfonts/liberation-fonts/files/7261482/liberation-fonts-ttf-2.1.5.tar.gz' \
    7191c669bf38899f73a2094ed00f7b800553364f90e2637010a69c0e268f25d0 "$liberation_archive"
tar -xzf "$liberation_archive" -C "$rpm_top"

noto_fonts=https://raw.githubusercontent.com/notofonts/noto-fonts/ffebf8c1ee449e544955a7e813c54f9b73848eac
noto_cjk=https://raw.githubusercontent.com/notofonts/noto-cjk/523d033d6cb47f4a80c58a35753646f5c3608a78
fallback_fonts="$cache/noto-fallback"
mkdir -p "$fallback_fonts"
download "$noto_fonts/hinted/ttf/NotoSansKhmer/NotoSansKhmer-Regular.ttf" \
    5c1ec068352f1e1fe8e7a3218230360d054e104d377ef40c0423b17c34c3c259 "$fallback_fonts/NotoSansKhmer-Regular.ttf"
download "$noto_fonts/hinted/ttf/NotoSerifTibetan/NotoSerifTibetan-Regular.ttf" \
    3dd3876c670008cef5e29a79392fc8874d9bb9e349fc54755b2861c050c0fd7c "$fallback_fonts/NotoSerifTibetan-Regular.ttf"
download "$noto_fonts/LICENSE" \
    0dab92d0544f7b233403f14b84a663bdbfa746982eda629e7f4f9ffe1b036feb "$fallback_fonts/OFL-Noto.txt"
download "$noto_cjk/Sans/OTF/Japanese/NotoSansCJKjp-Regular.otf" \
    68a3fc98800b2a27b371f2fb79991daf3633bd89309d4ffaa6946fd587f375b5 "$fallback_fonts/NotoSansCJKjp-Regular.otf"
download "$noto_cjk/LICENSE" \
    6a73f9541c2de74158c0e7cf6b0a58ef774f5a780bf191f2d7ec9cc53efe2bf2 "$fallback_fonts/OFL-CJK.txt"

licence_stage="$rpm_top/licences"
bash "$project/scripts/stage-fonts.sh" "$cache" "$rpm_top" \
    "$installed_runtime/bundled-fonts" "$licence_stage/fonts"
install -m 0644 "$project/packaging/templates/blank.docx" "$installed_runtime/empty/new.docx"
deployment="$cache/sdk-out/sdkjs"
for editor in word cell slide; do
    mkdir -p "$installed_runtime/sdkjs/$editor"
    cp "$deployment/$editor/sdk-all-min.js" "$deployment/$editor/sdk-all.js" "$installed_runtime/sdkjs/$editor/"
done
cp -a "$deployment/slide/themes" "$installed_runtime/sdkjs/slide/"
mkdir -p "$installed_runtime/sdkjs"/{common/Native,common/libfont/engine,common/SmartArts,common/Charts,pdf/src/engine}
cp "$deployment/common/Native/"*.js "$installed_runtime/sdkjs/common/Native/"
cp "$deployment/common/libfont/engine/fonts_native.js" "$installed_runtime/sdkjs/common/libfont/engine/"
cp "$deployment/pdf/src/engine/drawingfile_native.js" "$installed_runtime/sdkjs/pdf/src/engine/"
cp -a "$cache/sdkjs/common/SmartArts/SmartArtDrawing" "$cache/sdkjs/common/SmartArts/SmartArtData" "$installed_runtime/sdkjs/common/SmartArts/"
"$node_dir/bin/node" "$project/scripts/stage-smartart.cjs" "$cache/sdkjs/common/SmartArts" "$installed_runtime/smartart-layouts.json"
cp "$cache/sdkjs/common/Charts/ChartStyles.js" "$installed_runtime/sdkjs/common/Charts/"
cp "$cache/sdkjs/3DPARTY.md" "$installed_runtime/sdkjs/"
# The upstream archive keeps the font generator in tools/ and its shared libraries in bin/.
LD_LIBRARY_PATH="$cache/core/bin" \
    "$cache/core/tools/allfontsgen" --use-system=false --input="$installed_runtime/bundled-fonts" \
    --allfonts="$installed_runtime/fonts/AllFonts.js" --selection="$installed_runtime/fonts/font_selection.bin"
cat > "$installed_runtime/DoctRenderer.config" <<'XML'
<Settings>
<file>./sdkjs/common/Native/native.js</file>
<file>./sdkjs/vendor/xregexp-all-min.js</file>
<allfonts>./fonts/AllFonts.js</allfonts>
<sdkjs>./sdkjs</sdkjs>
</Settings>
XML
# The app's host build normally obtains xregexp from sdkjs or the deployed assets.
mkdir -p "$installed_runtime/sdkjs/vendor"
for candidate in "$deployment/vendor/xregexp-all-min.js" "$cache/sdkjs/vendor/xregexp-all-min.js"; do
    if [[ -s "$candidate" ]]; then
        cp "$candidate" "$installed_runtime/sdkjs/vendor/"
        break
    fi
done
# New sdkjs bundles include xregexp themselves. Keep the loader config valid if it is no longer separate.
if [[ ! -s "$installed_runtime/sdkjs/vendor/xregexp-all-min.js" ]]; then
    sed -i '\|./sdkjs/vendor/xregexp-all-min.js|d' "$installed_runtime/DoctRenderer.config"
fi
test -s "$installed_runtime/fonts/font_selection.bin"
LD_LIBRARY_PATH="$runtime_libraries" \
    "$node_dir/bin/node" "$project/scripts/stage-slide-designs.cjs" "$installed_runtime"

mkdir -p "$licence_stage"
bash "$project/scripts/stage-licences.sh" "$cache" "$licence_stage"
cp -R "$project/packaging/notices/." "$licence_stage/"
install -D -m 0644 "$cache/qpdf-source/LICENSE.txt" "$licence_stage/qpdf/LICENSE.txt"
printf 'QPDF source: https://github.com/qpdf/qpdf/tree/%s\n' "$qpdf_ref" > "$licence_stage/qpdf/SOURCE.txt"
for notice in LICENSE.md README.ijg; do
    notice_path=$(rpm -ql libjpeg-turbo | awk -F/ -v name="$notice" '$NF == name { print; exit }')
    test -s "$notice_path"
    install -D -m 0644 "$notice_path" "$licence_stage/libjpeg-turbo/$notice"
done
{
    rpm -q --qf 'Build package: %{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\nSource RPM: %{SOURCERPM}\n' libjpeg-turbo-static
    printf 'Sailfish JPEG packaging and source: https://github.com/sailfishos/libjpeg-turbo/tree/%s\n' "$jpeg_source_ref"
} > "$licence_stage/libjpeg-turbo/SOURCE.txt"
if [[ $mode == 1 ]]; then
    gcc_source_ref=$(sailfish_source_revision gcc "$(rpm -q --qf '%{VERSION}' libatomic)")
    cp -R "$project/packaging/harbour/gcc-runtime" "$licence_stage/"
    {
        rpm -q --qf 'Binary package: %{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\nSource RPM: %{SOURCERPM}\n' libatomic
        printf 'Sailfish GCC packaging and source recipe: https://github.com/sailfishos/gcc/tree/%s\n' "$gcc_source_ref"
    } > "$licence_stage/gcc-runtime/SOURCE.txt"
fi
cp "$project/LICENSE" "$project/UPSTREAM.md" "$licence_stage/"
(
    cd "$installed_runtime"
    find . \( -type f -o -type l \) -print | LC_ALL=C sort
    if [[ $runtime_libraries != "$installed_runtime" ]]; then
        printf '\nPrivate libraries:\n'
        find "$runtime_libraries" \( -type f -o -type l \) -printf '%f\n' | LC_ALL=C sort
        printf 'libeoengine.so\n'
    fi
) > "$licence_stage/engine-runtime-files.txt"
# Keep the verified dependency checkout untouched by the local engine patch.
engine_source="$rpm_top/editors-engine"
mkdir -p "$engine_source"
tar -C "$cache/editors-engine" --exclude=.git -cf - . | tar -C "$engine_source" -xf -
git -C "$engine_source" apply "$project/packaging/patches/protected-documents.patch" \
    "$project/packaging/patches/editor-controls.patch" "$project/packaging/patches/pdf-controls.patch"
git -C "$engine_source" apply "$project/packaging/patches/converter-process.patch" "$project/packaging/patches/pdf-page-layout.patch"
git -C "$engine_source" apply "$project/packaging/patches/offline-tools.patch" "$project/packaging/patches/editor-interactions.patch"
git -C "$engine_source" apply "$project/packaging/patches/pdf-direct-editing.patch"
git -C "$engine_source" apply "$project/packaging/patches/selection-editing.patch"
git -C "$engine_source" apply "$project/packaging/patches/drawing-tracks.patch"
git -C "$engine_source" apply "$project/packaging/patches/proofing-clipboard.patch"
git -C "$engine_source" apply "$project/packaging/patches/pdf-field-authoring.patch"
git -C "$engine_source" apply "$project/packaging/patches/paste-options.patch"
git -C "$engine_source" apply "$project/packaging/patches/spelling-at-cursor.patch"
git -C "$engine_source" apply "$project/packaging/patches/proofing-locales.patch"
cp "$spec" "$rpm_top/SPECS/"
# Use the same source layout for a release ZIP or a Git checkout.
tar -czf "$rpm_top/SOURCES/$archive_root.tar.gz" -C "$project" \
    --sort=name --mtime=@946684800 --owner=0 --group=0 --numeric-owner --exclude=.DS_Store --exclude=.git \
    --transform="flags=rh;s,^,$archive_root/," "${source_paths[@]}"
OFFICEFISH_FIDELITY_OUTPUT="$output/office-fidelity-$version-$release.tar.gz" \
    rpmbuild -bb --target=aarch64 "${harbour_args[@]}" \
        --define "_topdir $rpm_top" \
        --define "_buildhost officefish-build" \
        --define "_officefish_licences $licence_stage" \
        --define "_officefish_vendor $cache" \
        --define "_officefish_runtime $installed_runtime" \
        --define "_officefish_engine_source $engine_source" \
        --define "_officefish_node $node_dir/bin/node" \
        "$rpm_top/SPECS/$name.spec"
# Validate the actual build outputs before publishing them from the host.
package="$rpm_top/RPMS/aarch64/$rpm"
archive="$rpm_top/SOURCES/$archive_root.tar.gz"
tar -tzf "$archive" > "$rpm_top/source-files.txt"
# Inspect the built package headers so the old RPM is replaced in the upgrade transaction.
if [[ $mode == 0 ]]; then
    rpm -qp --obsoletes "$package" | grep -Fx "harbour-officefish < 0.2.22"
    rpm -qp --provides "$package" | grep -Fx "harbour-officefish = $version-$release"
fi
rpm -qpl "$package" > "$rpm_top/payload-files.txt"
rpm -qp --requires "$package" > "$rpm_top/rpm-requires.txt"
if grep -q '^libjpeg[.]so' "$rpm_top/rpm-requires.txt"; then
    printf '%s\n' 'The RPM still requires a shared libjpeg.' >&2
    exit 1
fi
rpm -qp --qf '%{NAME}\n%{VERSION}\n%{RELEASE}\n%{ARCH}\n%{BUILDHOST}\n%{URL}\n' \
    "$package" > "$rpm_top/rpm-header.txt"
"$node_dir/bin/node" "$project/scripts/check-release.cjs" "$project" \
    "$rpm_top/source-files.txt" "$rpm_top/payload-files.txt" "$rpm_top/rpm-header.txt" \
    "$version" "$release" "$mode" | tee "$output/release-scan.txt"

install -m 0644 "$package" "$output/$rpm"
install -m 0644 "$archive" "$output/$source_archive"
rpm -qp --qf '%{NAME} %{VERSION}-%{RELEASE} %{ARCH}\n' "$output/$rpm"

if [[ $mode == 1 ]]; then
    validator_ref=f4f085718c419cae10a1102f9e6b9894fcc25f29
    download "https://codeload.github.com/sailfishos/sdk-harbour-rpmvalidator/tar.gz/$validator_ref" \
        772a9e55924343f7e7e096005e61959c4670b188142d35aee8ba0b6dbb9264a4 "$cache/harbour-validator-$validator_ref.tar.gz"
    validator="$rpm_top/harbour-validator"
    mkdir -p "$validator"
    tar -xzf "$cache/harbour-validator-$validator_ref.tar.gz" --strip-components=1 -C "$validator"
    printf 'Harbour validator revision: %s\n' "$validator_ref" | tee "$output/harbour-validation.log"
    # The validator reports status 2 for warnings and status 1 for failures.
    validation_status=0
    bash "$validator/rpmvalidation.sh" --no-color --config-dir "$validator" "$output/$rpm" 2>&1 |
        tee -a "$output/harbour-validation.log" || validation_status=$?
    case "$validation_status" in
        0) printf '%s\n' 'Harbour validator passed.' ;;
        2) printf '%s\n' 'Harbour validator passed with warnings. Review harbour-validation.log.' ;;
        *) printf '%s\n' 'Harbour validation failed. See harbour-validation.log.' >&2; exit "$validation_status" ;;
    esac
    (cd "$output" && sha256sum "$rpm" "$source_archive") > "$output/harbour-validated.sha256.tmp"
    mv -f -- "$output/harbour-validated.sha256.tmp" "$output/harbour-validated.sha256"
fi
