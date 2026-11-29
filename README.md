# God Simulator

Pixel-art 2D god simulation for Android and PC, built with Godot 4.

## Current milestone — First region of a large continent

The first scene is a procedural pixel-art mainland drawn with Godot's built-in 2D drawing API. The landmass continues beyond the visible region: the starting area shows the western coast and the first settlements, while the camera can explore a much larger territory. No external art assets, audio files or network access are required.

Current scene features:
- Landscape-first composition (960×540 logical viewport over a much larger world)
- Mobile orientation explicitly set to landscape
- Large continental landmass with an irregular western coastline and land continuing beyond the visible map
- Rivers, lakes, mountain ranges, plains, dry regions and several forest zones
- Wider procedural terrain with deterministic grass, trees, bushes, rocks and coastal water details
- Camera exploration: drag to pan and pinch to zoom on Android; left-drag and mouse wheel on PC
- Shallow-water reef, color variation and slowly moving surface highlights
- Expanded island footprint with deterministic vegetation, rocks, bushes and sand details
- Seven named first inhabitants: humans, elves, orcs and a goblin
- Individual curiosity, sociability and courage traits, plus hunger, fatigue, current goals and a short memory log
- Lightweight autonomous wandering and distinct race silhouettes
- Four cultural identities with different values, village names, house palettes and job lists
- Four first settlements with small race-themed houses
- Individual professions and personal relationship scores
- Village resource stocks for food, wood, materials and crafted goods
- Profession-based resource production and periodic food consumption
- Shared food stocks reduce residents' hunger; shortages increase it
- On-screen summary of total food and wood across all four villages
- Autonomous house construction when a village has a builder and enough wood and stone
- Villages expand visually as new houses are completed
- A short construction-event history records recent village growth
- Friendships and rivalries that can change when inhabitants meet
- A short founding chronicle for the island's first years
- Patches of poor, dry soil with sparse dry grass and small cracks
- Tree crowns sway gently while trunks and shadows remain anchored
- Small birds cross the sky, butterflies drift over the island, and leaves fall in the breeze
- Subtle animated foam marks the shoreline
- Generated looping island ambience with soft surf, wind, distant bird calls and insect tones
- Decorations generated once from a fixed seed
- Water and foliage animation redrawn at a limited interval to reduce unnecessary work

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
- The logical viewport remains 960×540 with canvas-item stretching and aspect preservation; the world itself is much larger and explored through the camera.
- The Compatibility renderer is selected for broad device support.
- Ambient audio is generated in GDScript at runtime; no audio download is required.
- This repository contains source code, not a signed Android APK.
- Runtime appearance, sound playback, orientation behavior and performance still need to be checked on a real Android device.

## Development roadmap

1. Continental terrain, first inhabitants, village economies and autonomous house construction
2. Functional profession tasks and more building types
3. Deeper culture, family trees and a persistent historical chronicle
4. Trade and diplomacy between peoples
5. Faith, spiritual leaders and first divine interventions
6. Rival divine powers and civilization milestones
7. Local save and load

The initial prototype is offline-first and uses no paid API.
