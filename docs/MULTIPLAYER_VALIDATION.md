# Multiplayer validation and handoff

**Stage 1 feasibility passed.** The maintainer reported that the [two-device Pair test](#live-pair-test) passed without issues and Quizdex was unchanged. No repeat is needed for this build. See the [integration results](#paired-integration-results) for automated evidence and limits.

## Where to resume

- **Game** — [`main` at v0.6.0](https://github.com/adrianIam/gen1recomp-mod/commit/927792a87f1b4caa094c0badec10fee7adc23e11) is the single-player baseline. Preserve normal link battles and keep networking optional.
- **Design** — [PR #3](https://github.com/adrianIam/gen1recomp-mod/pull/3) contains the [agreed rules](MULTIPLAYER.md), [architecture proposal](MULTIPLAYER_ARCHITECTURE.md), [roadmap](MULTIPLAYER_ROADMAP.md) and [test matrix](MULTIPLAYER_TESTING.md). Confirm [open gameplay decisions](MULTIPLAYER.md#decisions-still-open) with the maintainer before implementing the affected features.
- **Diagnostic** — [`prototype/lan-lab` at 5034979](https://github.com/adrianIam/gen1recomp-mod/tree/5034979f387b5f8fc2982e347c8c5efaa09a43d4) adds **START → LAN LAB**. See the [test procedure](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/docs/LAN_TEST.md) and [reproduction commands](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/docs/DEVELOPMENT.md#lan-lab-diagnostic). Its temporary room and fixed test messages are separate from the battle engine.
- **Paired build** — `stage1/paired-turn` at `fdd7896` adds the [two-turn test](LAN_TEST.md#play-two-turns) with disposable battle copies and local, temporary Quizdex profiles. Resume from this build for Stage 2.

## Live Wi-Fi result

The maintainer tested both roles on two physical devices with external internet disconnected. The room appeared automatically. The guest joined by PIN, left and rejoined successfully. The tester reported no errors.

| Run | Device A | Device B |
| --- | --- | --- |
| A hosted | Host · PASS 8/8 | Guest · PASS 8/8 |
| B hosted | Guest · PASS 8/8 | Host · PASS 8/8 |

The eight checks compare [scripted turn-order examples](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/book_battlers/lan_turn.lua). They cover timer proportions, a retry, an incorrect answer, priority, timeouts on either or both sides, and a tie. That original build had no live quiz, battle resolution, trade or reward flow. Resuming an interrupted match and automatically transferring hosting are separate tests.

This covers the two-device discovery and successful join portion of **R2**. Eight connected devices, rejection of a ninth device and wrong-PIN handling still need live verification. The tester did not report device models, operating systems, engine revisions or discovery time.

## Live Pair test

The maintainer reported that all checks in the [two-device checklist](LAN_TEST.md) passed without issues. The checklist covered focus, two graded turns through **SYNC 1/2** and **SYNC 2/2**, retries and returning to the same room. The maintainer explicitly confirmed that **testing left Quizdex unchanged**. This verifies isolation for the diagnostic. Persistent multiplayer learning progress is still to be implemented.

The supplied test package was `Pokequiz-Stage1-fdd7896.zip`. Device models, operating systems, engine builds and individual turn values were not reported. The optional second pair remains verified on loopback only.

## Menu focus issue

**R7 · Passed on the tested LAN LAB screens.** In the original prototype the tester could not reliably see which menu item was selected and had to count arrow presses from a remembered starting position. Both roles still completed the test. The [prototype screen](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/book_battlers/lan_screen.lua) uses colour changes on the Host and Join rows and the active PIN digit. The cause of the unclear focus on the devices remains unconfirmed.

The new screen marks the selected action and room with an inverted row and cursor. The active PIN digit has brackets and an underline. The selected answer has an outline. Repeat [R7](MULTIPLAYER_TESTING.md#room-and-adventure) for new player lists, timer controls and confirmation screens as they become available.

## Automated evidence and limits

The tests below ran on one machine. The engine probe used [Gen1Recomp be8cad3](https://github.com/bryanthaboi/gen1recomp/tree/be8cad3636df7e897daac3a1272b989f97c76e59), synthetic parties and in-memory save snapshots. That revision applies to the automated probe only.

| Check | Result | Limit |
| --- | --- | --- |
| [Loopback UDP](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_udp.lua) | Host plus seven guests passed. Wrong PIN and ninth participant were rejected. Leaving, rejoining and reusing the port worked. | Local sockets share one machine. |
| [Simulated traffic and screens](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_lab.lua) | Lost, duplicate and stale messages were exercised. The same sockets recovered at 59.9 seconds and expired at 60 and 60.1 seconds. | Match resumption and forfeits remain untested. The simulated screen test checked text and controls. The later device check covered focus. |
| [Turn-order probe](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_engine.lua) | When the solo handler forced a timeout at equal Speed, only one side rolled for turn order in all 24 control trials. With both timeout flags supplied in advance, the experimental hook kept 96/96 turns in sync. | The hook exists only in the probe. A real match must deliver both inputs before resolution. |
| [Interrupted writes](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_engine.lua) | Stopping after one native trade save duplicated one Pokémon and lost the other in both write orders. A separate model of a 100-unit payout created or lost 100 units after one write. | Recovery is unresolved. Use only disposable saves for these tests. |

Earlier engine tests delivered a graded turn when both inputs were supplied before resolution. The two simulations agreed on adjusted Speed (112 versus 110) and final HP. The native move message dropped the extra quiz fields, so the probe had to read a separate message before the battle loop ran. The paired build below handles that limitation outside the native wire format.

## Paired integration results

Tested mod `fdd7896` (includes focus fix `b8635e4`), based on `prototype/lan-lab` at `350b5c9` and PR #3 at `8775fb8`. The only change between the device-tested `5034979` and `350b5c9` was the test report. The automated checks in this table used **one Linux machine**, Lua 5.3.6, LuaSocket and Gen1Recomp `be8cad3636df7e897daac3a1272b989f97c76e59` with upstream fixtures. [Reproduction commands](DEVELOPMENT.md#paired-engine-check).

| Exercise | Observed result |
| --- | --- |
| Q1–Q5 subsets, [paired engine](../tests/lan_paired.lua) | 105 mirrored trials passed, including 112 vs 110, 2× and ½× grades, one or both timeouts, native and adjusted ties, stage and paralysis changes, priority and immunity. Compared trainer order, actual random draws, HP, status, PP and engine party signatures. A missing input or confirmation held both simulations at turn zero. |
| R6 and D1 subsets, four loopback sockets | Two pairs ran through one room, including the host. A 59-second virtual pause after committing inputs resumed on the same sockets. Retried cards and replayed packets produced no second first outcome. Both members of the first pair returned while the other pair remained connected and completed its turns. A new pair could start. |
| [Simulated network](../tests/lan_lab.lua) and [sandbox screens](../tests/lan_screens.lua) | Dropped and duplicated traffic recovered. Invalid timing, slots, sender, retry flags, old matches and turns were rejected. Deliberate disagreement produced a mismatch. The sandbox loaded the actual mod with fixture aliases and loopback sockets. Screen controls reached both SYNC summaries, returned to the room, restarted and cancelled. No display was assessed by a human. |
| Regression and save boundaries | Quizdex, eight-seat UDP and the original 96 experimental turns passed. The original 24 unilateral rolls and both unsafe trade write orders reproduced. The interrupted prize model still lost or created 100 units. Persistent transfers remain disabled. |

**Engine findings.** No upstream edit was required for this limited check. The [adapter](../book_battlers/lan_battle.lua) feeds only an agreed ordinary move to each native simulation. Native action packets still lack quiz metadata. The adapter relies on internal queue state, turn signatures and a temporary instance wrapper for timeouts. A full battle needs integration for switching, forced actions, replacement, compatibility negotiation and battle completion. The lab uses fixed moves and temporary profiles, with no persistent progression. Same-socket retry cannot restore a crashed process or reconcile independent saves.

## Next implementation check

1. Stage 2 focuses on hosting, joining and per-player timers. The next device check should cover new room controls, wrong-PIN rejection and changing one player’s timer without affecting the other. Full capacity still requires eight players and a ninth join attempt.
2. Apply host timer changes on the affected player’s next turn, including retries. Before implementing team or move selection, confirm the [open decisions](MULTIPLAYER.md#decisions-still-open). Keep real trades and payouts disabled pending recovery policy and disposable restart tests.
3. Shared exploration, eight-device use, simultaneous pairs on hardware, migration, battle forfeits and durable reconnect remain unverified. The 60-second lab expiry removes a seat and awards nothing.
