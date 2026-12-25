# Pokequiz development guide

Use `main` for new work. [Book Battlers 0.4.0](https://github.com/adrianIam/gen1recomp-mod/commit/429d53661222f5dade30ab143679a8629de96fe5) added the in-game quiz settings and clearer question layout. [Pokequiz 0.5.0](https://github.com/adrianIam/gen1recomp-mod/commit/4199f13aebf30ac1d3bb6c288b5c936c918445d5) kept those features and added Quizdex. Both changes are in `main`.

## Run the tests

Run the suite from the repository root with Lua 5.3 or newer.

```sh
lua tests/quizdex.lua
```

Expect `Quizdex tests passed`. The [test script](../tests/quizdex.lua) loads the mod directly. It simulates input, a clock, graphics, storage and a battle. It runs without a ROM, launcher, additional Lua packages or build step.

The suite parses both banks, checks question identity, exercises first attempts and retries, switches playthroughs, simulates storage errors and navigates Quizdex. It cannot confirm rendering, actual audio, damage rolls or save persistence in the running game. The [screens in the README](quizdex.png) use simulated results.

## Where to make a change

All runtime files live in [book_battlers](../book_battlers/). Gen1Recomp loads [main.lua](../book_battlers/main.lua) through the [API 2 manifest](../book_battlers/manifest.json). The entry point reads modules with `mod:read`, loads the banks, defines options and connects the screens and battle hooks.

| Task | Start here | What to check |
| --- | --- | --- |
| Change when a quiz opens | [main.lua](../book_battlers/main.lua) | `supported` and `ready` guard entry. `attach` wraps one battle's `chooseMenu`, `chooseMove` and `enterCommandMenu`. `detach` restores only wrappers still owned by this mod. |
| Change move selection or grading | [attacks.lua](../book_battlers/attacks.lua) and [quiz_damage.lua](../book_battlers/quiz_damage.lua) | Trace the selected move through `battle.turn_started`, `battle.move_used`, `battle.damage` and `battle.turn_ended`. |
| Adjust deadlines or response time | [timers.lua](../book_battlers/timers.lua) | `tier` classifies encounters. Countdown and active reading time are separate. Check expiry before processing input. |
| Edit questions or scheduling | [questions.lua](../book_battlers/questions.lua) and [deck.lua](../book_battlers/deck.lua) | `Q.read` validates CSV, `Q.deal` shuffles answers, and `D.next` selects from a topic's review queue or shuffled pool. |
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
- **Later encounter.** A wrong selection calls `deck.miss` and queues the question once for a different encounter on that topic. A timeout alone does not enqueue it. This queue lives in memory and resets when the deck is rebuilt.
- **Quizdex Review.** This filter reads the latest first outcome from the profile. Browsing the list has no effect on the deck.

### Storage and compatibility

The local `quizdex/profile` record belongs to a playthrough. Version 1 stores a serial number and entries keyed by question UID. Each entry holds answer and timeout counts, total active answer time in milliseconds, current and best streaks, Practice answer count, last outcome and up to 20 signed answer sequence numbers. Their signs encode correct or wrong. Reports combine them in sequence order across the current bank.

With `mod.storage`, the mod writes after each fresh result. Loading an earlier save from the same playthrough keeps that history. Older hosts use `mod.save` under `quizdex` and require an ordinary game save. The newer path can import a copy when the dedicated record is missing.

Keep unreadable or unknown profile versions intact. On read failure the mod tracks the session in memory. A failed write displays **UNSAVED** and the next fresh result retries the write. F10 resets options only.

## Edit the question banks

The required [maths bank](../book_battlers/questions.csv) has 36 questions. The optional [Pikachu Storm bank](../book_battlers/question_sets/Pikachu-Storm-Year12.csv) has 40 Year 12 physics questions. `main.lua` loads these two paths explicitly. A local topic replaces the entire bundled topic of the same name. A malformed optional pack logs a warning and is skipped.

- Use UTF-8 CSV with `Topic,Question,A,B,C,D,Correct,Hint`. Give four distinct choices and the original answer letter. A hint may be blank. Keep IDs and difficulty ratings on bundled rows. Update the test's expected total when adding or removing questions.
- Quizdex uses the exact topic and `QuestionID`. Without an ID it uses the topic and lowercased prompt. Renaming a topic, changing an ID or adding an ID to a legacy row changes the lookup key. Reordering rows keeps history. Reports include only questions in the active bank.
- A `Difficulty` integer from 1 to 5 groups results. Unrated questions appear under **Other**. The rating currently affects reporting only.
- State assumptions and units in the prompt. Put the givens first, then a full stop, a space and the final question ending in `?`. The green highlight appears when the two parts fit in five lines. Check both the answer grid and SELECT reader.
- For Pikachu Storm, keep the Pokémon connection explicit. Separate sourced facts from simplified physics assumptions in the existing metadata columns. Prefer mental arithmetic or conceptual reasoning at Year 12 level. Check that only one answer is defensible before shuffling.

## Playtest in Gen1Recomp

Use the [installation steps](../README.md#install-v050) and a spare playthrough. Only the `book_battlers` folder goes in `mods`. Back up any edited CSV first. The host, game data and saves stay outside this repository. Record the host build, game version and any other enabled mods with a bug report.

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

## Possible next work

For 0.5.0, prioritise a live check of profile persistence and readability on the game display. The following ideas remain unimplemented.

| Idea | Decision to make before implementation |
| --- | --- |
| Spaced repetition | Choose whether intervals count encounters, questions or elapsed time, and how timeouts affect scheduling. |
| Opponent-linked difficulty | Decide how enemy level weights the available difficulty ratings and how to handle a small or unrated topic. |
| Adaptive difficulty | Choose the performance window and minimum evidence needed to change question selection. Decide how it interacts with opponent level. |
