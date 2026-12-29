# Royal Chess 3D · staged expansion design

The game remains free, ad-free, and playable offline without an account. These phases are additive and must preserve the legal-move engine, saved games, touch targets, accessibility, and preview update compatibility.

| Phase | Target | Acceptance before calling it complete |
|---|---|---|
| 1. Cinematic game feel | Smooth piece glide/knight jumps, visual capture feedback, user-toggleable local vibration | Legal state commits immediately, visual effects never steal input, no stale effect after undo/redo/leave, reduced-motion and battery behavior, actual touch capture, handset performance/haptics separately verified |
| 2. Royal Journey | Offline XP, ranks, achievements, non-monetary cosmetic rewards | Deterministic bounded events; no duplicate rewards on resume/review/redo; local data migration, explicit resets, no pay-to-win |
| 3. Chess School | Interactive original lessons, offline daily puzzle rotation and practice | Legal checked positions and solutions, readable hints, no punishment for mistakes; daily rotation independent of network, progress recoverable and accessible |
| 4a. Optional cloud | Opt-in profiles and cross-device progress | Separate Royal Chess Firebase test environment, authenticated owner-only data, local play works without sign-in/network; bounded and versioned records, merge/de-duplication tested, data deletion/privacy and release approval before production |
| 4b. Online | Secure matchmaking and live chess against other people | Authoritative backend validates legal moves, turn, version, clocks, outcome and reconnects; no client-write authority over ratings or other players' records; emulator abuse/race tests before any public service |

## Later cloud design, not activated

- Model local XP as idempotent, versioned achievement records keyed by stable event IDs rather than freely incremented counters. Sync only after explicit sign-in; avoid uploading unnecessary data. Distinguish device-local progress from competitive ratings.
- Use per-user authenticated ownership rules and deny other users by default; enforce allowed keys, types, size and state validation. Never distribute service-account credentials in the app. Separate identity and data from unrelated production projects.
- Reconnect/multiplayer requires validated, server-authoritative move commands with match ID, expected move index, identity and an idempotency token. Servers apply clock and winner rules; clients observe state and submit requests, not write authoritative board/clocks directly.
- Start against the Local Emulator Suite with a separate project ID and explicit fail-closed test configuration. Test same-user read/write, cross-user read/writes denied, malformed requests denied, concurrent stale/replayed moves, sign-out, offline recovery and conflict merge. Do not activate cloud access, live services, credentials or production rules without a separate approved release design and verified data-safety/privacy changes.
- Before enabling Firestore, choose supported Godot/Android integration, evaluate quota/read/write/cost and security rules; store listing and package/signing gates remain separate.

Primary implementation references: [Firebase Rules conditions](https://firebase.google.com/docs/firestore/security/rules-conditions), [Firestore Emulator](https://firebase.google.com/docs/emulator-suite/connect_firestore), [transactions](https://firebase.google.com/docs/firestore/manage-data/transactions).
