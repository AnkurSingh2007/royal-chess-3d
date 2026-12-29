# King character pass and oblique-camera input QA
29 December 2026 — original art and actual Godot portrait view. Art cues were
a broad royal coat, jeweled turban/plume and contrasting sash. Museum
references for original design cues (no museum images or meshes used in the
app): The Met's Portrait of Maharaja Bhim Kanwar and Man's Robe (Jama) with
Poppies. No claim of exact historical replication or final photoreal quality.

## King pair
The new models use broad asymmetric faction-colored cloth sashes, gold border
and clasp, a softly flared robe and sculpted feather silhouette instead of
tiny decorative bead rows. All other ten original GLB assets are unchanged.
Both share the same authored +Z facing and the same ±0.39 board base footprint;
height changes from 1.533 to 1.514 world units, while the above-head badge
remains anchored above the complete mesh. Per King, source triangles decrease
from 5,886 to 5,392; material surfaces increase from 8 to 9. The extra
contrast-accent surface is intentional.

In an identical crowded comparison fixture and WebGL build, only the old/new
King GLB bytes differed:

| View | Old / new renderer draw calls | Old / new rendered primitives |
|---|---:|---:|
| Court 390×844 | 393 / 399 | 70,002 / 70,090 |
| South 360×800 | 393 / 399 | 69,466 / 69,554 |

Draw counts and primitives are medians of 12 actual Godot renderer samples;
the sparse fixture has 58 → 60 figure-instance surfaces. Device FPS is not
inferred from these counts or software wall timing. The change was inspected
beside adjacent King, Queen, Bishop and other friendly/enemy characters at
actual portrait play size, with Tactical glyphs separately checked.

## Interaction
The previous fixed 0.53-body anchor plus early direct friendly-base priority
returned the adjacent bishop for all 16 sampled King/Rook body taps in a
crowded fixture across both oblique cameras and both portrait sizes. The
revised input scores each eligible piece's base and two capped projected
body anchors derived from its actual full-mesh bounds. Exact selected legal
board-plane destinations still win; Tactical selects the exact board square.
A distant plume or trunk must not acquire an unlimited tap area. In an
ambiguous oblique view, the highlighted legal square remains the explicit
destination.

The dedicated `test_figure_input.gd` executes 96 body/adjacent-friendly-base,
legal-marker priority, legal body-capture and Tactical glyph assertions for
both factions, Court/South/Tactical, 390×844 and 360×800. It uses actual
InputEventScreenTouch in the game, not a mock. The debug Web art QA uses
physical browser touchscreen taps translated from the projected points on
an isolated local test fixture, and verifies the actual committed moves.

## South view
The previous actual South portrait revealed a foreground palace arch
obstructing the board and bronze figures. The rear colonnade and banners
now form a separate static visibility region; hidden only when the South
camera is selected. The side balustrade, board, pieces and other gameplay
geometry remain visible. The gold front decorations retain their Tactical
visibility rule. Static primitive count is unchanged (336), grouped into
36 render batches instead of 33 because the region must be independently
controllable. This intentionally trades a few Court draw calls for a
playable, unobstructed South view; physical Android testing remains open.

Final corrected South fixture measured 343 draw calls and 55,542 rendered
primitives; corrected Court measured 408 and 70,090. The measured comparison
before the visibility fix above isolates only the King asset changes; final
metrics also include the independent rear-region grouping. These renderer
counts are evidence of submitted work, not measured phone performance.

Final corrected actual portrait QA exited successfully: inspected Court
390×844, South 360×800 and Tactical both sizes. Real physical browser
touches committed e4–f4 (Ivory King, Court 390), e4–f4 (Ivory Rook,
South 360), e5–f5 (Bronze King, Tactical 360), and e5–f5 (Bronze Rook,
South 390) from the isolated legal fixtures. All 17 automated headless
suites passed. Raw measurements sit beside this document; visual and
performance outputs are scoped to software WebGL, not phone FPS.
