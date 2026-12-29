# Original elephant Rooks · v0.10.0 preview

Only the two Indian Royal Court Rook GLBs are revised; other ten imported pieces, board, chess logic and existing saves are unchanged. No supplied private illustrations or third-party artwork used. Source geometry remains editable in `scripts/pieces.gd` and rebuildable with `godot --headless --path . --script tests/export_figures.gd -- rook`.

## Design

The old Rook was a solid square turret above an elephant with a visible segmented trunk. The revised original pair has a continuous curved trunk and tapering tusks, expressive flared ears, two-color saddlecloth with gold trim, a small forehead jewel, and an open-sided gilded pavilion with a curved canopy. Emerald and warm copper accents distinguish the two sides, while the exact traditional Tactical rook glyph and base are preserved.

## Geometry and rendering

| Measure | Before | Revised |
| --- | ---: | ---: |
| Triangles per source Rook | 2708 | 3426 |
| Surfaces per Rook | 6 | 7 |
| Source half-width / pedestal | 0.39 | 0.39 |
| Maximum forward overhang | 0.568 | 0.526 |
| Height | 1.190 | 1.202 |
| Actual Court draw median | 408 | 414 |
| Actual Court primitives median | 70090 | 73022 |
| Actual South draw median | 343 | 349 |
| Actual South primitives median | 55542 | 57078 |

Measured on the same sparse crowded WebGL comparison fixture (390×844 Court and 360×800 South, 12 samples each). This is a modest cost for a substantially clearer Rook silhouette; source overhang decreased. Software wall frame times are confounded by concurrent rendering/QA and are **not** a phone-FPS or heat measurement. Raw metrics are in [rook_art_qa_raw.json](rook_art_qa_raw.json). The isolated Blender lineup renders actual old/new imported GLBs, not a gameplay screenshot; final Court, South and Tactical screenshots came from the actual browser build.

Both final Rook geometries match across factions, triangle budgets and correct outward normals verified, and top roof normals face outward. Final SHA-256:
- Ivory `7270a8bc806933091edb9d24c785feb90ebfec5a4cf260eb93fbb7ebc5110daa`
- Bronze `077f0cdfa1da3ca05ab96ee3b6e53a21ee11d4af9474e7f52898277165203ad4`

## Acceptance

All 18 headless script suites plus smoke (19), including 43 chess rules, 600 puzzle solutions and 600 wrong-move guards, 96 targeted body/marker/capture/glyph input checks and full imported scene bounds, passed. Seven native release-gate unit tests and the new Rook geometry test passed. Physical browser touches produced legal King/Rook captures for both sides across Court, South and Tactical modes, at 390×844 and 360×800; actual final portrait screenshots inspected. Real Android installation, offline native engine execution, latency, sustained thermal and frame pacing still unverified.

Owner preview APK vCode14 / 0.10.0-preview, same Tactical package and signing certificate (SHA-256 `54650f559e0aec480904ee32cc8554feda66c404a16ee6b16d20bda4124790d9`). Size 130,001,753 bytes, SHA-256 `4158af3c3c43ddad0cec01c1f013ae09b96162d50c37c4ab1a001a704969bc66`. ARM64, target SDK36, v2/v3, ZIP CRC/16KiB alignment, exact Stockfish native gate verified; both imported Rook scene bytes differ from v0.9.1. No production Play submission or public APK publication implied.
