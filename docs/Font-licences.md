# Bundled fonts

The build copies only the font files recorded in the [font inventory](../packaging/bundled-fonts.tsv).
Each entry names the licence text shipped in the RPM. The font files retain
their original names, embedded copyright notices and licence metadata.
The engine generates its font index from this collection.

| Input | Exact source and licence |
| --- | --- |
| Selected Euro-Office fonts | [Pinned core-fonts tree](https://github.com/Euro-Office/core-fonts/tree/038caeb8d884ad0ef9805afee1074b41f0f630ca). Each selected family ships its licence from that revision. |
| Caladea from the pinned core-fonts tree | The selected TrueType files name Apache 2.0 in their embedded licence fields. The RPM includes the [Apache 2.0 text and Huerta Tipográfica credit](../packaging/font-notices/Caladea-Apache-2.0.txt) for those files. |
| Liberation Serif, Sans and Mono | [Liberation 2.1.5 source and binary release](https://github.com/liberationfonts/liberation-fonts/releases/tag/2.1.5). The SHA-256-pinned TrueType archive supplies its SIL Open Font License 1.1 and authors list. |
| Noto Sans Khmer and Noto Serif Tibetan | [Pinned Noto source and OFL 1.1](https://github.com/notofonts/noto-fonts/tree/ffebf8c1ee449e544955a7e813c54f9b73848eac). Folio uses the regular hinted TrueType files and keeps the upstream licence. |
| Noto Sans CJK JP | [Pinned Noto CJK Sans 2.004 release revision and OFL 1.1](https://github.com/notofonts/noto-cjk/tree/523d033d6cb47f4a80c58a35753646f5c3608a78). Folio uses the Japanese regular OpenType file. |

The bundled selection excludes older families whose licence or corresponding
source could not be matched to the distributed font files. Documents that
refer to removed families, including Liberation Sans Narrow, may use a font
substitute and lay out differently.

To change the selection, review each font revision and licence, update its
entry in the inventory, and keep its provenance here. The RPM build checks
the installed font files against the inventory and checks every listed
licence is present.
