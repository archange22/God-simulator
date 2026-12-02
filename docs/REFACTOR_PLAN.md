# Lost World — Full Refactor Preparation Plan

**Status:** preparation and preliminary source inspection  
**Target engine:** Godot 4.7  
**Target platforms:** Android and PC  
**Target presentation:** original anime semi-realistic full 3D world, renderer-independent simulation  
**Branch:** main

> This document is a plan, not a claim that the refactor or runtime validation has already been completed. The former 2D prototype is now recoverable under `legacy_2d/`. The active startup is a 3D environment blockout; the older simulation and gameplay systems remain transitional until they are integrated and tested in 3D.

## Visual direction

The approved art direction is anime semi-realistic 3D: expressive, stylized original characters; believable natural environments; grounded architecture; and coherent materials and lighting. The 3D environment blockout is now the default main scene; the former 2D scene is isolated under `legacy_2d/`. The art rules and provisional scale conventions are maintained in [docs/VISUAL_STYLE_GUIDE.md](VISUAL_STYLE_GUIDE.md).

## 1. Refactor objective

Transform the current 2D pixel-art prototype into a maintainable civilization simulator with:
- A large procedural continent and multiple regions.
- Distinct peoples and civilizations with asymmetric starting conditions.
- Individually simulated nearby inhabitants and aggregated distant populations.
- Autonomous settlements, families, dynasties, economies and technologies.
- Causal historical events and a persistent world chronicle.
- An original anime semi-realistic full 3D presentation with an optional isometric-style strategic camera.
- Reliable Android touch controls and PC mouse/keyboard controls.
- Versioned save/load and reproducible seeded worlds.

The refactor must not attempt to deliver every planned system at once. First deliver a stable vertical slice: one generated region, one settlement, a small population, functional resource loops, inspectable inhabitants, save/load, and the full 3D camera.

## 2. Preliminary inspection of the current repository

The current main branch is a Godot 4.7 project whose default scene is `scenes/world/world_3d.tscn` (Node3D). The former `Node2D` main scene and its pixel-art atlases are archived under `legacy_2d/`.

Initial source inspection found these architectural concentration points:
- `legacy_2d/scripts/world/world_2d.gd` is the archived 2D world controller (approximately 1,664 lines). It owns the old 2D world drawing, camera/input, HUD integration, resource nodes, simulation stepping and ambience. It is not loaded by the 3D startup scene.
- scripts/society/society_system.gd is approximately 1,441 lines. It currently combines demographics, family records, succession, migration, social relationships, work assignments, logistics, economy, construction and settlement development.
- scripts/ui/world_hud.gd is approximately 669 lines and constructs gameplay controls, population panels, resident profiles and family-tree UI.
- `scripts/characters/villager.gd` remains a transitional RefCounted agent combining simulation fields, Vector2 movement, needs, work state and animation intent. It still requires separation into renderer-independent inhabitant data and a 3D presentation/animation controller.
- project.godot still identified the application as God Simulator; this preparation updates the application display name to Lost World.
- The existing GitHub Actions workflow imports the project, checks the main GDScript and starts the main scene headlessly. This is useful baseline coverage but does not replace real Android and desktop testing.

These observations are based on source inspection only. They are not a complete correctness audit. No Godot executable or Android device was run during this preparation, so runtime parsing, visual behavior, save/load and performance are not yet verified.

## 3. Target architecture

Keep the simulation independent from the renderer. No economic, demographic, political or technological rule should require a Node2D, Node3D, Sprite2D, animation player, camera or visible scene node.

Proposed source layout:

    res://
      core/
        game_session.gd
        world_clock.gd
        simulation_scheduler.gd
        event_bus.gd
        ids.gd
      data/
        world_state.gd
        civilization_state.gd
        settlement_state.gd
        inhabitant_state.gd
        family_state.gd
        resource_state.gd
        technology_state.gd
      simulation/
        population/
        society/
        economy/
        logistics/
        technology/
        culture/
        politics/
        diplomacy/
        history/
        ecology/
      world/
        generation/
        terrain/
        regions/
        navigation/
        streaming/
      presentation/
        isometric/
        terrain/
        buildings/
        characters/
        effects/
        audio/
      ui/
        hud/
        inspection/
        population/
        civilization/
        history/
        settings/
      input/
        touch/
        desktop/
      persistence/
        save_service.gd
        save_migrations/
      tests/
        unit/
        integration/
        simulation/

