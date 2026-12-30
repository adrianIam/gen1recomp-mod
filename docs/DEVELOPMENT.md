# Pokequiz development guide

Use `main` for new work. [Book Battlers 0.4.0](https://github.com/adrianIam/gen1recomp-mod/commit/429d53661222f5dade30ab143679a8629de96fe5) added the in-game quiz settings and clearer question layout. [Pokequiz 0.5.0](https://github.com/adrianIam/gen1recomp-mod/commit/4199f13aebf30ac1d3bb6c288b5c936c918445d5) kept those features and added Quizdex. Pokequiz 0.6.0 adds [spaced repetition and adaptive difficulty](#question-selection).

## Planned multiplayer integration

The [multiplayer specification](MULTIPLAYER.md) records the agreed LAN gameplay. The separate LAN LAB prototype passed a two-device offline Wi-Fi check. Read the [results, menu focus issue and next checks](MULTIPLAYER_VALIDATION.md) alongside the [architecture proposal](MULTIPLAYER_ARCHITECTURE.md), [roadmap](MULTIPLAYER_ROADMAP.md) and [test plan](MULTIPLAYER_TESTING.md). The [battle lab](#lan-lab-diagnostic) is a test build based on the solo release.

In v0.6.0, `supported` in [main.lua](../book_battlers/main.lua) excludes link battles. Removing that check alone would leave the two devices without a shared quiz result. A future match needs to coordinate both attacks and the turn order while keeping each trainer's question selection and Quizdex recording local. Check the [engine integration points](MULTIPLAYER_ARCHITECTURE.md#what-the-engine-already-provides) against the installed build first.

## Run the tests

Run the suite from the repository root with Lua 5.3 or newer.

```sh
lua tests/quizdex.lua
```

Expect `Quizdex tests passed`. The [test script](../tests/quizdex.lua) loads the mod directly. It simulates input, a clock, graphics, storage and a battle. It runs without a ROM, launcher, additional Lua packages or build step.

The suite parses both banks, checks question identity, review gaps and difficulty weights, exercises first attempts and retries, switches playthroughs, simulates storage errors and navigates Quizdex and the shared settings. It cannot confirm rendering, actual audio, damage rolls or save persistence in the running game. The [screens in the README](quizdex.png) use simulated results.

## Where to make a change

All runtime files live in [book_battlers](../book_battlers/). Gen1Recomp loads [main.lua](../book_battlers/main.lua) through the [API 2 manifest](../book_battlers/manifest.json). The entry point reads modules with `mod:read`, loads the banks, defines options and connects the screens and battle hooks.

| Task | Start here | What to check |
| --- | --- | --- |
| Change when a quiz opens | [main.lua](../book_battlers/main.lua) | `supported` and `ready` guard entry. `attach` wraps one battle's `chooseMenu`, `chooseMove` and `enterCommandMenu`. `detach` restores only wrappers still owned by this mod. |
| Change move selection or grading | [attacks.lua](../book_battlers/attacks.lua) and [quiz_damage.lua](../book_battlers/quiz_damage.lua) | Trace the selected move through `battle.turn_started`, `battle.move_used`, `battle.damage` and `battle.turn_ended`. |
| Adjust deadlines or response time | [timers.lua](../book_battlers/timers.lua) | `tier` classifies encounters. Countdown and active reading time are separate. Check expiry before processing input. |
| Edit questions or scheduling | [questions.lua](../book_battlers/questions.lua) and [deck.lua](../book_battlers/deck.lua) | `Q.read` validates CSV, `Q.deal` shuffles answers, and `D.next` uses `M.history` and the two selection switches to choose a card. |
| Change profile data or reports | [mastery.lua](../book_battlers/mastery.lua) and [quizdex.lua](../book_battlers/quizdex.lua) | `M.record` writes first outcomes. `M.report` aggregates the active bank when the screen opens. The screen owns navigation and filtering. |
| Edit settings, prompts or hints | [settings.lua](../book_battlers/settings.lua) and [view.lua](../book_battlers/view.lua) | START → QUIZ uses the option definitions in `main.lua` and the engine's `ManagerState.setOption`. F10 is the fallback. Quizdex shares text layout and paging. |
| Diagnose overworld music in a battle | [music.lua](../book_battlers/music.lua) | Check `src.core.Music`, the imported song catalogue and late map-music events. Leave victory music and playback ownership with the engine. |

## Follow one turn

1. **Open the card.** In the default FIGHT mode, choosing Fight opens the quiz. QUIZ → AUTO opens it at the command menu when moves are automatic. MOVE → AUTO prefers attacks that avoid immunity, then higher base power, then slot order. MOVE → PICK lets the player choose first. All four answers refer to the same move. Link, Safari, tutorial, ghost and other unsupported encounters follow the engine's normal flow.
2. **Read or leave.** SELECT opens the full question and highlighted choice while the clock runs. B from the answer grid keeps the card and remaining time for that turn. A covering menu pauses the clock. At zero, the player loses the turn without spending PP or crossing out a choice. The card returns with a fresh clock.
3. **Commit the answer.** A correct answer clears the card. A wrong answer crosses out that choice, shows the question with the hint and keeps the card for another try. Dismissing the committed hint plays the turn. In Practice, START at a supported battle menu opens an untimed question and answering costs no turn.
4. **Apply the grade.** For the matching player attack, the quiz replaces ordinary type effectiveness with 2× for correct or ½× for wrong. Immunity still wins. Move power, stats, same-type bonus, critical hits and the random roll still matter. A correct answer can miss. Only a forced continuation of the same move can carry a pending grade into another turn.

## Quizdex data and retries

The same question can appear on many **deals**. A deal begins when `Q.deal` creates a new card. `card.recorded` lets the first outcome count exactly once, even if the player reopens the card or answers again after a hint. Battle and Practice both contribute.

| First outcome | Accuracy and mean answer time | Current streak | Quizdex Review |
| --- | --- | --- | --- |
| Correct | Include | Add one. Mastery starts at three. | Remove |
| Wrong | Include | Reset to zero. Keep the best streak. | Include |
| Timeout | Exclude. Count separately. | Preserve | Include |
| Leave before an outcome | No change | No change | No change |

For example, a wrong answer followed by a successful retry leaves **0/1** in the report. A correct first answer on the next fresh deal makes it **1/2**. A mastered question can also be in Review after a timeout.

Three mechanisms affect what the player sees again.

- **Same battle.** The current card retains its choice order and crossed-out answers across retries.
- **Fresh deal.** [Spaced review](#spaced-repetition) uses saved results. When spacing is off, `deck.miss` queues a wrong selection once for a later encounter in the same session. A timeout alone does not enqueue it. Changing spacing modes on a fresh deal rebuilds that topic's in-memory queue.
- **Quizdex Review.** This filter reads the latest first outcome from the profile. Browsing the list has no effect on the deck.

### Storage and compatibility

The local `quizdex/profile` record belongs to a playthrough. Version 1 stores a serial number and entries keyed by question UID. Each entry holds answer and timeout counts, total active answer time in milliseconds, current and best streaks, Practice answer count, last outcome and up to 20 signed answer sequence numbers. Their signs encode correct or wrong. Reports combine them in sequence order across the current bank.

Version 1 now accepts two optional fields. `turns[topic]` counts first outcomes including timeouts, and `entries[uid].at` holds the topic counter at that question's latest result. These counters advance even with both switches off. A v0.5.0 profile keeps its statistics and streaks. Previously seen questions without `at` enter the due pool. `M.history` rebuilds the eight-answer window from the active topic's signed sequences on first use. The window stays in memory, separate from the 20-answer report.

With `mod.storage`, the mod writes after each fresh result. Loading an earlier save from the same playthrough keeps that history. Older hosts use `mod.save` under `quizdex` and require an ordinary game save. The newer path can import a copy when the dedicated record is missing.

Keep unreadable or unknown profile versions intact. On read failure the mod tracks the session in memory. A failed write displays **UNSAVED** and the next fresh result retries the write. F10 resets options only.

## Edit the question banks

The required [maths bank](../book_battlers/questions.csv) has 36 questions. The optional [Pikachu Storm bank](../book_battlers/question_sets/Pikachu-Storm-Year12.csv) has 40 Year 12 physics questions. `main.lua` loads these two paths explicitly. A local topic replaces the entire bundled topic of the same name. A malformed optional pack logs a warning and is skipped.

- Use UTF-8 CSV with `Topic,Question,A,B,C,D,Correct,Hint`. Give four distinct choices and the original answer letter. A hint may be blank. Keep IDs and difficulty ratings on bundled rows. Update the test's expected total when adding or removing questions.
- Quizdex uses the exact topic and `QuestionID`. Without an ID it uses the topic and lowercased prompt. Renaming a topic, changing an ID or adding an ID to a legacy row changes the lookup key. Reordering rows keeps history. Reports include only questions in the active bank.
- A `Difficulty` integer from 1 to 5 groups results. Unrated questions appear under **Other**. Adaptive also uses this rating as a selection weight.
- State assumptions and units in the prompt. Put the givens first, then a full stop, a space and the final question ending in `?`. The green highlight appears when the two parts fit in five lines. Check both the answer grid and SELECT reader.
- For Pikachu Storm, keep the Pokémon connection explicit. Separate sourced facts from simplified physics assumptions in the existing metadata columns. Prefer mental arithmetic or conceptual reasoning at Year 12 level. Check that only one answer is defensible before shuffling.

## Playtest in Gen1Recomp

Use the [installation steps](../README.md#install-v060) and a spare playthrough. Only the `book_battlers` folder goes in `mods`. Back up any edited CSV first. The host, game data and saves stay outside this repository. Record the host build, game version and any other enabled mods with a bug report.

1. **Menus and sound.** Open START → QUIZ, change a setting and verify it in F10. Enter a wild battle and a trainer battle. Check the map, battle and victory tracks in sequence. On returning to the map, open START → QUIZDEX and back out with B.
2. **Timers.** Check the defaults of no clock for ordinary wild encounters, 10 seconds for ordinary trainers, 5 for any Gym trainer or pre-Champion rival, and 3 for the Elite Four, Champion, Articuno, Zapdos, Moltres or Mewtwo. Temporarily set Trainers to 2 seconds. Let SELECT time out and verify one lost turn, unchanged PP and the same choices on reopening. Restore the setting.
3. **Moves and display.** Try AUTO and PICK. Check a long physics prompt, a wrong-answer hint, a crossed-out choice, a type immunity and a charged move. Verify the opponent's next attack and a trainer's next Pokémon do not inherit the grade.
4. **Profile.** Use the one-question check below to test scoring and persistence.

### One-question check

For a predictable test, use a disposable installed copy. With the game closed, temporarily replace its `questions.csv` with the following two lines. Select **Check** as the topic.

```csv
Topic,Question,A,B,C,D,Correct,Hint,QuestionID,Difficulty
Check,What is 2 + 2?,3,4,5,6,B,Count two more than two.,CHECK-01,1
```

1. Select Practice and enter an ordinary wild battle. Press START, answer incorrectly once, then pick **4** on the retry. Choose by value because the positions shuffle.
2. Return to the map. Open START → QUIZDEX and select **Check**. Expect one seen, zero mastered, **0/1** correct and one Review entry.
3. In another wild battle, press START for each of three fresh questions. Answer **4** first each time. Expect **3/4**, three stars and an empty Review list.
4. Save, restart and reopen the same report. Confirm the results persist. Switch to a fresh playthrough and check that **Check** starts unseen. Close the game and restore the original CSV.

## Question selection

These rules apply to fresh deals in Battle and Practice. **Spaced review** (`spaced`) and **Adaptive** (`adaptive`) default to `on` in both START → QUIZ and F10 → Pokequiz → Options. Turning both off restores the original shuffle and session miss queue.

### Spaced repetition

Count intervening first outcomes in the **same topic and playthrough**. Count a fresh deal once when the player answers or times out. Opening a card, backing out, reading a hint or retrying cannot advance the schedule. Playing another topic or spending time away leaves the interval unchanged.

| First outcome | Other questions before the card is due |
| --- | --- |
| Wrong | 1 |
| Timeout | 1, with the current Quizdex streak preserved |
| First consecutive correct answer | 3 |
| Second consecutive correct answer | 7 |
| Third consecutive correct answer | 15 |
| Fourth and subsequent consecutive correct answers | 31 |

For example, a wrong first answer on A followed by a correct retry still schedules A for early review. After a fresh outcome on B in that topic, A is due. A correct first answer on that fresh deal moves A to a gap of three. The existing same-card retry remains available immediately.

A question is due when `turns[topic] >= entry.at + gap`. Use the current Quizdex streak for the gap after a correct answer. When both unseen and due questions exist, even topic counters draw from due cards and odd counters draw from unseen cards. When only one group has cards, use that group. Multiply each due card’s base weight by one plus the number of overdue results, capped at 32.

If neither group has cards, draw early. Multiply each waiting card's weight by `floor(32 / remaining)`, where `remaining` is the number of intervening results still needed. Skip the most recently answered card unless the topic has only one question.

The Quizdex Review filter is independent of the schedule. For example, a correctly answered question can come due without appearing in Review.

### Adaptive difficulty

Use the most recent **8 first answers** from the selected topic in the current playthrough. Wait for **5 answers** before applying a preference. Combine Battle and Practice and exclude timeouts and retries. Use the actual fraction correct before display rounding.

| First-try accuracy | Selection preference |
| --- | --- |
| Below 60% | Favour easier questions |
| 60% to below 80% | No adjustment |
| 80% or higher | Favour harder questions |

For example, after five answers, 2/5 favours easier questions, 3/5 leaves selection unchanged and 4/5 favours harder questions. Once there are nine answers, the oldest drops out of the window.

For harder draws, the base weight equals the CSV rating (1 to 5). Easier draws use `6 - rating`. Neutral draws and unrated cards use 3. These weights apply within the selected group. With spacing off, queued misses come first, followed by weighted draws that skip the last card when possible. Neutral draws and topics with no variation use the original shuffle when spacing is off. The quiz uses its own random stream. Opponent level, timers, damage, mastery and reported accuracy are independent of these preferences.

### Selection checks

- Exercise both features together, each alone and both off. Verify that START → QUIZ and F10 show the same values.
- Check the interval boundaries, a wrong answer followed by a successful retry, and a timeout on a mastered card. Verify that a restart preserves the schedule and switching topics or playthroughs isolates progress.
- Test the five-answer minimum, both accuracy thresholds and the rolling window. Cover single-card, single-rating and unrated banks.
- Load an existing v0.5.0 profile and simulate storage failures. Confirm that prior results survive and battles remain playable.

For a live spacing check, use a fresh topic containing three questions. Miss the first in Practice, complete the retry, then answer a second question correctly. The next deal should bring back the first question. The third question is still unseen and the topic counter is even. Verify the two switches below Finals on the game display and confirm persistence after restarting.

## LAN LAB diagnostic

Follow the [two-device guide](LAN_TEST.md) for the live check. This test build adds the manifest's `network` permission. Selecting Host or Join in [lan_screen.lua](../book_battlers/lan_screen.lua) opens a nonblocking IPv4 UDP socket. The screen owns the socket until B on the main room screen hands it to [lan_session.lua](../book_battlers/lan_session.lua). Its `core.update` wrapper polls a hidden room only for the original game and save and always delegates to the engine. Reopening LAN LAB reclaims that room. Leaving, a return to title, save replacement and session end release it. A room error closes the socket and is shown on return. The lab leaves native link handlers alone. [lan_lab.lua](../book_battlers/lan_lab.lua) has no game, storage or party reference.

Only matching `PQL8` builds participate. The guest broadcasts a discovery request once per second. Only private, link-local and loopback IPv4 sources are accepted. The host replies with a room ID. A guest sends a temporary PIN to its chosen host in plaintext. This is a trusted-network diagnostic. The PIN helps players select the intended room and provides no protection from someone monitoring the network.

The host checks up to seven guests independently. Both peers check the exact fixture strings and compute the expected outcome with [lan_turn.lua](../book_battlers/lan_turn.lua). The scripted cases exercise proportional Speed bonuses with different timers, retries, wrong answers, priority, either or both timeouts, and a genuine tie. This probe reports a tie without consuming battle randomness. It never changes the link battle handlers.

[lan_roster.lua](../book_battlers/lan_roster.lua) initially assigns seat #1 to the host and #2–8 to guests. After handover the seat number stays with its occupant and the Host label moves. Each heartbeat includes the recipient seat, a revision and eight three-character entries for status and seconds. A zero time means pending. Guests reject stale, conflicting and malformed updates. The next full list can repair a lost update. [lan_lobby.lua](../book_battlers/lan_lobby.lua) displays up to five rows and scrolls to keep the cursor visible. The editor holds the original join object so a new occupant cannot inherit an open edit.

Every seat needs host timer confirmation before Pair test or Challenge. Invitations work independently. The editor starts at 10 seconds with a 1–99 range. The room never writes these values into solo options. START during a pair opens the list. A host edit uses the same controls there. The question clock continues and the list consumes input so a confirmation cannot also submit a quiz answer.

The guest retries a join for up to ten seconds. After joining, four seconds of silence displays a warning. At 60 seconds of silence the lab expires the peer. Short interruptions can recover on the same socket. A deliberate leave passes hosting directly when possible. Reconnecting after a restart or endpoint change is unsupported.

### Shared map presence

[lan_presence.lua](../book_battlers/lan_presence.lua) accepts a guest's own position only from the verified endpoint for that join. The host sends each guest one complete list of the other players on the same map. Each entry uses eight ASCII characters for a seat, two three-digit hexadecimal pixel positions and a facing. This fits all seven peers in the 120-byte presence limit. Map IDs use 1–48 uppercase letters, digits or underscores. Coordinates range from 0 through 4095 pixels per axis. Only in-bounds positions on the active map are drawn.

Motion updates run at about 12 Hz. Unchanged messages repeat after a second to repair loss. Sequence numbers reject reordered updates. A new local map visit and roster revision invalidate old views. Four seconds without fresh reports hides stale positions. Movement never renews a room seat or advances a pair. Guests can be on the same map while the host is elsewhere. The host sees all positions in plaintext.

[lan_world.lua](../book_battlers/lan_world.lua) reads the overworld under menus, interpolates small movements and snaps large corrections. While the room runs in the background, it inserts passable objects only into the live Gen 1 draw list. It borrows the local walking renderer without a name or number overlay. This avoids runtime NPC creation, script movement, collision, local talk targets and random draws. Rebuilding a map, losing a peer or leaving the room removes those display objects by identity. Crossing between distinct maps requires both players to reach the same map before they can see each other again. The test uses the walking pose for all remote movement.

### Invitations and disposable parties

[lan_session.lua](../book_battlers/lan_session.lua) listens for `world.interacted` with kind `none` during a joined game update. The engine resolves signs, local NPCs and other interactions first. The [field check](../book_battlers/lan_world.lua) then matches the visible actor on the target tile. If players overlap, it opens the list for an explicit choice. Incoming prompts wait for an idle overworld or available LAN LAB screen. In Players & timers, SELECT on another seat opens the same [invitation controls](../book_battlers/lan_requests.lua) without changing A on the host's timer editor.

[lan_invite.lua](../book_battlers/lan_invite.lua) ties each command to the sender's endpoint and join attempt. The roster revision used to select the target must include that particular occupant. A host-issued offer ID binds later votes to both joins, the selected format and the proposed amount. The test editor uses six digits starting at zero. Both clients check local wallet bounds before choosing teams. No wallet changes. The host repeats the latest numbered state to each participant. Duplicate commands and stale replies cannot repeat a confirmation. A pending invite, accepted trade or Pair test prevents a second activity. On departure an unfinished offer ends. Dismissing a result releases that player's seat for another activity.

[lan_trade.lua](../book_battlers/lan_trade.lua) creates two temporary samples per seat. The engine's strict unpacker builds the party. Both peers lock in their sample picks, review the resulting exchange and vote again. Only two positive votes let TradeSession finish. Its apply method runs once with no game argument on an in-memory party. It can emit `pokemon.received` and `trade.completed`, so disable unrelated mods during the test. No participant data from a save is serialized. The test omits autosave, evolution and persistent ownership. Real trade recovery remains unresolved.

### Competitive matches

[lan_match.lua](../book_battlers/lan_match.lua) checks the team rules revision, engine version, battle data fingerprint, format and prize before the [team picker](../book_battlers/lan_match_view.lua). [lan_team.lua](../book_battlers/lan_team.lua) encodes only the selected species, moves, PP Ups, DVs and stat experience. Copies use the engine's `Pokemon.maxPP` including the seven-point cap per PP Up. The original slot mapping stays local. [lan_exchange.lua](../book_battlers/lan_exchange.lua) relays one committed payload per player and sequence through the host. Only duel and handover data can exceed 120 bytes, with a 1200-byte datagram limit. The previous result stays available while the next exchange is incomplete. The host captures timers when both players are ready for a turn.

[lan_action.lua](../book_battlers/lan_action.lua) checks move legality against the same snapshot on both devices and derives retries from earlier commitments. The local challenge uses the ordinary Quizdex and deck. [lan_battle.lua](../book_battlers/lan_battle.lua) runs both commands through a private LinkBattle, tracks entrants, and compares both actions, order, RNG draw count, active slots, winner and engine signatures. Free replacements are exchanged together. [lan_rewards.lua](../book_battlers/lan_rewards.lua) calculates previews against original party slots and level spans. No preview writes a save.

[lan_matches.lua](../tests/lan_matches.lua) drives eight loopback clients through four concurrent matches using the pinned upstream fixtures. It exercises dropped and duplicated packets, a voluntary switch between a wrong answer and its retry, timeout with a timer change, replacements, end results and independent Quizdex writes. The second round combines two 3v3 matches, one disposable trade and two moving trainers after the host changes. The sandbox suite also plays a challenge via button input and verifies both original saves on every frame.

### Recovery and settlement tests

[lan_recovery.lua](../book_battlers/lan_recovery.lua) computes a strict majority, selects the oldest join with a seat tie-break and freezes the local question clock during a detected interruption. [lan_handoff.lua](../book_battlers/lan_handoff.lua) sends snapshots of verified seats, LAN endpoints, admission order, timers, elapsed time since each last heartbeat and open invitations. Members of a trusted room can see this information, including test picks and votes. No team payloads or learner data are in the snapshot.

On Leave room the host names a successor. After silence, peers exchange votes tied to the last roster revision and hosting term. A candidate needs more than half the last verified membership. Without a majority the room pauses and expires after 60 seconds. A new host keeps its seat and UDP socket, generates a new PIN and opens a discovery listener on the standard port. The successor converts elapsed milliseconds into local times so a previously missing player keeps the original grace window, subject to packet delay. A new vote establishes fresh contact. A half-joined device stays outside the vote count even when silent. Each participant resends its last completed exchange so a slower peer can retrieve the missing reply. The original host can reconnect on its original endpoint. The two-turn diagnostic ends on a leadership change. Never rely on the lab to tolerate untrusted participants, simultaneous topology changes or a game restart.

[lan_recovery.lua](../tests/lan_recovery.lua) in tests simulates datagrams, time and partitions. [lan_settlement.lua](../tests/lan_settlement.lua) is a separate disposable model. It saves the local operation and receipt together, blocks conflicting work until the peer records match, then completes missing writes on reload. It assumes a completed file write is intact. It never loads a real save. This test cannot authorize native trades or awards.

### Local checks

Run from the mod repository root with Lua 5.3 or newer. Only the UDP test requires LuaSocket. It binds to loopback and redirects discovery to the host's local port.

```sh
lua tests/quizdex.lua
lua tests/lan_lab.lua
lua tests/lan_udp.lua
lua tests/lan_recovery.lua
git diff --check
```

The first two suites cover single-player regression, both lab screens, scripted order, dropped and duplicate packets, stale joins and simulated pauses of 59.9, 60 and 60.1 seconds. The loopback test covers wrong PIN and ninth join rejection, eight matching rosters, scrolling, rejoining, stale editor rejection, four pair channels with synthetic state checks, one isolated timer change, eight same-map participants, two separate map groups, independent invitations, a busy target, a seat replacement, departure after one confirmation and port reuse. A single machine cannot validate Wi-Fi broadcast delivery or the operating system's local network prompt.

### Optional engine probe

Use a separate checkout of [Gen1Recomp at be8cad3](https://github.com/bryanthaboi/gen1recomp/tree/be8cad3636df7e897daac3a1272b989f97c76e59). Run [lan_engine.lua](../tests/lan_engine.lua) from that checkout's root with Lua 5.3 and the absolute path to this mod repository. Only the upstream test fixtures are used.

```sh
MOD=/absolute/path/to/gen1recomp-mod
POKEPORT_DATA_DIR=tests/fixture_data lua5.3 "$MOD/tests/lan_engine.lua" "$MOD"
```

The control deliberately forces the single-player flinch into a link battle. Expect desync warnings in those 24 trials on the pinned revision. The experimental hook supplies both timeout flags in advance and skips a tie roll when only one move remains. The 96 test turns check equal random draw counts, mirrored state and unchanged PP on forfeited moves. The paired check below tests delivery separately.

The final checks inspect in-memory save snapshots. On this revision, stopping after the first native trade write duplicates one trainer's Pokémon in both write orders. A model of two separate writes for a 100-unit prize can create or lose 100 units at the same boundary. These are failure demonstrations. No prize code or trade recovery is installed by the lab. Keep live transfers out of playtesting until recovery has been verified.

### Paired engine check

From the same Gen1Recomp checkout with LuaSocket installed, run these scripts. They use loopback sockets only. The sandbox test uses the upstream fixture species and attack under the lab identifiers. Warnings about optional fixture assets and missing font glyphs are expected.

```sh
MOD=/absolute/path/to/gen1recomp-mod
POKEPORT_DATA_DIR=tests/fixture_data lua5.3 "$MOD/tests/lan_paired.lua" "$MOD"
POKEPORT_DATA_DIR=tests/fixture_data lua5.3 "$MOD/tests/lan_screens.lua" "$MOD"
POKEPORT_DATA_DIR=tests/fixture_data lua5.3 "$MOD/tests/lan_world.lua" "$MOD"
POKEPORT_DATA_DIR=tests/fixture_data lua5.3 "$MOD/tests/lan_matches.lua" "$MOD"
lua5.3 "$MOD/tests/lan_settlement.lua" "$MOD"
```

Expect 105 mirrored trials, two pairs on four sockets with increases and decreases across fresh questions and retries, and a sandbox screen pass. The sandbox checks background visibility, nearby and remote invitations, native test exchanges, cancellation, unchanged serialized playthroughs, live timer edits, both SYNC summaries and cleanup. The [two-world test](../tests/lan_world.lua) uses synthetic maps with the pinned controller, collision, field draw path, two local sockets and two in-memory saves. It checks crossing, local sign priority, the unclaimed interaction, delayed prompts, map rebuilds, session cleanup and the unchanged local save during a remote warp and departure. See [results and limits](MULTIPLAYER_VALIDATION.md#stage-2-room-results). The test compares draws directly in the mirrored trials. The live summaries compare the order, draw count and engine signatures. No mod files need to be copied into the engine for these tests.

- [lan_pair.lua](../book_battlers/lan_pair.lua) adds a two-turn test to the room. Two ready testers occupy P1 and P2 in receipt order with one fixed attack. The host copies both confirmed timers when the second player joins the pair and again when both advance. The repeated turn request carries the two limits in milliseconds. Each client keeps its first valid copy for countdown, input validation, Speed and the SYNC summary. Pairing is independent of which participant hosts the room.
- The host binds each request to a joined endpoint, room, join attempt, request number, pair and turn. It keeps each side's first valid slot, grade, retry bit and elapsed/allowed milliseconds. Both sides must acknowledge receiving the two inputs before either is released. Repeated requests return current state. Both state digests must agree before advancing. Leaving a pair retains the room socket. The PIN and messages are plaintext and the host trusts reported grades.
- [lan_quiz.lua](../book_battlers/lan_quiz.lua) uses the local topic, deck, timer and an in-memory Quizdex. Only card time contributes to Speed. Reading a hint, waiting on the network and resolving the queue happen after commitment. A timeout or wrong answer retains the card on turn two. The lab discards all test history on return.
- [lan_battle.lua](../book_battlers/lan_battle.lua) uses a private game table and level-50 copies. Each instance attaches order, move and damage callbacks only during its lifetime. It advances the native link queue in bounded steps and compares canonical P1/P2 signatures. No other link session, game stack or live party is reused. No lab code settles persistent trades or rewards.

### Disposable native restarts

From the pinned engine checkout, use Python 3.9 or newer and Lua 5.3. Set `LUA` to override the Lua executable. The second command needs LuaSocket and permission to bind IPv4 loopback. Both drivers create temporary directories and remove them at exit.

```sh
MOD=/absolute/path/to/gen1recomp-mod
python3 "$MOD/tests/lan_native.py"
python3 -B "$MOD/tests/lan_peers.py"
```

- [The journal](../experiments/lan_journal.lua) runs only with synthetic fixture data and a marked test playthrough. It stores both the local receipt and the corresponding mutation in one native save. On write failure discard the in-memory game and reload before reporting state. A missing partner cannot authorize a payout, trade or cancellation. If only one device prepared, the other saves a cancellation first. With two matching preparations the missing application can finish. No subsequent transaction starts while a prompt is pending.
- [The native worker](../tests/lan_native.lua) mounts one disposable volume at a time through the engine's filesystem seam. It uses `Game:writeSave`, `SaveData.load`, strict `TradeSession`, the installed XP preview calculation, native stat updates, move selection and headless evolution callbacks. It adds one trade evolution and a fourth move to the in-memory fixtures. No ROM, player directory or real mod profile is opened.
- [The restart driver](../tests/lan_native.py) starts a fresh Lua process after each deliberate exit. It interrupts writes to the backup, staging file and main file, after main removal, after writing the new main and after returning from the save. Across two write orders, two restart orders, six saves and three operations there are 432 cases. Three interruptions inside prompts and six during prompt saves bring the total to 441.
- [The peer test](../tests/lan_peers.py) runs two independent Lua workers with separate roots. A Python relay on loopback drops, duplicates and reorders [receipts](../experiments/lan_receipt.lua). It injects a mismatched fingerprint, withholds the first writer's preparation and restarts that worker after application. A separate run starts with only one preparation. The receipt contains the side, phase and the engine's fingerprint of the agreed terms. The fingerprint detects mismatches and provides no authentication.

These experiments stay outside `book_battlers/`. Both workers know the same synthetic agreement at setup. There is no live peer identification, real offer transport, startup lock on a pending adventure, or recovery from loss of every valid copy of a slot. Process exit with files flushed is different from physical power loss. Keep real rewards and transfers disabled.
