# Pad test round 3, 2026-12-21

Mac client (private server), account dailyazeroth, character Dailyazeroth Endrunner (Undead Warlock, raised to L30 with
`.character level`, Lesser Magic Wand equipped, Shadow Bolt ranks 1-4 known), ESP32 pad (xboxsx), Gamepad UI on
(`InputDeviceInterfaceStyle` 1), `scriptErrors` 1. Each PR fetched as `pull/N/head` on the Mac checkout, `/reload`.
Nothing merged, tagged or commented.

| PR / branch | sha | Result | Evidence |
|---|---|---|---|
| #62 wand-shoot-layer-macros | 0250af0 | **NO REPRO** (no popup on main or PR) | Wand Shoot on, macro `T1` on the L2 bar's Square slot (action 189), wand equipped. 6 x (`/reload`, 6 x Esc, check) on **main 67f8b45** and 5 x on **PR**: no ForceTaint popup in any (screenshot + `StaticPopup_FindVisible` both clean). taintLog not saved (nothing to save). |
| #53 spell-ranks | 4de70df | **PASS** | Bound `spell:686` (Rank 1) to L3 and `spell:1088` (Rank 4) to L1+L3. Macro text: `/cast Shadow Bolt(Rank 1)` / `/cast Shadow Bolt(Rank 4)`. Real casts on a Defias Thug target: `UNIT_SPELLCAST_SUCCEEDED` spell ids **686** then **1088** (`Cast-3-70-0-0-686-...`, `Cast-3-70-0-0-1088-...`). Not "highest known" for Rank 1. |
| #51 wheel-gap-snap | 019f117 | **PASS** | Consumables wheel (7 filled slots, one gap upper-left). Fresh wheel, stick R into the gap middle: no slot highlighted, "Use" with no item; RT: nothing used (Tough Jerky stayed 8). Stick R left onto Minor Mana Potion + RT: spell **437** cast (potion), highlighted correctly. |

## How it was measured, and caveats

- **Combat log file is empty on this client.** `/combatlog` says "Combat being logged to Logs/WoWCombatLog" but
  `Logs/WoWCombatLog-122126_212621.txt` stays 0 bytes, and a `COMBAT_LOG_EVENT_UNFILTERED` listener recorded nothing for
  player casts. The cast proof is `UNIT_SPELLCAST_SUCCEEDED` (player), spell ids printed from a listener frame.
- #53 casts were fired with `/click ImprovedForeverOverridePADLSTICK` and `...OverrideCTRL_PADLSTICK` (the secure
  override buttons the real press hits), not the physical pad: R1/L1 + face buttons are game-owned
  (`Binds.GameOwns` true, RB + Y opens the target menu), so the bindings went on L3 / L1+L3. The real-pad presses with the
  chat box open did nothing.
- #51: the first run flicked a slot, then the gap **in the same wheel session**: the highlight stays on the previous
  slot and RT used Tough Jerky (so a flick from a slot into a gap keeps the old pick; maybe intended, say if not).
  The clean run (fresh wheel straight into the gap) is the PASS above. `R1+R3` tapped right after closing a wheel runs the
  recent slot (Tough Jerky) instead of opening it.
- #62: the "ForceTaint_Strong has been blocked" popup did show once in this session, on the #53 checkout, right after
  my own Lua error dialog + Esc spam; `wowctl cmd` opens the chat box with the gamepad UI on, and the old taint.log
  (Nov 27) already shows `ChatFrame1EditBox:SetFocus` -> `SetPreferredGamepadInteractTarget` tainting. So the popup
  appears from opening chat through the harness and is not specific to #62.
- Existing override left alone: `PADLTRIGGER+PADLSHOULDER = spell:695` was already in `IF.db.overrides` for this character.

## Restored

`InputDeviceInterfaceStyle` 0, `scriptErrors` 0, test overrides and macro `T1` removed, wandShoot unchanged (on), Mac
checkout on `main`, test branches (`pt-62`, `pt-53`, `pt-51`) deleted, combat log off. Left: the character (L30 warlock
with wand and food items), a live Defias Thug spawn in Northshire; client was still open when I finished (TERM did not close it).
