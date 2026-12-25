BOOK BATTLERS   |   GEN1RECOMP PLAYTEST   |   0.4.0

This is an experimental, opt-in mod. It contains 36 primary maths questions
and 40 Year 12 physics questions. It needs a working Gen1Recomp installation
with your own supported Red, Blue or Yellow game already imported. No game,
ROM, sprites, music, saved progress or network services are included.

UPGRADING FROM PREVIOUS VERSIONS

Close the game. Move the old book_battlers folder outside mods as a backup,
then install the new folder. If you edited questions.csv, copy your old CSV
into the new folder. Do not leave both copies in mods. This version keeps
the same CSV format and timer settings as 0.3.1. If your questions.csv
is a copy of the previous physics pack, use the new default questions.csv
to see both maths and the updated physics pack. Keep your old file backed up.

The hint screen shows the question above the shaded hint. Press A for
more pages and Left to reread earlier text. On the last page, A continues
the turn. B skips the remaining pages and continues the turn immediately.

The mod declares engine_internals because it calls Gen1Recomp's music
player and uses its mod settings writer. If the map track
continues, check the game log for a missing track or playback warning.
The mod includes no music files.

FIRST PLAY

1. In the desktop launcher use Manage > Open folder to find the game save
   directory. Close the game and launcher. For the first trial, use a spare
   save or make a backup. Quiz wins award real game progress.
2. Unzip and put the book_battlers folder in the save directory's mods folder.
   Create mods if needed. Check for mods/book_battlers/manifest.json.
   With a source checkout you can instead put the folder in its mods directory.
   Install just one copy.
3. Reopen the launcher. Open MODS, choose the game under Show for, and enable
   Book Battlers. Launch the game. If prompted, use APPLY & RESTART.
4. Load a save and open START on the map. Scroll to QUIZ. Use Up and Down
   to pick a setting, Left and Right to change it and B to return. A cycles
   choices or adds five seconds. Changes save immediately. The four Pika
   topics cover fields, circuits, flux and power for Year 12. For longer
   calculations, increase all three timers or use PRACTICE.
5. Choose FIGHT in an ordinary encounter. The question panel names the move.
   All four answers use that move. Before answering, B takes you back to the
   command menu for switching, items, catching or running.

ANSWER TIMERS

Encounter                                           Default
Ordinary wild encounter, including Snorlax           No timer
Ordinary trainer outside a Gym                       10 seconds   Slow
Rival before the Championship                        5 seconds   Fast
Any trainer or leader inside a Gym                   5 seconds   Fast
Elite Four or Champion                               3 seconds   Extra fast
Articuno, Zapdos, Moltres or Mewtwo                  3 seconds   Extra fast

The timer starts when all four answers appear. Read the remaining seconds
beside the move name. The bar below it shrinks as time passes. The timer
uses real seconds even if you change game speed. SELECT opens the full text
and keeps the timer visible and running. Press A before it reaches zero.

If time runs out, the game displays "Time's up!" and the player flinches
for one turn. No move is used, no player PP is spent and no answer is
crossed out. The opponent takes its normal action. If you can keep battling,
the same question returns with the same choices and a full countdown at
the next opportunity to answer. A previous wrong choice stays crossed out.

Choosing an answer stops the clock. Take as long as you need to read a
wrong-answer hint. Selecting a previously crossed-out choice only reopens
the hint and does not stop the clock or spend the turn.

Before submitting, B pauses the countdown when you leave the question.
Reopening it on the same turn resumes the remaining time. The settings
screen also pauses it. Battle menus, animations, forced moves, actions
without a quiz and the unscored PRACTICE mode are untimed.

QUIZ TURNS

Right answer     The game shows Correct! and uses a 2x matchup on a hit.
Wrong answer     Read the hint. A or B continues the turn at a 0.5x matchup.
                 The same question returns next time you can answer, with
                 that choice crossed out. Choose another answer.
Immunity         A normally immune target takes no damage either way.
                 If no attack can connect by type, look for the Immune
                 warning. Back out to switch or use a different action.

The answer replaces the player's ordinary weakness or resistance, including
double weaknesses and resistances. It cannot cancel immunity. Level, stats,
move power, same-type attack bonus, screens, critical hits, damage variation,
accuracy, status and PP follow the engine. A correct answer can still miss.
A wrong answer can still knock out a weakened opponent. The opponent follows
the normal type chart, speed, priority and turn rules. A knockout or a status
condition may prevent a combatant from acting.

AUTO ranks eligible moves by base power, highest first. It skips disabled and
empty slots, prefers attacks that can affect the target and breaks ties by
move order. It does not predict accuracy, critical hits or the damage roll.
Self-Destruct and Explosion ARE eligible. Watch for the Self-KO warning and
press B before confirming if you want to switch. The normal self-KO effect
can cost you the battle, including on a wrong answer.

Charged moves use the same answer on release. Forced continuation turns follow
the game. Moves with no normal damage calculation, such as status moves,
fixed-damage moves, Counter and one-hit KOs, stay on the normal move menu if
there is no eligible attack. With all PP exhausted the normal Struggle move
can carry the quiz result. A move's ordinary side effects still apply.

