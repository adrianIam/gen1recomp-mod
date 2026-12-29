# Pokequiz Wi-Fi test

**Next manual check · R7 and paired turns.** Allow about five minutes on two devices. Use matching Stage 1 builds. The earlier Wi-Fi check already passed. Join once to reach the new **Pair test**. There is no need to swap hosts or repeat the old rejoin exercise.

## Result reported 29 December 2026

**Passed on two devices without internet access.** On [build 5034979](https://github.com/adrianIam/gen1recomp-mod/commit/5034979f387b5f8fc2982e347c8c5efaa09a43d4), each device displayed **PASS 8/8 turns** as host and again as guest. The room appeared automatically, rejoining worked and the tester reported no errors. The original two-device connectivity check is complete.

**Menu focus needs device verification.** This build adds a cursor and inverted focus to actions and rooms, brackets and an underline to the PIN digit, and an outline to the selected quiz answer. See the [full results and implementation handoff](https://github.com/adrianIam/gen1recomp-mod/blob/8775fb8bd71c00c05444666ec65e88783937e9e8/docs/MULTIPLAYER_VALIDATION.md) for R7 and remaining multiplayer tests.

## Before you start

1. Use two devices on the same trusted, private Wi-Fi. Both need a working Gen1Recomp installation with your own imported game. Use the same Gen1Recomp build and disable unrelated mods on both. Automated tests used `be8cad3` with fixtures. Record your actual engine versions.
2. Close the game on both devices. Back up your saves, then move any existing `book_battlers` folder outside `mods`. Keep your customised question files with that backup.
3. Extract the same test ZIP on both devices. Copy only its `book_battlers` folder into `mods`. Check for `mods/book_battlers/lan_pair.lua` and `mods/book_battlers/manifest.json`. There should be just one copy of the mod.
4. Enable **Pokequiz** under **MODS**. This build requests network permission. If prompted by your operating system, allow local access on the trusted private network only. Use a test profile and reach the map. Scroll down in **START** to **LAN LAB**.

The lab opens its socket when you choose Host or Join. The four-digit PIN travels unencrypted to the selected host. Use the generated PIN only for this test. The lab sends room and pair identifiers, test actions, grades, retry flags, timing and state checks in plaintext. The room host relays the pair messages. Names, actual parties, saves, questions, answer choices and Quizdex histories stay local. Leave your firewall enabled. No internet server or port forwarding is needed.

## Check focus and join

Before opening LAN LAB, pick a familiar topic in **START → QUIZ** on each device. Different topics work. Note your Quizdex counters. Use disposable playthroughs.

On **both** devices, identify the selected action before pressing A. Move between Host and Join, open Join and press B. Check that the cursor returns to Join. On the guest, check the room number, enter the PIN screen and move through all four digits. Press B once and verify the same room is focused. Reopen the PIN screen. Report any place you need to count presses or rely on colour alone.

1. **Device A** — Select **Host a test** and press **A**. Leave the room screen open. It shows a six-digit ROOM number and a separate four-digit PIN.
2. **Device B** — Select **Join a test** and press **A**. Wait up to ten seconds. If several rooms appear, use Up or Down to match Device A's ROOM number. Press **A**.
3. **Device B** — Use Left or Right to select a digit and Up or Down to change it. Enter the host PIN and press **A**. Keep both games active. The eight checks run automatically.
4. Check the two displays against the table. Wait a few seconds for the final confirmation.

| Screen | Expected result after each join |
| --- | --- |
| Host | **Players 2 / 8**, **Verified 1 / 1** and **PASS 8/8 turns** |
| Guest | Same ROOM number and **PASS 8/8 turns** |

## Play two turns

**PASS 8/8** covers the scripted connection check only. Keep both games active. The new test runs the engine on two disposable level-50 teams with a fixed move and a fresh, temporary Quizdex on each device. The screen shows quiz cards and turn summaries. There are no battle animations.

1. On the first device press **A** on **Pair test**. Wait for **Waiting for partner**. On the second, press **A** on **Pair test**. The first ready is P1 (30 seconds) and the second is P2 (5 seconds). These are fixed test settings.
2. On turn 1, let **P2 time out**. Have **P1 choose a wrong answer** before time runs out. Confirm the hint appears. Press A through its pages or B to close it. SELECT opens the full question and highlighted choice while the timer runs.
3. Compare **SYNC 1/2**. Both screens should show **P1 only**, P1 wrong with **16 PP**, and P2 timeout with **17 PP**. The HP, random draw count and eight-character check value should agree by P1/P2. Each screen identifies its own player.
4. Press **A** on **Next turn** on both. Check that each sees their previous question, with P1's wrong choice crossed out. Answer correctly on both devices if possible. A correct retry should show **retry**. Compare order, HP, PP and the check value again on **SYNC 2/2**. A correct answer can still miss.
5. Both press **A** to return. Check the same room and **Verified 1 / 1**. Confirm that **Pair test** becomes visibly selected again. Try starting another pair, then press **B** outside the reader on one device. The partner should see **Partner left** and return with B. Exit the lab and confirm Quizdex counters and your actual party stayed unchanged.

Report both SYNC screens, device models, OS and engine builds, and any unclear focus on entry, navigation or return. Omit the PIN, personal data and game files. A second pair is optional if four devices are available. Start them after the first pair has questions, then keep them active while the first pair returns to the room.

## If something goes wrong

| Observation | What to check |
| --- | --- |
| No LAN LAB entry | Scroll to the bottom of START. Check the extracted folder and that the launcher enabled this test build. |
| No LuaSocket, No UDP support or LAN unavailable | Record the exact text and game build. Stop here. |
| Searching Wi-Fi, No rooms found or Broadcast failed | Keep both games active on the same private network. Guest networks can isolate devices. The host listens on IPv4 UDP port 47683. Try swapping the host and guest once. |
| Wrong PIN | Press B, select Join again and enter the four-digit PIN instead of the ROOM number. |
| Turn unavailable or State mismatch | Record the last matching turn and any visible error. Press B to return. Check that both installations use the same engine and lab build. |
| Host port busy | Close any other test room on the same device and try again. |
| Lost signal or different results | Keep both screens open briefly. Note which side changed first and how long it took. |

## Finish

Press **B** on each device to leave the room, then **B** again to exit LAN LAB. If the host closes first, dismiss the guest's message with **B**. Close both games and restore your previous `book_battlers` folders to return to the regular build.
