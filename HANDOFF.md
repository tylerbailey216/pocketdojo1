# Pocket Dojo local handoff

## Office drawn idle, Quick and hit - December 1, 2026

- First additional fighter motion pass: twelve reference-derived 2D Office drawings, preserving purple-black curls, brown skin, blue eyes, suit/skirt, white shirt, gold jewelry and heels. Original reference and portrait files are unchanged. Source sheets/prompts/provenance and scope: `source_art/OFFICE_ANIMATION.md`.
- `art/frames/office/animation.json` now activates idle/blink in Quest and combat, a four-beat Quick plus restored guard, and a four-pose hit reaction. Native `tools/export_office.gd` slices the cleaned sheet at constant scale, registers the lead sole and keeps exact base lower-body pixels for idle. No sprite stretch or eyelid overlay.
- Added `FramePlayer.sample_ticks` for simulation-owned one-shots. Office's Quick is sampled from windup/recovery ticks so contact starts with existing seven-tick damage (Counter adapts its eight-tick windup). Move balance, XP, energy and Quest rules are unchanged. Fighters starting with reduced quest HP no longer emit a false hit reaction on arena initialization.
- Native suite adds actual action loading, drive-before-contact, exact contact/damage agreement, damage-to-hit switching and no false starting hit. `tools/capture_office.gd` renders the real idle/blink, punch sequence and hit poses; reviewed Quest idle, punch contact and recoil at 480 x 854. All 161 checks pass. Retained browser flows and the complete local Quest walkthrough passed with no browser errors; Quest QA explicitly waits for Office's loaded idle to advance. CI and live version must match the committed milestone after deployment.
- Remaining artwork: Office front-facing room idle, Guard, Heavy and steps; Blue Guard dedicated run/idle; Panther boss motion, then Pink. Do not relabel the combat idle as a front-facing room animation. Geometry/contact spacing and secondary motion can be refined after user visual feedback.

## Demo polish: size, Run, frame-by-frame direction - December 1, 2026

- User direction: true frame-by-frame animation only. Breathing/blink that reads like a stretching rubber band, and stills slid around like "a cutout attached to a motor", are rejected. A mesh-warp "living cutout" layer was prototyped this pass and removed before commit. Do not reintroduce warps, whole-sprite bob/tilt/scale or procedural eyelids on gameplay screens. Stack for new frames: Blender, Photoshop, Unreal. Full frame list/format: `source_art/FRAME_ANIMATION_BRIEF.md`.
- `frame_player.gd` plays drawn frame sets from `art/frames/<fighter>/animation.json` (per-frame holds in 60 Hz ticks, shared canvas, registered soles) in the arena (idle/step/guard/quick/heavy/hit), Quest floor (Blue Guard idle/walk/run, enemy idle/guard) and Fighter Room (`room_idle`). Without a set, the still drawing is held. The web export now includes `art/frames/*.json`.
- Gameplay screens no longer cycle Blue Guard's breathing drawings or draw the lid overlay (user called it rubbery). Motion Lab keeps both as the study/inspection tool and its browser checks.
- Sizes: `fighter_scale.gd` matches every fighter's eye-to-sole height to Blue Guard's registered movement scale (`SIZE` holds per-fighter overrides; all 1.0). Quest previously drew Office ~20% larger. The arena backdrop is now cover-fit (no stretch).
- Quest: Run (hold Shift or the touch Run toggle) at ~250 units/s vs. the planted walk (shuffle now 0.30 s). It cycles existing movement drawings until drawn `run` frames exist. Crates slide the player along instead of sticking, entities are depth-sorted, the crate and exits are drawn properly, landing dust, enemies face Blue Guard, a short FIGHT! beat precedes encounters, the name tag sits above the rival. Quest bouts now support held Step/Back like CPU bouts.
- `tools/capture_motion.gd` (run without --headless) saves review screenshots to `test-results/motion/`. 156 native checks pass; browser smoke and Quest walkthroughs passed.

## Harbor Quest foundation - December 1, 2026

