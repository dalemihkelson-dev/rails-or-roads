# Right of Way (desktop)

Desktop version of the Right of Way browser game (formerly Rails or Roads GTA), built with the free Godot 4 engine.

- `game/` Godot project (simulation in `game/sim`, map in `game/map`, panels in `game/ui`, app in `main.gd`).
- `harness/` runs the browser game headless and compares its yearly results with the Godot port.
- `reference/` the browser version the port is matched against.

Every push to `main` builds a Windows `.exe` (see the Releases page, "latest").
