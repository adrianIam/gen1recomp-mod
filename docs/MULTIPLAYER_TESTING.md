# Multiplayer test plan

[Gameplay decisions](MULTIPLAYER.md) · [Proposed architecture](MULTIPLAYER_ARCHITECTURE.md) · [Roadmap](MULTIPLAYER_ROADMAP.md)

**29 December 2026.** The [two-device offline Wi-Fi test](MULTIPLAYER_VALIDATION.md#live-wi-fi-result) passed in both host and guest roles. This covers discovery, joining and rejoining within R2. The lab's 8/8 score counts scripted turn comparisons. The subsequent [live Pair test](MULTIPLAYER_VALIDATION.md#live-pair-test) passed two quiz turns, room return and R7 on the Stage 1 screens. The tester confirmed Quizdex was unchanged. The [room checklist](LAN_TEST_STAGE2.md) passed on two devices. The [Stage 3 map checklist](LAN_TEST_STAGE3.md) passed on two devices. Use the [Stage 4 checklist](LAN_TEST_STAGE4.md) for R5. See [automated results and limitations](MULTIPLAYER_VALIDATION.md#automated-evidence-and-limits) before marking a case complete.

The [current test build](LAN_TEST.md) adds competitive battles and same-session recovery. Run prize, XP and W/L checks as previews. Both the [completed-write model](../tests/lan_settlement.lua) and the [native restart worker](../tests/lan_native.lua) are separate from the live game.

## Baseline and setup

Run the existing [single-player suite](DEVELOPMENT.md#run-the-tests) with Lua 5.3 or newer from the repository root.

```sh
lua tests/quizdex.lua
git diff --check
```

That suite uses simulated input, battles and storage. It cannot verify actual LAN discovery, host migration or durable writes on two devices.

For future automated tests, use synthetic parties, deterministic rolls, fake clocks, independent storage per player and a transport that can delay, reorder, duplicate or drop messages. For live checks, use separate devices on the same Wi-Fi, matching engine and mod builds and disposable playthroughs. Record the starting party, levels, XP, HP, status, PP, wallet, record and Quizdex counters on each device. Use distinct topics and different story progress.

## Room and adventure

| Case | Exercise | Expected result |
| --- | --- | --- |
| R1 | Play solo without joining, then try an ordinary link battle. | Existing single-player behaviour and native link rules remain intact. |
| R2 | On Wi-Fi with no external internet, discover a session, join by PIN, leave and rejoin. Repeat with the other device hosting. Try a wrong PIN, fill all eight places and attempt a ninth join. | Discovery is automatic. Both devices can host and rejoin as guests. The playing host counts as one. Wrong PINs and excess players cannot join. |
| R3 | Check each seat including the host starts pending. Confirm 10 seconds or change it within 1–99. Try a guest edit and a replacement in the same seat. During a 10-second turn, change one player’s allowance to 30 seconds. Test a fresh question and retries after a mistake and a timeout. Repeat with a decrease. | Only the host can confirm. Each player needs confirmation to pair and a replacement inherits no setting. Solo timers stay unchanged. Both peers retain 10 seconds for the current countdown and Speed calculation. The next turn uses 30 seconds, including retries. Retries earn no Speed bonus. A decrease follows the same rule. Other players’ timers stay unchanged. |
| R4 | Meet on a route, turn in place, walk through each other, interact with a local sign, enter a building, return, disconnect and rejoin. | Walking avatars without labels appear once on the same map. Correct position and facing, no blocking or stale trainer. Story events, badges and local encounters remain independent. |
| R5 | Send challenges and trade invitations both nearby and remotely. Check local interaction priority and delayed prompts. Decline, then accept a fresh invitation. Cancel after one trade confirmation and repeat with both confirmations. | Declines cause no save changes. Both sides agree on the selected terms. No player joins two activities at once. |
| R6 | Run four independent battles. Repeat with two battles, a trade and two explorers. Include the host in an activity. | Each pair receives only its own actions. Other players and the room remain responsive. |
| R7 | Open Host/Join, switch options, select a room and edit each PIN digit. Back out and return. Scroll the player list in both directions. Check the timer editor, Cancel, Stay in room and both exit confirmations. | On each device the player can identify the selected row, editable digit or action before pressing A, including on first entry and return, without counting button presses. |

## Quiz turns

Use two players with different question banks. Capture the same turn on both devices. Compare the acting trainer, final HP, status, PP and remaining party by trainer identity rather than by screen position.

| Case | Inputs | Expected result |
| --- | --- | --- |
| Q1 | Equal priority. A has Speed 80 and answers correctly in 6 of 30 seconds. B has Speed 100 and answers correctly in 4 of 5 seconds. | A moves first, 112 versus 110. Both receive 2× effectiveness on eligible attacks. Network delay does not change the scores under the proposed local clock. |
| Q2 | Repeat Q1 with A wrong, then correct on the retry. | A scores 80 both times. B goes first each time. A gets ½× then 2×. The hint appears and the retry retains the card and crossed-out choice. Quizdex records one wrong outcome. |
| Q3 | Let a mastered question time out. Retry correctly. | One lost turn, no PP spent on the timeout, same card, no retry bonus. One timeout, unchanged streak and accuracy, and a review after one other result in that topic. |
| Q4 | Try Quick Attack, Counter, paralysis, a Speed stage change and an exact tie. | Native priority wins over timing. Bonuses use modified Speed. Both devices agree on the tie roll and subsequent turns. |
| Q5 | Check a type immunity, a switch, a forced continuation and a replacement after a knockout. | Immunity holds. A grade cannot leak to an unrelated move, the opponent or a replacement. |
| Q6 | Answer four of five first attempts correctly across solo and multiplayer in one topic. Add timeouts and retries. Switch topics and reload. | Adaptive favours harder eligible cards in the first topic. Timeouts and retries add no accuracy samples. Spaced review and mastery survive reload. The other trainer's profile stays independent. |

## Rewards and saves

1. **Team copies.** Use participants above and below level 50. Verify level 50 during play, then compare each original party with its baseline before award effects. No match damage, status or PP use should persist.
2. **Participation.** For a synthetic level span of 2,000 XP, check gains of 200, 300 and 400 in 1v1, 3v3 and 6v6 respectively. Include a winner's Pokémon that entered and fainted, an unused reserve and a losing participant. Only the winner's entrants qualify. In disposable slots check the native HP increase including revival. Interrupt each move-learning and evolution prompt and restart. Verify completed decisions stay saved and unfinished prompts return after both results are confirmed.
3. **Money and records.** Start both wallets at 1,000. Agree on 200. After a win expect 1,200 and 800, one win and one loss. Repeat against the same player and expect 1,400 and 600 with full XP again. Replay the same result message and expect no further change.
4. **Friendly match.** Agree on zero. Check unchanged balances, full participation XP, the personal record and normal Quizdex progress.
5. **Future persistent trade check.** Stage 4 uses disposable samples only. Once recovery is proven in the native save path, use disposable saves. Cancel at final confirmation on one device and verify no exchange. Then confirm on both, restart both games and verify ownership, including a trade evolution where eligible. Repeat while another pair battles.

## Interruptions and recovery

| Case | Disruption | Check |
| --- | --- | --- |
| D1 | Lose one player at the question, answer and turn-resolution screens in separate runs. Return after 59 seconds. | Resume the same match without a second first outcome, action or reward. |
| D2 | Keep one player offline through the 60-second deadline, then reconnect late. | With a strict majority the remaining trainer wins exactly once. Disconnects void the prize. A late join cannot reopen the result. Check that neither wallet changes, even on a late return. |
| D3 | Have the host leave normally, then repeat with abrupt Wi-Fi loss while the host battles. | Another connected player inherits hosting automatically. Preserve timer settings and other pairs. Transfer hosting 48 seconds into a different player’s outage and verify the original deadline holds. The missing host's own battle still uses the 60-second rule. |
| D4 | Interrupt a trade or prize transfer immediately before and after each device saves. Restart in both orders. | Inspect both saves for missing or duplicated Pokémon, repeated awards and money imbalance. One recorded agreement and no applications must cancel on verification. One applied change must stay pending and finish exactly once. Report any unresolved state explicitly. |
| D5 | Disconnect both battlers or split the room into two groups. | Record the observed state on each device. Without a strict majority, pause and [end unresolved battles without rewards](MULTIPLAYER.md#interrupted-play) after 60 seconds. Check for conflicting results before marking recovery complete. |

## Report a run

Record case ID, simulated or live environment, build revisions, device count, steps, expected result, actual result and pass, fail, blocked or untested status. For a failure, include the last agreed turn or trade step and both devices' observations. Keep PINs, personal saves, profiles and imported assets out of reports and commits.
