# Mobile UI engineering candidate v0.11.0 · 29 December 2026

This is the owner-testing Tactical APK, not the production Play Store app. Free, ad-free and offline. The app preserves its original Indian royal-court identity and the previous preview signer.

## Improvements
- Compact match header and player cards, four quick-access controls. Secondary actions moved into the full-screen Match menu. More board area lies outside HUD hit-blocking rectangles.
- Original gold icon artwork and rounded buttons, larger readable typography, Match / Display / Help tabs. Scrollable body with pinned Done button.
- In-canvas Help and Position Analysis custom modals replace the native platform dialogs. New-match/discard confirmations use the same system. Modal input is isolated; the match clock continues with the menu open.
- Includes both revised ivory and bronze elephant Rooks from v0.10.0.
- Android engine probe checks API via JNI with a fixed public property fallback, then package-manager native directory or this process's mapped Godot library. Distinguishes unknown SDK, missing native engine, process exit, UCI stages and invalid move using sanitized categories. No raw stderr or installation paths displayed. Actual device Stockfish success is still unverified.

## QA and artifacts
- 19 Godot headless test scripts (desktop Stockfish integration excluded because the desktop binary was not installed), scene smoke, 43 chess rules, 600 puzzle solution/wrong-move checks, 96 crowded figure input checks, 7 Python artifact-gate tests, Rook geometry checks. Added four portrait-size mobile UI layout/modal isolation checks and clock timeout while Settings is open.
- Actual WebGL prototype on the runtime UI before final small clock-copy and engine diagnostic changes: 390×844 and 360×800; physical touches opened Match/Display/Help, custom Help and Position Analysis. Captures visually inspected. Android native frame rate, device gestures, clock notification behavior and Stockfish legal move remain handset acceptance gates.
- APK code 15, package com.royalstudios.royalchess3d.tacticalpreview, size 130031750 bytes, SHA-256 e85697eda1aa2b79215e5e7c4cac401a7365b9a96315c34da2674e9ebe2e8d2b. v2/v3 signature and 16 KiB ZIP/ELF alignment, native engine integrity and zero permissions verified.
- APK signer SHA-256 54650f559e0aec480904ee32cc8554feda66c404a16ee6b16d20bda4124790d9 (certificate fingerprint, not private key). Install over compatible v0.9.1, do not uninstall.
- Provisional internal non-debug unsigned AAB: com.royalstudios.royalchess3d.internalqa versionCode 15, minSdk26 target36, extracted libraries, no backup or permissions, 108106410 bytes. SHA-256 4cd64a8d89780b3b01f44b700c5a12ed49492439a73148b9f47f9d0614348060. Native gate, CRC and bundletool validation passed. Internal only, not a valid production upload.

No production release, fees, legal declarations or Play submission. Verify a cold airplane-mode legal move labeled Stockfish 19 on the physical device, real layout/touch and long-session performance before Play readiness.
