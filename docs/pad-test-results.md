# Pad test session, 2026-12-21

Mac client (private server, account dailyazeroth, character Viperdruid L30, Goldshire), ESP32 pad (xboxsx),
Gamepad UI on. Each branch checked out on the Mac checkout, `/reload`, `scriptErrors 1`.
Nothing merged, tagged or commented. Restored afterwards: `InputDeviceInterfaceStyle` 0, `scriptErrors` 0,
Mac checkout on `main`, test branches deleted, Fargodeep Mine quest abandoned (accepted by a mis-press), spawned Dughan `.npc delete`d.

| PR / branch | sha | Result | What was tested / why not |
|---|---|---|---|
| #20 fix-20-quest-reward | 97df518 | **PASS** | WANTED: "Hogger" (4 choices) at Marshal Dughan. Reward page opens in the game's own window; D-pad Down / Down / Down reached reward 4 (Apprentice Wizard's Gown), tooltip shown, A = "Complete", B backs out. Not compared against main. |
| #62 wand-shoot macros | 0250af0 | **NOT TESTED** (loads clean) | Needs a wand user + hostile target; test char is a druid. |
| #53 spell ranks | 4de70df | **PARTIAL** | Loads clean. `Actions.Macro("spell:5185")` = `/cast Healing Touch(Rank 1)`. The char knows only one rank of each spell, so "Rank 1 casts Rank 2" and Triangle-unbind-every-rank not exercised. Bindings tab not driven. |
| #56 first peek closes | 58de73e | **NOT TESTED** (loads clean) | No peek-map hotkey set up; needs binding + reload + hold/release. |
| #50 slots stay in place | 9e9321b | **NOT TESTED** (loads clean) | Needs a custom wheel with empty slots (editor not driven). |
| #49 walk + flick | 6b22407 | **PARTIAL** (via #58 branch) | Wheel opens, left stick walks while the wheel is open (position changed ~17 units); flick right picked Refreshing Spring Water. Fast flick / stuck-right / autorun not exercised. |
| #57 R3 takes a flick back | 53da18a | **PASS (main case)** | Consumables wheel open, stick flicked to Spring Water, R3 click: wheel closed, nothing used. Legend shows "B / LT Close". L2-closes and the two settings not tested. |
| #58 keep walking switch | 28f92d5 | **PARTIAL** | `/if keepwalking off` / `on` print the right messages. Off: position unchanged while aiming (walking paused). On: moved in the first run; in a second run it did not move (wheel state left over from my pad script, likely test artifact, not re-verified). Settings page not opened. |
| #55 crossbar trigger layers | 3e4f5e9 | **NOT TESTED** (loads clean) | Needs a bound face button + crossbar slots on L2/R2. |
| #54 row per press | 384452b | **NOT TESTED** (loads clean) | Bindings tab UI not driven; needs a spell on two presses. |
| #51 flick into gap | 019f117 | **INCONCLUSIVE** (loads clean) | Wheel opened; the highlight stayed on the previous slot in a gap. The release test (use nothing) failed because my own `/run` (GetItemCount is nil in this client) raised a Lua error and opened the menu. Not re-run. |

None conflicted with main (GitHub says MERGEABLE for all 10). No Lua errors on load for any branch.

Gaps to fill with a character that has a wand, 2+ ranks of a spell and a custom wheel: #62, #53 (full), #56, #50, #55, #54, #51.
