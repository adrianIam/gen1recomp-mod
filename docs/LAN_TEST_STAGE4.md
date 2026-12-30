# Stage 4 Wi-Fi test · invitations and disposable trades

**Next check on two devices** · Allow about ten minutes. Test a nearby request, a request across maps, cancelling a trade and completing one from both entry points. The Stage 3 map checklist already passed on two devices.

**Use the same Stage 4 ZIP on both devices.** Only temporary samples can be exchanged. No party members from your save are offered. Challenge acceptance checks the proposed format and prize. It ends at **Terms accepted** without starting a competitive battle or transferring money.

## Set up

1. Back up both saves and use spare playthroughs. With the games closed, move the previous `book_battlers` folders outside `mods` along with any customised questions. Copy just the new ZIP's `book_battlers` into each `mods` folder. Check for `mods/book_battlers/lan_invite.lua` and `lan_trade.lua`. Enable Pokequiz and disable unrelated mods. Use matching Gen1Recomp builds with your own imports.
2. Use trusted private Wi-Fi. Internet access is unnecessary. Allow local network access for the game if prompted. No port forwarding is needed. Check your party, money and Quizdex totals. Avoid solo battles and Practice during the comparison since they still count.
3. On A choose **START → LAN LAB → Host a room**. On B choose **Join a room**, match the ROOM number and press **A**. Enter the PIN with Left/Right to move and Up/Down to change digits. Press **A**. Wait for **PASS 8/8** and **Players 2/8**. The host is #1 and the guest is #2. Invitations and trades work before timer confirmation.
4. Press **B** on each room screen and leave the START menu. Stand on adjacent squares on the same map. Use a spot away from signs, objects and NPCs.

The PIN, map ID, position, facing, seat numbers, timers, invitation terms, test picks and confirmations travel in plaintext. The host relays requests. The lab constructs test parties locally. It does not send your trainer name, personal party, save, questions or Quizdex history. The engine can notify other mods about a completed test trade, so test with other mods disabled.

## 1. Challenge and decline

1. On A face the guest and press **A**. Expect **Invite player #2**. A local NPC, sign or other local action always takes priority. If the invitation does not appear, step apart, line up on adjacent squares and try again.
2. Select **Challenge** and **3v3**. Set a test prize of **100**. The brackets start at the ones digit. Press Left twice and Up once, then A to send.
3. B should see **3v3 Prize 100** with **Decline** selected. Choose **Decline**. Both should see **Invite declined**. Press **A** to return. Confirm local controls still work.
4. Repeat with a different format and a zero prize. On B select **Accept**. Both should see **Terms accepted** and matching terms. Press **A**. If possible, send while B has a local dialogue open. The prompt should wait until B is free.

## 2. Trade with a nearby player

1. Have B face A, press **A**, choose **Trade test** and send. A selects **Accept**. This opens the sample parties. No exchange happens yet.
2. A chooses **ONIX Lv11** and B chooses **RATTATA Lv22**. Compare **Give** and **Get** on both screens. The two offers should be reversed. **Cancel** should be selected initially.
3. A selects **Confirm trade**. Expect **Waiting for #2**. On B press **B** to cancel. Both should see **Cancelled**. Press **A** on both to return.
4. Repeat with the same picks and confirm on both. Both should see **Test trade complete**. A should receive **RATTATA Lv22**, and B should receive **ONIX Lv11**. Press **A** on both to finish. The test parties are discarded.

## 3. Trade from the player list

1. Put one trainer inside a building and the other outside. Open **START → LAN LAB → Players & timers**. Highlight the other seat and press **SELECT**. The host still uses **A** for the timer editor. Guests can also use A to invite another player.
2. Send **Trade test**, accept, choose different samples and confirm on both devices. Check that each received what the other offered. Dismiss both summaries. Verify the same room, seats and timers remain.
3. Send a **Challenge** from the list. Check the agreed format and prize are visible to the recipient. Have the sender press **B** before acceptance. Expect **Cancelled**. Dismiss on both devices.
4. Start another trade from the list. While the other device is still choosing, press **B** to cancel. Check that both devices can start another request.

## Finish

Compare both real parties, money and Quizdex totals to the starting values. Use **Leave room** on the guest and **Close room** on the host. Verify ordinary local interactions still work. Close both games to restore the backed-up mod folders.

**Please report** whether nearby and player-list invitations worked, whether any prompt interrupted local play, whether cancellation worked both before and after one confirmation, and whether both completed exchanges matched. Note any stuck screen, wrong target or changes to real progress. Include device and engine versions if available. Omit the PIN, saves and game files.

| Symptom | Check |
| --- | --- |
| No rooms | Check for the same Stage 4 files on both devices. Earlier rooms are incompatible. Use private Wi-Fi with peer access and IPv4 UDP port 47683. |
| Player unavailable | Both players must dismiss their previous result. Finish any Pair test, check for a lost signal, then select the player again. |
| No incoming prompt | Close dialogues or other menus and stop walking. In LAN LAB, close the timer editor or exit confirmation. |
| Lost signal | Leave the games active. The lab releases an unresponsive seat after 60 seconds. Host migration and crash recovery are future work. |

Do not test live trades or payouts through this build. Persistent ownership after restart and recovery after a partial save are unresolved. Eight-device capacity remains a separate hardware check.
