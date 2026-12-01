# Frame-by-frame animation brief

Direction (Dec 1, 2026): every motion is a separately drawn frame. No mesh warps, squash/stretch of the whole drawing, procedural eyelids, bobbing or rotating a still. If a frame is not drawn, the game shows the held still instead.

Stack: Blender (staging, Grease Pencil drawing/in-betweens, rendering to transparent PNG), Photoshop (paintover, cleanup and the illustrated finish), Unreal (optional for environments). Preserve the approved illustrated likenesses, outfits, palette, linework and cel shading.

## Drop-in format

The game picks up frames with no code change once they're in `art/frames/<fighter_key>/` (`office`, `panther`, `pink`, `blue_guard`) with an `animation.json`:

```json
{
  "canvas": [512, 640],
  "eye_y": 120, "sole_y": 610, "anchor_x": 256,
  "actions": {
    "idle": {"loop": true, "frames": [["idle_00.png", 8], ["idle_01.png", 6]]},
    "quick": {"next": "idle", "frames": [["quick_00.png", 3], ["quick_01.png", 2]]}
  }
}
```

- Each frame entry is `[file, hold]`; hold is in 60 Hz ticks (2 = "on twos", 3 = "on threes").
- One canvas size per fighter. Every frame shares that canvas and the same `sole_y` floor line. `anchor_x` is the stance center over the floor position. Planted boots must sit on the same pixels from frame to frame (no foot slide).
- `eye_y` to `sole_y` sets the size. `fighter_scale.gd` scales every fighter to Blue Guard's body height, so frames may be drawn at any resolution.
- Drawn facing right (toward the rival); the game mirrors the drawing for the right-hand side.

## Frames needed (per fighter: Office, Panther, Pink; Blue Guard reuses her movement drawings where noted)

| Action | Loop | Frames | Total ticks | Must match |
|---|---|---|---|---|
| `idle` | yes | 8-10, one with eyes half-closed and one closed (drawn blink) | ~96 | Fighting-stance breath: shoulders, fists, hair and knees each change shape a little per drawing |
| `step_forward` | no | 8 | 24 | `bout.gd` STEP_TICKS. Lead boot lifts and plants first, rear boot catches up |
| `step_back` | no | 8 | 24 | Rear boot first, lead boot follows |
| `guard` | no, hold last | 3 | 6 + hold | Arms come up, chin tucks |
| `quick` | no | 5-6 | windup + recovery | Contact frame lands on the windup tick: Office 7, others 10; recovery 17 |
| `heavy` | no | 7-8 | windup + recovery | Contact on tick 26 (Panther 30, Quest champion 55); recovery 32 |
| `hit` | no | 4 | ~16 | Head and shoulders snap back, recover to stance |
| `room_idle` | yes | 6-8 | ~120 | Front-facing Fighter Room pose (matches `art/*_stage` art), relaxed breath + drawn blink |

Blue Guard additionally: `walk` (Quest exploration, 8 frames, loop) and `run` (8 frames: contact, down, passing, up, both legs). Her existing `art/movement_2d` drawings stay as the combat shuffle.

Priority for the demo: Office (Quest sentry) `idle`, `quick`, `hit`; Blue Guard `run`, `idle`; Panther (boss) `idle`, `heavy`, `hit`; then the rest.
