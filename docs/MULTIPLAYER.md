# Pokequiz multiplayer

**Approved gameplay design · planned feature.** [Pokequiz v0.6.0](https://github.com/adrianIam/gen1recomp-mod/commit/927792a87f1b4caa094c0badec10fee7adc23e11) supports single-player quizzes. It has no multiplayer quiz mode. This document describes the intended experience for friends, families and classrooms.

[Proposed architecture](MULTIPLAYER_ARCHITECTURE.md) · [Implementation roadmap](MULTIPLAYER_ROADMAP.md) · [Test plan](MULTIPLAYER_TESTING.md) · [Validation and handoff](MULTIPLAYER_VALIDATION.md)

## Join an adventure

Multiplayer is optional within the existing Pokequiz mod. Up to **eight players including the host** use separate devices on the same Wi-Fi network. Players discover local sessions automatically and enter a PIN to join.

The host plays normally and has administrative controls. They confirm each player's timer, including their own, before that player can start their first pair test. Each new seat starts at **10 seconds** in the editor. The host can choose **1–99 seconds** and adjust the value during the session. These settings belong to the room and leave solo timers unchanged. Offer **Leave room** to everyone, including the host. Pass hosting automatically when possible.

Players see each other on the same map as walking avatars without names or seat numbers above them. Seat numbers remain in the room list. Players can interact and can walk through one another. Each keeps their own story, badges, inventory and save. Two players can stand in the same Gym even if only one has defeated its leader. Neither player's story events advance the other's game.

## Challenge or trade

Face a nearby player and press **A** to open the invitation menu. Local signs, NPCs and other local actions take priority. Both challenges and trades are also available by selecting a connected player from the room list. Show **Accept** and **Decline** when the recipient is free on the map or in LAN LAB. Wait for battles, dialogue and cutscenes to finish.

The [Stage 4 test](LAN_TEST_STAGE4.md) uses disposable parties only. Keep real trades disabled until recovery is proven. Accepting a trade invitation lets both players choose what to offer. Each must then confirm the specific exchange.

Independent pairs can battle and trade concurrently, including while the host is playing. Other players can keep exploring.

- **Battle.** The challenger proposes 1v1, 3v3 or 6v6 and an amount of in-game money. The opponent can accept or decline those terms. A zero-prize friendly battle still awards full XP and Quizdex progress.
- **Trade.** Both trainers must confirm the exchange. Trading is always available without host approval. A trade exchanges actual Pokémon between saves. The temporary level and restoration rules below apply only to battles.

## Set up a battle

Both players need host-confirmed timers. Check locally that each wallet can both pay and receive the proposed prize in full before team selection. On failure, block the match and allow a new offer, including zero. Never transmit the wallet balance.

Pick exactly the agreed number of different party slots in order. The first pick leads. All party members qualify, including fainted ones. Block undersized parties. Each level-50 copy starts with full HP, no status and full PP including PP Ups.

Choose a move before answering. Every chosen move gets a question. Special moves keep their native effects, with the usual quiz Speed rules and loss of turn on timeout. Switching skips the quiz and preserves any pending retry. Forced actions follow solo rules. A forced continuation can retain the original damage grade only for the same move. It earns no new Speed bonus. Pick a free replacement after a knockout.

## Play a turn

During a battle, a host’s timer change takes effect on the affected player’s **next turn**, including a retry after a wrong answer or timeout. The current countdown and its Speed calculation keep the original allowance. A retry still earns no Speed bonus.

Both teams battle at **level 50** temporarily. Each player answers questions from their own topic using their own adaptive difficulty and spaced review history. A parent studying physics can battle a child practising addition. Opponent level never selects question difficulty.

| Outcome on this turn | Attack | Speed bonus | Next quiz opportunity |
| --- | --- | --- | --- |
| Correct first attempt | 2× | Up to 50% | New question |
| Wrong answer | ½× | None | Show the hint, cross out the choice and retry the same question |
| Timeout | Lose this turn | None | Retry the same question |
| Correct retry after a mistake or timeout | 2× | None | New question |

The multiplier replaces ordinary type effectiveness as in single-player. Immunities still apply. A correct answer does not guarantee a hit. A timeout costs one turn, distinct from forfeiting a disconnected match.

### Turn order

Keep native move priority, including Quick Attack and Counter. For moves of equal priority, start from each Pokémon's effective Speed after stat stages and status effects such as paralysis. For a correct first attempt only, calculate

**Adjusted Speed = effective Speed × (1 + 0.5 × fraction of time remaining)**

The fraction is the player's remaining question time divided by their own allotted time. All other answers use effective Speed unchanged. Higher adjusted Speed acts first. Preserve the engine's shared tiebreaker for equal scores. The bonus lasts for this comparison only.

| Player | Effective Speed | Used / allotted | Time left | Bonus | Adjusted Speed |
| --- | ---: | ---: | ---: | ---: | ---: |
| Physics | 80 | 6 s / 30 s | 80% | 40% | 112 |
| Addition | 100 | 4 s / 5 s | 20% | 10% | 110 |

With two correct first attempts and equal move priority, Physics moves first. If the physics answer was a successful retry, its score would be 80 and Addition would move first.

### Learning progress

Multiplayer, single-player and Practice share each player's [Quizdex history](DEVELOPMENT.md#quizdex-data-and-retries) and [selection rules](DEVELOPMENT.md#question-selection). Record only the first outcome of each fresh question. A wrong answer followed by a correct retry remains 0/1 for accuracy. A timeout preserves the streak, counts separately and schedules review. Retries add no new outcome. The other player's results never enter this history.

## Finish a battle

Restore the real party's pre-battle levels, HP, status and PP before awarding progression. Record the outcome in each player's personal win/loss record. Transfer the agreed prize from the loser to the winner. Repeat wins against the same player earn full rewards.

Only Pokémon on the winning side that actually entered battle earn XP. Use the XP span from each recipient's actual adventure level to the next level. An unused team member earns zero.

| Format | XP per participant | Example for a 2,000 XP level span |
| --- | ---: | ---: |
| 1v1 | 10% | 200 XP |
| 3v3 | 15% | 300 XP |
| 6v6 | 20% | 400 XP |

A disconnected battler has **60 seconds** to reconnect. If they do not return, the remaining player wins. When the missing player was also the session host, transfer hosting independently of the battle's reconnection window.

Round each recipient’s XP to the nearest whole point, with a minimum of one below level 100. Cap XP at level 100. Max-level entrants earn zero. In the disposable save tests, use the engine’s normal increase in current HP when maximum HP rises, even if it revives a fainted party member. Queue normal move-learning and evolution prompts until both results are confirmed. Resume unfinished prompts after restart. A draw or loss of both battlers gives no win, loss, XP or prize. Keep Quizdex outcomes already recorded.

A connected player must confirm a forfeit before leaving an active battle. The opponent wins and the ordinary agreed prize applies. This differs from an expired disconnect, which voids the prize.

## Interrupted play

The longest-connected remaining player inherits hosting, with lower seat number breaking ties. Require a strict majority of the last room to continue. Without one, pause for 60 seconds and end unresolved matches without rewards. This applies to a two-player partition. With a majority, a lone missing battler has 60 seconds to return. On expiry award the win and XP to the remaining player and void the prize on both devices.

If only one device recorded an agreement, cancel it after reconnecting and verifying that neither side applied it. An absent device alone cannot authorize cancellation. A trade or payout interrupted after one side applied the exchange stays pending. Complete the exchange only after reconnection and matching records. Real transfers remain disabled until restart and interruption tests prove recovery. The next test build previews XP, match records and prizes. Only Quizdex saves progress.

## Decisions still open

Confirm any new gameplay choices before implementing them. The [architecture proposal](MULTIPLAYER_ARCHITECTURE.md) distinguishes planned recovery work from tested behaviour.
