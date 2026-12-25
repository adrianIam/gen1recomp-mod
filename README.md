# Book Battlers

Book Battlers turns single-player battles in [Gen1Recomp](https://github.com/bryanthaboi/gen1recomp) into four-choice quizzes. It includes 36 primary maths questions and 40 Year 12 physics questions in [Pikachu Storm](book_battlers/question_sets/Pikachu-Storm-Year12.csv).

## Install v0.4.0

1. Set up Gen1Recomp with your own supported copy of Red, Blue or Yellow. Back up your save before trying the mod.
2. Download the repository using **Code → Download ZIP** and extract it.
3. With the game closed, copy the [book_battlers](book_battlers/) folder into the game's `mods` directory. Check that `mods/book_battlers/manifest.json` exists. When upgrading, keep a copy of your customised `questions.csv`.
4. Enable **Book Battlers** in the launcher's **MODS** menu. After loading your save, open **START → QUIZ** on the map. Scroll down if needed. Pick a topic with Left or Right. The four **Pika** topics are Year 12 physics. You can switch back to maths at any time between encounters.

## Quiz settings

Use Up and Down to choose a row. Left and Right change the value. A cycles choices or adds five seconds. Changes save immediately. B returns to the START menu. **F10 → Book Battlers → Options** shares these settings and includes Reset Defaults.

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

See the [full play guide](book_battlers/README.txt) for controls, practice mode, move selection and troubleshooting.
