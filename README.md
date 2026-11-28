# God Simulator

Pixel-art 2D god simulation for Android and PC, built with Godot 4.

## Current milestone — Island foundation

The first scene draws a small tropical island using Godot's built-in 2D drawing API. It does not require external art assets or network access.

Current features:
- Layered ocean, shallow-water reef, beach and grass
- Irregular shoreline with a soft island shadow
- Deterministic sand, grass, tree and rock placement
- Lightweight water movement, redrawn at a limited update rate
- Compatibility renderer intended to support modest Android devices

## Open and run

1. Install Godot 4.3 or a compatible newer Godot 4 release.
2. Download this repository as a ZIP and extract it.
3. In Godot, import the extracted folder containing `project.godot`.
4. Open the project and press Run Project (F6/F5 depending on the editor layout).

The main scene is `scenes/world/world.tscn`.

## Android notes

- The project uses a 960×540 logical viewport and canvas-item stretching.
- The prototype is designed for landscape presentation.
- This repository is source code, not yet a signed Android APK.
- The project must still be run in Godot on a real Android device to verify touch-device rendering, screen fitting and performance.

## Development roadmap

1. Island and world foundation
2. Seven villagers and basic movement
3. Food, rest and safety needs
4. Faith generation
5. First miracle: rain
6. Local save and load

The initial prototype is offline-first and uses no paid API.
