# Pocket Dojo / OpenBOR Motion Lab

This isolated native comparison is part of the art/combat workflow. Godot remains the main game and GitHub Pages runtime. OpenBOR is not embedded in Godot or shipped in the web artifact.

## Run on Windows

From the active project repository:

```powershell
python -m pip install -r experiments/openbor/requirements.txt
python tools/openbor_workflow.py setup
python tools/openbor_workflow.py build
python tools/openbor_workflow.py launch
```

`setup` downloads the official Windows release pinned by runtime.json, verifies its SHA-256, and extracts it under `.cache/openbor`. Windows tar is required. The engine's BSD license is retained beside the executable. No third-party game module or artwork is downloaded.

Select Start Game / Motion_Lab. BlueGuard uses the same sixteen Blender-rendered strike frames as the Godot tutorial. MirrorCoach uses the same motion study as a simple CPU opponent. Configure the native engine's controls in its Options menu; they are not automatically the Godot bindings. Compare movement, attack start/contact/recovery, hit reactions, and controller feel manually.

```powershell
python tools/openbor_workflow.py smoke
```

The smoke check uses dummy SDL video/audio with a software renderer. It verifies that the actual engine loads both models, sprite frames, menu assets and fonts and survives startup. It does not claim a played native match, controller latency, or balance validation. Missing default menu music is currently benign; there is no soundtrack in this small module.

## Shared assets and timing

- Editable movement: `source_art/blue_guard_strike_study.blend`.
- Rebuild: `blender --background --python tools/create_strike_study.py`.
- Rendered source: `art/training/strike_0000.png` through `strike_0015.png`.
- Contact pose: frame 8; Godot triggers board damage at 0.4 seconds into a 0.8-second strike.
- Native adapter supplies the frame delays and native hit/hurt boxes. OpenBOR uses indexed exports generated from the RGBA sources; Godot retains RGBA. These settings must be evaluated in play before using them in production combat.
- Original synthesized sounds: `art/audio/`; regenerate with `python tools/create_training_audio.py`. The native module maps the shared swing and board-hit cues to attack frames and hit audio.
- Generated module: `.cache/openbor/PocketDojoMotionLab.pak`; hashes are recorded in module-manifest.json. The PACK writer verifies every file by reading its output back.

The official `v7533` Windows archive currently reports `Build 7530 / 9695908` in its runtime banner. runtime.json records both the release label and observed banner; the binary is not represented as a newer build.

The shared model now includes reference-led costume details, shoulder fins, boot crests, a tapered gold ponytail, facial features and contour rendering. It remains a stylized 3D adaptation rather than the final illustrated Blue Guard rig. Fine anatomy/face refinement and secondary hair/clothing motion remain outstanding. Original roster combat art is retained. The reference media is backed up under `source_art/reference/` and remains excluded from game exports.

References: [engine and source](https://github.com/DCurrent/openbor), [pinned license](https://github.com/DCurrent/openbor/blob/v7533/LICENSE), [module documentation](https://chronocrash.com/openbor/wiki/index.php/Legacy_Manual).
