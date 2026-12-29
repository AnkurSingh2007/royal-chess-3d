# Release checklist

## Product gate
- [ ] Complete original piece silhouettes and faction readability in court, overhead and low cameras. Validate crowded ranks and captures; retain clear floating symbols.
- [ ] Polish portrait onboarding, settings, game transitions, puzzles, history, accessibility and no-motion mode. Inspect actual handset screenshots.
- [ ] Pass rule/AI/save/archive/puzzle/clock/input/regression suites. Test offline native engine handshake, app background/restore, force-stop, low memory, sound, thermal/battery and actual frame times.
- [ ] Review asset provenance; verify no user-supplied private artwork or unlicensed third-party material is shipped.
- [ ] Check production privacy notice, accessible policy link, credits, exact corresponding Stockfish source, and any runtime notices.

## Android distribution gate
- [ ] Choose permanent package ID, publisher name, contact, version and signing plan; never upload the preview/debug package or signing key as production.
- [x] Separate non-debug internal QA AAB built and verified with target API 36, 64-bit ARM, 16 KiB ELF alignment, bundletool and five generated APK split checks. [Evidence](internal-aab-qa.md).
- [ ] Rebuild exact final non-debug production AAB with approved permanent identity and signing; repeat all checks.
- [x] Verify the reviewed native Stockfish digest and PT_LOAD alignment in the existing v0.8 preview; add a fail-closed preflight and artifact gate with negative tests. This is not an AAB or device test.
- [ ] Run the [native-engine gate](android-engine-gate.md) on the actual non-debug AAB, then official bundletool validation and ARM64 split inspection. Verify manifest, permissions, certificate, app bundle modules, engine extraction and executable bytes.
- [ ] Cold launch in airplane mode on actual 4 KiB and 16 KiB ARM64 Android devices where available; make an AI move explicitly labeled Stockfish 19 (not local fallback) from bundletool-generated and Play-generated installs. Check updates with realistic local saves.
- [ ] Create internal testing release only after approval; check Play pre-launch report. For qualifying new personal accounts, meet the closed testing requirements (12 opted-in testers for 14 continuous days before applying for production access).

## Store and compliance gate
- [x] First launch pricing and advertising scope: free and ad-free.
- [ ] Confirm public support email, developer identity, country/region availability, intended audience and content rating responses.
- [ ] Verify Data safety answers against the exact signed AAB and all embedded SDKs. No automatic assumption of no collection.
- [ ] Publish approved policy on a public, accessible, non-editable HTTPS page; include it in app and Play listing.
- [ ] Submit approved 512x512 icon, 1024x500 feature graphic, at least two accurate gameplay screenshots (prefer 3+ actual 1080x1920 handset portraits); no invented gameplay.
- [ ] Complete App content forms, store copy, app access instructions, advertising declaration and applicable declarations; check final requirements in Console.
- [ ] Obtain owner approval of release, store listing, payment decisions and rollout. Monitor crashes and feedback after release.

## Official references (checked Dec 29, 2026)
- Target API: https://support.google.com/googleplay/android-developer/answer/11926878
- Bundles: https://developer.android.com/guide/app-bundle
- Signing: https://developer.android.com/studio/publish/app-signing
- Native page size: https://developer.android.com/guide/practices/page-sizes
- Data safety and privacy: https://support.google.com/googleplay/android-developer/answer/10144311
- App content: https://support.google.com/googleplay/android-developer/answer/9859455
- Personal-account test requirements: https://support.google.com/googleplay/android-developer/answer/14151465
- Store assets: https://support.google.com/googleplay/android-developer/answer/9866151
