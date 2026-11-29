# God Simulator

Pixel-art 2D god simulation for Android and PC, built with Godot 4.

## Current milestone — First continent and four peoples

The main scene generates a large procedural continent. The logical viewport remains 960×540, while the world itself measures 2400×1500 and is explored through a movable, zoomable camera.

Current scene features:
- Large irregular mainland with several peninsulas and distinct coastlines
- Four visual regions: western forests, central plains, northern mountains, southern marshes and eastern drylands
- Lakes, a winding river, mountain peaks, forest clusters, grass details and scattered rocks
- Several smaller islands offshore
- Camera exploration by dragging on touchscreens or with the mouse
- Zoom by mouse wheel and supported magnify gestures
- Camera bounds that keep the player inside the world
- Fixed resource HUD that remains on screen while the map moves
- Landscape-first logical viewport and mobile landscape orientation
- Seven named inhabitants: humans, elves, orcs and a goblin
- Inhabitants start in separate regions instead of being clustered together
- Individual curiosity, sociability and courage traits, hunger, fatigue, goals and short memories
- Autonomous wandering constrained to each people's home region
- Four cultural identities with different values, village names, house palettes and professions
- Four settlements distributed across the continent
- Village resource stocks for food, wood, materials and crafted goods
- Profession-based resource production and periodic food consumption
- Autonomous house construction when a village has a builder and enough resources
- Friendships and rivalries that can change when inhabitants meet
- A short founding chronicle
- Swaying trees, distant birds, animated coastal foam and moving water highlights
- Generated looping ambience; no external audio files or network access required
- Decorations generated once from a fixed seed

## Design direction

God Simulator takes broad inspiration from fantasy civilization-building: a player acting as a distant deity, peoples with distinct cultures, faith as a resource, influential mortal leaders, and societies that develop through their own decisions. The setting, characters, names, events, mechanics and visual identity remain original; this project does not reproduce the webtoon.

Planned systems:
- Faith generated through belief and meaningful events
- Limited divine interventions with strategic costs
- Exceptional inhabitants who can become leaders or spiritual guides
- Cultural and technological milestones shaped by each people
- Other divine powers and competing civilizations
- A persistent chronicle of the world's history

## Open and run

1. Install Godot 4.7 to match the project feature version.
2. Download this repository as a ZIP and extract it.
3. In Godot, import the extracted folder containing `project.godot`.
4. Open the project and run the main scene.

The main scene is `scenes/world/world.tscn`.

## Android notes

- The game is configured for landscape orientation.
- The logical viewport is 960×540; the world map is larger than the screen.
- Drag with one finger to explore; use two fingers to pinch-zoom. Real-device touch testing is still required.
- The Compatibility renderer is selected for broad device support.
- Ambient audio is generated in GDScript at runtime.
- This repository contains source code, not a signed Android APK.
- Runtime appearance, touch behavior, zoom gestures, performance and sound still need to be checked on a real Android device.

## Development roadmap

1. Large continent, four regions, first inhabitants and village economies
2. Progressive visible construction sites with builders who deliver materials
3. Functional profession tasks, more building types and resource gathering
4. Deeper culture, family trees and a persistent historical chronicle
5. Trade and diplomacy between peoples
6. Faith, spiritual leaders and first divine interventions
7. Rival divine powers, civilization milestones and local save/load

The initial prototype is offline-first and uses no paid API.
