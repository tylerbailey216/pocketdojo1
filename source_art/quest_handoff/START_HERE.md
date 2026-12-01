# Pocket Dojo — Codex implementation handoff

Work in the existing tylerbailey216/pocketdojo1 Godot project. Implement a single-player prototype in which the player raises a fighter at the dojo, explores a short maze, fights CPU opponents, defeats a boss, and returns home with progress saved. Quest Mode is the primary play button. The first public Test Your Might challenge is Blue Guard versus the oversized orange semi on the pier. Keep the virtual-pet Fighter Room central to the experience. Competitive 1v1 and Arcade Link are future expansions.

## First — Build one complete Quest run

1. Read README.md and HANDOFF.md, inspect current main, and preserve ongoing changes. At handoff the verified source baseline was 0ab184c. Trace main.gd for home, navigation, training and persistence. Reuse bout.gd and arena.gd for combat, and fighter_step.gd, movement_art.gd and motion_study.gd for Blue Guard’s registered movement. Maintain the existing Godot-to-Pages build and QA workflow.
2. Make a hand-built harbor warehouse that takes about three to five minutes to clear. Start with Blue Guard as the fully animated demo lead. Keep the four profiles and Pink’s all-rounder role. Make the demo lead clear before entering Quest and preserve the user's active roster selection.
3. Let the player steer through walkable space with touch and keyboard. Use a fixed three-quarter camera, collision boundaries and visible doorways. The entry corridor has one CPU sentry. At the junction, the short service passage leads directly to the boss. The loading bay offers a second encounter and a one-use recovery pickup before the routes rejoin. Carry health across rooms so the route choice matters.
4. Start encounters in the room where contact happens. Lock the exit while an encounter is active, surface Quick, Heavy and Guard, then return movement control on victory. Use the existing sidestep/shuffle and combat timing. Give the boss a readable planted windup, an attack players can evade or guard, and a recovery window for a counter. For this slice use existing roster art, e.g. Office as sentry and Panther as the warehouse champion. Give each a distinct behavior. Treat those assignments as demo casting.
5. Save at cleared-room boundaries. Resume with the same fighter, remaining health, cleared encounters, route and pickup state. Handle defeat and voluntary exit with clear return/retry choices. On victory, award Quest XP once, display the result, and return to the Fighter Room. Keep CPU Bout accessible as sparring.

## Next — Make the semi the first public Test Your Might challenge

Trace training_drill.gd, training_stage.gd, timing_meter.gd and training_audio.gd before editing. Route the public training action to the pier. Retain the control lesson and existing reward ownership. Preserve the board drill, artwork, and tests behind a documented developer-only route or flag, default off for public builds.

Compose the scene with the supplied layers. The approved scale and HUD reference shows the grille looming above Blue Guard, the cab cropped by the frame, a clear glove-to-grille contact point, and two readable meters. Keep character scale constant. Use real buttons and live meters in Godot. Build Strength charges the blue gauge. A well-timed Strike contacts the truck and reduces its orange durability. Start with three successful charged hits as a tunable target. Show accumulating visual damage and a disabled-truck end state. Misses allow retries. Use the current training completion rules of 10 XP and one energy, charged exactly once on success. Keep this challenge accessible from home independently of the Quest boss.

For contact, use the repository’s illustrated strike timeline. Trigger durability loss, the first visible damage change, sound, and recoil on the same simulation tick. Preserve foot planting, independent eyelid blinking, constant drawing scale, follow-through and recovery.

## Graphics to import

| Supplied file | Demo use |
| --- | --- |
| runtime/warehouse.png | New harbor interior for the first junction and encounters. Add walkable bounds, navigation and doorway triggers in Godot. |
| runtime/pier_background.png | Empty harbor stage. Reserve sky and lower corners for responsive HUD placement. |
| runtime/semi_intact.png | Transparent truck layer. Scale independently of the fighter with wheel contact anchored to deck. |
| runtime/semi_disabled.png | Final damage state. Register against the intact front wheel and verify the sprite swap at gameplay scale. |
| runtime/blue_guard_ready.png | Transparent right-facing ready pose and design reference for scene alignment. Use existing animated poses during movement and attacks. |
| reference/pier_scale_and_hud.png | Approved giant semi composition, gauges and arcade controls. Keep this out of the runtime HUD texture set. |
| reference/punch_pose_study.png | Windup/contact art reference for the animator. The repo includes a more complete registered sequence. |

Use runtime PNGs where appropriate and keep reference art outside the export. Create intermediate damage overlays from the intact truck with the same canvas, pivot, wheel baseline and ink weight. For missing Quest props, draw simple original doorway indicators, a recovery pickup and its collected state in the established cel-shaded style. Reuse the warehouse plate with room-specific props and gate states. Preserve original character faces, costumes, colors and proportions.

## Last — Verify and publish

- Start a new profile and open Quest from the Fighter Room. Test both paths, defeat, victory, exit, resume after refresh, pickup persistence, single payout and return to the correct fighter. Load an existing save and confirm its XP and energy survive.
- From public training, test charge, miss, repeated hits, visible truck damage, victory, exit and re-entry. Confirm a normal player reaches the semi and a developer can still launch the board drill.
- Verify touch and keyboard, portrait-phone and landscape-browser layouts. Keep the lead fighter, boss telegraph, contact point and buttons visible. Check motion at normal speed with effects disabled. Report any real-device testing still pending.
- Run the repository regression and browser checks. Record the controls and actual test results in HANDOFF.md. Use the established Pages deployment workflow and verify live version.json against the published commit.

Repo: https://github.com/tylerbailey216/pocketdojo1
Demo: https://tylerbailey216.github.io/pocketdojo1/
