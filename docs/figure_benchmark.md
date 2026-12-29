# Royal Chess original-pawn material A/B
29 December 2026 — same Godot 4.8 debug Web QA build, isolated local Chromium
WebGL 2 Compatibility / ANGLE SwiftShader (software renderer), identical
opening position, camera, Board HUD and quality preset. The original and
palette variants differed only in the pawn representation. This comparison
was captured **before** adding the next court decoration pass. It is not an
Android device benchmark.

| Viewport and view | Original draw calls | Palette draw calls | Original / palette rendered primitives |
|---|---:|---:|---:|
| 390×844 Court | 848 | 608 | 107,650 / 107,650 |
| 360×800 Tactical | 880 | 640 | 106,760 / 106,760 |

Median of 12 renderer samples after four warm-up frames. Draw calls from
`RenderingServer.get_rendering_info(RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)`;
primitives from the analogous renderer counter. Opening figure-instance
surfaces: 206 → 126 (six → one per pawn, 16 pawns; all other figures unchanged).
This is 240 fewer actual renderer draw calls in both tested views, a
28.3% Court and 27.3% Tactical reduction in this isolated comparison.
The original and consolidated portraits were visually equivalent: maximum
8-bit channel difference **1** within the compared board crops (mean absolute
channel difference 0.0055 Court and 0.0019 Tactical; clocks excluded).
The imported per-material LOD transitions are merged without dropping the
source index streams, using the same per-surface selection at each threshold.

Software wall-frame medians (milliseconds) were 1,242 → 730 Court and
1,100 → 1,004 Tactical. This software-rendered timing is noisy, is not GPU
time, and is **not a handset FPS or battery-life claim**. Do not infer Android
speed from it. Verify sustained device frame pacing and heat independently.

Reproduce using a debug Web QA export and `tests/web_figure_benchmark.py`.
The debug-only `--pawn-baseline` flag selects the unfused pawn materials,
`--royal-bench` and `--fresh` enable an isolated F8 capture. No game telemetry
or networking is sent. Source triangles, image palette, bounds, UVs,
material values and per-threshold LOD indices are regression-tested by
`tests/test_pawn_palette.gd`. The importer tests ensure future multi-node
static figures use their whole authored hierarchy, surface materials and
transforms rather than dropping crowns or other separately modeled parts.

## Final decorated v0.7 preview
After the material-only A/B, new original mipmapped court embroidery, a
single instanced shallow arch-ribbon mesh, column collars, and slightly warmer
lighting were added. The overhead camera disables the front-only ornament
batches. Repeated tubular trim was rejected in visual review and replaced by
the simpler ribbon. Same renderer and opening position:

| View | Final draw calls | Final rendered primitives |
|---|---:|---:|
| 390×844 Court | 619 | 109,806 |
| 360×800 Tactical | 649 | 108,668 |

Compared with the pre-decoration baseline, the decorated build still makes
229/231 fewer draw calls (27.0% / 26.3%) with approximately 2% more rendered
primitives. The final software wall-frame medians were 1,401/1,316 ms, higher
than the earlier baseline, illustrating why noisy software elapsed time and
draw counts are not proof of mobile FPS. Real device performance is still open.
The actual final Court and Tactical images were visually inspected for
readability, clipping, ornament clarity and floating piece symbols.
