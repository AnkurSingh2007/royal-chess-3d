# v0.9.1 Tactical preview evidence

Owner testing build only. No production upload, production signing or physical Android runtime acceptance. The release build remains separate.

- VersionCode 13, versionName 0.9.1-preview, package com.royalstudios.royalchess3d.tacticalpreview. Exact APK size 129,956,697 bytes, SHA-256 `415f4788b8ef5789f29be69a285ceb3d4be8f6c20b5fda0613cdbdaefaf2d741`.
- Same Tactical preview signing certificate SHA-256 `54650f559e0aec480904ee32cc8554feda66c404a16ee6b16d20bda4124790d9`; v2/v3, 16 KiB ZIP alignment, CRC, ARM64 and target API36 verified. Preview template minSdk24; API26+ recommended for Stockfish.
- Exact Stockfish ELF digest retained; all three native libraries' PT_LOAD alignments 16384. The checked AAB is a separate dry run, [see evidence](internal-aab-qa.md).
- In-game privacy notice and offline license panel: verified the APK contains byte-for-byte matching Godot MIT license (1149 bytes), full Godot third-party copyright notices (100339 bytes), Stockfish GPL v3 (35149 bytes), exact source URL in credits, and privacy notice.
- All 18 headless script suites plus scene smoke (19 suites total) passed, including the new license selection at 390x844 and 360x800, privacy restoration, accessible scrolling, modal input interception, 43 chess rules, 600 puzzle solutions and 600 wrong-move guards, 96 targeted figure input checks, archive, replay and saved match/clock workflows. Seven Python release-gate tests passed.
- Enlarged the Settings sheet within portrait safe insets after the v0.9.0 pilot rendered the privacy/license/close controls below a small scrollbar. Headless license regression verifies all three controls fit within the Settings sheet at both portrait sizes.
- This is an update to the existing Tactical installation, not the separate original preview. Retain local saves and do not uninstall Tactical. Exact certificate continuity verified, actual Android update/install still requires device QA.
