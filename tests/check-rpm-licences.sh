#!/usr/bin/env bash
set -euo pipefail

runtime=$1
licences=$2

for path in LICENSE UPSTREAM.md engine-runtime-files.txt \
    core-source/LICENSE.txt core-source/3DPARTY.md core-source/LICENSES/AGPL-3.0-only.txt \
    core-source/Common/license/header.license core-source/PdfFile/Resources/CMap/CMap/LICENSE.md \
    v8/LICENSE icu/LICENSE core-hunspell/COPYING.MPL hunspell/COPYING.MPL \
    editors-engine/LICENSE sdkjs/LICENSE.txt sdkjs-forms/LICENSE.txt \
    fonts/Font-licences.md fonts/liberation-fonts-ttf-2.1.5/AUTHORS \
    document-templates/LICENSE tree-sitter/LICENSE tree-sitter/LICENSE-Unicode \
    tree-sitter-python/LICENSE tree-sitter-javascript/LICENSE tree-sitter-typescript/LICENSE \
    tomlplusplus/LICENSE libyaml/License md4c/LICENSE.md qpdf/LICENSE.txt qpdf/SOURCE.txt \
    libjpeg-turbo/LICENSE.md libjpeg-turbo/README.ijg libjpeg-turbo/SOURCE.txt; do
    if [[ ! -s "$licences/$path" ]]; then
        printf 'Missing package notice: %s\n' "$path" >&2
        exit 1
    fi
done

project=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
inventory="$project/packaging/bundled-fonts.tsv"
cmp "$inventory" "$licences/fonts/bundled-fonts.tsv"
diff -u \
    <(tail -n +2 "$inventory" | cut -f1 | LC_ALL=C sort) \
    <(cd "$runtime/bundled-fonts" && find . -type f -printf '%P\n' | LC_ALL=C sort)
while IFS= read -r notice; do
    [[ -s "$licences/fonts/$notice" ]] || {
        printf 'Missing bundled font notice: %s\n' "$notice" >&2
        exit 1
    }
done < <(tail -n +2 "$inventory" | cut -f2 | LC_ALL=C sort -u)
if [[ ! -s "$runtime/fonts/AllFonts.js" ]]; then
    printf '%s\n' 'The bundled font index is missing.' >&2
    exit 1
fi

if [[ -n $(find "$runtime" -iname ASC.ttf -print -quit) ]] ||
        grep -qiE 'ASC\.ttf|ASCW3' "$runtime/fonts/AllFonts.js"; then
    printf '%s\n' 'The excluded ASC font is still present in the RPM runtime.' >&2
    exit 1
fi
