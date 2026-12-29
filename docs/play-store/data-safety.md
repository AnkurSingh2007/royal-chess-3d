# Play Data safety worksheet — draft only

| Question | Proposed answer | Evidence gate |
|---|---|---|
| Collect or share user data? | No app-operated collection/sharing if offline scope remains unchanged | Verify final manifest, runtime network, native libraries, SDKs and dependencies |
| Account creation/deletion? | No account | Complete all production flows |
| Advertising? | No (first release confirmed ad-free) | Verify packaged SDKs and Console selection |
| Personal data? | No personal fields required | Confirm UI, local save schema and engine integration |
| Local records | Chess matches, unique puzzle completion IDs, preferences and derived personal practice XP/ranks | Inspect save files and retention/deletion behavior |
| Vibration | Optional device-local haptic feedback; Android VIBRATE normal permission only | Verify exact manifest and that no data is collected or transmitted by feedback |
| Transmission | Local engine; user-selected PGN clipboard only | Test offline and audit sockets, permissions, sharing |
| Deletion | Android clear storage/uninstall; clipboard separate | Physical device test |
| Encryption in transit | Not applicable if no collection/transmission by app | Reassess if network feature added |
| Children/families | Undecided | Publisher must confirm audience and applicable policy |

The declarations must reflect the shipped app, including embedded SDKs. Do not certify this worksheet yet.
