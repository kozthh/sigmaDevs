# Blood Bound

A short, playable top-down twin-stick shooter demo built with Godot 4.7.

## Run

Open this folder (`sigmaDevs-main/`) in Godot and run the main scene. The
standalone project entry point is `project.godot`.

## Controls

- **Move:** WASD or arrow keys
- **Aim:** mouse or IJKL
- **Primary attack:** left mouse button
- **Melee:** Space
- **Continue after a room:** clear the enemies, walk to the opened north door,
  then click Descend or press E
- **Pause / resume:** Escape

Choose The Fused or The Ripper and enter a numeric seed at the title screen.
The seed fixes the order of three hand-designed rooms before Flix's arena.
Common infected have distinct patterns: flies dive, slimes hop, skeletons throw
bones, worms burrow and lunge, and Bomb Squad enemies rush before exploding.
Flix alternates a scream projectile wave, a lunging bite, and bounded slime
summons; its attacks are telegraphed and become faster below half health. Clear
infected enemies to collect DNA, then spend it on mutations between rooms. The
room reward and descent controls only become available after you reach the open
exit door.

The original loading-screen reference from `Outside_Assets` is included at
`assets/loading/BloodBound_Loading.html`. Godot displays its supplied logo,
tips, animated infection status, and segmented progress bar in a native screen
during run and room transitions; the standalone HTML canvas itself is not
embedded in the Godot runtime.

Character and common-enemy models use the artwork from `Outside_Assets/Models`,
imported into `assets/models/`; the Flix portrait is sourced from the supplied
boss reference. Player animation crops exclude the spritesheet's divider lines.
The Fused spritesheet currently represents both selectable characters because
the supplied folder has no separate Ripper sheet.

Combat rooms use a seeded, low-resolution stone-and-blood floor, heavy dungeon
wall borders, and a compact portrait/heart/DNA HUD inspired by the supplied
gameplay reference.
Player Tears of Blood travel at a slower speed than enemy projectiles. Enemy
pressure increases in later rooms through extra attackers, slightly faster
enemy movement, and shorter attack recovery. Enemy sprites use transparent
source artwork without an extra shadow plate, keeping their silhouettes clear
against the bloodied floor.

## Validation

Run the import/parser check and smoke test from this directory:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --script res://tests/demo_smoke.gd
```

The smoke test checks seeded room order, input actions, player movement and
attacks, DNA mutation purchase, pause/resume, room progression, Flix's phase
attacks and bounded summons, and the final victory state. It also checks player
and enemy wall collision, wall projectile blocking, the provided character and
enemy models, and loading-screen assets.