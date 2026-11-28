# VOID Open World

A mobile-first, low-poly 3D open-world game prototype made with Godot 4.8 and GDScript.

## Current playable systems
- Expanded coastal city map with a road grid, downtown blocks, beach, ocean, pier, service station, park, trees, and distant hills
- Lightweight animated day/night lighting and sky colors
- Low-cost GL Compatibility renderer, 960×540 internal resolution, 60 FPS cap, and real-time sun shadows disabled
- Third-person human-shaped player with procedural walk/run/jump poses
- Mobile touch movement, sprint, jump, camera swipe, and vehicle enter/exit button
- Keyboard controls: WASD/arrows to move, Shift to run, Space to jump, E to enter/exit cars
- Solid ground and building collisions
- Five wandering pedestrian NPCs
- Four visual traffic cars following road routes
- Three separate drivable cars with basic acceleration, steering, reverse, and exit controls
- Three named city-tour mission checkpoints and objective HUD
- Top-down live minimap with player position and active mission markers
- Optional low-graphics mode that hides pedestrian and traffic visuals and saves the setting
- Title screen with controls guide, pause menu, health bar, save/load, and heal option
- Save files preserve player position, health, and mission progress
- GitHub Actions workflow for headless Godot validation
- Android arm64 debug export preset and automated APK build workflow

## Open the project
1. Download the repository ZIP from GitHub and extract it.
2. Open Godot 4.8 and choose **Import**.
3. Select the extracted folder containing `project.godot`.
4. Open the project and press Play.

## Important development status
This is still an early playable prototype, not a finished GTA-scale game. The player, NPCs, and cars use procedural low-poly placeholder models. The map is a compact generated city rather than a detailed GTA V-sized world. Traffic AI, advanced missions, combat, sound/music, polished character models and animations, and Android APK export/testing still need development. The GitHub validation workflow has been added but has not yet reported a run. The project has not been runtime-tested on Android, and no APK is included yet.
