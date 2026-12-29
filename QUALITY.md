# Royal Chess quality roadmap

The goal is a distinctive, reliable mobile chess game: a richly rendered royal
court with the clarity of a conventional tactical board. Iteration is driven
by observed defects and measured improvements, not version numbers.

| Milestone | Acceptance |
|---|---|
| Home and match foundation | Explicit starts, honest Continue, pause/restart and save migration, persistent settings, readable portrait navigation |
| Match experience | Clear active player and clock, legal/last/check indicators, fast touch targets, camera and symbol preferences, accessibility and motion controls |
| Match library and learning | Reliable local match archive, PGN, replay, post-game analysis backed by actual engine data, puzzle progression and rules/onboarding |
| Court art and performance | Original expressive pieces, cohesive materials and lighting, separate visual presets, measured loading/frame times and texture/geometry budgets |
| Handset release | Exact APK signer and package, offline engine handshake, cold launch, resume and force-stop, real cutout/gesture navigation, two-player/AI/puzzle flows |

## Every candidate
- Test all rule, AI, puzzle, input, workflow, portrait, symbol, HUD, save-state, outcome, read-only replay, archive and History UI suites, and add a targeted regression test for new behavior.
- Verify wins and draws by replay/clock/claim, save migration, unknown historical outcomes, undo/redo and puzzle restoration before showing a result screen. Review must keep the exact saved bytes, live history, result and clocks intact across rewind, forward, Home and cold load. Archived review must use the selected game's own roles, result, clocks and legal position; different matches with identical moves remain separate, redo archives after final clock restoration, and capacity/corruption must never remove earlier records. PGN must regenerate SAN from validated legal moves, match Result and termination token, and preserve unknown dates/results. Verify a full, malformed, or unwritable archive keeps earlier bytes, shows separate active-save failures, preserves current result export, and requires explicit replacement/takeback confirmation. Clipboard support varies; keep a selectable PGN fallback.
- Inspect an actual rendered portrait at 390×844 and 360×800; test a real touch path and regard desktop/WebGL software rendering as separate from Android.
- Evaluate readability, layout, draw calls/frame timing, save safety and offline behavior. Static court batching must preserve every geometry instance. Static figure import must preserve hierarchy transforms, visible geometry, per-surface materials, bounds, mirrored normals/winding and LOD streams; reject unsupported data without a partial figure. Palette optimization requires same-scene visible comparison and actual renderer counts, preserve each imported LOD and faction color, and never equate fewer draw calls with phone FPS. Grade richer characters at actual portrait play size with adjacent friendly pieces, enemy capture, legal marker priority, and above-head badge taps in all camera views. Measure actual handset performance independently. Fix critical defects and re-run the tests before calling it a release.
- Android builds: preserve the Tactical package ID and signing certificate, increment version code, verify manifest/ABI/signature/CRC/alignment, and link exact source and unchanged Stockfish corresponding source.
- Keep public releases free of supplied private artwork, debug keys, proprietary assets and secrets. No claim of device FPS or engine availability without handset evidence.

Physical-device testing remains an open gate; this document is a quality
plan, not evidence that all milestones are done.

## Google Play launch gate
The owner has prioritized a full Play Store release. Maintain the
[release preparation kit](docs/play-store/README.md): verified non-debug AAB,
actual Android testing, exact engine licensing and artifact audit, production
identity/signing, approved privacy and Data safety, accurate store assets,
rating/audience, accessibility and rollout approval. The preview's in-app
privacy notice is readable offline; replace the placeholders with an approved
public policy and support contact before store submission. Do not represent
a debug APK, draft policy or WebGL render as a finished Play release.
