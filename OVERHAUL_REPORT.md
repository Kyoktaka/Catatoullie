# Game-feel overhaul report

This pass keeps every existing mechanic, hit area, save format and asset, and layers responsiveness, feedback and a cohesive UI on top. All 13 automated suites pass (about 24,570 checks), including the new `OverhaulFeelTest`.

## What does not apply, and what replaced it

Cattaoullie is a mouse-driven 2D drag puzzle with a fixed camera. Coyote time, jump buffering, dashes, camera follow and 3D have nothing to attach to, so none were added. The equivalents that matter for a drag game were added instead: smoothed paw following, forgiving drop areas, hitstop on success, squash and stretch on grab and release, and an idle hint when the player stalls.

## Files

### Added

| File | Purpose |
| --- | --- |
| `GameFeel.pde` | Easing, springs, hitstop, trauma screen shake, flashes, 260 ms screen transitions, overlay pop-ins, floating text, ring pulses, hand cursor. Time-based effects run only on live frames, so offscreen test renders stay deterministic. |
| `PawFeel.pde` | Smoothed paw following, pad squash on press and grab, carried-item swing and squash, idle breathing, hover glow, grab and reject feedback. |
| `tests/OverhaulFeelTest.java` | 70 regression checks for this pass. |
| `tests/CriticalFixesTest.java` | 71 regression checks for the four audit fixes. |
| `OVERHAUL_REPORT.md` | This report. |

### Changed

| File | Change |
| --- | --- |
| `Catatoullie.pde` | Frame timing, feel update, shake wrapper, flash, toast with tone dot, transitions, cursor. Unused BRIEFING screen removed. |
| `ScavengeScreens.pde` | Level 1 HUD, FIND list, COLLECT bag, level select, results, time-up, pause and help redesign; idle hint; collect, reject and set-aside feedback; Return key skip. |
| `PawRendering.pde` | Pad squash; held item allowed over COLLECT while dragging; settled item always returns inside the can. |
| `AvatarPreview.pde` | Opaque mid-turn crossfade; tap-to-hop with squash, hearts and meow; breathing, lean and shadow. |
| `Effects.pde` | Six particle kinds (chip, sparkle, dust, confetti, crumb, heart) with a 220 cap; low-time edge pulse only during an active search. |
| `RuntimeMedia.pde` | Ten synthesized sound effects on eight voices inside the existing audio thread; `setMusicVolume` removed (unused). |
| `DrawingHelpers.pde` | Chunky buttons with lip, lift and press; icon buttons; softer panels. Same footprints as before. |
| `MenuScreens.pde` | Menu pills; cat hops on coat change and equip; clearer achievement text; unused helpers removed. |
| `KitchenScreens.pde` | Level 2 timer ticks and pulse, target outline pulse and reject flash, accept chime, results, timeout and pause cards. Plain click no longer shows a wrong-drop error. |
| `KitchenLoading.pde` | LEVELS and Esc only exit on a dish's first load, never between stages. |
| `KitchenNavigation.pde` | Restyled victory and pause buttons. |
| `MealScreens.pde` | Level 3 mistake, feed, stack and completion feedback; cat bounce; restyled controls and cards; readable pause label. |
| `OptionsControls.pde` | Sensitivity label accepts an ink colour for light cards. |
| `SpriteAssets.pde` | Unused `clearSpriteMasks` removed. |
| `GameModel.java` | Par-based star cut-offs per can. |
| `tests/GameModelTest.java` | Star checks follow the par rule. |
| `data/languages.json` | Six translations each for "Earn three stars on any trash can." and "NEW BEST!". |
| `test-sketch.ps1` | Runs `CriticalFixesTest` and `OverhaulFeelTest`. |
| `README.md`, `README.txt`, `tests/README.md` | Star rule, Return key, manual checks, test coverage. |

Git metadata (`.gitattributes`, `.gitignore`) was left untouched.

## Bugs fixed and root causes

1. **Cat turned see-through mid-turn.** Both views were drawn at partial alpha during the blend, so at 50% the background showed through. The dominant view is now drawn opaque and the other fades over it.
2. **One click between Level 2 stages discarded the dish.** The loading screen drew and accepted LEVELS (and Esc) during stage transitions, not only on first load. `kitchenLoadingCanExit()` now gates both.
3. **Plain click on a kitchen item showed a wrong-drop error.** A click with no travel was judged as a failed drop. The error now needs more than 12 px of travel.
4. **Dead code.** The unreachable BRIEFING screen (`drawBriefing` and its constant) and six never-called functions were removed: `drawAsideItems`, `drawStagedItems`, `menuFitImage`, `wardrobeSlot`, `setMusicVolume` and `clearSpriteMasks`.
5. **Held item stuck at the bin wall over COLLECT.** `heldPawX/Y` always clamped the item inside the can, so it stayed at the wall while the pointer was over the bag, and stayed pinned there after a rejected drop. The item now follows the paw over COLLECT while dragging, and a released or rejected item always settles back inside the can.
6. **Unfair stars.** Every can used the same cut-offs (80 s left for 3 stars, 40 s for 2), although cans need 16 to 23 moves. Cut-offs now scale with each can's par: 3 stars within 10 s + 2 s per par move, 2 stars within 20 s + 3.6 s per par move. Gold marks on the countdown bar show both.
7. **Return key did not skip the intro or ending on macOS.** Only ENTER was checked; RETURN now works too.
8. **Level 3 pause label unreadable.** Cream text sat on the yellow card. It now uses dark ink.

## How to test

### Run

1. Unzip the archive. Keep the folder named `Catatoullie`.
2. Install Processing 4 in Java mode, then the Video library from **Sketch > Import Library > Manage Libraries**.
3. Open `Catatoullie/Catatoullie.pde` and click **Run**.

### Automated checks (Windows PowerShell, in the sketch folder)

```powershell
./test-model.ps1
./test-sketch.ps1   # add -ProcessingHome / -VideoLibrary for custom installs
```

### Manual checks

- Menu: click the cat. It should hop, squash on landing, show hearts and meow.
- Level 1: grab an item. The pad squashes, the item swings as you move, and a soft pickup sound plays.
- Drag a wrong item onto COLLECT. It shows over the bag, the bag flashes red, and the item returns inside the can.
- Collect several items in a row. The chime rises, the bag bounces, and a green toast names the item.
- Wait seven seconds without moving. A gold ring and arrow point at the next reachable item.
- Let the timer fall under ten seconds. It ticks and the heart pulses.
- Finish a can. Stars pop in one by one; NEW BEST! shows only when you beat an earlier rating.
- Level 2: a wrong drop flashes the target red; a right one rings and chimes. Clicks during a stage transition never leave the dish.
- Level 3: a wrong stack shakes the screen and the cat recoils; feeding plays a chomp with crumbs and hearts.
- Options: set VFX to 0%. Shake, hitstop, flashes and popups should all stop.

## Limits of this verification

- Built and tested on Linux with Processing core 4.5.8 from Maven Central, headless and under a virtual display. It was not run in the Windows Processing IDE. Windows fonts fell back to defaults on Linux.
- Sound effects are checked at the sample level (audible, unclipped, finite, muted by the effects slider). Nobody has listened to them.
- The intro and ending videos were not decoded here; the illustrated fallback was used. Run `./test-video.ps1` on Windows for playback.
- The cat's tail and whiskers are part of the raster art and are not animated separately.
