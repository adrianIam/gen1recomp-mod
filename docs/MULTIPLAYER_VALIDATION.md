# Multiplayer validation and handoff

**29 December 2026 · Two-device Wi-Fi check passed.** Both devices hosted and joined successfully on a local network with no internet connection. No repeat of this check is needed for the tested build. [Stage 1](MULTIPLAYER_ROADMAP.md#proposed-stages) remains open for battle integration and recovery tests.

## Where to resume

- **Game** — [`main` at v0.6.0](https://github.com/adrianIam/gen1recomp-mod/commit/927792a87f1b4caa094c0badec10fee7adc23e11) is the single-player baseline. Preserve normal link battles and keep networking optional.
- **Design** — [PR #3](https://github.com/adrianIam/gen1recomp-mod/pull/3) contains the [agreed rules](MULTIPLAYER.md), [architecture proposal](MULTIPLAYER_ARCHITECTURE.md), [roadmap](MULTIPLAYER_ROADMAP.md) and [test matrix](MULTIPLAYER_TESTING.md). Confirm [open gameplay decisions](MULTIPLAYER.md#decisions-still-open) with the maintainer before implementing the affected features.
- **Diagnostic** — [`prototype/lan-lab` at 5034979](https://github.com/adrianIam/gen1recomp-mod/tree/5034979f387b5f8fc2982e347c8c5efaa09a43d4) adds **START → LAN LAB**. See the [test procedure](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/docs/LAN_TEST.md) and [reproduction commands](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/docs/DEVELOPMENT.md#lan-lab-diagnostic). Its temporary room and fixed test messages are separate from the battle engine.

## Live Wi-Fi result

The maintainer tested both roles on two physical devices with external internet disconnected. The room appeared automatically. The guest joined by PIN, left and rejoined successfully. The tester reported no errors.

| Run | Device A | Device B |
| --- | --- | --- |
| A hosted | Host · PASS 8/8 | Guest · PASS 8/8 |
| B hosted | Guest · PASS 8/8 | Host · PASS 8/8 |

The eight checks compare [scripted turn-order examples](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/book_battlers/lan_turn.lua). They cover timer proportions, a retry, an incorrect answer, priority, timeouts on either or both sides, and a tie. The lab has no live quiz, battle resolution, trade or reward flow. Resuming an interrupted match and automatically transferring hosting are separate tests.

This covers the two-device discovery and successful join portion of **R2**. Eight connected devices, rejection of a ninth device and wrong-PIN handling still need live verification. The tester did not report device models, operating systems, engine revisions or discovery time.

## Menu focus issue

**Open · R7.** The tester could not reliably see which menu item was selected and had to count arrow presses from a remembered starting position. Both roles still completed the test. The [prototype screen](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/book_battlers/lan_screen.lua) uses colour changes on the Host and Join rows and the active PIN digit. The cause of the unclear focus on the devices remains unconfirmed.

In the playable mod, make the selected action, room and editable digit unmistakable at 160 × 144. A visible cursor or outline alongside a high-contrast highlight is one option. Verify on hardware that a player can tell what **A** will activate on opening a screen, after navigating and after pressing **B** to return. Include the player list and confirmation screens when available. Check [R7](MULTIPLAYER_TESTING.md#room-and-adventure) on the next playable build.

## Automated evidence and limits

The tests below ran on one machine. The engine probe used [Gen1Recomp be8cad3](https://github.com/bryanthaboi/gen1recomp/tree/be8cad3636df7e897daac3a1272b989f97c76e59), synthetic parties and in-memory save snapshots. That revision applies to the automated probe only.

| Check | Result | Limit |
| --- | --- | --- |
| [Loopback UDP](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_udp.lua) | Host plus seven guests passed. Wrong PIN and ninth participant were rejected. Leaving, rejoining and reusing the port worked. | Local sockets share one machine. |
| [Simulated traffic and screens](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_lab.lua) | Lost, duplicate and stale messages were exercised. The same sockets recovered at 59.9 seconds and expired at 60 and 60.1 seconds. | Match resumption and forfeits remain untested. The screen test checks text and controls. A player still needs to verify that focus is easy to see. |
| [Turn-order probe](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_engine.lua) | When the solo handler forced a timeout at equal Speed, only one side rolled for turn order in all 24 control trials. With both timeout flags supplied in advance, the experimental hook kept 96/96 turns in sync. | The hook exists only in the probe. A real match must deliver both inputs before resolution. |
| [Interrupted writes](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/tests/lan_engine.lua) | Stopping after one native trade save duplicated one Pokémon and lost the other in both write orders. A separate model of a 100-unit payout created or lost 100 units after one write. | Recovery is unresolved. Use only disposable saves for these tests. |

Earlier engine tests delivered a graded turn when both inputs were supplied before resolution. The two simulations agreed on adjusted Speed (112 versus 110) and final HP. The native move message dropped the extra quiz fields, so the probe had to read a separate message before the battle loop ran. That is the remaining integration problem.

## Next implementation check

1. In an isolated paired match, exchange one graded turn with both players' timing and timeout information before either side resolves it. Use the [engine integration notes](MULTIPLAYER_ARCHITECTURE.md#what-the-engine-already-provides) to preserve the ordinary link path.
2. Repeat with delayed, missing and duplicate inputs. Compare move order, random draws, HP, status, PP and party state from both perspectives. Verify a retry or replay cannot add a second Quizdex outcome. Include a single timeout at equal Speed and a genuine tie.
3. Return the pair to an active room while another pair stays connected. Record any missing engine support. Use disposable data for [interruption tests](MULTIPLAYER_TESTING.md#interruptions-and-recovery) and verify recovery before enabling persistent transfers.

Ask for the next device test when a playable build can exercise the new interaction and demonstrate visible focus. Live battles, shared overworld play, simultaneous pairs, host migration, the 60-second battle rule and save recovery remain unverified on hardware.
