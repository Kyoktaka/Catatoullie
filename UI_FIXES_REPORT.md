# Catatoullie UI and gameplay fixes

Implemented both supplied briefs in the existing Processing sketch. Original artwork, screen composition, three levels, LIFO/FIFO rules, rewards and mission limits are preserved.

## Causes and corrections

| Issue | Cause | Correction |
| --- | --- | --- |
| Repeated menu introduction | PLAY unconditionally started the opening movie. | Persist `introSeen` immediately on the first menu trigger. Later PLAY opens world selection. Reset clears the flag; intentional level selections retain their story transitions. Active cutscenes reject duplicate starts; stopping the intro stops its cached movie without changing the Windows audio-session volume. |
| Ingredients covering the interface | Gameplay sprites rendered after protected panels; placement ignored image extents. | Clip pile and staged art to the bin; render panels above gameplay. Keep full ingredient sizes. |
| Rejected bin-edge drops | An ellipse excluded visible interior corners. | Accept the visible central interior rectangle and clamp the complete, trimmed sprite and shadow inside it. Preserve grab offsets, staged retrieval and top-only stack removal. Invalid drops retain the item and show feedback. |
| Small checklist and instructions | Long labels shrank to fit single lines. | Add localized VIEW/CLOSE checklist, wrapping, completed checks and NEXT highlighting. Clarify both required notes; improve kitchen instructions, recipe highlighting, storage and prepared-item labels. |
| Oversized timer | Fixed 458 × 83 rendering. | Scale supplied frame and countdown together to 366 × 66, centered. The two-minute limit remains unchanged. |
| Similar flour and cornstarch | Separate mappings used almost identical powder sacks. | Reuse the existing Level 2 cornstarch box for both Level 1 cornstarch occurrences. Show only the held item's localized name. |
| Oil moved onto prepared shelf | Stage completion cleared the pan and produced a draggable `hot_oil` item. | Keep heated oil as pan state across the heating/frying boundary. Remove redundant pan/oil transfers. Frying chicken renders inside that pan. Preserve five FIFO stages and other equipment resets. |
| Unclear Lumpia progress | Three seal cycles had no persistent count display. | Derive 0–3 wrapped rolls from completed model sealing actions. Incomplete, wrong and duplicate actions do not count; retry resets naturally. |
| Missing preview/locks | Level 3 art was conditional on unlock; Level 2 lacked an overlay. | Always show existing spaghetti/burger previews, overlay the supplied lock while locked, retain progression gates and explain locked clicks. Cache optional images and tolerate missing files. Apply matching previews to wardrobe maps. |

The expanded FIND panel blocks mouse and keyboard gameplay input. Its timer deliberately continues; closing it preserves the stack, held item and collection progress. Existing Pause/Help timing is unchanged.

Save format is version 7. Legacy saves default missing `introSeen` to false, independently of completion. Wardrobe rewards and settings survive progress reset.

## Changed files

- Story/save: `Catatoullie.pde`, `MenuScreens.pde`, `ProgressScreens.pde`, `RuntimeMedia.pde`.
- Level 1: `ScavengeScreens.pde`, `IngredientArt.pde`, `data/ingredient-assets.json`.
- Kitchen/previews: `CookingModel.java`, `CookingRecipes.java`, `KitchenScreens.pde`, `KitchenNavigation.pde`, `KitchenAssets.pde`.
- Shared text: `Localization.pde`, `data/languages.json`.
- Verification: `test-sketch.ps1`, `tests/UiFixesTest.java`, and affected model, sketch, kitchen, optimization and video tests.

Reused art: `LEVEL2/FOOD (steps image texture)/Ingredients Container/corn_starch.png`, `LEVEL2/FOOD (steps image texture)/cooked ingridients/chicken_in_grease.png`, `LEVEL3/cooked-food/cooked-burger.png`, existing spaghetti, pan, paper, health bar and lock sprites. No new artwork or dependencies.

## Validation

`test-model.ps1` and `test-sketch.ps1` passed **24,223 checks**. After adding the text-wrapping cache, the optimization suite passed 33/33 checks and the UI/localization suite passed 2,126/2,126 again. Native video playback was also rerun successfully after the final media cleanup change.

| Suite | Passed checks |
| --- | ---: |
| GameModelTest | 12,439 |
| CookingModelTest | 3,839 |
| MealModelTest | 1,841 |
| SketchSmokeTest | 2,114 |
| KitchenSmokeTest | 1,597 |
| MealSmokeTest | 62 |
| IntroSubtitleTest | 63 |
| MealAudioTest | 112 |
| OptimizationTest | 30 in full run; 33 after caching |
| UiFixesTest | 2,126 |

Coverage includes all five searches and dishes through real handlers; all four bin corners and edge midpoints with retrieval; modal input blocking with continued countdown; fresh, skipped, exited, reopened, legacy and reset intro state; locked clicks; and readable wrapping across all seven languages. Negative save/asset tests intentionally print missing-art and malformed-save messages.

`test-video.ps1` passed native Processing/GStreamer playback: both ending clips decoded 239 frames over 10.006 seconds and disposed correctly. The opening movie decoded live frames, skipped cleanly, stayed suppressed on the second menu PLAY, and disposed. Duplicate starts were rejected.

The initial UI benchmark, before the paw follow-up below, completed with `test-performance.ps1 -Pacing -OutputDirectory tmp/ui-fixes/performance-cached`. Warm scenes loaded zero images per frame. Cached wrapping reduced search allocation from 310 to 171 KB/frame and kitchen allocation from 179 to 108 KB/frame versus this patch's initial uncached run.

