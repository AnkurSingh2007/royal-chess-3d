# Royal Chess 3D — preview 0.10.0
Royal Chess 3D is a local-only Android chess project inspired by the supplied Indian Royal Court visual references. This is a playable engineering preview, not the final professional art or commercial release.

## What's new in 0.10.0
- Original elephant Rook pair redesigned with continuous curled trunk, flared ears, jeweled forehead, embroidered saddlecloth, and open-sided arched howdah. Both factions share identical geometry and preserve the existing base and Tactical glyph. Actual Court/South/Tactical screenshots and physical browser touch/capture checks passed. See [Rook art and touch QA](docs/rook_art_and_touch_qa.md).
- All 19 headless suites including smoke, seven release-gate tests and new Rook geometry checks passed. Same Tactical versionCode 14, signed ARM64 preview; native digest unchanged, package/signature verified. Physical Android runtime and production launch remain pending.

## What's new in 0.9.1
- Enlarged the portrait Settings sheet within safe insets to make Privacy, Licenses and Close readily visible; follows focus if scrolling is necessary.

## What's new in 0.9.0
- In-game offline privacy notice, readable scrollable open-source credits, complete Godot MIT and third-party copyright text, Stockfish GPLv3 and exact corresponding-source archive URL. Privacy notice and license selection remain separate and board input cannot pass through.
- The Android engine packaging guard requires the reviewed Stockfish digest, checks native alignment and correct Android API level. The separate non-debug internal QA AAB from the preceding source checkpoint passed bundletool, manifest, ARM64 split and native checks. [Evidence](docs/play-store/internal-aab-qa.md). This is not production signing, submission or Android runtime verification.
- [Tactical preview validation](docs/play-store/preview-v09.md): 19 headless suites including scene smoke, seven release-gate tests, unchanged preview signing identity and exact in-app notices verified.
- Google Play launch kit and closed-testing plan prepared. Intended first release is free, ad-free and offline. Production policy, package/signing decisions, real Android tests and closed-test acceptance remain open.

## What's new in 0.8.0
- Crowded oblique-camera piece taps now use capped, complete-mesh-derived body anchors and the base. A reproduced King/Rook torso tap selected the adjacent bishop in the old implementation. Preserves exact legal destination priority and Tactical square ownership. New regression covers both factions, Court/South/Tactical, neighbor bases and legal capture, at both portrait sizes.
- First richer original King pair: broad asymmetric colored sash and woven-looking gold trim, tailored flared robe, bold jeweled turban and feather profile instead of miniature bead rows. Both Kings preserve their base footprint and existing badge identities; each model reduces original source triangles from 5,886 to 5,392 while allowing one extra color material. Original/new actual Court portrait comparison passed; the models remain stylized. All other ten GLBs are unchanged.

- South camera no longer places the rear palace arch and banners in front of the playing area. The rear court is a separate visibility region; board, pieces and side railings remain visible. Actual South view showed the repaired clear board.
- All 17 headless suites passed. Actual WebGL portrait comparison and 390×844 / 360×800 physical browser touch capture tests passed in Court, South and Tactical for both sides. [Art and input QA details](docs/king_art_and_touch_qa.md). vCode 11, same Tactical package and signer, ARM64 portrait, identical offline engine. Android phone install/heat/FPS remain untested; v0.8 APK is an owner preview, not a public GitHub APK.

## What's new in 0.7.0
- Complete static figure import preserves all visible nested meshes, transforms, material overrides, bounds and imported LODs; unsupported animation/skinning paths retain the existing procedural fallback. Floating tactical icons use the top of the complete figure.
- Same-scene actual WebGL portrait A/B of the original pawns verifies a six-to-one palette material consolidation, preserving geometry and imported LODs. Measured draw calls fell by 240 in each tested view; no phone FPS claim. See [benchmark details](docs/figure_benchmark.md).
- Original embroidered jade court panels, shallow instanced arch inlays and carved column bands add visual detail while keeping the renderer draw budget lower. Decoration fronts are disabled in Tactical view. Final measured WebGL draw calls 619 Court / 649 Tactical versus original 848 / 880 (about 27% fewer). The comparison is not a measured phone FPS gain.
- All 16 headless suites passed, including exact pawn LOD/material checks and transformed multi-mesh crown/badge bounds. Final actual 390×844 Court and 360×800 Tactical render inspection and touch e2–e4 confirmed; the same signed Tactical package, versionCode 10, ARM64, portrait and unchanged offline engine. Physical Android install and sustained performance remain open; the v0.7.0 APK is an owner preview, not a public GitHub APK.

