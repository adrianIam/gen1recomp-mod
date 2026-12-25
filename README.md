# Pokequiz

Pokequiz turns single-player battles in [Gen1Recomp](https://github.com/bryanthaboi/gen1recomp) into four-choice quizzes. It includes 36 primary maths questions and 40 Year 12 physics questions in [Pikachu Storm](book_battlers/question_sets/Pikachu-Storm-Year12.csv).

## Quizdex

Open **START → QUIZDEX** on the map. Your trainer's index shows how many questions you've tried and how many you've mastered in each topic. A question starts as **???**. Answer it correctly on the first try three times in a row to earn all three stars. A wrong first try resets its streak. A timeout leaves it intact.

![Four simulated Quizdex screens showing the topic index, topic stats, trainer report by difficulty and a mastered question](docs/quizdex.png)

*Simulated screens with sample results. A new profile starts empty.*

| From | Press | Result |
| --- | --- | --- |
| Topic index | Up or Down, then A | See first-try accuracy, response time, timeouts and recent results for one topic |
| Topic index | SELECT | Open the trainer report for all active topics |
| Either report | Left or Right | Switch between progress and accuracy by difficulty |
| Trainer report | A | Read the guide |
| Topic report | A | Browse individual questions with Left or Right |
| Question entry | SELECT | Toggle the review list when there are missed or timed-out questions |
| Unlocked entry | A | Read the full prompt, best streak and timeout count |
| Any page | B | Go back |

Both battle and practice contribute. Each fresh question records its first outcome only. Retries after a mistake or timeout do not add another result. Timeouts are separate from accuracy. Quizdex saves locally per playthrough. Previously played versions had no stored results to import.

## Planned question selection

**These features are planned for a future update.** In v0.5.0, wrong answers queue a question for a later encounter in the same session. Difficulty ratings only affect reports.

- **Spaced repetition** will bring mistakes and timeouts back sooner and leave longer gaps between successful reviews. Quizdex will save the schedule for each playthrough.
- **Adaptive difficulty** will use recent first answers in the selected topic to favour easier or harder questions. Battle and Practice will both count. Timers and damage will stay the same.

Both features will default to on. Players will be able to switch each one off separately in START → QUIZ or F10. See the [agreed scheduling rules](docs/DEVELOPMENT.md#planned-question-selection).

## Install v0.5.0

Upgrading from Book Battlers? The name is now **Pokequiz**. The installation folder and internal ID remain `book_battlers` to keep your settings. Replace the old folder with the new one. Only install one copy.

1. Set up Gen1Recomp with your own supported copy of Red, Blue or Yellow. Back up your save before trying the mod.
2. Download the repository using **Code → Download ZIP** and extract it.
3. With the game closed, copy the [book_battlers](book_battlers/) folder into the game's `mods` directory. Check that `mods/book_battlers/manifest.json` exists. When upgrading, keep a copy of your customised `questions.csv`.
4. Enable **Pokequiz** in the launcher's **MODS** menu. After loading your save, open **START → QUIZ** on the map. Scroll down if needed. Pick a topic with Left or Right. The four **Pika** topics are Year 12 physics. You can switch back to maths at any time between encounters.

## Quiz settings

Use Up and Down to choose a row. Left and Right change the value. A cycles choices or adds five seconds. Changes save immediately. B returns to the START menu. **F10 → Pokequiz → Options** shares these settings and includes Reset Defaults.

For multi-step physics questions, try **Practice** first. Press START at the battle command menu to practise without a timer. For timed battles, adjust the three timers to allow enough working time.

## Play

In the default mode, choose **Fight** to see a question. The green strip highlights what to find below the given information. SELECT opens the full question and highlighted answer. The timer keeps running. A correct answer gives the attack a 2× matchup. A wrong answer shows the question with a hint and gives the attack a ½× matchup. Type immunities still apply. If time runs out, the player misses a turn without spending PP.

| Encounter | Default time |
| --- | --- |
| Ordinary wild encounter | Untimed |
| Ordinary trainer | 10 seconds |
| Rival or any Gym opponent | 5 seconds |
| Elite Four, Champion or legendary encounter | 3 seconds |

## Add questions

Edit [questions.csv](book_battlers/questions.csv) locally and save it as UTF-8 CSV. Keep the header row, enter four distinct choices and put the correct letter in the **Correct** column. The game shuffles the answers. Restart the game to load your changes. The mod also loads Pikachu Storm if present. A topic in your own file takes priority over a bundled topic with the same name.

The optional **QuestionID** column identifies each question within its topic. Keep the same ID when editing its wording. Give a new question a new ID. Without one, Quizdex uses the topic and prompt. **Difficulty** is an optional rating from 1 to 5. These ratings are estimates for the report and have no effect on battles or question selection.

See the [full play guide](book_battlers/README.txt) for controls, practice mode, move selection and troubleshooting.

## Development

Start from `main` for Pokequiz and Quizdex. The [development guide](docs/DEVELOPMENT.md) maps the Lua modules, explains how retries and learner profiles work, and includes a repeatable playtest. [AGENTS.md](AGENTS.md) gives Codex the project conventions and checks for making changes.

### Tests

Run `lua tests/quizdex.lua` from the repository root with Lua 5.3 or newer. The tests use simulated battles, input, graphics and storage. They do not require a ROM.
