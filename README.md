# G-Drive Racers Prototype

This repository contains the early sandbox build of **G-Drive Racers**, built with Godot 4.4.x and GDScript. Follow the steps below to open and run the project inside the Godot editor.

## Prerequisites
- Godot Engine **4.4.x** (the project was bootstrapped against 4.4.1).

## Open the project in Godot
1. Launch Godot and wait for the Project Manager window.
2. Click **Import**, then **Browse** and select this folder (`gravity-race-game`) so Godot picks up `project.godot`.
3. Confirm the import; the project now appears in the Project Manager list. Select it and press **Edit** to open the editor.

## Run the Test Slope scene
1. In the editor, look at the **Scene** dock in the top-left. You should see the `TestSlope` root with `DirectionalLight3D`, `Slope`, `RunoutRamp`, `Car`, `CameraRig`, and `SpeedHUD` children.
2. Make sure the `TestSlope.tscn` tab is selected along the top of the viewport (it will show a small scene icon and the name `TestSlope.tscn`).
3. In the top toolbar (upper-right of the window), click the green **Play Project** triangle (or press **F5**). This runs the main scene configured in `project.godot`, which is `TestSlope.tscn`.
   - If you prefer to play only the currently open scene, click the clapperboard icon with a triangle (**Play Scene**) or press **F6**.
4. Godot opens a new window showing the downhill test slope. The vehicle now rolls through a gravity-fed start ramp and a shallow runout section before the catch plane, so there is no end-of-track bump.

### Controls & HUD
- Handbrake: `B` (releasing it starts the lap timer; toggling again pauses it)
- Steer: `A` / `D` (or Left / Right arrow keys)
- Reset position: `R`
- Placeholder ability inputs: `Shift`, `X`, `Space`, `C`, `Ctrl`, `Z` (currently unused but mapped)

The speed label shows only your current velocity, while the hint banner displays the handbrake state and timer status.

5. To stop the running game, return to the editor window and click the red **Stop** square in the same toolbar (or press **Shift+F5**).

## Run from the command line (optional)
If you prefer the command line, run Godot from this directory:
```bash
godot4 --path .
```
Press **F5** or click **Play** inside the editor window that opens.

After the first launch Godot imports assets and caches them, so subsequent runs start immediately.
