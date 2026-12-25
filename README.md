# Book Battlers

Book Battlers turns single-player battles in [Gen1Recomp](https://github.com/bryanthaboi/gen1recomp) into four-choice quizzes. It includes 36 primary maths questions, and you can use the same spreadsheet format for other subjects.

## Install v0.3.1

1. Set up Gen1Recomp with your own supported copy of Red, Blue or Yellow. Back up your save before trying the mod.
2. Download the repository using **Code → Download ZIP** and extract it.
3. With the game closed, copy the [book_battlers](book_battlers/) folder into the game's `mods` directory. Check that `mods/book_battlers/manifest.json` exists. When upgrading, keep a copy of your customised `questions.csv`.
4. Enable **Book Battlers** in the launcher's **MODS** menu. In the game, open **F10 → Book Battlers → Options** to select a topic and set the timers.

## Play

Choose **Fight** to see a question. A correct answer gives the attack a 2× matchup. A wrong answer shows the question with a hint and gives the attack a ½× matchup. Type immunities still apply. If time runs out, the player misses a turn without spending PP.

| Encounter | Default time |
| --- | --- |
| Ordinary wild encounter | Untimed |
| Ordinary trainer | 10 seconds |
| Rival or any Gym opponent | 5 seconds |
| Elite Four, Champion or legendary encounter | 3 seconds |

## Add questions

Edit [questions.csv](book_battlers/questions.csv) locally and save it as UTF-8 CSV. Keep the header row, enter four distinct choices and put the correct letter in the **Correct** column. The game shuffles the answers. Restart the game to load your changes.

See the [full play guide](book_battlers/README.txt) for controls, practice mode, move selection and troubleshooting.
