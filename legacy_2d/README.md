# Archived 2D prototype

This directory contains the former 2D/pixel-art world presentation. It is retained as a migration reference and is not loaded by the default project startup.

## Archived entry point

- Scene: `legacy_2d/scenes/world/world_2d.tscn`
- Controller: `legacy_2d/scripts/world/world_2d.gd`
- Character atlas generator: `legacy_2d/scripts/characters/pixel_art_atlas.gd`
- Terrain atlas generator: `legacy_2d/scripts/world/terrain_tile_atlas.gd`

The active startup scene is `scenes/world/world_3d.tscn`.

## Migration boundary

The old world controller still references transitional shared scripts under `scripts/`, including the villager agent, society simulation and HUD. Those systems have not all been separated from 2D assumptions. In particular, the villager currently stores movement positions as `Vector2` and mixes simulation state with work/animation intent.

Do not delete or treat the legacy files as migrated gameplay. Reuse and refactor the simulation rules only after their data contracts and tests are independent of the old renderer. The pixel-art atlas generators are only used by the archived 2D controller.

## Validation

The legacy scene is preserved for reference. The default project run and the headless startup test target the active 3D scene. The archived scene is not a supported release target.
