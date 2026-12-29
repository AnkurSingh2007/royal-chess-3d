# Phase 1 — Royal Chess cinematic play · v0.12.0 preview

Original, local-only game feel polish. For approved future phases see [feature roadmap](../design/feature-roadmap.md). No account, cloud, advertising or network service has been enabled.

- Smooth bounded movement along an eased path; knights have a distinct higher arch. Legal position commits immediately, rapid next touch settles an unfinished move before hit-testing, and reduced motion snaps pieces to their intended squares. Castling and en passant reconcile correct piece identities.
- Captures briefly shrink the removed figurine, then show a contrasting gold impact ring and six light geometric sparks on balanced/high settings. Battery mode uses only the paired ring. No persistent particle system, additional dynamic light or shadow-casting FX. One transient group, cleared on position changes, review/home, reduced motion and app suspension.
- Optional low-duration vibration for legal moves/captures/checks/results, off toggle in Display, no haptic on redo. Android VIBRATE is the only added normal permission; no network permission. Privacy notice and Data safety/test worksheet revised. Physical vibration and real frame pacing still need verification.
- Hint now preserves the recommended promotion piece after source selection and in the explicit promotion chooser; does not choose automatically. Settings relayout after wrapped tab content settles, keeping Done inside the viewport.

## Evidence
21 headless script suites plus scene smoke, 43 rule cases, 600 puzzles, 96 figure taps, seven Android guard tests and Rook geometry passed. Targeted final FX tests validate motion path, duration, preference persistence, bounded transient groups, cleanup, pawn capture and en passant, explicit underpromotion. Mobile UI tests include Display tab/Done bounds at four portrait extents. Debug-only Web fixture pauses the real capture at a single mid-animation frame when explicitly requested alongside fresh mode; it does not affect normal play. Actual WebGL touch flow executes e2e4, d7d5, e4d5 capture, then a legal knight move and Display menu. Device acceptance and native performance are distinct from software rendering.

Exact signed APK versionCode 17, package unchanged com.royalstudios.royalchess3d.tacticalpreview; 130044354 bytes SHA-256 a96a70d38cc8383b2d882f2d1021e516a669856935dd8f04d24e018bff6020b8; signer certificate SHA-256 54650f559e0aec480904ee32cc8554feda66c404a16ee6b16d20bda4124790d9. ARM64, min24/target36, v2/v3 signature, CRC, 16 KiB ZIP/ELF native gate and only android.permission.VIBRATE verified. Install over the existing Tactical preview without uninstalling.

Internal QA AAB is provisional, unsigned, non-debug and not production uploadable. Final production package, signing, Play submission, user device Stockfish 19 offline move and store legal/policy/test gates remain open.
