# Multiplayer implementation roadmap

[Gameplay decisions](MULTIPLAYER.md) · [Proposed architecture](MULTIPLAYER_ARCHITECTURE.md) · [Test plan](MULTIPLAYER_TESTING.md)

**Stage 4 awaits the [invitation and disposable trade check](LAN_TEST_STAGE4.md).** Stage 2 passed [on two devices](MULTIPLAYER_VALIDATION.md#live-room-test). The lab supports eight numbered seats and host-confirmed timers. The eight-player and ninth join checks have only run on one machine. Stage 3 movement, facing, crossing paths and map changes [passed on two devices](MULTIPLAYER_VALIDATION.md#live-map-test). Both the [offline Wi-Fi check](MULTIPLAYER_VALIDATION.md#live-wi-fi-result) and the [two-device Pair test](MULTIPLAYER_VALIDATION.md#live-pair-test) passed. The [automated checks](MULTIPLAYER_VALIDATION.md#paired-integration-results) covered concurrent pairs and identified unsafe interrupted writes. Keep persistent transfers disabled pending recovery work. The released mod remains v0.6.0.

## Start with the uncertainties

The largest risks are coordinating several pairs through an engine built for two peers, keeping both battle simulations identical and recovering changes to separate saves. Investigate those risks first. A working lobby alone cannot establish that a quiz battle or interrupted trade is safe.

## Proposed stages

| Stage | Work | Evidence for completion |
| --- | --- | --- |
| 1. Engine feasibility | Record the engine build. Probe LAN access, discovery, paired channels, turn hooks, reconnect state and save boundaries using disposable data. | Demonstrate a graded turn from opposite perspectives with equal final state. Show a paired activity can exit while the room stays open. List any engine changes needed, with evidence. |
| 2. Hosting and joining | Discover sessions, enter a PIN, assign timers and manage up to eight players including the playing host. | Join eight devices, reject a ninth and a wrong PIN, change one timer and confirm the other seven remain unchanged. Verify solo play with networking inactive. Check [menu focus](MULTIPLAYER_VALIDATION.md#menu-focus-issue) on both devices (R7). |
| 3. Shared presence | Sync movement, facing, map changes and departures. Keep other trainers passable. | Two players with different badges can meet, cross paths and leave a map without blocking controls or changing story flags. |
| 4. Invitations and trading | Provide nearby and player-list requests, acceptance, rejection and native trade confirmation. | For the approved lab test, exchange disposable samples from both entry points and check cancellation. Keep real transfers disabled until restart and interruption tests prove recovery. |
| 5. Competitive battles | Agree on format and prize. Prepare temporary level-50 parties and track entrants. | Run 1v1, 3v3 and 6v6. Show that the original parties retain their state. Demonstrate independent paired activities with the host playing. |
| 6. Quiz turns | Integrate local topic selection, adaptive history, spaced reviews, retries, timeouts, Speed and attack grading. | Both devices agree on order, HP, PP and status across the [turn cases](MULTIPLAYER_TESTING.md#quiz-turns). Each profile records its own first outcomes exactly once. |
| 7. Rewards and records | Apply participant XP, personal records and agreed transfers. Exercise recovery before using persistent rewards. | Check all formats, repeat wins and zero-prize matches. Replaying a result cannot duplicate an award. Show balanced transfers on both saves. |
| 8. Recovery and host migration | Restore interrupted matches, enforce the 60-second rule and pass hosting to a connected player. | Reconnect before expiry, let a separate match expire and transfer hosting during active play. Verify unrelated activities continue. Reconcile interrupted trades and payouts on restart. |
| 9. Regression and release review | Run the [full matrix](MULTIPLAYER_TESTING.md), including mixed activities on eight devices. Document supported builds and known limits. | Report simulated and live results separately. Check existing profiles, solo battles, native links and clean shutdown. Update player-facing installation and control guides to match verified behaviour. |

## Current integration status

- Stages 5–6 have a playable [battle and recovery test](LAN_TEST.md). The separate Stage 4 hardware result is pending. Do not use the two builds in one room.
- Stage 7 calculates previews including XP by entrant, match W/L and prize. Quizdex records local first outcomes. Adventure saves, persistent awards, records and live trades remain outside the test.
- Stage 8 exercises same-session reconnects, majority decisions and host succession. The [native save experiment](DEVELOPMENT.md#disposable-native-restarts) now exercises interrupted engine writes in temporary slots. Live recovery between devices remains open.
- Stage 9 includes mixed activities on eight local clients and a handover while a battler is already missing. The remaining hardware matrix, ordinary links on devices, cross-device restart recovery and release approval are open.

## Next review

Use the [agreed rules](MULTIPLAYER.md) for team selection, prizes, records, recovery, host succession and split rooms. Ask the maintainer before introducing any new gameplay choice. Record simulated and live results separately in the [validation handoff](MULTIPLAYER_VALIDATION.md).
