# Lost World — Full 3D migration decision

**Decision date:** 2026-12-02  
**Status:** approved product direction; 3D environment is now the default startup scene; gameplay integration remains in progress  
**Engine target:** Godot 4.7  
**Platforms:** Android and PC

## 1. Decision

Lost World is now a **full 3D game**. The previous 2.5D/isometric-only target is superseded.

The game may still offer an isometric-like strategic camera preset, but this is only one camera mode. The world, terrain, vegetation, buildings, inhabitants, animals, effects and interactive objects are actual 3D scene content.

The project startup now opens a 3D environment scene. The previous 2D world scene, drawing script and pixel-art atlas generators have been moved under `legacy_2d/` as a recoverable reference. This is an initial presentation-layer migration only: population, economy, settlements, buildings and characters are not yet integrated into the active 3D world.

## 2. Visual and interaction target

- A continuous procedural continent represented by 3D terrain with elevation, coastlines, rivers, lakes, cliffs and caves where supported by the world design.
- Actual 3D vegetation, rocks, resource deposits, roads, buildings, props and characters.
- Rigged characters with locomotion, work, carrying, social and idle animation sets.
- A strategic camera with pan, zoom and rotation; optional tilt/orbit limits and a readable high-level overview.
- Close inspection camera framing for inhabitants, buildings and local events.
- Android touch controls and PC mouse/keyboard controls with equivalent gameplay actions.
- Original anime semi-realistic art direction: expressive stylized characters, believable natural environments, grounded architecture, coherent materials and controlled colors. See [VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md).
- Visual quality must be balanced against mobile frame-time, memory, thermal and battery budgets.

## 3. Rendering decision — do not switch blindly

The current project declares the **GL Compatibility** renderer. It can render 3D, but the desired quality/performance trade-off must be measured rather than assumed.

Godot renderer candidates:
- **Mobile renderer:** primary candidate for a modern mobile-first 3D prototype; verify Vulkan/device compatibility and actual Android export on the intended device range.
- **Compatibility renderer:** fallback candidate for broader hardware coverage; compare visual limitations and performance in the same benchmark scene.
- **Forward+ renderer:** desktop/high-end evaluation only unless platform support and performance requirements are explicitly demonstrated.

Do not change the project's renderer setting until a small benchmark scene has been tested on at least one representative Android device and one desktop. Record the Godot version, device/GPU, renderer, resolution, frame time, memory use and visual limitations. Avoid selecting a renderer based on editor appearance alone.

## 4. Required architecture

The simulation must remain renderer-independent:
- Simulation state uses stable IDs and typed data, not Node3D references.
- World data stores logical coordinates, elevation, regions, resources and ownership independently from scene instances.
- The 3D presentation layer maps world data to terrain chunks, props, buildings and character scenes.
- Characters' authoritative needs, jobs, family links and resource inventories are separate from skeletons, animation trees and movement interpolation.
- Player input emits commands; it does not mutate simulation state through arbitrary scene references.
- Persistence stores logical world/simulation state and seed/version data, not transient renderer nodes.

Suggested layers:
- `core/`: session, clock, scheduler, events and IDs.
- `data/`: world, civilization, settlement, inhabitant, family, building and resource state.
- `simulation/`: population, society, economy, logistics, technology, culture, politics, diplomacy, history and ecology.
- `world/`: deterministic generation, terrain data, regions, navigation and chunk streaming.
- `presentation3d/`: terrain, water, vegetation, buildings, characters, animation, effects, lighting, camera and LOD.
- `input/`: touch and desktop adapters.
- `ui/`: HUD, inspection, population, civilization, history and settings.
- `persistence/`: versioned save service and migrations.
- `tests/`: unit, integration, deterministic generation and simulation tests.

## 5. Migration constraints and what must be preserved

The current prototype contains useful systems and data that should be audited and migrated selectively:
- resident identity, age, life stage and family links;
- relationships, memories and household/dynasty records;
- job assignment and workplace states;
- resource gathering, carrying, delivery and settlement stockpiles;
- settlement growth and founding chronicle;
- pause/speed controls and population inspection concepts.

