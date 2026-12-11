# CurseForge reply drafts, 2026-12-11

All 15 "now" replies were posted on 2026-12-11 after the owner's OK. Core 0.21.3 went out the same day and the "after release" one was posted (reply 100106455, with a correction).
Replies marked **after release** only make sense once the version named is out.

## 1. 100080222, Immersion: secret number error in dungeons (Justice__Owen)

Finding: the stack lines match the raid marker code from before Immersion 0.15.0 (shifted by 148 lines, so
the installed file matches no release exactly). 0.15.0 and later skip the hidden width, so no code change.
Their 12-10 post also cites lines and a `targettarget` check that are not in our Immersion code.
Nameplates turning default on zoning in: not investigated in game.

> @Justice__Owen Thanks for the details. Those errors come from older Immersion code: the current version (0.16.0) already skips the hidden value that causes them. Could you delete the ImprovedForever_Immersion folder, install it again, and if anything still errors, type /if report and paste the result? It lists the versions you really have running. For the default nameplates inside dungeons: the game protects some nameplates there, and I still need to check which ones we can style.

## 2. 100101709, Auction: freeze when opening the AH (Saelvethil)

Finding (hypothesis, not reproduced): "Scan on open" requests every auction when the AH opens, at most once
in 15 minutes, which would explain "sometimes". No code change.

> @Saelvethil Sorry about that. My guess is the full price scan that runs when the auction house opens (once every 15 minutes at most). Could you turn off "Scan on open" in the Auction settings and tell me if the freezing stops? That would confirm it.

## 3. 100088551, Auction: recipes added as tasks don't show (Saelvethil)

Finding: nothing in the code explains it. Y "Track Recipe" is the game's own tracking and does not add one of our tasks.

> @Saelvethil Thanks. "Track Recipe" (Y) is the game's own tracking, so it does not add a task to our list. With hold A, a panel opens next to the professions window: you need to press A once more on it, and the chat should say "task added". Do you get that message? If you do and the Auction Tasks tab is still empty, please tell me the recipe name and paste /if report.

## 4. 100061457, Wheel: L2 + R3 only pings (Frampton1337)

Finding: one bug fixed on this branch (Core 0.21.3): picking R3 first and L2 second was refused. Tested in game.
The posted reply says it "saved the wrong combo", which is not what the old code does (it refuses it), and
the ping they get once L2 + R3 is bound is NOT explained yet (maybe their pad reports L2 only as an axis: unchecked).

Now (workaround):

> @Frampton1337 Found it: when binding with the controller, the order you pick the buttons mattered, and picking R3 first then L2 saved the wrong combo. For now: pick L2 first, then R3, then save. The line at the bottom should read L2 + R3. The next update accepts either order. If it still only pings with L2 + R3 shown, tell me.

**After release** of Core 0.21.3:

Posted:

> @Frampton1337 Core 0.21.3 is out: you can now pick L2 and R3 in either order. (A correction to my last message: the old version did not save a wrong combo, it refused it when R3 was picked first.) Please update, bind it again and tell me if it still pings.

**Posted 2026-12-11** (comment 100106723): GooseZA, thread 8691169 (Wheel), probably the same bind bug.

> @GooseZA Core 0.21.3 is out and fixes a binding bug: with the controller, picking R3 before L2 or R2 was refused. Please update and bind again. If it still only pings or won't take the bind, tell me.

## 5. 100092270, Core: wand option on a Shaman blocks another radial's RT + X (Ryklin)

Finding: "Square shoots the wand" does nothing without a wand. "Square always attacks" does take the button while an
enemy is targeted, also with RT held (it then presses the game's right bar slot, not the other addon's).

> @Ryklin Thanks for digging into it. The wand option does nothing without a wand equipped, so I think it's the option next to it, "Square always attacks" (General tab): it takes X while an enemy is targeted, even with RT held. Could you turn that off and try the other radial again? If it was already off, paste /if report.

## 6. 100096458, Auction: search all categories (Saelvethil)

Finding: confirmed. The left column has no "All" entry, so a search is always inside one main category.
Feature, not built. Recorded in `docs/feature-requests.md`.

> @Saelvethil You're right, right now a search only looks inside the category picked on the left. Searching everything is a good idea, I've added it to the list.

## 7. 8712792, Wheel: "Use on release" works half the time (Jenyku)

Finding: covered by PR #49 (flick picks where the stick pointed, no more stuck open, fast flicks). Text changed when posting: #49 is not merged, so the reply no longer promises the next update.

> @Jenyku We have a fix for flicking waiting for review: it's for fast flicks and flicks that left the wheel open. It isn't released yet; once a Wheel update with it is out, please try it and tell me if it still misses.

