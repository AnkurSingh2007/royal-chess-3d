# Royal Chess 3D — closed testing plan

Status: planning only. No closed test has started; no invitations or production release submitted. The first public release is intended to be free, ad-free and offline, without accounts, analytics or unnecessary tracking. All declarations must be verified against the actual candidate.

## Preparation

- Owner confirms the permanent package name is available and selected, publisher/support contact, public privacy policy, audience and rating. Review the current Play Console account verification and legal declarations; the account owner must make the certifications themselves.
- Produce a non-debug release AAB with reviewed original assets and exact Stockfish, verify bundletool/manifest/signing/permission checks, then upload to the approved closed track only after owner approval. Do not use the separately signed Tactical preview as the production package.
- Complete internal device QA first, including offline Stockfish 19 rather than fallback, actual touchscreen captures, interrupted match resumes, permissions and 16 KiB compatibility.
- Recruit about 15 willing real players to provide a buffer. If the account is subject to Google's new-personal-account rule, at least 12 testers must remain opted in for 14 consecutive days before applying for production access. Verify the exact account requirements in Play Console. Respect tester consent; never buy fabricated testing, use fake accounts or ask people for credentials.
- Share the approved closed-track opt-in URL privately with testers. Do not publish test email addresses, device IDs, personal information or private console links.

## Tester instructions (draft)

> Royal Chess 3D is a free offline 3D chess game we're preparing for Google Play. Could you help test it over the next two weeks? Use the private Google Play test link when it's ready, remain opted in throughout the test, and try the game on your own Android phone. Please share honest feedback or screenshots of problems. Don't include passwords, account information or any private details in screenshots. There is no requirement to leave a positive review.

## Suggested testing cadence

| Day | Focus |
| --- | --- |
| 1 | Install, launch, read privacy/Settings, play a local game and an AI game, report phone/Android version and build version. |
| 2–4 | Play in airplane mode (Stockfish label must reflect actual native move), try all camera views, piece taps, legal highlights, puzzles and promotion. |
| 5–7 | Complete games, replay, PGN export, return Home, continue, change settings, try rotation/gesture navigation and cutouts. |
| 8–10 | Update to a reviewed closed-track fix if offered; verify saved match and history survive, check long-session smoothness, responsiveness, battery/heat. |
| 11–14 | Repeat fixed issues, complete final matches and puzzles, report remaining bugs or confusing UI. Remain opted in until Play Console confirms the required continuous period. |

This is a suggested real-use plan, not a way to simulate activity. Additional days may be required if testers opt out or Google requests more testing.

## Feedback questionnaire

Keep feedback private and voluntary. Record only what is necessary:

1. Build version, phone model and Android version (no serial number).
2. What did you try? Did it work offline?
3. Could you easily distinguish pieces, understand whose turn it was, and select the intended square?
4. Any crash, freeze, blocked screen, incorrect move, lost game, slow frame or excessive heat? Include steps to reproduce and expected versus actual result.
5. Was AI identified as Stockfish 19 after an actual offline move, or Local alpha-beta?
6. Did you try match history, replay and puzzle progress? What would make the game more enjoyable?
7. Overall experience (1–5), optional comments.

## Release decision

Keep an internal dated QA ledger with consenting tester count, actual opt-in continuity verified in Console, candidate version/digest, representative devices, genuine feedback, reproducible bugs, fixes and re-test outcomes. Do not invent results or quote names publicly. Prepare production access answers from actual engagement, issues found, changes made and readiness evidence. Submit only after owner approval, after any mandatory account verification and closed-testing gate, and with the final accurate listing, rating, policy and Data safety declaration.

Official references: [Google closed-test requirements](https://support.google.com/googleplay/android-developer/answer/14151465), [device verification](https://support.google.com/googleplay/android-developer/answer/14316361), [prepare and roll out a release](https://support.google.com/googleplay/android-developer/answer/9859348).
