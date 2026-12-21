# Pad test session 2, 2026-12-21

Mac client (private server, account dailyazeroth), ESP32 pad (xboxsx), Gamepad UI on (`InputDeviceInterfaceStyle` 1).
Character: Dailyazeroth, Orc? warlock set to level 30 with `.learn all_myclass` and a Smoldering Wand (5208) in the
ranged slot (Shoot, Shadow Bolt Rank 1-4). Each PR checked out on the Mac checkout, `/reload`, `scriptErrors` 1.
Nothing merged, tagged or commented. A main control was run where the PR changes a behaviour.

| PR | sha | Result | What was tested |
|---|---|---|---|
| #62 wand-shoot macros | 0250af0 | **PASS** | Wand Shoot on, wand worn, target Hogger. L2+Square with a player macro on the game's L2 bar slot (macro `/target Defias Thug`): on the PR it ran the macro (target changed to Defias Thug). On main L2+Square did nothing visible (no macro run). Square alone shoots (wheel/menu unaffected). Note: a ForceTaint popup ("action blocked") showed once on the PR after repeated reloads + Esc spam; not reproduced when run cleanly. |
| #56 first peek closes | 58de73e | **PASS** | Peek-map hotkey Y (PAD4), `/reload`, first hold 2.5 s: map opened and closed on release. On main the first peek after reload stayed open after release. |
| #50 slots stay in place | 9e9321b | **PASS** | Custom wheel, slots 1, 3, 5, 7 filled (Shadow Bolt, Immolate, Corruption, Shadow Ward): on the PR the wheel shows them at top/right/bottom/left with empty wedges between; on main they pack into top, top-right, right, bottom-right. |
| #55 trigger layers | 3e4f5e9 | **PASS** | Peek on Y: on the PR L2+Y does not open the map (Emotes wheel/crossbar layer only); Y alone opens it. On main L2+Y opened the peek map too. |
| #54 row per press | 384452b | **PASS** (list) | Shadow Bolt Rank 1 on LT+RB and Rank 2 on LT+LB: PR lists two rows, "Rank 1 LT+RB" and "Rank 2 LT+LB"; main lists one row only. Triangle take-off of a single press not exercised. |
| #51 flick into gap | 019f117 | **PASS** (behaviour) | Stick flicked 45 degrees (middle of a gap) + RT: wheel stays open, nothing highlighted. Stick flicked at a slot + RT: wheel closes (slot used). The cast itself was not logged (my event logger did not fire), so the used spell is not confirmed. |
| #53 spell ranks | 4de70df | **PASS** (macro) | `Actions.Macro("spell:686/695/705/1088")` = `/cast Shadow Bolt(Rank 1..4)`; unranked (Immolate, Shoot) cast by name. Bound Rank 1 + Rank 2 on two presses (see #54). Actual in-game cast of Rank 1 vs highest not confirmed (event logger failed). |
| #49 walk + flick (6b22407) | | **PASS** | Wheel open, left stick forward + right stick aimed (0.7, 0.7): `keepwalking on` moved about 36 units in 4 s on both runs; walking continued while aiming. Stuck-right / autorun not exercised. |
| #58 keep walking switch (28f92d5) | | **PASS** | Same test, `/if keepwalking off`: moved 2 units on both runs (walking paused while the stick aims; the camera held), `on`: ~36 units. Repeated off/on/off/on, results identical each time. Settings page not opened (command only). |

Not tested: Triangle un-bind of a single row (#54), the actual cast of the chosen rank (#53) and of the flicked slot (#51), the Wheels settings page for keepwalking.

Restored: `InputDeviceInterfaceStyle` 0, `scriptErrors` 0, test wheel / bindings / macro / wandshoot / peek key removed,
spawned NPCs deleted, godmode off, wand removed, test character level set back to 1, Mac checkout on `main`.
Not undone: spells learned by `.learn all_myclass` on the test character.