## What's new in 0.6.0
- Completed matches now archive from a settled terminal state in an atomic, bounded local store (200 records / 4 MiB). New match IDs are independent of move lists; v4 saves carry stable identity, start date, mode and completed revision. Eligible legacy saves use retry-safe import identity, leaving the original bytes untouched until an ordinary active save. Unknown legacy dates/roles stay unknown.
- Take back after a completed result starts a new revision; the prior completion stays immutable. Redo archives only after recorded clocks are restored. A selected review uses its own validated move history, result, final clocks, and mode even when the live save is a different game. The PGN generator now regenerates SAN from legal moves with matching header/movetext result markers, actual time control, unknown date/result markers, and standard line wrapping ([PGN specification](https://www.saremba.de/chessgml/standards/pgn/pgn-complete.htm)). Home now includes a latest-recorded-first History list with honest mode/date/result metadata, independent Review, and a PGN text/copy dialog. The current result also has export even if history cannot be written. The app distinguishes active-save and archive failures, preserves previous archive bytes, and requires deliberate confirmation before replacing or taking back an unarchived result. Export remains readable/selectable if the platform clipboard is unavailable. A clock expiring during a normal replacement confirmation triggers the explicit recovery confirmation.

- Validation: all 14 headless suites passed (43 rule checks, 600 complete puzzle solutions and 600 wrong-move guards, input, replay, storage failure recovery, and the remaining workflows). Actual WebGL portrait touch testing at 390×844 and 360×800 exercised a local checkmate, result, rewind, Home, History and PGN preview. The signed ARM64 preview uses versionCode 9, the same Tactical package/certificate, and the same Stockfish ELF. Physical Android installation, clipboard behavior and sustained frame pacing still require handset testing. The v0.6.0 APK is an owner preview; the older v0.3.1 APK remains the confirmed public release.

## What's new in 0.5.0
- Board-first portrait HUD puts the Bronze opponent above and Ivory player below, with accurate identities, explicit turn/final-clock tags, capture counts, last-move rings and a larger checked-king marker. The former unlabeled heuristic EVAL bar is removed; Analysis still reports the actual selected engine and evaluation.
- Result card distinguishes wins, draws and unavailable historic outcomes; Review, Rematch, Take back and Home are separate actions. Promotion shows the original piece icon and full name, colored for the moving side. Tactical symbols have different rim shapes as well as colors.
- Light-only directional lighting removes the previous sky streak in the WebGL court view. Repeated static court meshes are grouped by matching geometry/material (319 original primitive nodes to 30 render nodes, while retaining every original geometry instance), and the reduced-motion preference snaps instead of tweening pieces and camera. This is a reduction in static render submissions, not a handset FPS measurement.
- Versioned match outcomes now retain checkmate winners, time wins, time draws and claimed draws across reload, using stable Ivory/Bronze side IDs and validated board/clock state. Ambiguous historical clocks never invent a winner. The pinned v0.4.0 release branch remains unchanged.
- Home's View last match now opens read-only replay on the final position, with First/Back/Next/Last, last-move markers, camera switching and final clocks. Replay does not run the AI, let users move pieces, or rewrite the match. Live casual takebacks remain separate. Full match archive was not included in v0.5.0.

## What's new in 0.4.0
- A new portrait home screen with Play AI, Two players, Puzzles, Settings and an honest Continue/View last match action. Starting a new match explicitly confirms replacement of an existing match.
- The clock waits on Home and in background, uses monotonic foreground elapsed time rather than render-frame delta, and discards stale engine results when leaving play. Existing played v1 saves migrate; empty automatic saves are not misrepresented as started matches.
- Graphics quality persists independently of the match and the loading overlay no longer holds the ready game for an extra second. Android safe-area handling uses the actual visible window intersection; real cutout and gesture navigation testing is still required.
- Same Tactical preview Android package; signed with the corresponding preview key when building official artifacts. The earlier original package stays separate.
- See [QUALITY.md](QUALITY.md) for the iterative acceptance plan.

## What's new in 0.3.2
- In Tactical (top) view, every figure carries a glowing camera-facing chess silhouette above its own head. Ivory uses warm gold, Bronze uses cool blue; the six distinct silhouettes are visible on either color of square.
- Symbols move with the piece, match promotions, and disappear with captures. They're hidden in Court and South views to keep the 3D scene clean. The glow is baked into small textures, with no extra lights or bloom.
- This is a separately signed preview APK with a distinct package ID (`com.royalstudios.royalchess3d.tacticalpreview`). It installs alongside the original 0.3.1 package rather than replacing it or overwriting its saved matches.

## What's new in 0.3.1
- Locked mobile portrait orientation with a responsive top clock/evaluation HUD, large two-row action dock and scrollable settings on tall screens.
- Original game icon on the boot and loading screens. User-supplied illustrations are excluded from this public preview.
- Original procedural albedo, normal and roughness maps for jade/ivory marble and sandstone, sky reflections, AgX tone mapping, contact shadows, tuned warm/cool lights and 2× MSAA.
- Batched floor and board geometry, incremental piece movement with 240 ms easing, 450 ms camera transitions, and Battery Saver/Balanced/High shadow settings. Native phone FPS and actual Android runtime still require device testing; no unsupported SSR/SSAO or baked GI claimed.

## Play
- On Android (ARM64, recommended API 26+), install the public signed debug preview APK; no network, account, or server is needed.
- Tap a piece and highlighted legal square. Undo/redo, Hint, Analysis, Court/Tactical/South camera button, Draw, Settings. In Settings choose two-player or local AI, time control, and offline puzzles.
- Desktop: H hint, A analysis, U undo, R redo, C camera, P puzzle mode, Escape close panels. Completed-match Review: Left/Right step, Home/End first/last, C camera, Escape return to Home.
- The APK bundles a separately compiled Stockfish 19 ARM64 engine, but actual Android launch and execution require physical-device verification. On unsuccessful handshake the app explicitly labels the local alpha-beta AI fallback. No claim of measured Elo or native Android runtime success.

## Tech and scope
Godot 4.8 stable (Compatibility renderer) / GDScript, actual 12 GLB meshes, six Indian court figurine types in two side colors; no raw reference images in package. Current stylized models are not the final photoreal sculpt. The other four cultural rosters, comprehensive animation/LOD, advanced post-game engine analysis, audio/haptics, performance benchmarking on multiple devices, production signing/AAB and Play submission are open. The original specification describes Unity URP; the Godot implementation is a portable working preview and the GLBs are usable in a later Unity editor art pipeline.

## Rebuild
1. Install Godot 4.8 stable and matching export templates, Android SDK platform-tools, build-tools 36.1.0, platform android-36, command-line-tools/latest and Java (the preview used Java 21). Set editor paths; do not put personal signing keys in source.
2. Build the separate Stockfish 19 engine from the accompanying `RoyalChess3D-Stockfish19-corresponding-source.zip` with the provided script (NDK r29; Android API26; 16 KiB alignment). Copy resulting ELF as `native/android/arm64-v8a/libstockfish.so`. The binary is deliberately omitted from the game source archive; the APK contains it.
3. Run Godot import. Export Android Preview with a local debug keystore, or run the included source tests. Prebuilt Godot APK declares platform minSdk24; the Stockfish binary is API26 and the preview recommends Android 8+ ARM64. Full production AAB/Gradle and minSDK configuration separate. Production exports must use the [Android native engine gate](docs/play-store/android-engine-gate.md).
4. For desktop Stockfish tests, place an official verified Stockfish 19 executable beside the app as `stockfish19` on Linux or `stockfish19.exe` on Windows. No bundled desktop engine in this source archive.

## Tests
```
godot --headless --editor --path . --import --quit
godot --headless --path . --script res://tests/test_chess.gd
godot --headless --path . --script res://tests/test_ai.gd
godot --headless --path . --script res://tests/test_puzzles.gd
godot --headless --path . --script res://tests/test_workflows.gd -- --fresh
godot --headless --path . --script res://tests/test_input.gd -- --fresh
godot --headless --path . --script res://tests/test_portrait.gd -- --fresh
godot --headless --path . --script res://tests/test_symbols.gd -- --fresh
godot --headless --path . --script res://tests/test_hud.gd -- --fresh
godot --headless --path . --script res://tests/test_figure_mesh.gd -- --fresh
godot --headless --path . --script res://tests/test_figure_input.gd -- --fresh
godot --headless --path . --script res://tests/test_pawn_palette.gd -- --fresh
# Use isolated user data for the save migration test.
XDG_DATA_HOME="$(mktemp -d /tmp/royal-home-test-data.XXXXXX)" godot --headless --path . --script res://tests/test_home.gd -- --isolated-home-test
XDG_DATA_HOME="$(mktemp -d /tmp/royal-outcome-test-data.XXXXXX)" godot --headless --path . --script res://tests/test_outcomes.gd -- --isolated-outcome-test
XDG_DATA_HOME="$(mktemp -d /tmp/royal-review-test-data.XXXXXX)" godot --headless --path . --script res://tests/test_review.gd -- --isolated-review-test
XDG_DATA_HOME="$(mktemp -d /tmp/royal-archive-test-data.XXXXXX)" godot --headless --path . --script res://tests/test_archive.gd -- --isolated-archive-test
XDG_DATA_HOME="$(mktemp -d /tmp/royal-history-test-data.XXXXXX)" godot --headless --path . --script res://tests/test_history_ui.gd -- --isolated-history-test
godot --headless --path . -- --smoke
godot --headless --path . --script res://tests/test_android_sdk.gd
godot --headless --path . --script res://tests/test_license_ui.gd -- --fresh
python3 -B tests/test_android_release_gate.py
python3 -B tests/test_rook_geometry.py
godot --headless --path . --script res://tests/test_stockfish.gd -- /absolute/path/to/verified/stockfish19
```
The GLBs can be regenerated by `tests/export_figures.gd`; current assets are imported in the game. Independent open-source Lichess data selection is documented in assets/puzzles.json and the puzzle replay suite.

## Credits
Stockfish 19 by Stockfish developers, GPLv3 or later, separately executed via UCI. Exact corresponding source, NNUE, license and compiler recipe provided in accompanying ZIP. Godot Engine under MIT. The 600 puzzles derive from the Lichess open database, CC0 1.0 (https://database.lichess.org/). No live Lichess service or data transmission. Character artwork is original procedural stylized geometry inspired by owner-provided concept sheets.
