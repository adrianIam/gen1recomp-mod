# Stage 2 Wi-Fi test · rooms and timers

**Passed on two devices.** The maintainer reported all two-device checks passed. The full-capacity check is still pending on hardware. Stage 1 already passed on hardware. This build adds numbered players, host-confirmed timers and a room that stays connected while you return to your game.

## Set up

1. Use the same Gen1Recomp build and **the same Stage 2 ZIP** on both devices. Earlier LAN LAB builds cannot see these rooms. Use your own imported game, spare profiles and trusted private Wi-Fi. Internet access is unnecessary.
2. Close both games. Back up saves and move the old `book_battlers` folders outside `mods`, including any custom questions. Copy just the ZIP's `book_battlers` folder into each `mods` folder. Check for `mods/book_battlers/lan_roster.lua` and `manifest.json`. Enable one copy of Pokequiz and disable unrelated mods. Allow local network access on the private network if prompted.
3. Before hosting or joining, check ordinary solo controls and **START → QUIZ**. Note solo timer settings, Quizdex totals and the real party. Avoid solo quizzes and Practice until you have compared those totals after the test. Solo play still records progress.

The room opens a socket only after Host or Join. The temporary PIN, room and seat identifiers, timers, test grades, elapsed times and state checks travel in plaintext. Use the generated PIN only here. Trainer names, saves, questions, answer choices and Quizdex histories stay local. Keep the firewall enabled. No port forwarding is needed.

## Join and confirm both timers

1. On device A select **START → LAN LAB → Host a room**. On B select **Join a room**. Match the six-digit ROOM number and press **A**. Check the **>** cursor and the brackets and underline on the active PIN digit.
2. On B submit **0000**. Expect **Wrong PIN** and just one player on A. Press **B** to dismiss, choose Join again and enter the host's four-digit PIN. Left/Right moves between digits and Up/Down changes the digit. Press **A**.
3. Both should show the same room, **Players 2/8** and **PASS 8/8**. The host should see **Verified 1/1**. PASS counts automatic connection checks. The host is **#1** and the guest is **#2**. Both timers should show **Pending** and **--** in **Players & timers**. Guests can only view them. Check that **Timer required** prevents starting a pair.
4. On A open **Players & timers**, select **#1** and press **A**. Verify the editor starts at **10 seconds**. Press **Up twice** for **30**, then **A** to confirm. Select **#2**, open the editor and confirm the initial **10** with **A**. Left/Right changes by one second, Up/Down by ten, within 1–99. **B** cancels an edit. Check both lists agree and that focus stays visible after each return.
5. Back out of the list. **B on the room screen keeps you connected.** Close the START menu and move around on each device for a minute. Keep both games running. Reopen **START → LAN LAB**. Expect the same room, seats and timers. Each player still has their own map. Shared movement is a later stage.

## Change a timer during play

The pair uses temporary level-50 teams, one fixed move and a disposable Quizdex per device. P1 and P2 follow ready order. They can differ from seat numbers.

1. Have **A** choose **Pair test** first. Once it says **Waiting for partner**, have **B** choose **Pair test**. A should be P1 with **30s** and B should be P2 with **10s**.
2. While the guest lets the first question expire, the host presses **START**, selects **#2** and presses **A**, **Up**, **Up**, **A** to change 10 to **30**. Press **B** to close the list. Both clocks keep running. Have the host submit an answer before their 30 seconds expire. **B** closes any hint. The guest should still time out at **10 seconds**. If editing took too long, repeat with another pair.
3. Compare **SYNC 1/2**. Expect **P1 only**, **P2 timeout** with **17 PP**, and **Timers P1 30s P2 10s**. HP, PP, order, RNG count and the check value should agree on both devices.
4. Press **A** on both. The guest should see the **same question** marked **Retry**, now with **30 seconds**. The host still gets 30 seconds. Answer on both, close any hints and compare **SYNC 2/2**. Expect **Timers P1 30s P2 30s**. A correct retry shows **retry**. Press **A** to return to the same room.

## Leave and check isolation

On B select **Leave room**. Verify the cursor starts on **Stay in room**. Cancel with **B**, then reopen, select **Leave room** and confirm. Wait for A to show **Players 1/8**. Rejoin once. The guest needs fresh confirmation starting at **10 seconds**. The host should still have **30**.

On A select **Close room** and confirm. B should see **Host closed room**. Dismiss with **B**, exit LAN LAB and compare both solo settings, parties and Quizdex totals with the starting values. Close both games to restore the backed-up mod folders.

**Please report** whether the two timer lines matched, whether either device lost the room, and whether any cursor was unclear. Include device and engine versions and any error text. Omit the PIN and personal files.

## Further hardware coverage

- When eight devices are available, fill all seats including the host. Expect **Players 8/8** and **Verified 7/7** on the host. Attempt a ninth join with the correct PIN and expect **Room full**. Change only one confirmed timer and check the other seven stay unchanged on all lists.
- For extra coverage swap hosts, decrease a running allowance and check that the shorter value starts on the next question. Try a correct first answer and a wrong answer followed by a retry.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| No LAN LAB or no Players & timers | Scroll down in START and check the Stage 2 folder and launcher selection. |
| No rooms found | Check matching builds and private Wi-Fi with peer access. Keep the host game running. Discovery uses IPv4 UDP port 47683. Guest networks can isolate devices. |
| Host port busy | Close any other room on that device. |
| Lost signal or Slot still busy | Keep both games running. An unresponsive seat expires after 60 seconds. This test has no host migration or crash recovery. |
| No LuaSocket, No UDP support, State mismatch or Turn unavailable | Record the exact message and last matching turn. Return with B. Check both game builds before retrying. |