CONTROLS

Use the D-pad or arrow keys to highlight an answer. Press A (Z or Enter) to
confirm. The letters on the four cells are labels. SELECT (Tab) shows the full
question and highlighted answer. A advances long text, left goes back a page.
B (X or Backspace) backs out before answering. Once you submit a wrong answer,
B dismisses its hint and plays the turn. Remapped controls follow the game.

QUIZ AND F10 SETTINGS

START > QUIZ on the map and F10 > Book Battlers > OPTIONS share settings.
Use F10 for Reset Defaults or if the settings writer is unavailable.
The original F10 Mod Manager and the launcher still control activation.
The timer rows Trainers, Gym / rival and Finals correspond to SLOW SEC,
FAST SEC and EXTRA FAST SEC in F10.

TOPIC       Choose maths, one of the four Pika topics or a topic
            from your own file.
QUIZ        FIGHT opens a quiz after you choose Fight. This is the default.
            AUTO opens the quiz at the command menu with automatic moves.
            PRACTICE keeps regular battles. Press START (Escape) at a
            supported battle menu for a question that costs no HP or PP.
MOVE        AUTO uses the strongest eligible move. This is the default.
            PICK opens the normal move list first. Choose an ordinary attack
            to get a question. Use this to try a weaker move before catching.

SLOW SEC, FAST SEC and EXTRA FAST SEC set the three durations independently.
Scroll down past MOVE. Use Left or Right to change a duration by one second
or press A to select a number from 1 to 99. A change applies to the next
fresh countdown. RESET DEFAULTS restores all Book Battlers options, including
the topic and move settings.

To try timeouts quickly, set SLOW SEC to 2 and choose FIGHT against an
ordinary trainer outside a Gym. Let the two seconds pass. Check for one
missed turn, then choose FIGHT again and answer the same question. Restore
SLOW SEC to 10. Try an ordinary wild battle to check that no clock appears.

A missed question is prioritised at the next encounter on that topic, even
if the battle ended before you could retry. Review history lasts for this
play session. The browser game's profiles and stars remain separate.

OTHER SUBJECTS

Close the game. Keep a backup of questions.csv, then edit it in a spreadsheet
or replace it with your own copy from the browser prototype. Use UTF-8 CSV.
One file can contain many topics. A fresh launch reads the new file.
The optional question_sets/Pikachu-Storm-Year12.csv adds four topics.
When two topics have the same name, questions.csv takes priority.

Up to five lines fit above the answers. Write the facts first, then a
full stop and a space, then the question ending in a question mark.
When both parts fit, the final question appears on a green background.
State assumptions in the question itself. Save hints for solving steps.

Keep the headings Topic, Question, A, B, C, D, Correct, Hint.
Give each row a topic name and four different answers. Put the original letter
A, B, C or D in Correct. The game reshuffles the answers. Hint can be blank.
For example, this is one valid row for an English topic.

Words,Which word means small?,Huge,Tiny,Wide,Loud,B,Think of a little ant.

Use short topic names and concise choices on the small screen. Use SELECT to
read clipped text. If the mod fails to load, look in the F10 manager for an
error, fix the indicated row and restart. Restore the original CSV if needed.

LIMITS AND RECOVERY

Only supported single-player encounters are targeted. Link battles, the
catching tutorial, Safari, ghost, special no-catch and forced actions keep
their normal behaviour. The practice shortcut is available only when the
engine reports a safe command menu. Test without other battle mods first.
This prototype wraps three methods on each eligible battle instance. A future
engine update or another battle mod can change that interface.

To go back to standard battles, disable Book Battlers in MODS and restart.
That does not undo XP, catches, money or other game progress already saved.

CHECKS

Version 0.4.0 was checked with simulated input and graphics, including
both CSV files, all 76 questions, menu navigation and the Gen1Recomp
settings writer. No live ROM test was performed.

Version 0.3.1 was checked with simulated audio and graphics.
The following checks applied to version 0.3.0.

Tested in Lua 5.4 against selected Gen1Recomp development modules at commit
33878e12449bdb3ee989f273329018e1553ba11e with synthetic battle data. Checks
covered the F10 option handlers, all eight Gym maps, trainer classes, the
four legendary encounters, timeout at zero, same-card retries, both speed
orders, PP and the native flinch message. Other checks covered mod loading,
answer shuffling, the native turn queue, hit sounds and message selection,
immunity, hints, charged moves, self-KO, money and XP.
The damage check compared 7,680 combinations of
rules, levels, move powers, rolls, stats, same-type bonuses and critical hits
with native weakness or resistance calculations. It also checked immunities.

No live ROM playthrough was performed. Timing input, rendering, audio output,
transitions, ROM data and some device and party services were simulated.
Use a spare save to check the display, animations, catching and
multi-opponent trainer battles.

Project and installation guide
https://github.com/bryanthaboi/gen1recomp
https://github.com/bryanthaboi/gen1recomp/wiki/Getting-Started