| Scene | Mean offscreen render | Hidden-window FPS |
| --- | ---: | ---: |
| Menu | 6.68 ms | 51.94 |
| Level 1 | 13.97 ms | 51.01 |
| Kitchen | 8.18 ms | 59.45 |
| Storage | 11.99 ms | 56.01 |
| Level 3 | 9.91 ms | 59.31 |

These host-specific probes exclude audio/video and do not establish visible-window performance. A sustained 60 FPS is not achieved in every scene; search p95 frame interval was 26.09 ms. CSV evidence is under `tmp/ui-fixes/performance-cached/`.

Test saves are isolated under `tmp/`. At the end of the initial fixes, the personal `data/savegame.json` SHA-256 was unchanged (`80E5CA16879D03956C93EDFBFFD5728AB578FF9E93AB8AD8325AD331DF13F7BD`). Subsequent normal play/settings changes are separate from the isolated follow-up tests. `git diff --check` passed. The existing optimization report was not changed.

Screenshots are generated under `tmp/ui-fixes/`, `tmp/qa/` and `tmp/qa-kitchen/`. Automated interaction checks call the actual sketch input handlers and render with Processing Java2D. They do not constitute a human playthrough or speaker/listening test.

Representative renders: `tmp/ui-fixes/levels-fresh.png`, `checklist-6-3.png`, `papers-1-3.png`, `heated-pan.png`, `lumpia-0.png` through `lumpia-3.png`, and `flour-and-cornstarch.png` (all in `tmp/ui-fixes/`).

## Audio and paw follow-up

The initial `introMovie.volume(0)` cleanup introduced an audio regression on this Windows setup. A live reproduction showed the Java audio-session volume becoming zero after the cutscene stopped, even though the mixer thread continued rendering nonzero music/effects. The user confirmed the independent output probe was audible. The accidental zero-volume Java entry was restored without changing other applications or endpoint master volume.

Movies now use their own GStreamer `volume` audio-filter element. No gameplay code calls `Movie.volume()`, including intro playback, ending playback, sliders or cleanup. Music can reach zero during a cutscene without muting the Java Sound effects. Filters are cached with their movie and released on movie disposal. This uses the existing Processing Video/GStreamer dependency; the [GStreamer volume element](https://gstreamer.freedesktop.org/documentation/volume/index.html) scales audio samples within its own pipeline.

The final native output probe exercised menu, movie, Music zero plus click, movie skip, menu effects and restored menu music. Windows session volume stayed at 1.0 through the transition; output peaks remained nonzero when music/effects should be audible. Evidence: `tmp/paw-fixes/audio-transition.log` and `audio-session-meter.json`.

Held items now render between the palm/forearm and curled foreground toes, with a small contact shadow. The gripping paw is drawn last and its visible location remains aligned with the pickup hitbox after rejected drops. Top-only LIFO access, staging, collection order and timers are unchanged.

`PawRendering.pde` caches recolored versions of the original art for ginger, blue, white, black and Silver Vox. Fur shading, stripes, alpha and outlines are retained. Both Level 1 paws, kitchen/tutorial hands and the Level 3 dish-drag hand use the selected coat. No replacement artwork was downloaded or generated.

Follow-up files: `PawRendering.pde`, `ScavengeScreens.pde`, `KitchenHand.pde`, `KitchenScreens.pde`, `MealScreens.pde`, `RuntimeMedia.pde`, `EndingMedia.pde`, `tests/PawRenderingTest.java`, `tests/EndingPlaybackTest.java`, `test-sketch.ps1`.

The full follow-up `test-sketch.ps1` passed **6,184 checks**, including **77 paw rendering/input checks**. Native `test-video.ps1` passed again: ending clips decoded 239 and 240 frames respectively over 10.006 seconds; the intro decoded, skipped, stayed suppressed on the second PLAY and disposed. Software-filter ownership and cleanup assertions passed. The final error-cleanup-only change was compiled and covered by that native video rerun.

Five-coat screenshots for all three levels: `tmp/paw-fixes/level1-grip-coat-0.png` through `level1-grip-coat-4.png`, with corresponding `level2-coat-*` and `level3-coat-*` files. Runtime frames/performance were not rebenchmarked after the paw follow-up. Reopen the sketch and run it again to load the new code into an already-open Processing session.

## Grip overlap and fullscreen correction

The previous foreground crop included too much of the palm and crossed the centre of held items. The foreground now uses only the fingertips. Both hand layers share a contact point sampled from the item's opaque edge facing the wrist. This applies to both search paws, kitchen items, tutorial equipment and Level 3 dishes. The broad extra contact ellipse was removed. Pickup ownership, drop positions and coat colors are preserved.

The sketch now launches fullscreen. Processing's `windowRatio` fits the original 1280 x 720 canvas without cropping. Backgrounds, movies, overlays and kitchen landmarks use that logical size; mouse events are mapped from display pixels into the same coordinates. Unused display margins are filled after rendering.

The current build passed 6,032 focused checks: PawRenderingTest 100, OptimizationTest 33, MealSmokeTest 62, KitchenSmokeTest 1,597, SketchSmokeTest 2,114 and UiFixesTest 2,126. Coverage includes six display aspect/size combinations, scaled menu input, storage landmarks, preserved grip-centre visibility and existing level interactions. Native FullscreenProbe passed seven additional checks on the actual 1536 x 864 display, including fullscreen dimensions, menu clicks, top-only pickup, drag ownership and staging. It did not load or save personal progress or initialize audio. Evidence: `tmp/paw-fixes/fullscreen-result.txt`, `fullscreen-menu.png`, `fullscreen-grab.png` and the refreshed five-coat screenshots. Audio/video playback was not rerun for this geometry-only follow-up.
