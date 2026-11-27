# Pocket Dojo local handoff

## Working locations

- Active repository: `D:\POCKET DOJO\pocketdojo1\pocketdojo1`
- GitHub: https://github.com/tylerbailey216/pocketdojo1
- Branch: `main`
- The parent folder also contains an empty Git repository and the original bundle. Run Git commands from the active repository above. Do not add the nested repository or bundle to the parent repository.
- After each milestone or important pass: run relevant checks, update this handoff, commit, push, and verify local HEAD equals the remote main commit. Never force-push over remote changes.

## Baseline assessment - November 27, 2026

Read README.md for the original design handoff and next build sequence. Current build is a portrait-and-text combat prototype with four fighter profiles, instant training, rest, CPU combat, and local ConfigFile saves. Animated arena sprites and linked multiplayer are not implemented.

Godot 4.7 stable is installed at `C:\Users\Admin\OneDrive\Desktop\Godot 4.7\Godot_v4.7-stable_win64.exe` (console sibling also available). Project import passed with the console executable. README reports an earlier smoke test under 4.7.2; that version was not verified locally.

Run the regression check from this repository:

```powershell
& 'C:\Users\Admin\OneDrive\Desktop\Godot 4.7\Godot_v4.7-stable_win64_console.exe' --headless --path . --script tools/playability_check.gd --log-file ./playability.log
```

Result: 90 checks passed, zero failures. Covers movement, recovery, heavy reach/damage, blocking/counters, 80 seeded rounds across the four player fighters against Pink, timeout draw, home layout height, combat control width, and exit button height at the default viewport. Tests do not write fighter saves.

The sandboxed engine reports a system certificate-store error; the elevated editor import completed without that error. Desktop automation failed twice because its native pipe was unavailable. No visual or real-input playtest has been completed, and save persistence, real phone touch behavior, and combat feel remain unverified.

## Next playability pass

1. Open project.godot in Godot and run F5. Select each fighter; Train should add 10 XP and consume one energy, Rest should restore three energy, and CPU Bout should unlock at 10 XP.
2. Play a complete bout, try Step/Back, Guard then Quick, and Heavy at range two (Blue Guard reaches three). Confirm readable feedback, result rewards, and return navigation.
3. Restart and confirm active fighter, XP, and energy persist independently per fighter.
4. Assess real input timing and feedback before implementing the timing drill or animated matchup described in README.
