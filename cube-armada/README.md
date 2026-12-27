# Cube Armada

Turn-based 3D fleet combat **inside** a giant 10×10×10 Rubik cube. Godot 4.6.

This folder is a **separate** Godot project from Permaculture 4 Squares at the repo root.

## Click Play in Godot

1. Install [Godot 4.6](https://godotengine.org/download) (standard editor, not .NET).
2. Open Godot.
3. Click **Import**.
4. Choose **`cube-armada/project.godot`** — not the farm `project.godot` at the repo root.
5. Click **Import & Edit**.
6. Click the **Play** button (▶) at the top-right, or press **F5**.

The main scene is already set, so Play starts Cube Armada immediately.

## One-step launch

From this folder:

- Linux / macOS: `./play.sh`
- Windows: double-click `play.bat`

Those scripts start the game if Godot is on your PATH.

## Play

- Right-drag to orbit, wheel to zoom, left-click to select / move / fire.
- Each ship acts once per turn. **End Turn** or Space.
- **Slice Spin** rotates a whole layer; ships ride the slice.
- **Mirror** reverses a slice along an axis.
- **Portals** link two empty cells.
- **Wave Cannon** (flagship) fires a damage plane that sweeps the whole cube.
- Destroy the enemy flagship.

## Fleet

Flagship, Cruiser, Fighter, Bomber, Scout — both sides.
