# God Simulator

Pixel-art 2D god simulation for Android and PC, built with Godot 4.

## Current milestone — Expanded island and first inhabitants

The first scene is a procedural tropical island drawn with Godot's built-in 2D drawing API. No external art assets, audio files or network access are required.

Current scene features:
- Landscape-first composition (960×540 logical viewport)
- Mobile orientation explicitly set to landscape
- Larger irregular island with layered shoreline, beach, grass and soft ground shadow
- Shallow-water reef, color variation and slowly moving surface highlights
- Expanded island footprint with deterministic vegetation, rocks, bushes and sand details
- Seven named first inhabitants: humans, elves, orcs and a goblin
- Individual curiosity, sociability and courage traits, plus hunger, fatigue, current goals and a short memory log
- Lightweight autonomous wandering and distinct race silhouettes
- Patches of poor, dry soil with sparse dry grass and small cracks
- Tree crowns sway gently while trunks and shadows remain anchored
- Small birds cross the sky, butterflies drift over the island, and leaves fall in the breeze
- Subtle animated foam marks the shoreline
- Generated looping island ambience with soft surf, wind, distant bird calls and insect tones
- Decorations generated once from a fixed seed
- Water and foliage animation redrawn at a limited interval to reduce unnecessary work

## Open and run

1. Install Godot 4.7 to match the project feature version.
2. Download this repository as a ZIP and extract it.
3. In Godot, import the extracted folder containing `project.godot`.
4. Open the project and run the main scene.

The main scene is `scenes/world/world.tscn`.

## Android notes

- The game is configured for landscape orientation.
- The logical viewport is 960×540 with canvas-item stretching and aspect preservation.
- The Compatibility renderer is selected for broad device support.
- Ambient audio is generated in GDScript at runtime; no audio download is required.
- This repository contains source code, not a signed Android APK.
- Runtime appearance, sound playback, orientation behavior and performance still need to be checked on a real Android device.

## Development roadmap

1. Island and first autonomous inhabitants
2. Homes, food, rest and safety needs
3. Relationships, social memory and race cultures
4. Faith generation and first miracle: rain
5. Local save and load

The initial prototype is offline-first and uses no paid API.
