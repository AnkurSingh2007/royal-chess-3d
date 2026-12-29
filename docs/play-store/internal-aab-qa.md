# Internal Android App Bundle dry-run · 29 December 2026

**Verified engineering evidence, not a release candidate for Google Play.** Source checkpoint `3b63fbaef2e8caf03bb7eaeceab5eb45c514c797`, separate temporary QA export configuration, non-debug unsigned AAB. The temporary package `com.royalstudios.royalchess3d.internalqa` is not the permanent production package and must not be uploaded to Play. Existing Tactical APK remains separate.

## Build and dependency resolution

- Godot 4.8 stable matching official export templates archive SHA-256 `b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78`.
- Official Gradle 8.14.5 SHA-256 `6f74b601422d6d6fc4e1f9a1ab6522f642c2fdcbc15ae33ebd30ba3d7198e854`; AGP 8.13.2. A disposable plugin-only Gradle probe isolated the dependency problem: stale local proxy settings caused a connection-refused failure; regenerating the current standard JVM proxy settings immediately before each invocation resolved the official dependencies without disabling TLS.
- Official Android SDK platform 36, Build Tools 36.1.0 and 35.0.0 (required by the template's library module), plus complete Temurin JDK 17.0.21.1+2 restored from checked official archives. Do not use a JRE-only installation for Java compilation.
- Export used Gradle, non-debug, unsigned, ARM64, minSdk 26, targetSdk 36, native library extraction enabled. No production signing, upload, account action or release submission.
- The guarded Android export completed. The temporary AAB was promoted only after its native engine gate passed. Godot reported a shutdown-settings diagnostic after the successful export; the exact artifact independently validated.

## Actual artifact

- AAB size: 107,999,841 bytes
- SHA-256: `9b38524fdc5af604b6d7712e7e783133261170f72c58f92fd61dce87caf390b1`
- Official bundletool 1.18.3 SHA-256 `a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`; `validate` passed.
- Base manifest: versionCode 11, versionName 0.8.0-preview, minSdk 26, targetSdk 36, non-debug, portrait activity, `extractNativeLibs=true`, `allowBackup=false`, zero uses-permission entries including Internet. Bundle configuration reports PAGE_ALIGNMENT_16K.
- Native ZIP CRC, required Stockfish and Godot entries, SHA pin and ELF checks passed; all three AArch64 libraries each have three PT_LOAD segments aligned to 16384 bytes.
- Generated ARM64 API36 split set with bundletool (480 density, English) using a separate ephemeral internal QA signing key. Five APKs extracted: base-master, base-arm64_v8a, base-en, base-xxhdpi and assetPackInstallTime-master. All five signature and `zipalign -c -P 16 4` checks passed, CRCs passed.
- The ARM64 split actually contains `libstockfish.so` SHA-256 `45d54ddacae41a91a7a673fd32623d9873eb76fc3117dda29459edb3b3dd844c` and Godot/libc++ libraries; they are deflated for extraction. APK generation and signature checks are not evidence of actual process execution.
- Actual WebGL on the same source: Court390 and South360 plus Tactical390/360 screenshots inspected. 96 headless figure input checks and four actual touchscreen-driven legal captures passed (both factions and all three cameras). Software WebGL draw medians 408 Court, 343 South; no native FPS claim.

## Outstanding gates

Rebuild the exact final source after legal notices and any further gameplay/art improvements and repeat the full check. Confirm permanent package ID, approved production signing plan, final support/identity and policy, content rating and Data safety. On a physical Android device, install the generated splits and Play-generated candidate, verify extracted executable permissions/linker/SDK access, cold airplane-mode Stockfish 19 actual move and local save/update behavior, touch/gesture/cutouts, battery and frame pacing. The closed-test clock has not started. Do not upload the QA bundle or ephemeral key to Play, Drive or public GitHub as a user release.

## Repeat dry-run against v0.9.1

Rebuilt after the license/Settings changes from the `e12d66f124668f577ebfe4efad4981323116deeb` runtime source. Same private provisional package, non-debug unsigned AAB, versionCode 13, versionName 0.9.1-preview. Exact size 108,031,593 bytes, SHA-256 `0070eda042a84d065975ac9c4a84fa8aa97f20b2891a015e873c20921b125c36`. Native gate and bundletool 1.18.3 validation passed; min26/target36, no permissions, native extraction enabled, no backup, nondebug, 16 KiB bundle alignment. All five offline notice files were present byte-for-byte in the install-time asset pack. The generated ARM64 split set again passed CRC, exact Stockfish and ELF alignment, temporary QA signature and 16 KiB APK ZIP alignment checks. Actual new v0.9.1 Web portrait Settings and license modal opened by touch, screenshots at 390x844 and 360x800 inspected. No Play upload, permanent signing or physical runtime claim.