## 8. 8708941, Wheel: icon changes but no wheel (user_1nez5zkj1o7c5z7s)

> @user_1nez5zkj1o7c5z7s The icon at the bottom right shows which wheel you'd get. To open it, keep holding the shoulder button or trigger and click the right stick in (R3). Defaults: L1 + R3 quest items, R1 + R3 consumables, L2 + R3 emotes.

## 9. 8712952, Wheel: where are the settings (user_1nez5zkj1o7c5z7s)

> @user_1nez5zkj1o7c5z7s Press Start twice to open the settings (or type /if), then go to the Wheels tab. To open a wheel, hold the shoulder button or trigger and click the right stick in (R3).

## 10. 8766487, Core: "No interface frame to focus!" (user_ew9uyn03xorydb2u, abnormalIncalculableNightfall)

Finding: the game's own message when its Back / View button has nothing to focus; here, a touchpad corner sending Back.

> @user_ew9uyn03xorydb2u @abnormalIncalculableNightfall That message comes from the game when the touchpad click reaches it as the Back button, so our corner never gets it. Please update to the latest version. If a corner still does nothing, type /if cornerkeys log, press the corner, and paste what it prints.

## 11. 100001879, Core: "Square always attacks" not working

> @user_73io1avdab23v93p28790 Could you tell me your class and your Improved Forever version? Note that in a stance, a druid form or stealth, Square stays the game's own button on purpose. Also check it is turned on in the General tab and that you have an enemy targeted.

## 12. 8684426, Vibration: buzz when a quest objective completes

Feature, not built (only "Quest turned in" exists). Recorded in `docs/feature-requests.md`.

> @user_808jbg3pumurcjk459789 Sorry, I got it wrong the first time: you want the buzz when an objective is done, not when you hand the quest in. It's on the list.

## 13. 8719599, Immersion: pasted blocked-action reports

Finding: the reports are from Core 0.20.0 / Wheel 0.13.1. One blames MapUtils; the other is `RunBinding()` /
`DescendStop()` from our Wheel, which runs the game's own R3 binding on a "Native" combo. If R3 is bound to a
protected action (sit / descend), that can still happen today. Not changed.

> @user_aouh5j8tx5ir6lqh @corgi_fanclub Thanks for the reports. Could you both update to the latest versions and send a new /if report if it still happens? @user_aouh5j8tx5ir6lqh what is your right stick click bound to in the game's key bindings? If it's sit or descend, binding it to something else should stop that error.

## 14. 100007722, Immersion: performance, enemy player names

> @user_0rx32r4dqrmd978e35753 If it runs badly for you, try turning parts off in the Immersion settings (nameplates first, they matter most in a crowded city) and tell me which one makes the difference. Enemy names are part of Immersion's nameplates, under the Top tab.

## 15. 8688885, Auction: no prices with BagPad (Saelvethil, others)

> @Saelvethil @user_61gq9lirx14ep5na If prices don't show with BagPad, turn off "Hide Blizzard Tooltips" in BagPad's settings.

## No reply needed (marked)

100084358 (thanks, fixed), 8724408 (confirms fixed), 8730103 (thanks), 100017684 and 8782346 (players answering each other).

## Open pull requests

All show mergeable / clean against main (GitHub, 12-11). None merged, none tested by us.

| PR | What | CF thread / issue | Note |
|---|---|---|---|
| #59 | Wheel: cooldown swipe uses a duration object in combat | issues #18, #25, #35 | Small, tested in game by the author. Looks safe to merge first |
| #49 | Wheel: walking and flicking while open | thread 8712792 | Tested in game. Changes the camera speed CVars while a wheel is up: worth a try yourself |
| #57 | Wheel: cancel a flick | - | Contains #49 |
| #58 | Wheel: still camera option | - | Contains #57 and #49 |
| #50 | Wheel: slots stay where put | - | |
| #51 | Wheel: a flick into a gap picks nothing | - | Contains #50 |
| #55 | L2 / R2 + bound face button runs the bar slot | near 100092270, not a fix for it | Not checked in game. It uses the same `/click` macro as the wand's Square, which may be why macros don't run there (issue #48) |
| #46 | Auction: Sell tab finds gear listings | - | Small, tested in game by the author |
| #47 | Immersion: macro cooldown in combat | issue #42 | Small |
| #52 | Settings panel keeps its buttons | - | Small |
| #53 | Bindings: unbind every rank, cast the bound rank | - | |
| #54 | Bindings: a row per press | - | |
| #56 | Map: first peek closes on release | - | Small |

## Older threads: 16 replies, all posted 2026-12-11 (owner OK)

