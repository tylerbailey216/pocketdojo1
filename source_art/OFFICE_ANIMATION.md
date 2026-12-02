# Office illustrated motion pass

The original `art/fighters/office.png`, `art/office.jpg` and Fighter Room illustration are unchanged. These twelve new reference-derived 2D drawings were made with the built-in imagegen tool, followed by a transparency-cleanup edit. They are not hand-painted production cels or a 3D character replacement. Likeness and finish still require user visual approval.

- Source: `office_motion_sheet_v1.png`; cleaned active sheet: `office_motion_sheet_v2.png`.
- Exact prompts: `office_motion_prompt_v1.txt` and `office_motion_cleanup_prompt_v2.txt`.
- Native atlas export: `tools/export_office.gd`; fixed 1.10 scale, lead shoe registered to (290,480), 384 x 512 canvases. Idle drawings reuse the exact lower-body pixels from the base stance below y=280 so shoes stay fixed. No mesh warp, procedural eyelids or whole-body scaling.
- Runtime: `art/frames/office/pose_00.png` through `pose_11.png`, with `animation.json` consumed by the existing frame player.

Four idle/blink drawings form a 134-tick loop. Four punch drawings plus the base stance form a 24-tick Quick: load (3), drive (4), contact (2), recovery (7), guard (8). Arena samples the punch from simulation time so Office's seven-tick windup and the drawn contact agree. Counter windup sampling adapts to its eight-tick contact. Four hit drawings play for 16 ticks.

This pass adds Quest/combat idle, Quick and hit reactions. It does not add a front-facing `room_idle`, steps, Guard or Heavy animation; those remain on the production frame list. Office's Fighter Room continues using its approved original portrait. Pink/Panther and Blue Guard run drawings remain upcoming work.

Use `tools/capture_office.gd` without `--headless` for screenshots of the real Quest idle/blink, punch load/drive/contact/recovery and hit recoil. Rendered screenshots are saved under `test-results/office/`. Existing lane-to-world spacing and hit effects remain prototype presentation; synchronized damage timing is not a claim of final glove-to-target geometry or published-title animation quality.
