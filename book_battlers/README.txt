POKEQUIZ   |   GEN1RECOMP PLAYTEST   |   0.6.0

This is an experimental, opt-in mod. It contains 36 primary maths questions
and 40 Year 12 physics questions. It needs a working Gen1Recomp installation
with your own supported Red, Blue or Yellow game already imported. No game,
ROM, sprites, music, saved progress or network services are included.

LAN LAB   |   COMPETITIVE BATTLE TEST   |   PQL8

Use the same test build on devices on the same trusted private Wi-Fi.
Back up your mod and saves and use spare profiles. Enable local network
access for the game. Disable unrelated mods for this test.
Open START > LAN LAB. Choose Host a room on one device and
Join a room on the others. Match the ROOM number and press A.
Use Left/Right to move between PIN digits and Up/Down to change the digit
in brackets. Press A. PASS 8/8 means the connection checks passed.

Press B on the main room screen to stay connected and return to the START
menu. Close the menu to explore. Nearby players on the same map appear as
walking avatars without names or numbers. Walk through each other. Your
own player stays visible if you overlap. Each player keeps their own
story progress. Different floors and maps are separate. Remote players
use the walking appearance even while riding or surfing.

Reopen START > LAN LAB to see the room. Choose Leave room and confirm.
A departing host hands the room to the longest-connected player when
possible. Seats stay the same. The new host gets a new PIN for arrivals.
Check Players & timers to see who is marked Host.

INVITATIONS AND TEST TRADES

Face a player on the next square and press A. Local signs, NPCs and
other game interactions take priority. To invite someone on any map,
open LAN LAB > Players & timers, highlight their seat and press SELECT.
The host can still use A to edit a timer. Incoming requests wait through
battles, dialogue and cutscenes. Select Accept or Decline with Up/Down
and A. B declines. The sender can press B to cancel.

Challenge starts a quiz battle. The host must confirm both timers.
Choose 1v1, 3v3 or 6v6. Set a proposed prize with Left/Right to move
and Up/Down to change a digit. Both players must be able to pay or
receive the full amount. Use zero for a friendly match.

Pick in order with A. First pick leads. B undoes. Press A again to
send your team. Bring enough party members for the chosen format.
Even fainted members can join. Only the temporary copies are healed,
restored to full PP and set to level 50. PP Ups use the game's
healing limits. Both players need the same build for this rule.
Choose Fight, then a move.
Answer with the arrows and A. SELECT opens the full question.
Every chosen move asks a question. Special moves keep native effects.
A timeout costs the turn. Switch instead of attacking to keep a retry.
The turn summary uses P1 for the challenger and P2 for the recipient.
Press A to continue. A replacement after a faint is free.

Challenge answers count in your own Quizdex, even after a cancellation.
Only the first outcome of a question counts. XP, cash and W/L are
previews for this match. They do not change your adventure or records.
On a result press SELECT to see XP by original party slot. A exits.
To concede during play, choose Forfeit and confirm. The opponent wins.
The normal prize is included in the preview.

If Wi-Fi drops, leave both games open. Return on the same network with
the same game session within 60 seconds. The clock pauses when the room
detects the loss. With a majority still connected, a missing battler
loses after 60 seconds. Changing hosts keeps the time already missed.
No cash changes on disconnect. Without a majority
(including a two-device split) an unresolved battle ends without rewards.
Answers already recorded in Quizdex remain. A restart or changed network
address cannot resume a match. Host handover and reconnection are tests.

Trade test uses two disposable samples per player. Accept the invitation,
then each choose a sample. Check Give and Get. Cancel is selected first.
Select Confirm trade on BOTH devices to swap. If either cancels before
both confirm, neither sample changes hands. Press A on both results to
finish. The samples are discarded. Normal parties remain untouched.
The native trade session can notify other mods of a test exchange.

PAIR TEST AND TIMERS

Pair test and Challenge require timers. You can explore as soon as you join.
Look for > on the selected action or player. Each player has a number.
The first host is #1. On the host, open Players & timers. Choose a player and
press A. Each new timer starts at 10 seconds. Use Left/Right to change
by 1 or Up/Down by 10, from 1 to 99 seconds. A confirms and B cancels.
Confirm both players before a match, including yourself if playing. Guests
can read the list. A new arrival needs confirmation even on a reused seat.
Room timers stay separate from solo settings.

Choose Pair test on two devices. The first ready player is P1. Use the
arrows to choose an answer, A to commit and SELECT to read. START opens
the player list. The clock keeps running. Host changes apply on the next
turn, including a retry. B closes the current panel or cancels the pair
from the question. Compare both SYNC summaries, including the timers used
that turn. Press A on both devices to advance or return to the room.

The host receives each guest's map ID, position and facing, including
while menus are open. Players on the same map receive each other's
positions and facing. This data, the PIN, seat numbers, timers, grades,
invitation terms, picks and confirmations travel unencrypted. A battle
also sends selected species, DVs, stat experience, moves, PP Ups, actions
and answer times via the host. For handover, verified room members also
receive local network addresses, ports, join order, timer settings,
time since the last heartbeat and active offer details. Names,
unselected party members, wallet,
saves, questions, answer choices and learner histories stay local.

The two-turn test uses disposable level-50 teams with a fixed move.
It awards no XP or prizes and does not change your real team or Quizdex.
Normal solo play still counts. To restore the previous version, close the
game and replace this book_battlers folder with your backup.

UPGRADING FROM PREVIOUS VERSIONS

Pokequiz was previously called Book Battlers. It keeps the book_battlers
folder and internal ID so existing options still work. Quizdex keeps your
0.5.0 results. Earlier versions had no saved learner history. Questions
you tried before 0.6.0 start due for review until you try them again.

