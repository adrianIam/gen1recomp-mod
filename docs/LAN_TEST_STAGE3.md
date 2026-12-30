# Stage 3 Wi-Fi test · meeting on the map

**Passed on two devices.** The maintainer reported all two-device checks passed. This checks movement, map changes and local story progress. The Stage 2 room and timer checklist already passed on two devices.

## Set up

1. Use the same Gen1Recomp build and **the same Stage 3 ZIP** on both devices. Earlier LAN LAB builds cannot see these rooms. Use your own imported games, disposable playthroughs and trusted private Wi-Fi. Internet access is unnecessary.
2. With the games closed, back up your saves and move the old `book_battlers` folders outside `mods`, including custom questions. Copy just the ZIP's `book_battlers` folder into each `mods` folder. Check for `mods/book_battlers/lan_world.lua` and `manifest.json`. Enable one copy of Pokequiz and disable unrelated mods. Allow local network access on the trusted network if prompted.
3. Choose a town both saves can visit, with a nearby building and a clear path. Use different badge counts if possible. Note each trainer's badges, story progress, party and Quizdex totals. Avoid encounters, solo quizzes and Practice during the comparison. Normal solo play still changes your save.

The room sends the host your current map ID, position and facing, including while the room menu is open. The host relays positions and facing to others on the same map. These updates, PIN, seat numbers, timers and test messages travel in plaintext. Trainer names, badges, story flags, parties, questions, answer choices and learning histories stay local. No port forwarding is needed.

## Meet and move

1. On device A choose **START → LAN LAB → Host a room**. On B choose **Join a room**, match the six-digit ROOM number and press **A**. Enter the four-digit PIN with Left/Right to move and Up/Down to change a digit. Press **A**.
2. Wait for **PASS 8/8** and **Players 2/8**. **No timer confirmation is needed to explore.** Confirm timers only if you also want to use Pair test.
3. On both devices press **B** on the main room screen and exit the START menu. Stand a few steps apart on the **same map** within view. Each screen should show the other player as a walking avatar without a name or number. The numbered list remains in LAN LAB.
4. Leave A still. On B tap each direction to turn, then walk a short path and stop. Check facing, movement and final position on A. Switch roles. A slight delay is normal. The local controls should stay responsive.
5. Walk straight through one another, including standing on the same tile. Your own player should remain visible during overlap. Step apart again and check that only one copy of each player appears. Try a normal sign or local conversation while the other player moves nearby.

## Change maps and leave

1. A enters the building. B stays outside. Check that A disappears outside and B is absent inside. B follows A. Both should appear once inside. Exit in reverse order and meet again. If the building is a Gym, each device should retain its own leader and badge progress.
2. On A reopen **START → LAN LAB**. Leave the room menu open while B moves. Press **B** on A and return to the map. Confirm B is at the new location. The room should still show the same two players.
3. On B choose **Leave room** and confirm. A should see B disappear and **Players 1/8** in LAN LAB. Rejoin once. Look for exactly one other player. Have A **Close room** and confirm. Check that B's remote player disappears. Reopen LAN LAB on B to dismiss any closure message.
4. Compare both trainers' badges, story progress, parties and Quizdex totals with the starting values. Close the games and restore your backed-up mod folders when finished.

**Please report** whether both devices could see each other, turn, cross paths, enter and leave the building, and disconnect cleanly. Mention any sticking, duplicates or unexpected story changes, the map and which device hosted. Include device and engine versions if available. Omit the PIN, personal details and game files.

## What to check if something goes wrong

| Symptom | Check |
| --- | --- |
| No rooms | Check for `lan_world.lua` on both devices. Keep both games active on the same private Wi-Fi with peer access. Discovery uses IPv4 UDP port 47683. |
| Room joined but nobody visible | Leave the menu on both devices using B. Stand a few tiles apart on the same side of a map boundary. Different maps and floors are separate, even if part of another map is visible at the screen edge. |
| A player disappears | Check the room for lost signal. Four seconds without position updates can hide a player. A seat expires after 60 seconds without room contact. |
| Problems after a map change | Note the two locations, whether either player was using a menu and whether reopening LAN LAB restored normal movement. |

This build tests walking avatars. It does not reproduce bike, surfing or other special poses. Challenges, trades, automatic host transfer and persistent rewards are later stages. Eight-device capacity still needs separate hardware coverage.
