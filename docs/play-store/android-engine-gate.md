# Android native-engine release gate

The ARM64 Stockfish executable is deliberately absent from public source. Restore it only from the reviewed matching preview or reproduce it from the exact [corresponding source](licenses.md). A previous editor export could silently omit the executable, yielding a working game using its fallback instead. A successful export alone does not indicate the preferred engine is included or runs on Android.

## Invocation

Use the verified source checkout, a reviewed native executable at `native/android/arm64-v8a/libstockfish.so`, official Godot 4.8 and the actual authorized non-debug Android App Bundle preset (not yet configured for production). Keep signing material outside the repository. Do not store private keys or pass passwords on the command line.

```sh
python3 tools/android_release_gate.py preflight
# Import the project and configure the non-debug AAB preset with the approved identity.
python3 tools/android_release_gate.py export --preset "YOUR_LOCAL_AAB_PRESET" --output /absolute/path/RoyalChess-candidate.aab
python3 tools/android_release_gate.py verify /absolute/path/RoyalChess-candidate.aab
```

The wrapper stops before Godot if the reviewed executable is missing or wrong. It uses a temporary output and only promotes a bundle that passes the native archive gate, refusing to replace an existing output. The editor export hook independently checks the pinned SHA-256. A raw editor export error alone is not a guaranteed cancellation: **always use the wrapper or gate the exact candidate before any handoff**.

For the current engine the expected SHA-256 is `45d54ddacae41a91a7a673fd32623d9873eb76fc3117dda29459edb3b3dd844c`. A deliberate rebuild requires independent source/digest review and coordinated update of both pins, not disabling the gate. The audit checks ZIP CRC/duplicate names, required Stockfish and Godot ARM64 entries, exact Stockfish bytes, native ELF64 AArch64 type, 16 KiB-compatible PT_LOAD alignment, executable entry point and Android linker. No other ABI or native feature module is currently allowed. It does **not** certify the bundle manifest, APK ZIP alignment, app or bundle signature, Java/Gradle dependencies, runtime linker/permissions, or actual device execution.

## Remaining actual-artifact checks

1. Use official [bundletool](https://developer.android.com/tools/bundletool) to validate the actual AAB and inspect the generated ARM64 split(s), exact engine digest, manifest/minSdk, extraction configuration, signing and page-alignment requirements. For a generated split set inspect the individual engine-containing and Godot-containing splits; the monolithic APK verifier expects both entries in one APK.
2. Verify the signed release output has no debug permissions, unnecessary permissions, private art/secrets, or unrelated files; check exact dependency notices/source archive.
3. On real Android, SDK detection uses `android.os.Build$VERSION.SDK_INT` (API 26 minimum for this engine), via Godot's [documented JNI wrapper](https://docs.godotengine.org/en/4.8/tutorials/platform/android/javaclasswrapper_and_androidruntimeplugin.html#example-accessing-inner-classes), rather than parsing Android's marketing version. Cold launch an install from the bundle in airplane mode; play a real legal AI move and check the game's actual "Stockfish 19" result label, not just "awaiting handshake" or "Local alpha-beta". Repeat for the Play-generated APK. Explicitly verify app native directory/extraction, process execution, and foreground/background behavior.
4. Follow the official [16 KB page size guidance](https://developer.android.com/guide/practices/page-sizes) and verify actual devices. Alignment of ELF segments alone is insufficient.
5. Capture actual Android store screenshots after the final UI/gameplay acceptance. Do not treat original art mockups or headless results as gameplay screenshots.

## Evidence — 29 December 2026

Reviewed existing owner v0.8 Tactical APK SHA-256 `57f28f258c6f5adc17fa74718bdcc101ef2c7a7c01fb3aa4cc664a726f4e2db5`. The extracted Stockfish digest matched the pin; APK CRC and all three native ARM64 libraries (Godot, libc++ and Stockfish) passed the native gate, each with three 16384-byte PT_LOAD alignments. This evidence concerns the existing APK; it is not a new release build or runtime execution test. Seven Python unit tests cover archive layouts and rejection of missing/modified engine, wrong architecture/alignment/linker, unexpected ABI/module, and failure to promote incomplete exports. A separate headless SDK-boundary test covers API 25/26, higher APIs and unavailable non-Android JNI. Actual JNI access and process execution remain handset acceptance gates.