- New direction: single-player versus CPU dungeon/quest runner with strength/endurance bonus rounds. Preserve the approved illustrated character style and likenesses, four profiles, pet-like Fighter Room, combat timing, movement art and training work. No character rebuild or 3D substitution. Godot remains the primary game; Blender may supply environments/props/reference and OpenBOR remains the separate experiment.
- Read the supplied `Pocket_Dojo_Quest_Handoff.zip`; original archive retained, text mirrored at `source_art/quest_handoff/START_HERE.md`. Its unchanged warehouse plate is active at `art/quest/warehouse.png`. Remaining pier/truck/reference assets are preserved in the archive for the next milestone.
- Quest Mode is now the main home action. Its launch screen explicitly identifies Blue Guard as the animated demo lead and preserves the user's selected profile. Existing Train, CPU Bout, Rest and Motion Lab remain accessible. Demo rewards belong to Blue Guard even when another profile is selected.
- `quest_run.gd` tracks entry, junction, service, loading and boss, cleared encounters, carried health, route, one-use recovery and paid completion. `quest_floor.gd` provides fixed three-quarter navigation with boundaries, a blocking crate, visible locked/open doorway triggers, contact encounters and keyboard/touch controls using the current 2D drawings. Drawing proportions stay fixed; vertical travel reuses side-facing shuffle poses and needs dedicated directional artwork later.
- Office is the quick/guard sentry (75 HP); optional loading Pink has 85 HP and the original all-rounder behavior. Panther has 100 HP, a 55-tick planted heavy and 55-tick recovery. All encounters reuse `bout.gd`/`arena.gd`, with the warehouse backdrop rather than a new engine. Fight view retains combat lanes; this is not yet seamless free-roaming combat. Room marker/crate presentation is placeholder geometry, not final environment art.
- Exits lock until victory. Service bypasses the optional fight; Loading offers +35 HP after its fight, once. Checkpoints save at room travel, cleared encounters and pickup. Defeat/draw/withdraw do not overwrite the checkpoint or grant sparring rewards. Boss completion grants 40 XP once to Blue Guard; checkpoint and payout share the existing ConfigFile save. Selecting New Harbor Run replaces only quest state. Existing fighter XP/energy remain intact.
- Browser QA adds read-only visible-button coordinates and quest snapshots. `tools/browser_quest.cjs` exercises real touch/keyboard input, sentry, checkpoint/reload, preserved active profile, service route, boss completion and saved one-time XP. CI runs it after the retained browser suite. Native checks cover both route graphs, recovery/persistence, locked exits, health carry, reward ownership model and champion timing.
- Scope remaining from the supplied handoff: pier/semi public Test Your Might (three charged hits, damage layers, original control-lesson reward ownership and developer-only board drill), endurance bonus rounds, richer room geometry and room-specific props, stronger directional/attack animation, route balance and real-device touch testing. Do not claim published-title animation quality or final artwork approval from passing tests.
- Newly supplied root MP3 music files remain untouched and untracked in this pass. `*.mp3` is temporarily excluded from runtime export so local/CI releases match; import chosen tracks into the proper audio pipeline and adjust that exclusion in the music milestone. Original WAV cues remain active.
- Verification: 147 native checks passed. Retained browser tutorial/save/Motion Lab/combat flow passed. New real-input browser run passed touch/keyboard walking, sentry, checkpoint refresh/resume, unchanged active fighter/stats, service route, boss victory, single 40-XP Blue Guard payout and reload persistence, with no browser errors. Portrait and landscape screenshots inspected. Loading route/recovery is model-tested; a full human playthrough of that branch and physical-phone testing remain pending. Browser testing caught and fixed a crate overlapping the service approach; regression now checks doorway clearance.
- Release follow-up: CI missed the short natural closed-eye interval during a screenshot. Motion Lab now supports holding B while body playback is paused to inspect closed eyes. Browser QA holds/releases that real input and retains its closed/open pixel comparison; ordinary blink timing is unchanged. Two native inspection checks bring the suite to 149.
- A subsequent CI run caught a rapid-refresh save race with Godot's asynchronous IndexedDB userfs commit. Web exports now synchronously back up the complete ConfigFile text to the browser's localStorage on each save, and restore a valid backup before reading the active fighter. Existing userfs saves migrate on their next normal save; desktop behavior is unchanged. This keeps checkpoint and XP payout in one atomic browser value. The browser test checks that the reward is present in this backup before its immediate reload; blocked browser storage still falls back to the existing userfs behavior.
- The live champion punished the browser walkthrough's original Heavy-only strategy, although its earlier local/CI runs won. Boss QA now uses the intended Blue Guard reach: retreat when within Panther's range, close if beyond Blue Guard's reach, then Heavy when recovered. Gameplay difficulty/timings are unchanged; this tests evasion and openings instead of depending on attack-spam timing.

