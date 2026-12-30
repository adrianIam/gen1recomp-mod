# Pokequiz

> **LAN battle test based on v0.6.0.** Use matching test builds on trusted private Wi-Fi and follow the [two-device checklist](docs/LAN_TEST.md). Open **START → LAN LAB** to host or join. Press **B** to stay connected on your map. Face a player on an adjacent square and press **A**, or highlight another seat in **Players & timers** and press **SELECT**. Local objects and NPCs take priority.
>
> **Recovery test (PQL8).** Choose **Leave room** to hand over hosting. Keep the game open during an interruption. With two devices a Wi-Fi split has no majority. A timeout of 60 seconds ends an unresolved battle without rewards. Host election after a sudden loss needs at least three devices. Verified room members receive local addresses and ports for handover.
>
> **Challenge** runs 1v1, 3v3 and 6v6 with healed level-50 copies. PP Ups follow the engine’s healing limits. Use the same build on both devices, including this PP fix. The host confirms both timers first. Pick your team in order, choose a move and answer a question. **Challenge answers count in your local Quizdex.** XP, records and cash are previews. **Trade test** uses disposable samples. The two-turn **Pair test** still uses disposable learner history. Disable other mods and use spare playthroughs for testing. Physical tests have passed through Stage 3. The [Stage 4 invitation checklist](docs/LAN_TEST_STAGE4.md) remains separate.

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

Both battle and practice contribute. Each fresh question records its first outcome only. Retries after a mistake or timeout do not add another result. Timeouts are separate from accuracy. Quizdex saves locally per playthrough. Your v0.5.0 results carry over.

## How questions are picked

In **START → QUIZ**, scroll past the timers to find **Spaced review** and **Adaptive**. Both start on. Change either one independently here or in **F10 → Pokequiz → Options**. The next fresh question uses the new settings.

- **Spaced review** mixes new questions with reviews. After a wrong answer or timeout, the question is due after one other result in that topic. Correct first tries stretch the gap to 3, 7, 15 and then 31 results. If every question is waiting, the game can offer an early review.
- **Adaptive** uses up to eight recent first answers in the topic. After five answers, accuracy below 60% favours easier questions and 80% or higher favours harder ones. Timeouts don't affect difficulty. Every rating stays in play.

Battle and Practice share progress per playthrough. A retry keeps the same card and leaves the schedule alone. Neither option changes the timer or damage. Turn both off for the original shuffle and session-only miss queue. See the [selection rules](docs/DEVELOPMENT.md#question-selection).

## Install v0.6.0

Upgrading from Book Battlers? The name is now **Pokequiz**. The installation folder and internal ID remain `book_battlers` to keep your settings. Replace the old folder with the new one. Only install one copy.

1. Set up Gen1Recomp with your own supported copy of Red, Blue or Yellow. Back up your save before trying the mod.
2. For solo v0.6.0, download the repository from `main` using **Code → Download ZIP**. For the LAN battle test, extract the matching test ZIP on each device.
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

The optional **QuestionID** column identifies each question within its topic. Keep the same ID when editing its wording. Give a new question a new ID. Without one, Quizdex uses the topic and prompt. **Difficulty** is an optional rating from 1 to 5. Quizdex groups results by rating. Adaptive uses these estimates when picking questions. Unrated questions keep a neutral weight.

See the [full play guide](book_battlers/README.txt) for controls, practice mode, move selection and troubleshooting.

## Development

Start from `main` for Pokequiz and Quizdex. The [development guide](docs/DEVELOPMENT.md) maps the Lua modules, explains how retries and learner profiles work, and includes a repeatable playtest. [AGENTS.md](AGENTS.md) gives Codex the project conventions and checks for making changes.

### Tests

Run `lua tests/quizdex.lua` from the repository root with Lua 5.3 or newer. The tests use simulated battles, input, graphics and storage. They do not require a ROM.