Do not port the current pixel-art drawing code into the 3D renderer. Replace visual representations while preserving tested simulation behavior. Existing 2D classes may remain temporarily as a recoverable reference during migration, but new simulation contracts must not depend on them.

## 6. Migration phases

### Phase A — Stabilize and document the baseline
- Diagnose and fix current Godot 4.7 CI parse failures before large structural changes.
- Inventory scenes, scripts, assets, project settings, workflows and save behavior.
- Establish a reproducible headless baseline and a backup branch.
- Record which prototype features are preserved, redesigned or retired.

**Exit gate:** CI parses the project and launches the current baseline without new errors.

### Phase B — Renderer-independent simulation contracts
- Define typed world, settlement, inhabitant, family, building and resource state.
- Separate simulation movement/needs/work state from visual transforms and animation state.
- Define deterministic time stepping, resource accounting and stable ID lookup.
- Add tests for population, family links, jobs, logistics and resource totals.

**Exit gate:** a headless test can advance a settlement without loading any 2D or 3D scene.

### Phase C — 3D technical prototype
- The active entry scene is `scenes/world/world_3d.tscn`, which runs `scripts/world/environment_3d_prototype.gd`. The prototype contains seeded rolling terrain, terrain collision, a lake, a winding river mesh, MultiMesh vegetation/rocks, procedural sky and a free-look camera. The previous 2D world has been isolated under `legacy_2d/`.
- Continue with touch camera controls, water/foliage refinement, biome transitions, terrain chunking and performance profiling.
- Add one modular building and one rigged character.
- Test picking, navigation, shadows, material complexity, visibility and LOD.
- Compare Mobile and Compatibility renderers on representative hardware before choosing the production renderer.

**Exit gate:** a small 3D scene runs acceptably on the minimum target Android device and a supported PC, with recorded measurements.

### Phase D — 3D world-generation pipeline
- Generate deterministic elevation, coastlines, climate, biomes, water and resources.
- Convert generated world data into streamed terrain chunks and 3D scene instances.
- Add collision/navigation representation and settlement placement validation.

**Exit gate:** the same seed recreates the same logical continent and streams the playable region within memory budgets.

### Phase E — First playable 3D settlement
- Render one settlement and its inhabitants in 3D.
- Connect farms, lumber workplaces, quarries, storage and construction to simulation state.
- Add camera controls, selection, inspection, pause and simulation speed.
- Preserve resource production/delivery and population behavior through automated tests.

**Exit gate:** one settlement is playable on Android and PC; gameplay results are independent of frame rate and camera.

### Phase F — Expand and optimize
- Add biomes, buildings, peoples, rigs, animations, weather, seasons and effects.
- Add region streaming, impostors/LOD, batching and simulation levels of detail.
- Profile long-running simulations and high population counts.
- Add versioned save/load before persistent-world expansion.

**Exit gate:** agreed performance budgets are met on representative Android and PC hardware.

## 7. Risks and honest scope assessment

Full 3D is technically feasible in Godot 4.7, but the complete vision is a large production project, especially for one developer.

Main risks:
- 3D art and animation production is a substantial workload; placeholder primitives are acceptable only for the technical prototype.
- Large terrain and many animated inhabitants require chunking, LOD, culling and careful draw-call/material budgets.
- Mobile renderer and Vulkan compatibility vary by device; hardware testing is mandatory.
- The current world and society scripts are tightly coupled, so a direct wholesale conversion would be high risk.
- The existing prototype's simulation behavior is not yet sufficiently covered by automated tests to guarantee feature parity.

The feasible route is a sequence of small, measurable milestones. A polished continent-scale 3D civilization simulator is not a short task and should not be promised on a fixed date before a vertical slice and device benchmarks exist.

## 8. Immediate next tasks

1. Run the full Godot 4.7 CI workflow against the new 3D startup scene and fix every parser/runtime error.
2. Validate the active 3D environment in the editor; no Android or device validation is claimed yet.
3. Extract renderer-independent simulation data from the archived 2D world and villager code.
4. Add one original modular building and one 3D inhabitant representation connected to existing settlement data.
5. Profile the same benchmark on representative Android and PC hardware before selecting the production renderer.
