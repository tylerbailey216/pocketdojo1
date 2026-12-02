# Pocket Dojo

Play online: https://tylerbailey216.github.io/pocketdojo1/

## Harbor Quest prototype

**Quest Mode** is the primary Fighter Room action. This first single-player quest uses Blue Guard as the animated demo lead while preserving your selected roster profile. Walk with arrows/WASD or hold the touch direction buttons. Approach a CPU fighter to begin combat; cleared-room exits unlock afterward. Combat retains Left/Right range control, J Quick, K Heavy and G Guard.

Office guards the entrance. At the junction, Service is the short route to Panther; Loading adds Pink and a one-use +35 HP recovery. Health carries between encounters. Cleared rooms, route and pickup state save independently from fighter stats. Withdraw or lose to retry from the last checkpoint. Completing the run grants Blue Guard 40 XP once and returns to your selected Fighter Room. New Harbor Run replaces that quest checkpoint.

This builds on the approved 2D character art, registered shuffle, combat simulation and original training lesson. The supplied warehouse plate is reused across rooms; doorway/crate markers and vertical footwork are early prototype presentation. The pier/semi strength challenge, endurance bonus rounds, additional enemy/attack drawings and richer room layouts are the next milestones. The board lesson, sparring and Motion Lab remain available during this first quest pass. Supplied root MP3 files are preserved but excluded from releases until their music pass; existing WAV cues continue to ship.

The local Godot game and browser game use this same source. Every push to `main` runs the regression checks, exports with Godot 4.7, and deploys the result to GitHub Pages. A failed check prevents deployment. The live `version.json` records the deployed source commit. Desktop and browser fighter saves are stored separately on each device/browser.

To build the browser version locally in PowerShell:

```powershell
python tools/build_web.py --godot 'C:\Users\Admin\OneDrive\Desktop\Godot 4.7\Godot_v4.7-stable_win64_console.exe'
python -m http.server 8768 --bind 127.0.0.1 --directory build/web
```

Then visit http://127.0.0.1:8768/. The build helper downloads and caches the official web export template. Generated builds and templates are ignored by Git. See HANDOFF.md for the active checkout and milestone procedure.

Open `project.godot` in Godot 4, let the editor import the art, then press F6 with main.tscn open or F5 to run the project. This source project uses the Compatibility renderer and GDScript. It was smoke-tested headlessly in Godot 4.7.2.

## First session

Office now has illustrated idle/blink, Quick and hit-reaction frames in Quest and combat. Visit Quest Mode to meet the animated sentry. The original Fighter Room portrait remains in place until its separate front-facing idle is drawn. Sources, exact generation prompts and export instructions are in [Office animation notes](source_art/OFFICE_ANIMATION.md).

Open **Motion Lab** beside Rest/CPU Bout for the five-second Blue Guard movement benchmark. Replay or scrub the drawn breath, step and settle; use Step Now (Space), independent Blink (B), and Guides to inspect planted boots. The camera and drawing scale stay fixed, with no flash/shake/audio masking the motion. The lab never changes XP or energy.

Blue Guard's **CPU Bout Step/Back** now uses the drawn shuffle too. Tap or hold the buttons or Left/Right arrows; the current 0.4-second shuffle completes before repeating. Step leads with the front boot; Back leads with the rear boot. Only the moving fighter changes world position. Other fighters still use the earlier travel presentation; attacks remain the current prototype effects.

1. Pick a fighter and open **Train / Learn Controls**. Practice Step, Back, and Guard, tap Build Strength four times, then time Quick or Heavy inside the gold zone to break the boards and earn 10 XP. Mistimed strikes can be retried for free; one energy is consumed only on completion.
2. Tap **CPU Bout** and use Step and Back to manage range. Quick is faster and reaches range 1. Heavy reaches farther and has a longer recovery.
3. Time Guard against the rival's windup. Tap Quick after a successful block for a longer-reaching counter.
4. Return home after the result. Progress and energy are saved locally for each fighter. Rest restores energy.

One round lasts up to 45 seconds. A knockout ends the round early. The higher HP wins on timeout and equal HP yields a draw. Training is now an interactive controls lesson; completed training consumes energy without changing combat stats. All four fighters are selectable. Pink is the all-rounder and uses the baseline move timings, reach, and damage. Office trades Quick damage for speed, Panther trades Heavy speed for power, and Blue Guard trades Heavy damage for range. Fighter labels are provisional.

Keyboard controls: Left/Right = Back/Step, G = Guard, J = Quick, K = Heavy. B builds strength only in the board-breaking drill. Both Quick and Heavy can finish this introductory timing drill; their distinct combat timings remain in CPU bouts.

The tutorial uses illustrated 2D Blue Guard poses derived from the saved character artwork. Six unique drawings form a sixteen-frame strike timeline; these replace the earlier 3D character study. Export them with Godot `--headless --path . --script tools/export_2d_strike.gd`. See `source_art/2D_ART_WORKFLOW.md` for sources, the saved generation prompt and limitations. Generate original sound cues with `python tools/create_training_audio.py`. Reference media is backed up in `source_art/reference/`; none is required at runtime.

Drawn idle and shuffle source: `source_art/blue_guard_movement_sheet.png`. Export its twelve registered poses with Godot `--headless --path . --script tools/export_movement.gd`. Breathing retains the exact same lower-body pixels, while eyelid overlays blink on an independent clock. Dynamic whole-body breathing scale is no longer used.

OpenBOR is integrated as a separate native comparison workflow, using the shared motion renders and sound cues. Setup, module building, native startup checks, and limitations are documented in [experiments/openbor/README.md](experiments/openbor/README.md). GitHub Actions also builds and checks the native module package at each milestone. The main game and Pages version continue to run in Godot.

## Art direction

The CPU arena now uses separate transparent combat cutouts for all four fighters, a Blender-rendered moon-gate dojo, animated spacing and breathing, windup rings, attack trails, guard arcs, impact sparks/recoil, and live health bars. These are 2D cutout animations driven by combat state. The Fighter Room retains its palette, mood, energy meter, and home stage sprites; original reference sheets remain in art/.

The editable stage is `source_art/moon_dojo.blend`. Rebuild its render with Blender 5.2:

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe' --background --python tools/create_dojo.py
```

The `.blend` is excluded from Godot importing through `source_art/.gdignore`; only the rendered PNG ships in the game.

All four JPEG references are byte-for-byte copies. Preserve each fighter's facial features, skin tone, silhouette, proportions, hair, outfit details, palette, outlines and cel shading. Keep the full reference panels for selection and profile views. Use approved, separately drawn side-facing sprites for arena animation. Start with idle, step, guard, quick strike, heavy strike, hit reaction and victory. Match the lines and shading of the fighters in future stages.

## Build sequence

- Turn Train into a short timing drill. Add a second programmable rival once the first matchup feels responsive.
- Build one animated matchup before producing a full roster. Put movement, hitboxes and timing in the combat simulation and keep animation tied to that state. Use XP for PvE progression and give linked bouts normalized combat stats.
- For Arcade Link, test two phones on the same Wi-Fi with host/join, synchronized start, rematch, and clear disconnect handling. Treat a disconnect as an interrupted match. Keep match inputs transport-independent and measure input delay on real phones. This starter has no link implementation.
- Prototype offline discovery as a separate device test. Google Nearby Connections supports iOS and Android and may use Bluetooth or Wi-Fi. A native integration and real-device latency tests are needed before committing to it. iOS export requires macOS, Xcode and Godot export templates.

Engine license: https://godotengine.org/license/
Nearby Connections: https://developers.google.com/nearby/connections/overview
Godot iOS export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