## Live Blue Guard Step / Back - November 30, 2026

- Blue Guard now uses the approved movement drawings inside CPU bouts, on either side of the arena. `fighter_step.gd` plays an eight-beat forward shuffle and separate rear-foot-first backward ordering, driven by the combat simulation's step ticks. Rear support remains pinned through lead plant, then lead support stays pinned during rear catch-up. Retreat reverses the support order. One fixed 220/480 display scale keeps body proportions stable.
- Accepted Step/Back actions emit per-fighter step IDs/directions and a 24-tick (0.4-second) recovery. The prior movement recovery was 14 ticks; attacks/damage/reach remain unchanged. Range changes remain discrete at input acceptance. Minimum/maximum range reject phantom travel. Holding keyboard arrows or touch Step/Back repeats on recovery; release finishes the current shuffle and stops repeating.
- Replaced the arena's symmetric spacing tween with actor-only movement. A stationary rival is no longer dragged sideways by the other fighter's input. Visual lane travel is now a short shuffle, rather than the previous large symmetric range slide. Edge following uses world positions and matching floor seams. Other fighters still use legacy sprite travel; Blue Guard is the animation benchmark.
- Blue Guard's new combat poses, facing, blinking and hit tint retain the 2D style. Attack lunge/slash/guard presentation remains the earlier prototype and is not a new drawn attack animation. Dedicated retreat artwork and additional in-betweens can refine the current reuse of existing drawings.
- Runtime anchor constants are checked against `source_art/blue_guard_movement_registration.json`; update them when regenerating changed movement art. Repeated input finishes a prior animation deterministically even if rendering misses its last simulation tick.
- Regression suite includes planted support, mirrored travel, Step/Back round trip, boundary rejection, simulation recovery, actor-only travel and registration agreement. Browser QA selects Blue Guard, plays the lesson, then verifies combat forward/back drawings, displacement, stationary rival and held/released input; normal combat inputs still run. Source, local web, GitHub and Pages must match this milestone after publishing.

## Five-second 2D movement benchmark - November 30, 2026

- User approved the illustrated 2D direction and supplied notes identifying rubber-like whole-sprite scaling, missing drive/recovery poses, and sliding footwork. Preserve the approved character identity/style. Judge naked animation before effects; a passing technical test is not a claim of published-title animation quality.
- Fighter Room now has a **Motion Lab** button beside Rest/CPU Bout. It opens a fixed-camera five-second Blue Guard study: drawn inhale/exhale, load, lead-foot lift/plant, weight transfer, rear-foot catch-up and settle. It has replay, pause, scrubber, immediate Step Now (Space), independent Blink (B), and a guide toggle. No shake, flash, sound, rewards or energy cost in the lab.
- Twelve new 2D drawings are saved in `art/movement_2d/`. Source sheet and complete built-in image-generation prompt: `source_art/blue_guard_movement_sheet.png` / `blue_guard_movement_prompt.txt`. They retain the saved illustration's design and cel-shaded linework.
- `tools/export_movement.gd` slices/registers the sheet at one fixed scale, using the rear support sole through the lead plant and the lead support sole thereafter. Actual rounded registration positions are recorded in `source_art/blue_guard_movement_registration.json`. Breathing frames reuse exact hips/legs/boot pixels below y=280. Rebuild with Godot `--headless --path . --script tools/export_movement.gd`.
- `motion_study.gd` controls individual exposure times and a separate blink clock; `movement_art.gd` draws registered eyelid overlays over the irises without changing the head or image scale. Tutorial idle and Blue Guard's Fighter Room use the new drawn breathing. Other portraits remain still rather than stretching. Removed whole-sprite idle scaling/bob from room, arena and tutorial.
- Combat still uses legacy range sliding/lunge/attack presentation. The new shuffle is currently the isolated benchmark, not a claim of fully replaced combat footwork. Truck/punch mechanics and additional attack in-betweens remain future milestones. OpenBOR remains separate; this pass changes Godot motion playback, not native combat.
- Regression checks now include timing, independent blink while paused, immediate step acknowledgement, exact source lower-body pixels, support anchors within 1.5 source pixels and portrait layout. Browser QA exercises the whole motion study, constant scale, blink, responsive step, no progression writes, then a CPU bout. Ready/lift/closed-eye/settle screenshots were inspected at 480 x 854.

## Active art direction: 2D illustrated strike pass - November 30, 2026