This is the intended destination structure, not a requirement to create empty folders immediately. Create modules when a vertical slice needs them.

### Ownership boundaries

- Core/session: owns the active world session, simulation clock, scheduler and service lifecycle.
- Data: stores serializable state and stable IDs; contains no rendering nodes.
- Simulation: reads and changes data through explicit system interfaces; contains no visual drawing code.
- World generation: creates deterministic world data from a seed and generator version.
- Presentation: reads world/simulation state and renders it; it does not decide economic or social outcomes.
- UI/input: converts player actions into commands and displays state through read-only presentation models.
- Persistence: serializes versioned state, validates it and migrates older save versions.

## 4. Non-negotiable engineering rules

1. Use stable IDs for inhabitants, families, settlements, civilizations, buildings, resource sites and historical events. Never use display names as identity keys.
2. Store authoritative simulation state separately from presentation state.
3. Use seeded random-number generators with explicit ownership. Record the world seed and generator version in every save.
4. Use a fixed simulation tick with a bounded catch-up policy. Rendering frequency must not determine the number of births, production events or years elapsed.
5. Separate world-time scale from real-time frame delta and simulation speed.
6. Validate all cross-references after births, deaths, migration, succession and loading.
7. Define resource accounting: every produced, consumed, transported, stored or lost unit must have an identifiable cause.
8. Use typed data structures and documented system contracts instead of expanding unstructured dictionaries indefinitely.
9. Keep save schemas versioned and provide migrations when persistent data changes.
10. Profile before adding large populations, detailed animation or expensive pathfinding.
11. Keep Android memory, CPU, GPU and thermal budgets in the design from the start.
12. Do not mark a feature complete until automated checks and the required manual/device checks pass.

## 5. Refactor phases and acceptance gates

### Phase 0 — Baseline audit and safety

Tasks:
- Record the exact current main commit and inventory every project file, scene, script, resource and workflow.
- Run the Godot 4.7 import, parse and headless scene checks.
- Inspect warnings, runtime errors, invalid references, data-flow problems and expensive loops.
- Measure the existing prototype on at least one desktop and one representative Android device.
- Capture the current playable behavior and list features to preserve, rewrite or retire.
- Keep a recoverable baseline tag or branch before structural migration.

Exit gate:
- A reproducible baseline report exists.
- Critical errors and known limitations are documented.
- Existing gameplay can still be opened from the baseline revision.

### Phase 1 — Core architecture and data contracts

Tasks:
- Define WorldState, CivilizationState, SettlementState, InhabitantState, FamilyState and resource/building records.
- Define stable ID generation and lookup indexes.
- Create a session owner, simulation clock and deterministic scheduler.
- Move simulation updates out of the main scene script.
- Define commands for player actions and read models for UI.
- Add unit tests for IDs, time progression, state validation and deterministic seed behavior.

Exit gate:
- A headless test can create a world, advance it and inspect its data without loading the renderer.
- The renderer can be removed or replaced without breaking simulation tests.

### Phase 2 — Population and settlement simulation

Tasks:
- Migrate inhabitants, needs, age, households, relationships and professions into explicit data models.
- Separate demographic rules from genealogy and succession rules.
- Separate workplace assignment, production, stockpiles, hauling and construction.
- Add invariants for parent/child links, marriage/partner references, living/deceased status and succession.
- Add long-duration tests covering births, aging, death, migration and dynasty succession.

Exit gate:
- A seeded settlement advances through multiple generations without invalid references or unexplained population changes.
- Resource totals reconcile across extraction, delivery, production and consumption.

### Phase 3 — World generation and civilization starts

Tasks:
- Build deterministic continent, elevation, climate, biome, river, lake and resource generation.
- Generate habitable regions and settlement locations.
- Generate civilizations with different population sizes, institutions, infrastructure and technology-domain profiles.
- Balance starts using resource viability and geographic constraints.
- Add seed inspection and generation diagnostics.

