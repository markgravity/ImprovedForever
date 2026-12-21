# Issue triage drafts (2026-12-21)

DRAFTS ONLY. Nothing was posted, closed or tagged on GitHub. Skipped on purpose: #64 (Auction 0.12.1 released), #20 (branch `fix-20-quest-reward` 97df518, not yet tested with the pad).
Open issues reviewed: 18. Suggested to close: 9 (#63, #61, #60, #34, #31, #29, #21, #5, #44). Real bugs still open: 6.

Summary table

| # | Class | Action | Priority |
|---|-------|--------|----------|
| 40 | real bug (maybe not ours: CheapUpgrades taint) | keep, need info | P1 |
| 11 | real bug (game change), workaround known | keep | P1 |
| 33 | real bug (BuffFrame taint), partly fixed 0.15.0 | keep until taint log | P2 |
| 26 | real bug / UX (Map Peek binds locked, Map taint) | keep | P2 |
| 48 | bug, needs info (macro + wand) | keep, need info | P2 |
| 28 | needs info (no answer since 11-16) | close if no reply in 7 days | P3 |
| 45 | feature / bug (tracker shows 1 objective) | keep | P3 |
| 43 | feature | keep (backlog) | P4 |
| 41 | feature | keep (backlog) | P3 |
| 5 | feature + question; last comment (action bar offscreen R2 at 2560x1440) is a new bug | keep, split | P3 |
| 63 | fixed on main (Wheel 0.13.4) | close | - |
| 61 | fixed on main (Immersion 0.16.1) | close | - |
| 60 | fixed on main (Core 0.21.4) | close | - |
| 34 | fixed (Immersion 0.15.0) | close | - |
| 31 | fixed (Core 0.20.1) | close | - |
| 29 | fixed (Wiki 0.10.0), no reporter reply | close after a week of silence | - |
| 21 | fixed (Immersion 0.15.0 Sidebar: right) | close if reporter OK | - |
| 44 | question (docs) | close after answer | - |

Top 5 real bugs, in order: #40, #11, #33, #26, #48 (with #5's action-bar-offscreen comment as the sixth, needs its own issue).

---

## #63 Native R3 ping stops working with Wheel enabled
- Class: fixed on main. Wheel 0.13.4 (branch fix-63-r3-ping, released).
- Propose: close. Priority: none.
- Reply:
  > Fixed in **Wheel 0.13.4**. With the wheels on, R3 alone is now a ping again; R1 + R3 and L1 + R3 still open the wheels. The hold "ping menu" is not forwarded. Please update and tell me if R3 still does nothing.

## #61 Immersion 0.16.0 omits live combo points on the centered target header
- Class: fixed on main. Immersion 0.16.1.
- Propose: close. Priority: none.
- Reply:
  > Fixed in **Immersion 0.16.1**: the centered header now draws the live combo points. Thanks for the exact diagnosis, it pointed straight at the missing caller.

## #60 Touch pad keybind doesn't dismiss (close) windows
- Class: fixed on main. Core 0.21.4.
- Propose: close. Priority: none.
- Reply:
  > Fixed in **Core 0.21.4**: pressing the binding again now closes the window it opened. Thanks for the report!

## #48 Macros for square button don't work with shoot wand enabled
- Class: bug, needs info. Square + wand is documented in CHANGELOG (Core: "Square shoots the wand only in combat"); macros on the Square tiles are replaced by Shoot in combat. Not reproduced.
- Propose: keep open. Priority: P2 (could be by design, but a macro should win or the toggle should say so).
- Reply:
  > Thanks for the report. In combat "Square shoots the wand" takes the Square press for Shoot, and the macros on those tiles are not run. To help me see what to change: which macro was it (paste its text), and do you still see it with "Square shoots the wand only in combat" off? If you want macros to win, I can look at running the macro when the tile holds one.

## #45 Focused quest only shows 1 objective, even if multiple
- Class: feature / bug (QuestTracker focused card).
- Propose: keep open. Priority: P3.
- Reply:
  > Thanks, that is a fair ask: the focused card should list every objective of the quest, not one. I'll look at showing all objectives (no description text) on the focused card. I'll post here when a release has it.

## #44 Not sure how to use Spell Cooldown thing
- Class: question (docs). Reporter needs the feature's behavior explained.
- Propose: close after answering. Priority: P4.
- Reply:
  > Thanks for trying it. That feature only draws a button when the spell is in the state you chose ("When ready" / "When in cooldown"). If nothing shows: check the spell is on your action bar (it reads that button's cooldown), then test with a short-cooldown spell. Battle Shout has no cooldown, so "When in cooldown" never fires, and "When ready" is always true so the button stays. For a "use this now" alert, pick a spell with a real cooldown. If you still see nothing, tell me the module name from the settings and I'll check. (Open to adding a clearer explanation to the tab.)
  > NOTE for the owner: verify the exact feature name / behavior before posting; I could not check it in game.

## #43 Feature Request: XP Bar across bottom edge
- Class: feature.
- Propose: keep open (backlog). Priority: P4.
- Reply:
  > Thanks! An XP bar on the bottom edge next to the health and resource bars is a good fit. I've noted it as a request; no date yet.

## #41 Feature Request: Font size / UI scale slider for settings window
- Class: feature (couch setups).
- Propose: keep open. Priority: P3 (couch / Steam Deck users, probably common).
- Reply:
  > Thanks, makes sense for a TV setup. I'll look at a scale slider for the Improved Forever settings window only, so it doesn't touch your global UI scale. I'll post here when a release has it.

## #40 Controller stops working after closing the auction house, game blames CheapUpgrades
- Class: real bug, cause unknown. Auction 0.10.3 removed the SetAlpha taint, but the reporter still sees `SetPreferredGamepadInteractTarget()` blocked, blamed on CheapUpgrades, with taint logs from 2026-12-15 (this is the same stack as #29 / Wiki). Reporter turned off Auction's "Scan on open" so CheapUpgrades scans itself.
- Propose: keep open. Priority: P1 (hangs the game ~3 min after /reload).
- Next step (not done): read the 12-15 taint.log in the issue, find what of ours still runs when the auction frame closes. If only CheapUpgrades is in the log, it is theirs.
- Reply:
  > Thanks for the taint log, that helps. The log blames CheapUpgrades only, with nothing from Improved Forever in the stack, so I can't fix it from our side yet. Two quick checks: (1) does it still happen with CheapUpgrades alone (Improved Forever Auction disabled), and (2) with Improved Forever Auction on and CheapUpgrades off? That tells us whose call it is. If it is CheapUpgrades, please open an issue with them and link the taint log.

## #34 Immersion: game tooltip covers the gamepad bar in dungeons
- Class: fixed (Immersion 0.15.0, owner's comment).
- Propose: close. Priority: none.
- Reply:
  > Closing as fixed in 0.15.0. Please reopen if the tooltip still covers the bar in a dungeon.

## #33 Immersion: Lua error storm in dungeon combat (BuffFrame tainted)
- Class: partly fixed (TargetHeader.lua secret width, 0.15.0, commit 8dbee04). BuffFrame taint unexplained.
- Propose: keep open until a taint log or ~2 weeks without reports. Priority: P2.
- Reply:
  > Checking in: have the dungeon error storms returned since Immersion 0.15.0 (and the latest 0.16.1)? If the BuffFrame errors still appear, please send /console taintLog 1, reproduce, /console taintLog 0, /reload, then Logs/taint.log. If not, I'll close this in a week.

## #31 Touchpad corners stop working out of combat since Core 0.20.0
- Class: fixed (Core 0.20.1, "touchpad corners work again in the world"). The maintainer did not comment on the issue.
- Propose: close. Priority: none.
- Reply:
  > Thanks for the precise diagnosis. The cursor check you found is what held the corners back; **Core 0.20.1** fixed it (the corners work again, also under Steam Input). Closing; reopen if they still don't run on your DualSense.

## #29 Wiki: opening the map from a Wiki page taints gamepad UI
- Class: fixed (Wiki 0.10.0), awaiting reporter.
- Propose: close after 7 days without reply. Priority: none.
- Reply:
  > Friendly check: has the "action forbidden" message stayed away with Wiki 0.10.0? If I hear nothing in a week I'll close this.

## #28 Shortcuts to open wheels not working due to conflict with Ping system
- Class: needs info (asked on 11-16, no answer). Wheel 0.13.4 also changed native R3 handling.
- Propose: close after a week with no reply. Priority: P3.
- Reply:
  > Update: Wheel 0.13.4 changed how R3 / Ping work with the wheels. Please update and test again. If L1/R1 + R3 still doesn't open a wheel, send `/if report` and your Core and Wheel versions. I'll close this in a week without news.

## #26 Question about Map Peek bindings and LT/RT modifier conflicts
- Class: real UX problem. The reporter says the suggested combos (L1+Y, R1+Y, L1+D-pad up, R3) are locked in the Bindings tab, and gave two taint logs for the Map module (taintLog 2).
- Propose: keep open. Priority: P2.
- Next step (not done): read the two taint logs, check why Map Peek combos are locked on a Flydigi Vader 4 Pro (maybe the pad is seen as non-standard).
- Reply:
  > Thanks for the screenshots and the taint logs, both help. I'm checking why the Map Peek combos are locked for your Vader 4 Pro, and what the Map module touches in the taint log. I'll post here with what I find.

## #21 Quest Tracker and Navigation Arrow Issues on Ultrawide (32:9)
- Class: fixed (Immersion 0.15.0 "Sidebar: right", arrow uses "Header: right"); 16:9 safe area declined.
- Propose: close if reporter says OK, else after 7 days. Priority: none.
- Reply:
  > Did "Body > Sidebar > Sidebar: right" (Immersion 0.15.0+) move the cards where you want them on your 32:9? I'll close this if I don't hear back in a week.

## #11 Minimap Labels vanished
- Class: real bug (game change: `GetMinimapMouseover` only answers under the real cursor). The code has NodeScan.lua; a community fix (shift the Minimap under the cursor) was posted by SeanStoves, and the owner said a release would follow. No release note found in CHANGELOG for it.
- Propose: keep open. Priority: P1 (feature broken for everyone using the Minimap labels).
- Risks from the comment: moving `Minimap` from addon code can taint; free look must be turned off for the scan. Do not copy NodeSight code (no license); the idea is fine.
- Reply:
  > Thanks again for digging into this, SeanStoves. We know the cause and the way around it (move the minimap under the cursor for the scan). I'm checking the taint risk before shipping it, because moving the Minimap frame from addon code can block actions. I'll post here when a release has it.

## #5 Suggestions
- Class: feature + question; the last comment (PacketLossPate) is a separate bug: with a Steam Controller at 2560x1440 the R2 extra button of the Immersion action bar sits past the right edge.
- Propose: close the old suggestions (Select/Start with triggers: answered, modules need core: declined) and ask PacketLossPate to open a new issue for the action bar. Priority: P3 for the action bar.
- Reply:
  > @PacketLossPate thanks for the screenshot. This is a different problem from the original suggestions, so I'm opening a new issue for the action bar going off-screen with R2 at 2560x1440 (UI scale does not fix it on your side). I'll close this thread as the original questions are answered.
  > NOTE: do not tag / post without the owner's OK.