- User explicitly rejected recreating the saved 2D character art as 3D models. The saved illustrations are the foundation; preserve their proportions, facial identity, costume, palette, outlines and shading. Blender is for environments/effects unless the user requests otherwise.
- Tutorial and OpenBOR now use `art/training_2d/strike_0000.png` through `strike_0015.png`, exported from `source_art/blue_guard_2d_strike_sheet.png`. The original art is unchanged. This new sheet is reference-derived 2D artwork made with the built-in image-generation tool; it is not a literal layered extraction of the original pixels.
- Six unique drawn poses are held/reused across sixteen timeline frames: ready, anticipation, overhead, descending, contact and follow-through. Contact stays at frame 8 / 0.4 seconds. It is stepped key-pose animation, not sixteen unique poses or a skeletal cutout rig. Mechanics/rewards are unchanged.
- Reproduce the sprite export with Godot `--headless --path . --script tools/export_2d_strike.gd`. The script slices and uniformly scales the sheet, aligns boot baselines and writes transparent 384 x 512 sprites. Full art prompt, timeline manifest and provenance are saved beside the sheet; see `source_art/2D_ART_WORKFLOW.md`.
- The earlier 3D `.blend`, generator and `art/training/` sprites are legacy work. They are retained but inactive; old 3D sprites are excluded from the web export. Do not use the Blender character generator for the active tutorial.
- Visual QA: reviewed the six-pose source sheet, transparent export, and Chrome ready/contact screenshots at the actual 480 x 854 viewport. Character details remain readable; no rectangular background is visible. Game regression build and full lesson/reward/save/reload/bout flow passed. Native startup smoke passed with both models. User art-direction feedback is still needed; do not treat technical test success as visual approval.

## Blue Guard costume and face pass - November 30, 2026

- Replaced all sixteen tutorial sprites with a more detailed Blender adaptation: swept white shoulder fins, cropped cobalt bodice with crossed lacing and piping, V waist trim, split tabard, gauntlet chevrons/knuckles, boot crests and highlights, long tapered gold ponytail with strands, inset eyes/brows/lashes and ear/mouth detail.
- Preserved rest-bone roll during animation. The old tracking quaternion twisted meshes away from their authored rest orientation and hid costume details. The editable rig and deterministic generation script remain in the same source paths.
- Raised Cycles samples to 24, added dark Freestyle contours and warmer neutral lighting. Tutorial now renders the sprite without hologram tint and labels it Strike Practice. Timing, rewards and controls remain unchanged; roster illustrations are retained.
- `-- --preview` after the Blender script renders frame zero to `.cache/blue_guard_v2_preview.png`. Without that argument, render all sixteen game frames. The shared OpenBOR module consumes those same frames.
- This is a visibly more detailed 3D adaptation, not a finished match to the illustrated reference. Fine silhouette/face sculpting, more organic anatomy, secondary hair/clothing motion and the two-fighter challenge remain future work.
- Verification: regression build passed; Chrome completed the lesson/reward/save/reload/bout flow without runtime errors, and the in-game contact screenshot was inspected. Native OpenBOR startup smoke passed with both updated models. Shoulder fins are anchored to the torso to avoid swinging into the face.

## Browser cache fix - November 30, 2026

- Web exports now use `game-<full commit>` basenames for Godot's JS, WASM, PCK and supporting assets. index.html remains the entry point. Old generated releases are removed from local output after successful export. Each milestone now requests distinct game files rather than reusing index.pck/index.wasm.
- A small bottom-right build label displays the loaded HTML's commit. Browser QA verifies that label against version.json and checks the versioned loader URL before playing.
- Pages HTML can still be cached for ten minutes. A release link with `?v=<commit>` fetches a fresh entry page. Latest strike polish is inside Train / Learn Controls; the home portrait and detailed character model are unchanged.

## Strike feedback pass - November 30, 2026

- Tutorial contact now holds the successful pose and debris for 65 ms, adds a short descending speed arc, localized impact flash and decaying 3-pixel shake. Presentation only: timing windows, rewards and lesson duration are unchanged. The impact effect uses its own age so it cannot restart when the lesson completes.
- Strength builds a luminous ring at the coach's feet. The original synthesized board hit now layers a dry crack, low body and delayed splinter snap. The native OpenBOR module shares this updated sound; Godot-only presentation effects remain in the tutorial renderer.
- Art target estimate: roughly 3-5 focused passes, subject to visual review. This feedback pass does not replace the study model. Next: reference-matched Blue Guard proportions, silhouette and materials; then pose/secondary-motion refinement and lighting/cleanup. A detailed production character remains outstanding.
- Browser QA saves `test-results/tutorial-impact.png` during a real timed strike for visual review.

