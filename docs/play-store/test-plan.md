# Acceptance test matrix

| Area | Required scenarios |
|---|---|
| Rules | Castling through check, pins, en passant, promotions, checkmate/stalemate, repetition/draw claims, clock timeout |
| AI | Offline cold launch; native UCI handshake and legal AI move labeled Stockfish 19 (not fallback) on bundletool- and Play-generated installs; difficulty, interrupt/reset, truthful fallback label |
| Persistence | Cold resume, force-stop, migration, corrupt/full storage, separate archive/review, PGN integrity |
| UX | Portrait 360/390 and tall cutout phones, gesture navigation, text size, readable active turn, no overlaps, real piece taps and legal marker priority, floating symbols, settings, reduced motion, optional vibration, capture feedback and rapid taps |
| Puzzles | Correct/incorrect move, restoration, progress and repeat play |
| Performance | Cold/warm start, frame pacing and memory in court and overhead, long match, low-end/midrange ARM64 and current Android, thermal/battery |
| Privacy | Menu notice, readable scroll, block underlying game taps, only reviewed local VIBRATE permission (when enabled), no network, clear storage and clipboard control |
| Android | Non-debug AAB, official bundle validation, Play-generated APK, verify signer, ABI, target SDK, 16 KB page size, native engine bytes and offline play |
| Store | Accurate screenshots from exact candidate, approved graphics/copy/policy, rating/audience and Data safety reconciliation |

Headless and software WebGL evidence is useful but does not replace physical-device and Play testing. Record build hash, device, OS, steps, actual result and screenshot/log for defects.
