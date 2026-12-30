# Multiplayer architecture proposal

[Gameplay decisions](MULTIPLAYER.md) · [Roadmap](MULTIPLAYER_ROADMAP.md) · [Test plan](MULTIPLAYER_TESTING.md)

**Stage 4 invitation test in progress.** The separate LAN LAB prototype requests `network` and opens a UDP socket when the player selects Host or Join. Two devices passed the [offline Wi-Fi check](MULTIPLAYER_VALIDATION.md#live-wi-fi-result) in both roles. The [paired diagnostic](MULTIPLAYER_VALIDATION.md#live-pair-test) also passed two graded turns and room return. The [two-device room test](MULTIPLAYER_VALIDATION.md#live-room-test) passed with host-controlled timers and background membership. The [map test](MULTIPLAYER_VALIDATION.md#live-map-test) also passed on two devices. The [invitation test](LAN_TEST_STAGE4.md) is next. The newer [battle test](LAN_TEST.md) covers matches, reward previews and same-session recovery. See the [implemented recovery path](DEVELOPMENT.md#recovery-and-settlement-tests). Persistent progression and live transfers remain disabled.

## What the engine already provides

The links below pin the upstream revision inspected for this plan. Record the actual engine revision for each test run. A source review cannot establish compatibility with a player's installation.

| Evidence | Implication for Pokequiz |
| --- | --- |
| The [v0.6.0 manifest](https://github.com/adrianIam/gen1recomp-mod/blob/927792a87f1b4caa094c0badec10fee7adc23e11/book_battlers/manifest.json) requests only `engine_internals`. The [upstream sandbox](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/mods/Sandbox.lua#L41-L88) gates sockets and ENet behind `network`. | The [lab manifest](../book_battlers/manifest.json) adds the network permission. Check permission behaviour in the mod manager and defer network activity until the player opts in. |
| The [native LAN host](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/Net.lua#L429-L436) rejects a second remote peer. [LinkState](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/LinkState.lua#L107-L130) can adopt an already paired connection. | A room for eight needs additional session management. Test a separate connection per pair or an isolated channel through the room. Closing a match must leave the room available. |
| [World actors and map events](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/docs/modding.md#L470-L542) support passable actors, independent steps, placement and interaction. | A remote trainer could be represented locally without replaying the other trainer's story scripts. |
| [Party reconstruction](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/Protocol.lua#L126-L184) accepts a forced level. [Link battles](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/LinkBattle.lua#L225-L242) use copies. | Build the selected rosters at level 50. Retain the mapping to each original party member for participation and XP. |
| [Link battle turn order](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/LinkBattle.lua#L557-L575) calls a mod hook. [Native ordering](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/battle/TurnOrder.lua#L10-L44) handles priority, effective Speed and the shared tie roll. | Prove that both devices can compare adjusted Speed consistently, including when the guest sees the opposite side as the player. |
| The [action message](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/Wire.lua#L225-L238) has no fields for quiz grades or time. | A turn hook alone is insufficient. Prove that quiz outcomes reach both simulations before actions resolve. |
| [Battle completion](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/LinkState.lua#L400-L423) exposes the result and party copies. [Trading](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/link/LinkState.lua#L630-L697) changes the actual party and saves locally. | Keep the two save paths separate. A local autosave gives no guarantee that the other device saved successfully. |

## Proposed responsibilities

Keep the existing `book_battlers` install folder and ID. The following names describe possible Lua modules within that folder. Combine or split them after the feasibility work.

| Candidate files | Responsibility |
| --- | --- |
| `multiplayer.lua`, `network.lua`, `lobby.lua` | Start and stop LAN activity, discover rooms, check PINs and compatibility, maintain membership and host timer settings. |
| `presence.lua`, `challenges.lua` | Draw visible trainers, handle local and remote invitations, negotiate teams and prices, and prevent overlapping commitments by the same trainer. |
| `pvp.lua`, `turn_order.lua` | Run one paired battle and coordinate the quiz, timing, priority and damage calculations on each device. |
| `trading.lua` | Hand a confirmed pair to the native trade flow and return them to the room. |
| `rewards.lua`, `records.lua`, `recovery.lua` | Track participation, apply each result once, recover interrupted activity and transfer hosting. |

### Separate room and match state

In Stage 2 the host assigns numbered seats and sends a versioned list of occupancy, activity and current timers. The [room service](../book_battlers/lan_session.lua) continues to poll while the player returns to their local game. Timers belong to individual joins. The [pair channel](../book_battlers/lan_pair.lua) copies the two confirmed allowances when each turn begins. Each battle or trade has its own identity and two participants. A room host can also play in a match. The room must continue processing membership and other pairs while the host is in a question, menu or trade animation.

In Stage 3, [lan_presence.lua](../book_battlers/lan_presence.lua) sends the host a map ID, pixel coordinates and a facing direction. The host filters each guest's view by map. [lan_world.lua](../book_battlers/lan_world.lua) uses the active overworld draw list and the local walking renderer. A remote player is passable and absent from the NPC list so a local sign or script still receives the A button. The invitation flow uses the unclaimed A interaction and the cell in front of the local player.

Share the minimum presence data needed for map, position, facing and availability. Keep story flags, question text, answer choices and learner histories on the owning device. Check compatibility before a paired activity. Different personal question banks are expected.

### Invitations and trade testing

In Stage 4, the [room host](../book_battlers/lan_invite.lua) accepts a request for a particular player, binds both joins to one offer and checks votes against the offer ID. No host permission is needed for a guest-to-guest exchange. The first valid picks are fixed before either side can confirm. A paired quiz, a pending invitation and a trade each reserve the relevant seats. Room updates continue for everyone.

The [trade adapter](../book_battlers/lan_trade.lua) uses the engine's TradeSession with deterministic temporary parties. The network carries only test choices and votes. The native apply call sees no live game or save. Its completion events still reach the engine event bus. The separate LinkState autosave and evolution path stays disabled. The [interruption findings](MULTIPLAYER_VALIDATION.md#automated-evidence-and-limits) still apply to persistent trades.

### Resolve one turn on two devices

1. Bind both players to the accepted format and prize. At the start of each turn, agree on each player’s current allowance and use it for that turn’s countdown, timing validation and Speed calculation. Apply changes received during the turn on the next turn, including retries. Give the match and each turn stable identifiers so a delayed message cannot resolve a later turn.
2. Deal locally through [deck.lua](../book_battlers/deck.lua). Reuse the card across retries and keep quiz randomness separate from battle randomness. Measure the player's question time locally, excluding network waits.
3. Exchange the committed action, first-attempt or retry status, grade and timing values for the matching turn. Check ranges, ownership and duplicates. A reported grade from a peer is not independently verified by this approach.
4. Resolve only when both sides have the required inputs. Preserve switching, forced actions, move priority, immunity and the shared tie roll. Use the [approved Speed formula](MULTIPLAYER.md#turn-order). An exact comparison of rational scores would avoid inconsistent rounding.
5. Apply each attacker's grade to that attack on both devices, even when the attacker is the remote opponent. Keep first-outcome recording local through [mastery.lua](../book_battlers/mastery.lua). Replayed messages must never record another result.

In the [engine probe](MULTIPLAYER_VALIDATION.md#automated-evidence-and-limits), one timeout at equal Speed caused only one peer to consume the tie roll. With both timeout flags known, the test skipped the roll when only one move remained. Keep the native shared roll for genuine ties.

The current [entry point](../book_battlers/main.lua) excludes link battles. Preserve that path for ordinary links. Verify that a negotiated Pokequiz match can intercept both attacks, handle a lost turn without spending PP and resume after interruption. Document any missing upstream capability before choosing an engine change.

## Recovery and save boundaries

**Hosting.** One approach is to replicate the roster, timer settings and active pair identifiers to potential successors. Give each hosting term a sequence number so late messages from the former host can be distinguished. The agreed policy uses the longest-connected player, seat number to break ties and a strict majority during partitions. Migrating the room must neither restart unrelated matches nor settle them.

**Battles.** Investigate retaining the last agreed turn, pending inputs, local retry card, clocks and battle random state during the 60-second window. A returning player needs to resume without a second answer, turn or payout. A proposed pause would affect only that pair. A host who was battling also has the normal player reconnection window.

**Rewards.** Consider checking both balances and reserving the agreed funds before starting. Track the result and individual award steps by match and original playthrough so a retry after a crash can identify completed work. Use actual level spans and the engine's [level-up and move-learning flow](https://github.com/bryanthaboi/gen1recomp/blob/be8cad3636df7e897daac3a1272b989f97c76e59/src/battle/BattleState.lua#L4909-L4943). Never copy a level-50 match party into a save. Test level-up effects separately from restoration of pre-match health.

**Disposable recovery.** The [experimental journal](../experiments/lan_journal.lua) is outside the mod. Each synthetic slot stores a local plan bound to the playthrough, operation and confirmed terms. After both plans exist, the party or reward changes and the applied receipt share one native save. A recovered side waits for a matching receipt before releasing the result. A one-sided agreement can be cancelled only after the other side records that it never applied it. Terminal IDs prevent a delayed agreement from starting again. A pending prompt stays attached to its party slot until its native callback and the new party state are saved together.

**Limits.** The [interrupted-write probe](MULTIPLAYER_VALIDATION.md#automated-evidence-and-limits) reproduced a duplicate Pokémon after just one native trade save in either write order. A winner cannot directly update an absent loser's save. Test recovery with disposable saves, including a restart after only one side has written. A disconnect win voids the prize. A transfer already interrupted during a save must wait for the two matching records. Treat unresolved transfers as a release risk.