## Current milestone - November 30, 2026

- Train now opens **Test Your Might**, a playable single-coach controls lesson inspired by the supplied Twin Strike video/control deck. Step, Back and Guard precede four Build Strength taps and a timed Quick/Heavy board strike. Both strike buttons finish this introductory drill; their distinct timings remain in bouts. The timing marker freezes on the judged input.
- Failed attempts are free. Successful contact breaks three boards with debris and a sound cue; completion grants 10 XP and consumes one energy once. Leaving early does neither. The browser check completes the lesson, checks the reward is not duplicated, reloads to verify persistence, and then enters a CPU bout.
- Shared keyboard bindings: Left/Right = Back/Step; G = Guard; J = Quick; K = Heavy. B = Build Strength in the drill only. Current touch buttons are kept as well.
- `source_art/blue_guard_strike_study.blend` contains an articulated, keyframed Blender 5.2 motion-study rig. `tools/create_strike_study.py` rebuilds its sixteen transparent poses in `art/training`. This is a technique hologram, not the finished illustrated character rig. Original combat/profile art is retained. Full production character modeling and the two-fighter challenge remain future work.
- Original synthesized charge, swing, board-hit and success cues live in `art/audio`; reproduce with `python tools/create_training_audio.py`.
- User-supplied MP4 and control deck are copied unchanged into `source_art/reference/`, along with movement observations. The source_art .gdignore keeps them out of Godot and the web build. Originals in the outer folder are preserved.
- **OpenBOR is now an isolated native comparison workflow.** `experiments/openbor/README.md` describes setup, build, smoke and launch. `tools/openbor_workflow.py` pins and verifies the official Windows archive, adapts the shared Blender frames to indexed native sprites, builds a PACK module with two models and sound cues, and verifies every packaged file by reading it back. The release tag is v7533; the official Windows binary reports build 7530/9695908, recorded in runtime.json.
- Native startup smoke passed with both models, frames, fonts and menu resources loaded. It uses dummy SDL with a software renderer and is not a claimed played match. Native controls, collision tuning, latency, and side-by-side gameplay feel still need a hands-on comparison. The native module has no menu soundtrack; the resulting missing default music warning is benign.
- GitHub Actions now also builds/verifies the native module and uploads it with its manifest/license as an artifact. Godot remains the main game/Pages runtime; OpenBOR is not embedded in the browser build.
- Browser checks use a read-only `?qa=1` state bridge to verify real input timing and saves. Ordinary play does not expose the QA state.
- Regression suite: 114 simulation, layout and training checks. Browser QA additionally tests lesson completion, one-time rewards, persistence and combat entry.

## Working locations

- Active repository: `D:\POCKET DOJO\pocketdojo1\pocketdojo1`
- GitHub: https://github.com/tylerbailey216/pocketdojo1
- Branch: `main`
- The parent folder also contains an empty Git repository and the original bundle. Run Git commands from the active repository above. Do not add the nested repository or bundle to the parent repository.
- After each milestone or important pass: run relevant checks, update this handoff, commit, push, and verify local HEAD equals the remote main commit. Never force-push over remote changes.
- Pages game URL: https://tylerbailey216.github.io/pocketdojo1/
- `.github/workflows/pages.yml` now tests and exports this same source with Godot 4.7 on every push to main, then deploys `build/web` through GitHub Actions. Pages uses workflow deployment rather than the legacy README/Jekyll build.
- Run `python tools/build_web.py --godot '<Godot console executable>'` for the matching local web build. It runs the regression checks before export. Serve `build/web` with a local HTTP server; do not open index.html as a file.
- After a push, verify the deployment succeeded and the live `/version.json` commit equals local HEAD. Rebuild locally after committing so its version.json matches too. Desktop and browser saves remain separate; mirroring refers to code and game versions.
- `tools/github_pages.py` inspects Pages and the three latest Actions runs through the existing Git credential helper without printing credentials. The `enable-actions` argument selects workflow publishing.
- GitHub blocks commits authored with the configured private email. Use `git -c user.email=tylerbailey216@users.noreply.github.com commit ...` for project milestones.

