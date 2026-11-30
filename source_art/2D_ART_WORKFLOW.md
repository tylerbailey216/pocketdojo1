# Blue Guard: 2D art direction

The saved illustrations are the visual foundation. Preserve their silhouette,
face, costume, palette, dark outlines and cel shading. Do not replace the
character with procedural 3D models. Blender remains available for environments
and effects; its earlier character study is retained only as legacy work.

## Current source

- Primary design: `art/fighters/blue.png`, with `art/blue.jpg` confirming details.
- Movement reference: `source_art/reference/twin_strike_controls.png` and MP4.
- New sheet: `source_art/blue_guard_2d_strike_sheet.png`, generated with the
  built-in image-generation tool using the three saved images as references.
- Full prompt: `source_art/blue_guard_2d_prompt.txt`.
- Timeline metadata: `source_art/blue_guard_2d_animation.json`.

This is a reference-derived illustrated sheet, not untouched pixels from the
original art. Its six drawings show ready, anticipation, overhead, descending,
contact and follow-through. The source references are preserved unchanged.

## Export

```powershell
& 'C:\Users\Admin\OneDrive\Desktop\Godot 4.7\Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/export_2d_strike.gd
```

The Godot Image exporter slices the reviewed 3 x 2 sheet, scales each cell
uniformly, aligns the boot baselines, and writes 384 x 512 transparent sprites
under `art/training_2d/`. It does not warp limbs, redraw details or render 3D.
Six distinct drawings occupy a sixteen-frame timeline, with contact on frame 8.
This is stepped key-pose animation, not sixteen unique drawings or a skeletal
cutout rig. Additional drawn in-betweens can improve fluidity after art review.

## Movement benchmark

`blue_guard_movement_sheet.png` and its saved `blue_guard_movement_prompt.txt`
extend the approved direction with twelve breathing/footwork drawings. Export
using Godot `--headless --path . --script tools/export_movement.gd`.
The exporter registers support soles at a constant image scale and saves actual
rounded anchors in `blue_guard_movement_registration.json`. During breathing,
the hips, legs and boots below y=280 are copied exactly from the ready drawing.
New upper-body poses provide breathing; registered eyelid overlays provide
independent blinking. Neither relies on whole-body stretching.

The five-second Motion Lab in Godot exposes individual pose timing, replay,
pause, scrub, step-now, blink and ground guides, without sound/flash/shake.
Use it to assess drawings and foot contacts before adding effects. It is an
initial short-shuffle benchmark; more in-betweens, native phone input testing,
and expansion to the other fighters remain necessary. Blue Guard's CPU Bout
now uses these drawings with simulation-timed, planted-foot forward/backward
playback in `fighter_step.gd`. Keep its anchor constants in sync with the
exported registration (the regression checks enforce agreement).
The truck punch is not implemented
by this movement milestone.

Godot and OpenBOR consume these same sixteen exported files. The native adapter
still converts RGBA to its required indexed format. Rebuild the native module
with `python tools/openbor_workflow.py build` after exporting new frames.

`art/training/` and `source_art/blue_guard_strike_study.blend` are legacy 3D work.
The old sprites are excluded from the web export. Do not run the legacy Blender
character script to update the active 2D tutorial.