### Ping (R3), 2 threads

Our old advice ("set them to Native in the Wheels tab") is wrong: the tab has no such option. The commands below do it. This comes from reading the code and is not tested in game; it may not be the only cause (a wheel on L2 / R2 also takes the ping if the game does not treat that trigger as a modifier).

**1. user_2ugft25k446b3bdk** (thread 100075153, sent a report today, L2/R2 wheels, still no ping)

> @user_2ugft25k446b3bdk Thanks for the report. Sorry, the Wheels tab has no "Native" choice. Please try this: a wheel on R3 alone, L1 + R3 or R1 + R3 takes the ping away, and L1 and R1 get wheels by default. Type these one at a time: /if ring R3 native, /if ring L1 native, /if ring R1 native. Then try R3. If it still does not ping, tell me which buttons open a wheel and what this prints: /dump GetCVar("GamePadEmulateShift"), GetCVar("GamePadEmulateCtrl"), GetCVar("GamePadEmulateAlt")

**2. SaltyBob** (thread 8692823, could not find "Native")

> @SaltyBob Sorry, my last answer was unclear: that window has no "Native" choice. L1 and R1 get wheels by default, and those can take the ping. Please try these, one at a time: /if ring R3 native, /if ring L1 native, /if ring R1 native. If R3 still does not ping after that, tell me which buttons open a wheel.

### Questions never answered, 5 threads

**3. Simzelp** (8646232: should Blizzard's gamepad UI be on?)

> @Simzelp Yes, keep the game's gamepad UI on. The addon is built on top of it, and with it off the action bar shows keyboard numbers.

**4. selroyjenkin** (8636175: Asus ROG Ally X)

> @selroyjenkin Thanks! The addon works on top of the game's own controller support, so the game has to see the controller first. What goes wrong on your Ally X: no input at all, wrong buttons, or wrong button pictures? For Xbox pictures, type /if buttons xbox.

**5. Justice__Owen** (8634739: spells on A B X Y without a trigger?)

> @Justice__Owen Yes. In the Bindings tab you can put a spell on A, B, X or Y alone. That button then casts it instead of what it did before.

**6. Mhiaxxa** (8645846: move the player frame)

> @Mhiaxxa Thanks! The Immersion module can do this now: in the Immersion tab you can move and resize the player frame.

**7. Penguinturd17** (8656428: range indicator on spells)

> @Penguinturd17 Thanks! In the current Immersion version an action out of range greys out on the action bar. If you prefer the game's own bar, turn off "Action bar" in the Immersion tab.

### Waiting on us after they answered, 3 threads

**8. bknie1** (8661013: highlight stays in the auction Sell list)

> @bknie1 Sorry for the late answer. The auction module has had several updates since. Does the highlight still stick in the Sell list on the latest version?

**9. LunarWhaler** (8678195: frame rate drop, MSI GE76 laptop)

> @LunarWhaler Sorry for the late answer, and thanks for narrowing it down to the player frame. I have noted it. You can turn off "Player card and ring" alone in the Immersion tab and keep the rest.

**10. RaluRules** (8707613: cannot use quest items from the tracker)

> @RaluRules Sorry for the late answer. Does it still happen on Quest Tracker 0.6.8? If so, tell me whether it fails with the controller, the mouse, or both.

### Features that shipped, 3 threads

**11. goblineer** (8674828: combo points, raid markers)

> @goblineer Both are in Immersion now: combo points on the target and its nameplate, and raid markers on the nameplates and the target header.

**12. user_mmvs2opwwfwspi4q12618** (8673464: move / scale the action bar, full hotbar)

> @user_mmvs2opwwfwspi4q12618 You can now move and resize the action bar in the Immersion tab. For your full hotbar, turn off "Action bar" there and the game's own bar is used.

**13. kenisamsbe** (8660019: action bar in the middle, 2560x1440)

> @kenisamsbe You can move it now: in the Immersion tab use "Action bar: right" (a minus moves it left) and "Action bar: up" to put it in the middle.

### New requests, 3 threads

**14. SleepyGarry_** (8715630: Xbox choice on the setup screen)

> @SleepyGarry_ Good idea, noted. Until then /if buttons xbox does it.

**15. user_0ljuqbqh06o5ijcy** (8718316: quest card options, only 1-2 quests shown)

> @user_0ljuqbqh06o5ijcy Noted: font size, quest count and background for the quest cards. For the 1-2 quests: what resolution and UI scale do you use?

**16. Justice__Owen** (8693345: another colour for melee range, distance number)

> @Justice__Owen Noted: a colour choice for the melee range line, and the distance number on both the header and the nameplate with a switch for each.
