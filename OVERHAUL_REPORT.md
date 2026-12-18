# Game-feel overhaul report

This pass keeps every existing mechanic, hit area, save format and asset, and layers responsiveness, feedback and a cohesive UI on top. All 13 automated suites pass (about 24,570 checks), including the new `OverhaulFeelTest`.

A second round of fixes, made after play-testing, is described in [Round 2](#round-2-play-test-fixes) at the end.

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

## Round 2: play-test fixes

All 13 suites pass again after this round (24,769 checks). Level 1 dragging was also checked live under a virtual display with real OS mouse events.

### Bugs fixed and root causes

1. **Level 1 drag "froze" outside the can.** Frames were steady (about 17 ms). The cause was clamping: the held item was clamped inside the can and the paw was clamped to y 132..634, so beyond those edges the item stopped while the pointer kept going. It looked like a frozen mouse. While dragging, the paw and item now follow the pointer anywhere on screen (`movePaw`, `heldPawX/Y`). Outside the can and COLLECT the item turns see-through with a coral × and the hint says where to drop. A released item still settles back inside the can. The grab offset also glides to zero, so the item sits under the pointer instead of about 100 px away.
2. **Intro repeated every time Level 1 was opened.** World select replayed the intro on every Level 1 entry. The intro now plays only the first time (saved). Level 2 and Level 3 entry stories work the same way (`level1EndingSeen`, `level2EndingSeen` in the save). Each world card has a WATCH STORY button to replay its story. Reset Progress clears all three.
3. **Cat and trash can overlapped on the loading screen.** The loading screen drew the cat on top of an opening can. It now shows only the selected cat, with its hat and accessory, hopping in a soft spotlight.
4. **Level 2 stove could be lit with one click.** A HEAT button on the main view and a click anywhere on the stove both started heating. The HEAT button is gone. Clicking the stove opens a close-up (`KitchenStove.pde`), and only its power button lights the burner.
5. **Level 2 chopping finished by itself.** Knife gestures ran on a 0.9 s timer like stirring. Chopping is now five cuts, each a click on the board or Space (`CookingModel.chop()`). Waiting does nothing.
6. **Level 2 arm overstretched.** One forearm image was stretched from a fixed shoulder to wherever the paw went. The shoulder now slides below the screen to follow the pointer, so the arm stays short. A long reach tiles the coat's own fur instead of stretching it, skipping the pale cut edge so no stripe shows at joins. The paw holds each tool by its handle. The paw and forearm use the selected coat in Level 2 and Level 3.
7. **Level 3 accidental click cost a heart.** Pressing any visible part of a lower plate removed a heart at once, even on a near miss of the top plate. Now a plain click wobbles the plate and shows "Top plate first!"; only pulling it away costs a heart.
8. **Level 3 lock covered the eating list.** The lock sat over two dish names. The locked list is now veiled, with the lock and "Unlocks after stacking" centred. The next dish to stack or eat has a gold bar.

### Files

| File | Change |
| --- | --- |
| `KitchenStove.pde` (new) | Stove close-up: zoom-in, top-down cookware, burner glow, power button, countdown, auto-close; board chopping and its feedback; main-view burner glow and COOKING... bar. |
| `KitchenHand.pde` | Sliding shoulder; `drawPawWithTool` holds each utensil by its handle. |
| `KitchenActions.pde` | Knife gesture draws hand chopping; other tools use the gripping paw. |
| `KitchenScreens.pde` | HEAT button removed; stove click opens the close-up; board click chops; clearer instructions and reject messages; WATCH STORY buttons; `openWorld()` plays each story once. |
| `KitchenNavigation.pde` | Stove input routed to the close-up. |
| `CookingModel.java` | `CHOP_STROKES`, `chop()`, `choppingByHand()`; knife gestures never finish on a timer. |
| `ScavengeScreens.pde` | Free drag in Level 1; drop hint; loading screen without the can; Space chops in the kitchen. |
| `PawRendering.pde` | Unclamped held item while dragging; `heldOutsideDropZones()`; tiled forearm. |
| `PawFeel.pde` | Ghosted item and × badge outside drop zones. |
| `AvatarPreview.pde` | Optional preview shadow, so the loading hop draws its own. |
| `Catatoullie.pde`, `ProgressScreens.pde`, `EndingMedia.pde` | `endingSeen` saved, set on first play, cleared on reset. |
| `MealScreens.pde`, `InputTiming.pde` | Lower-plate hint and drag-only penalty; next-dish bar; veiled locked list. |
| `data/languages.json` | 21 new strings in all six languages. |
| `tests/*` | `CookingModelTest`, `KitchenSmokeTest`, `UiFixesTest`, `MealSmokeTest`, `CriticalFixesTest`, `OverhaulFeelTest` updated for the new rules, with new checks for each fix. |
| `LEVEL2.md`, `LEVEL3.md`, `README.md` | Controls and rules above. |

### How to test

- Menu, then PLAY: the intro plays once. Choose the Level 1 card again: it goes straight to the cans. WATCH STORY under the card replays it.
- Pick a can: the loading screen shows only your cat.
- Level 1: grab an item and drag it to each screen corner and onto COLLECT. It stays under the pointer the whole way. Release outside: it settles back in the can.
- Level 2: at a HEAT step, the main view has no HEAT button. Click the stove, press the red button, and watch the countdown. At a knife step, drag the knife to the board and click it five times (or press Space).
- Level 2 with each coat: the paw and arm match the coat, and the arm stays short when you reach across the kitchen.
- Level 3 eating: click a lower plate. It wobbles and a hint appears; hearts stay. Drag it away: one heart is lost.
- Automated: `./test-model.ps1` and `./test-sketch.ps1`.

### Limits

- Same as above: not run in the Windows Processing IDE, sounds not heard by ear, videos not decoded here.
- The selected hat is not drawn on the painted Level 3 cat. That art has no hat anchor, and a guessed overlay would look pasted on.