Close the game. Move the old book_battlers folder outside mods as a backup,
then install the new folder. If you edited questions.csv, copy your old CSV
into the new folder. Do not leave both copies in mods. Earlier CSV files
still work without changes. If your questions.csv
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
   Pokequiz. Launch the game. If prompted, use APPLY & RESTART.
4. Load a save and open START on the map. Scroll to QUIZ. Use Up and Down
   to pick a setting, Left and Right to change it and B to return. A cycles
   choices or adds five seconds. Changes save immediately. The four Pika
   topics cover fields, circuits, flux and power for Year 12. For longer
   calculations, increase all three timers or use PRACTICE.
5. Choose FIGHT in an ordinary encounter. The question panel names the move.
   All four answers use that move. Before answering, B takes you back to the
   command menu for switching, items, catching or running.

QUIZDEX

Open START > QUIZDEX on the map. Scroll down if needed. The trainer name
comes from this playthrough. The first page counts unique questions seen
and mastered. Each row shows the number mastered in that topic.

Up/Down     Browse topics. Left/Right jumps six rows.
A           Open a topic report. Press A again to see its question cards.
SELECT      On the index, open the trainer report for the whole bank.
Left/Right  Switch report pages or browse the cards for one topic.
SELECT      On a card, filter to Review if available. Press again for all.
A           Read an unlocked card or open the trainer report's guide.
B           Go back one screen.

A fresh question earns one star for a correct first try, up to three.
Three consecutive correct first tries on that question mean mastery.
A wrong first try clears its stars and current run. The best run remains.
A timeout preserves the streak. Review shows questions whose latest
first outcome was a mistake or timeout. The filter only changes the list.

Only the first result on a newly dealt card counts. Reopening it with B,
rereading hints, eliminating choices and retrying cannot add credit.
A timeout uses up the first result and is counted separately. Quitting
a question before submitting or timing out leaves its entry unchanged.
The first recorded result unlocks the prompt. Quizdex never shows the key.

First try is correct first answers divided by all first answers, including
practice. Avg is mean active time for those answers. SELECT reading counts,
time away from the quiz does not. Battle and Practice show answer counts.
The recent strip runs oldest to newest, plus for correct, minus for wrong.
Page 2 groups first answers by difficulty, and shows the previous window
of up to ten answers when space permits. Only currently loaded topics and
questions contribute. Restoring the same topics and IDs restores history.

The profile is written locally after each first outcome using Gen1Recomp's
playthrough storage. Loading an earlier save from the same playthrough
does not rewind this record. On older builds without that storage API,
use the ordinary game SAVE to keep results. UNSAVED means the profile
could not be read or written. Keep the game open and check the mod log.
A failed write is retried on the next fresh result. F10 RESET DEFAULTS
only resets options. No results are sent online.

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
screen also pauses it. Battle menus, animations, forced moves and actions
without a quiz are untimed. PRACTICE has no timer and costs no turn.
Quizdex still records the first result on each new Practice card.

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

START > QUIZ on the map and F10 > Pokequiz > OPTIONS share settings.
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
or press A to add five seconds, up to 99. A change applies to the next
fresh countdown. RESET DEFAULTS restores all Pokequiz options, including
the topic and move settings.

To try timeouts quickly, set SLOW SEC to 2 and choose FIGHT against an
ordinary trainer outside a Gym. Let the two seconds pass. Check for one
missed turn, then choose FIGHT again and answer the same question. Restore
SLOW SEC to 10. Try an ordinary wild battle to check that no clock appears.

HOW QUESTIONS ARE PICKED

Scroll past the three timers to SPACED REVIEW and ADAPTIVE. Both start ON.
Switch either one independently. Changes apply to the next fresh question.
Battle and Practice share results within each topic and playthrough.

SPACED REVIEW mixes unseen questions with reviews. A wrong first answer
or timeout makes the question due after one other result in that topic.
For example, miss a question and get the retry right. Answer another
question in that topic and the missed one can come back for review.

Correct first tries in a row stretch the gap to 3, 7, 15 and then 31
other results. A timeout preserves your streak. Every fresh result counts
towards the gap, including a timeout. Retries and time away do not count.
A small topic can offer an early review if all questions are waiting.
Quizdex saves the schedule. Its Review filter still shows only questions
whose latest first result was a mistake or timeout.

ADAPTIVE uses the last eight first answers in the topic, starting after
five answers. Below 60% correct, easier questions become more likely.
At 80% or higher, harder ones become more likely. Other scores leave
the mix unchanged. Timeouts and retries do not affect this calculation.
Opponent level, damage and timers are independent of these settings.

With SPACED REVIEW off, a wrong choice queues the card for a later
encounter in this session. A timeout alone does not queue it. Turn both
options off for the original shuffle. Quizdex continues to record first
results, so switching either option back on uses your latest progress.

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
The optional QuestionID column accepts a unique ID within a topic. Keep
the ID when editing a prompt and change it for a different question.
Without an ID, Quizdex uses the topic and prompt. Difficulty is optional,
from 1 (basic) to 5 (challenging). Unrated entries appear as Other.
ADAPTIVE uses these estimates. Unrated questions keep a neutral weight.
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

To go back to standard battles, disable Pokequiz in MODS and restart.
That does not undo XP, catches, money or other game progress already saved.

CHECKS

Version 0.6.0 passed simulated checks with Lua 5.3 and 5.4 for review
intervals, difficulty changes, settings, retries and profile upgrades.
No live ROM test was performed for this build.

Version 0.5.0 was tested with simulated battles and displays, including
Quizdex first attempts, streaks, timeouts, pausing, switching profiles,
all 76 questions and storage failure handling. Gen1Recomp's serializer
and storage module were also exercised with an in-memory filesystem.
No live ROM test was performed for this build.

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