## Baseline assessment - November 27, 2026

Read README.md for the original design handoff and next build sequence. Current build is a portrait-and-text combat prototype with four fighter profiles, instant training, rest, CPU combat, and local ConfigFile saves. Animated arena sprites and linked multiplayer are not implemented.

Godot 4.7 stable is installed at `C:\Users\Admin\OneDrive\Desktop\Godot 4.7\Godot_v4.7-stable_win64.exe` (console sibling also available). Project import passed with the console executable. README reports an earlier smoke test under 4.7.2; that version was not verified locally.

Run the regression check from this repository:

```powershell
& 'C:\Users\Admin\OneDrive\Desktop\Godot 4.7\Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/playability_check.gd --log-file ./playability.log
```

Result: 90 checks passed, zero failures. Covers movement, recovery, heavy reach/damage, blocking/counters, 80 seeded rounds across the four player fighters against Pink, timeout draw, home layout height, combat control width, and exit button height at the default viewport. Tests do not write fighter saves.

The sandboxed engine reports a system certificate-store error; the elevated editor import completed without that error. Desktop automation failed twice because its native pipe was unavailable. No visual or real-input playtest has been completed, and save persistence, real phone touch behavior, and combat feel remain unverified.

## Graphics polish pass - November 27, 2026

- Replaced the arena panels with four separate, transparent combat cutouts derived from the original designs. Integrated the newer GitHub Fighter Room work: its palette, energy meter, mood labels, home stage sprites, and 480 x 854 layout are retained. The original reference sheets remain untouched in art/.
- Created the moon-gate dojo in Blender 5.2, saved the editable scene at `source_art/moon_dojo.blend`, and rendered `art/arena/moon_dojo.png`. Reproduction script: `tools/create_dojo.py`. Source art has `.gdignore` so Godot does not invoke Blender during imports or CI.
- `arena.gd` renders idle breathing, smooth range movement, windup lean/rings, attack lunges/trails, guard/counter arcs, hit tint/recoil/sparks, light shake, motes, health bars, timer, and result overlay. It reads combat state without changing simulation timings or damage.
- This is a 2D cutout animation pass, not skeletal or frame-by-frame limb animation. A future rig/pose pass can build on these separate combat assets.
- 97 simulation/presentation checks passed. Browser QA now enters a bout, verifies changing animation frames, clicks Step and Quick, and checks for runtime errors. Arena screenshot inspected for facing, sprite transparency, stage placement, and button fit.

## Remaining hands-on testing

Web publishing pass: local single-threaded export and headless Chrome startup passed, with a visible game canvas and zero browser console/page errors. Home screenshot was inspected at 480 x 800. The first template attempt exposed a SharedArrayBuffer error; build_web.py now explicitly uses web_nothreads_release.zip. CI repeats regression checks and browser startup before deployment. Run `npm ci`, then `npm run test:browser` against the local preview server (installed Chrome on Windows; Playwright Chromium in CI). Full combat feel and phone touch testing remain outstanding.

1. Open project.godot in Godot and run F5. Select each fighter; Train should add 10 XP and consume one energy, Rest should restore three energy, and CPU Bout should unlock at 10 XP.
2. Play a complete bout, try Step/Back, Guard then Quick, and Heavy at range two (Blue Guard reaches three). Confirm readable feedback, result rewards, and return navigation.
3. Restart and confirm active fighter, XP, and energy persist independently per fighter.
4. Assess real input timing and feedback before implementing the timing drill or animated matchup described in README.

## Fighter Room visual pass

The portrait design targets 480 × 854 and expands with the viewport. The Fighter Room uses a palette per fighter, an energy meter, energy-based mood labels, and a prominent Train action. CPU bouts have separate themed stage panels and live health bars. Panther uses an isolated stage sprite with a subtle breathing loop. The remaining fighters use their reference illustrations in stage panels, with Pink cropped to the front view. Original reference files remain in the project. Pose animation, rotation, and real phone testing are future work.

## Stage art and combat feedback

Office, Panther, Blue Guard, and Pink now use transparent stage sprites in the Fighter Room and in bouts. The original reference sheets are retained as source art. CPU bouts share an arena. Spacing follows the existing range rules, attacks lean forward, guards show an arc, and damage triggers a flash and recoil. Combat still uses the same fixed-tick rules and front-facing art. Dedicated combat poses and sprite turnarounds are future work.
