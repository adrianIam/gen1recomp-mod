# Pokequiz Wi-Fi test

**Goal** — Two devices discover the same room and agree on eight scripted turns. Allow about five minutes once both games can reach the map. You can use any party and either topic.

## Result reported 29 December 2026

**Passed on two devices without internet access.** On [build 5034979](https://github.com/adrianIam/gen1recomp-mod/commit/5034979f387b5f8fc2982e347c8c5efaa09a43d4), each device displayed **PASS 8/8 turns** as host and again as guest. The room appeared automatically, rejoining worked and the tester reported no errors. The original two-device connectivity check is complete.

**Menu focus needs follow-up.** The tester had to count arrow presses to work out which option was selected. On the next playable build, verify that the current action and PIN digit are easy to identify at a glance. See the [full results and implementation handoff](https://github.com/adrianIam/gen1recomp-mod/blob/8775fb8bd71c00c05444666ec65e88783937e9e8/docs/MULTIPLAYER_VALIDATION.md) for R7 and remaining multiplayer tests.

## Before you start

1. Use two devices on the same trusted, private Wi-Fi. Both need a working Gen1Recomp installation with your own imported game. Use matching Gen1Recomp builds if possible.
2. Close the game on both devices. Back up your saves, then move any existing `book_battlers` folder outside `mods`. Keep your customised question files with that backup.
3. Extract the same test ZIP on both devices. Copy only its `book_battlers` folder into `mods`. Check for `mods/book_battlers/lan_lab.lua` and `mods/book_battlers/manifest.json`. There should be just one copy of the mod.
4. Enable **Pokequiz** under **MODS**. This build requests network permission. If prompted by your operating system, allow local access on the trusted private network only. Use a test profile and reach the map. Scroll down in **START** to **LAN LAB**.

The lab opens its socket when you choose Host or Join. The four-digit PIN travels unencrypted to the selected host. Use the generated PIN only for this test. The lab sends no names, party data, saves, answers or Quizdex history. Leave your firewall enabled. No internet server or port forwarding is needed.

## Test 1 — Connect and rejoin

1. **Device A** — Select **Host a test** and press **A**. Leave the room screen open. It shows a six-digit ROOM number and a separate four-digit PIN.
2. **Device B** — Select **Join a test** and press **A**. Wait up to ten seconds. If several rooms appear, use Up or Down to match Device A's ROOM number. Press **A**.
3. **Device B** — Use Left or Right to select a digit and Up or Down to change it. Enter the host PIN and press **A**. Keep both games active. The eight checks run automatically.
4. Check the two displays against the table. Wait a few seconds for the final confirmation.
5. **Device B** — Press **B** once to leave. The host should return to **Players 1 / 8**. Join the same room again and check for a second pass on both devices.

| Screen | Expected result after each join |
| --- | --- |
| Host | **Players 2 / 8**, **Verified 1 / 1** and **PASS 8/8 turns** |
| Guest | Same ROOM number and **PASS 8/8 turns** |

The host counts verified guests, so **1 / 1** means the only guest confirmed every turn. A pass checks discovery, joining, two-way traffic and agreement on fixed examples. Actual multiplayer battles, saving, host migration and reconnecting to a live match are outside this test.

For a full repeat, close the room, swap host and guest and run the same steps again.

## If something goes wrong

| Observation | What to check |
| --- | --- |
| No LAN LAB entry | Scroll to the bottom of START. Check the extracted folder and that the launcher enabled this test build. |
| No LuaSocket, No UDP support or LAN unavailable | Record the exact text and game build. Stop here. |
| Searching Wi-Fi, No rooms found or Broadcast failed | Keep both games active on the same private network. Guest networks can isolate devices. The host listens on IPv4 UDP port 47683. Try swapping the host and guest once. |
| Wrong PIN | Press B, select Join again and enter the four-digit PIN instead of the ROOM number. |
| Host port busy | Close any other test room on the same device and try again. |
| Lost signal or different results | Keep both screens open briefly. Note which side changed first and how long it took. |

Report the device types, operating systems, Gen1Recomp versions, how long discovery took, each screen's result and whether rejoining worked. If blocked, include the exact error. Omit the PIN and cover it in any screenshot. No saves or game files are needed.

## Finish

Press **B** on each device to leave the room, then **B** again to exit LAN LAB. If the host closes first, dismiss the guest's message with **B**. Close both games and restore your previous `book_battlers` folders to return to the regular build.
