# Multiplayer validation and handoff

**Stage 4 [two-device invitation results](LAN_TEST_STAGE4.md) are pending.** The separate [battle and recovery build](LAN_TEST.md) is ready for testing after Stage 4. Stage 3 passed the [two-device map test](#live-map-test). The [Stage 2 room test](#live-room-test) passed on two devices. Eight-device capacity and the ninth join attempt remain verified on loopback only.

## Where to resume

- **Game** — [`main` at v0.6.0](https://github.com/adrianIam/gen1recomp-mod/commit/927792a87f1b4caa094c0badec10fee7adc23e11) is the single-player baseline. Preserve normal link battles and keep networking optional.
- **Design** — [PR #3](https://github.com/adrianIam/gen1recomp-mod/pull/3) contains the [agreed rules](MULTIPLAYER.md), [architecture proposal](MULTIPLAYER_ARCHITECTURE.md), [roadmap](MULTIPLAYER_ROADMAP.md) and [test matrix](MULTIPLAYER_TESTING.md). Confirm [open gameplay decisions](MULTIPLAYER.md#decisions-still-open) with the maintainer before implementing the affected features.
- **Diagnostic** — [`prototype/lan-lab` at 5034979](https://github.com/adrianIam/gen1recomp-mod/tree/5034979f387b5f8fc2982e347c8c5efaa09a43d4) adds **START → LAN LAB**. See the [test procedure](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/docs/LAN_TEST.md) and [reproduction commands](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/docs/DEVELOPMENT.md#lan-lab-diagnostic). Its temporary room and fixed test messages are separate from the battle engine.
- **Paired build** — `stage1/paired-turn` at `fdd7896` adds the [two-turn test](LAN_TEST_STAGE1.md#play-two-turns) with disposable battle copies and local, temporary Quizdex profiles.
- **Room build** — `stage2/room-timers` at `3c53770` adds numbered seats, host-confirmed timers and background membership. Its `PQL3` rooms are separate from the new map test.
- **Map build** — `stage3/shared-presence` at `a096bb6` adds movement and facing on the current map. The tested map build used `PQL4`.
- **Invitation build** — `stage4/invitations` at `41d6f3f` adds nearby and player-list challenges and disposable exchanges. Use `Pokequiz-Stage4-41d6f3f.zip` on both devices. Only matching `PQL5` rooms appear.

- **Battle checkpoint** — `stage5/competitive-battles` at `5f6c248` introduced ordered teams, local challenge learning and reward previews with `PQL6`.
- **Battle test in progress** — `stage8/recovery` at `de449f3` adds host handover, same-session recovery, majority checks, forfeits and XP per original slot. Use `Pokequiz-Battles-de449f3.zip` and [the current guide](LAN_TEST.md). This is `PQL7`. Do not mix builds.
- **Follow-up build** — `stage9/native-recovery` at `b6f9f2d` uses `PQL8`. See [new results and limits](#pql8-regression-and-native-restart-results) and the [follow-up checklist](LAN_TEST.md#pql8-follow-up-after-the-current-test).

## Live Wi-Fi result

The maintainer tested both roles on two physical devices with external internet disconnected. The room appeared automatically. The guest joined by PIN, left and rejoined successfully. The tester reported no errors.

| Run | Device A | Device B |
| --- | --- | --- |
| A hosted | Host · PASS 8/8 | Guest · PASS 8/8 |
| B hosted | Guest · PASS 8/8 | Host · PASS 8/8 |

The eight checks compare [scripted turn-order examples](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/book_battlers/lan_turn.lua). They cover timer proportions, a retry, an incorrect answer, priority, timeouts on either or both sides, and a tie. That original build had no live quiz, battle resolution, trade or reward flow. Resuming an interrupted match and automatically transferring hosting are separate tests.

This covers the two-device discovery and successful join portion of **R2**. Eight connected devices, rejection of a ninth device and wrong-PIN handling still need live verification. The tester did not report device models, operating systems, engine revisions or discovery time.

## Live Pair test

The maintainer reported that all checks in the [Stage 1 checklist](LAN_TEST_STAGE1.md) passed without issues. The checklist covered focus, two graded turns through **SYNC 1/2** and **SYNC 2/2**, retries and returning to the same room. The maintainer explicitly confirmed that **testing left Quizdex unchanged**. This verifies isolation for the diagnostic. Persistent learning applies only to Challenge in the current test build.

The supplied test package was `Pokequiz-Stage1-fdd7896.zip`. Device models, operating systems, engine builds and individual turn values were not reported. The optional second pair remains verified on loopback only.

## Menu focus issue

**R7 · Passed on the tested LAN LAB screens.** In the original prototype the tester could not reliably see which menu item was selected and had to count arrow presses from a remembered starting position. Both roles still completed the test. The [prototype screen](https://github.com/adrianIam/gen1recomp-mod/blob/5034979f387b5f8fc2982e347c8c5efaa09a43d4/book_battlers/lan_screen.lua) uses colour changes on the Host and Join rows and the active PIN digit. The cause of the unclear focus on the devices remains unconfirmed.

The new screen marks the selected action and room with an inverted row and cursor. The active PIN digit has brackets and an underline. The selected answer has an outline. Repeat [R7](MULTIPLAYER_TESTING.md#room-and-adventure) on the new player list, timer editor and leave confirmations.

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

## Live room test

The maintainer reported that all tests on two devices completed successfully for [Stage 2](LAN_TEST_STAGE2.md), supplied as `Pokequiz-Stage2-3c53770.zip`. The checklist covered joining, timer confirmation, focus, returning from the map, changes during play, retry timing, leaving, rejoining and solo isolation. No device details or individual screen values were supplied. The separate capacity check requires more devices.

## Stage 2 room results

Tested `3c53770` on one Linux machine with Lua 5.3.6, LuaSocket and the same pinned Gen1Recomp fixtures. The host confirms each timer, including their own, before that player can pair. The editor starts at 10 seconds. Changes take effect on the affected player's next turn, including retries. [Reproduction commands](DEVELOPMENT.md#lan-lab-diagnostic).

| Exercise | Observed result |
| --- | --- |
| R2, R3 and R7 subsets, [local UDP](../tests/lan_udp.lua) | Eight local participants including the host agreed on all seats and timers. Wrong PIN and ninth join were rejected. The list scrolled and wrapped with one cursor. One timer change left seven others intact. Replacing a guest cleared their timer and invalidated an open edit. Four simultaneous pair channels used synthetic state checks. |
| [Simulated traffic and controls](../tests/lan_lab.lua) | A lost timer update recovered. Stale, conflicting and malformed rosters and conflicting turn allowances were ignored. Guest edits were unavailable. The 1–99 limits, cancellation, default focus on staying, save change, title return, session end and expiry boundaries passed. |
| [Engine sandbox](../tests/lan_screens.lua) | Opening LAN LAB alone created no sockets. A guest joined while the host menu was closed. Both game loops ran 65 simulated seconds with the menus closed. During the first question the host raised the guest timer to 30. The original 10-second timeout stood. The SYNC summaries showed 30/10 then 30/30 on both sides. A timeout while viewing the list, rematch, cancellation and socket cleanup passed. |
| [Paired engine](../tests/lan_paired.lua) and regression | 105 mirrored trials passed. Two concurrent engine pairs on four local sockets kept their original timers and used the new allowances on fresh questions, wrong-answer retries and timeout retries. Quizdex and the 96 experimental turns passed. The 24 unilateral tie rolls and unsafe trade and prize interruption controls still reproduced. |

## Live map test

The maintainer reported that all tests on two devices passed for [Stage 3](LAN_TEST_STAGE3.md) using the supplied `Pokequiz-Stage3-a096bb6.zip` build. The checklist covered avatars without labels, movement and facing, walking through one another, local interactions, map changes, rejoining, disconnection and separate progress. Device models, engine versions and individual observations were not reported. Eight-device checks remain outstanding.

## Stage 3 presence results

Tested `a096bb6` on one Linux machine with Lua 5.3.6, LuaSocket and Gen1Recomp `be8cad3636df7e897daac3a1272b989f97c76e59`. The maintainer chose walking avatars without numbers above them. [Reproduction commands](DEVELOPMENT.md#paired-engine-check).

| Exercise | Observed result |
| --- | --- |
| R4, [two fixture worlds](../tests/lan_world.lua) | Two in-memory saves with different badge counts and story flags joined over loopback. The pinned controller drew the remote avatar under the graphics stub. Facing, interpolated walking, standing together, walking through each other and a sign interaction passed. Switching maps removed old actors. Reuniting, reopening the room and ending a session left no duplicates. The host's serialized save was unchanged across a guest map change and again across guest departure. |
| [Eight local sockets](../tests/lan_udp.lua) and [simulated traffic](../tests/lan_lab.lua) | Each participant saw the other seven. Splitting the room between two maps produced only same-map views, including among guests away from the host. A replacement did not inherit a position. Lost updates recovered. Duplicate, malformed, wrong-sender and previous-visit packets were ignored. Dropping movement traffic hid old positions while room heartbeats continued. |
| Regression | The sandbox loaded the mod and kept positions current with the room screens open and closed. Quizdex, PIN, timer and concurrent pair tests passed. The 96 experimental turns and 105 paired trials still passed. The interrupted trade and prize controls still demonstrated unsafe writes. |

This is headless evidence. See the [live result](#live-map-test) for the subsequent two-device check. Distinct map IDs are separate even at connected edges. The local walking renderer is used for all remote movement. The host receives every player's plaintext location. No trainer identity, badges or story data are needed.

## Stage 4 invitation results

Tested `41d6f3f` on one Linux machine using Lua 5.3.6, LuaSocket and Gen1Recomp `be8cad3636df7e897daac3a1272b989f97c76e59` with synthetic data. The maintainer chose A while facing another player, local interactions first, and deferred prompts while busy. The approved scope is **disposable exchanges only**. [Reproduction commands](DEVELOPMENT.md#lan-lab-diagnostic).

| Exercise | Observed result |
| --- | --- |
| R5, [fixture worlds](../tests/lan_world.lua) | The real Gen 1 interaction path reached the local sign with a remote avatar over it. Facing the other way on a free tile selected the correct peer. A pending request waited behind a covering battle screen, script lock and input lock. |
| R5 and R7, [sandbox screens](../tests/lan_screens.lua) | Input-driven screens declined a 3v3 challenge for 100, accepted 6v6 for zero, and completed native TradeSession exchanges from the map and list. The list trade crossed two different fixture map IDs. Cancelling after one confirmation caused zero exchanges. Each completed trade produced one receipt per device with the expected original trainer IDs. Both unrelated in-memory playthroughs remained byte-identical throughout. |
| R5 and R6 subsets, [loopback](../tests/lan_udp.lua) and [simulated traffic](../tests/lan_lab.lua) | A guest trade and host challenge occupied independent seats. A third invitation could not take an occupied or waiting player. A stale menu could not invite a replacement. A pair channel remained active during an exchange. Loss and duplication recovered. An earlier request could not approve a new trade. Departure after one confirmation ended the offer. |
| Regression and D4 limits | All seven suites passed including the 105 paired trials and 96 experimental turns. The separate interrupted native save control still duplicated one party member in both write orders. The prize model still created or lost 100 units. These are expected demonstrations of unresolved risks. |

The six-digit prize is a proposal for display only. No team is chosen for a competitive battle. Native confirmation and application run on locally reconstructed sample parties with no real game passed to apply. Trade completion events can reach other installed mods. The live checklist uses only Pokequiz. No durable trade, restart ownership, trade evolution or crash recovery is established by these checks.

## Stage 4 handoff at the start of battle work

1. Run [Stage 4 on two devices](LAN_TEST_STAGE4.md). Check both invitation paths, prompt timing, decline, final cancellation and the two disposable exchanges. Compare parties, wallet and Quizdex totals.
2. Keep full capacity and simultaneous pairs open for hardware validation. Fill all eight seats, try a ninth join and check timer isolation.
3. The maintainer subsequently approved the [team, move, reward and recovery rules](MULTIPLAYER.md#set-up-a-battle). Stage 4 itself has no host migration or crash recovery.

## Battle, recovery and regression results

The following checks ran on **one Linux machine**, with Lua 5.3, LuaSocket on loopback and Gen1Recomp `be8cad3636df7e897daac3a1272b989f97c76e59` fixtures. See the [reproduction commands](DEVELOPMENT.md#local-checks). No game imports, real playthroughs or physical devices were used for these results.

| Work | Evidence | Remaining check |
| --- | --- | --- |
| Stages 5 and 6 | [Four concurrent matches](../tests/lan_matches.lua) on eight clients finished after 3 turns in 1v1, 11 in each 3v3 and 19 in 6v6. The playing host lost traffic during a question. A guest took over and the former host returned. Both perspectives agreed on turn codes, outcomes and entrant rewards. Serialized adventure saves stayed identical. | Test real parties, moves, long names, different topics, forced actions, screen focus and final comparisons on devices. |
| Quiz behaviour | Dropped and repeated packets, KO replacement, a switch between a wrong answer and retry, a timeout with a timer change and separate first-outcome histories passed. The [screen test](../tests/lan_screens.lua) also drove a 1v1 and a confirmed forfeit through the sandbox. | Verify long questions and persistence across actual game restarts. Native links and other installed mods need separate checks. |
| Stage 7 | Preview checks covered XP rounding, level 100, a fainted entrant, unused slots, draws, zero prize, full or insufficient wallets, connected forfeits and disconnects. The [disposable model](../tests/lan_settlement.lua) covered 84 combinations of operation, completed write count and reload order, including replay and repeat wins. | Native XP prompts, level changes, trade evolution, actual records and durable two-save reconciliation remain disabled or unverified. |
| Stage 8 | [Simulated partitions](../tests/lan_recovery.lua) verified direct handover, rediscovery, seat reuse, seniority, strict majority, a 2–2 split, return during the grace period and disconnect expiry. A missing reply survived host change while a second pair continued. | Verify real Wi-Fi changes. Keep the same IP, port and game session. Multiple simultaneous host losses, different roster snapshots, asymmetric links and restarts may interrupt a match. The two-turn Pair diagnostic ends on host change. |
| Stage 9 | All ten Lua suites, syntax and whitespace checks passed. Regression coverage includes 105 paired trials, 96 experimental turns, Quizdex, map interactions, eight loopback seats and ninth rejection. The original unsafe native control still duplicated one party member after either first save and the prize model still diverged by 100. | Keep real transfers off. No release sign-off until the hardware matrix and native recovery checks pass. |

### Next device checks

1. Record the pending [Stage 4](LAN_TEST_STAGE4.md) results for `41d6f3f` separately.
2. Install [the battle test](LAN_TEST.md) on both devices. Challenge records Quizdex. Compare parties, cash and previews. Test forfeit, a brief outage, deliberate handover and a two-device split.
3. Use at least three devices for a majority after abrupt host loss. Reserve eight plus a ninth join attempt for the full hardware matrix. Report actual device and engine versions, turn and outcome. Keep private files out of the report.

## PQL8 regression and native restart results

**30 December 2026.** The installable checkpoint is `b6f9f2d` on `stage9/native-recovery`. All results below used one Linux machine, the same engine revision as the battle tests, synthetic data and Lua 5.3.6. These results do not change any pending device result. Keep PQL7 together until its current run is complete. PQL8 has a different handover packet and is a separate room protocol.

| Area | Automated result |
| --- | --- |
| Team copies | Native healing now gives a move with 40 base PP and three PP Ups 61 PP. The original zero-PP move stayed unchanged. The challenge checks a team rules revision before selection. |
| R6 | [Eight clients](../tests/lan_matches.lua) completed four simultaneous matches in 3, 12, 19 and 10 turns. A second round combined two 3v3 matches, one disposable native trade and two moving explorers with the successor hosting and playing. Save comparisons and separate Quizdex counts passed. |
| D3 | [Simulated handover](../tests/lan_recovery.lua) reproduced a reset of a missing battler’s grace window when the host changed. With PQL8 the original window held through both planned departure and sudden host loss 48 seconds into the outage. A silent unverified join stayed outside the membership count. A former host regained hosting and advertised the correct term to a new arrival. |
| Stages 7–8, D4 | [441 native process restarts](DEVELOPMENT.md#disposable-native-restarts) passed on temporary progress files. The worker cancelled a one-sided agreement only on verification. After one application it waited for the matching peer, finished exactly once and rejected replay, changed assets, wrong playthrough and conflicting terms. Prize, zero-prize and trade checks covered both write orders and both restart orders. |
| Progression | Two 200-unit wins produced 1,400 and 600 from 1,000 each. An injected disconnect verdict awarded the winning side XP and a win with no further wallet changes. The native level increase revived a fainted entrant. A full move list, level evolution, trade evolution, level 100, bench and losing-party checks passed. Interrupted prompts resumed and a completed move replacement survived the next restart. |
| Separate workers | [12 UDP cases](../tests/lan_peers.py) passed with two independent Lua processes, one local volume each. Both possible first writers were tested for all three operations. Only compact receipts crossed the relay. A restart after a unilateral application and cancellation after unilateral preparation converged despite stale, duplicate, missing and mismatched receipts. |

**Limits.** The independent workers start from known synthetic terms. They do not establish production identity, recovery across physical devices, safe storage under power loss or handling of a restored older backup. They use an isolated event runtime and headless evolution. The existing unprotected native trade control still duplicates a party member at the one-write boundary. The [journal](../experiments/lan_journal.lua) and test transport are excluded from the installable build. XP, records and prizes remain previews. Only Challenge updates a real Quizdex profile during LAN play.

**Next live check.** Finish any in-progress invitation and battle tests on their existing builds, then use the [PQL8 follow-up](LAN_TEST.md#pql8-follow-up-after-the-current-test) on matching devices. Two devices cover PP, leave, rejoin and a new battle. Four or five cover a previous outage during a host change. Keep live transfers disabled.