Exit gate:
- Repeated runs with the same seed produce equivalent world data.
- Different seeds produce meaningful variation.
- Every generated starting civilization has a viable survival path under the defined rules.

### Phase 4 — Full 3D vertical slice

Tasks:
- Establish camera projection, world scale, height conventions, sorting and picking rules.
- Build terrain, water, vegetation, one building set and a small character set in 3D.
- Add isometric camera movement, zoom and selection.
- Add touch and desktop input adapters.
- Render the same simulation data already exercised by headless tests.
- Establish lighting, materials, shadows and level-of-detail budgets for mobile.

Exit gate:
- One settlement is playable and inspectable in the full 3D renderer.
- Touch and desktop controls both work.
- Changing the renderer does not change simulation outcomes.

### Phase 5 — Autonomous civilization systems

Tasks:
- Add settlement-level goals and planning.
- Add technology domains, prerequisites, discovery, diffusion, adoption and knowledge loss.
- Add culture, institutions, leadership, politics, diplomacy and faith as separately testable systems.
- Add conflict and cooperation only after economy, logistics and diplomacy provide the required causes and consequences.
- Add causal historical events with traceable triggers and effects.

Exit gate:
- Several civilizations can develop independently for a long simulation period.
- Historical events can be explained from recorded causes.
- The world remains stable when the player does not intervene.

### Phase 6 — Chronicle, persistence and player tools

Tasks:
- Implement versioned save/load for world seed, simulation state, histories and player settings.
- Add migration tests and corrupted-save handling.
- Add inspection panels for inhabitants, families, villages, civilizations, technologies and historical events.
- Add divine intervention tools only after the underlying simulation commands and consequences are defined.

Exit gate:
- Save, exit and reload reproduces the essential world state.
- The player can inspect the cause and history of major changes.

### Phase 7 — Content, optimization and release readiness

Tasks:
- Expand environment, building, character, animation, sound and effects libraries.
- Add region/chunk streaming and simulation levels of detail.
- Profile CPU, GPU, memory, load times and thermal behavior.
- Test low-, mid- and high-range Android devices plus supported desktop configurations.
- Validate localization, accessibility, controls, settings and release packaging.

Exit gate:
- Critical-path tests pass.
- Performance targets are measured and met on agreed devices.
- A release candidate can be installed and played without editor tooling.

### Phase 8 — Extended 3D world and content

Expand the proven full 3D vertical slice with streamed regions, additional biomes, building sets, character rigs, animation libraries, lighting, weather and advanced visual effects. Reuse simulation and world data, but budget separately for every asset family and performance target.

## 6. First vertical slice scope

The first refactored playable build should contain only:
- One seeded continental region.
- One civilization and one settlement.
- A small population with inspectable profiles and family links.
- Food, wood and stone resource loops.
- A farm, lumber workplace, storage and construction site.
- Basic autonomous needs, work, transport and settlement growth.
- A full 3D camera with pan, zoom, rotation and selection.
- Pause and simulation speed controls.
- Save/load.
- Headless simulation tests and a basic Android/desktop smoke test.

Do not add war, complex diplomacy, dozens of technologies, multiple gods or continent-scale population targets to this first slice.

## 7. Current known migration risks

- The main world script currently mixes generation, input, simulation orchestration, rendering and audio. Moving code without first defining data contracts could break many existing behaviors.
- The society system combines several domains and mutates shared arrays/dictionaries. Splitting it requires tests around ordering and invariants.
- The villager object contains both simulation and presentation-related movement/animation fields. These need explicit separation.
- The HUD currently receives and renders large population data structures. A read-model boundary is needed to avoid UI coupling to simulation internals.
- The current world is generated at startup and no complete persistent world save pipeline is documented. Save/load must be designed before long-lived world systems expand.
- The current workflow checks only the main script explicitly in its parse step. As modules are extracted, CI must validate the full project and test suites.

## 8. Definition of done

A task is complete only when:
- Its acceptance criteria are written and met.
- The relevant Godot 4.7 import/parse checks pass.
- Automated tests cover the changed logic.
- The main scene starts without new errors.
- The feature is checked at its intended zoom and interaction scale.
- Android and desktop implications are documented; device tests are performed when relevant.
- README and technical documentation describe the actual implementation, not aspirations.
