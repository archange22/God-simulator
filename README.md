# Lost World

<p align="center">
  <img src="assets/branding/lost-world-logo.svg" alt="Lost World logo" width="900">
</p>


A god-game and autonomous civilization simulator for Android and PC, built with Godot 4. The current repository contains a 2D pixel-art prototype. The approved target is a **full 3D stylized civilization simulator** for Android and PC. The strategic camera may offer an isometric-style preset, but terrain, buildings, vegetation and inhabitants will be genuine 3D content.

> **Project status:** the full 3D migration and the advanced civilization systems described below are design targets, not claims that they are already implemented. Existing prototype features and limitations are documented separately.

## Product vision

## First continent — working concept

The first playable landmass is planned as **one continuous, large continent**, not four separate continents. The current geographic concept groups several climate and terrain zones on the same landmass: northern snowfields and high mountains, western forests, southwestern arid lands, central plains and river basins, eastern volcanic highlands, and southern forests and wetlands.

![Lost World — first continent concept map](assets/maps/first-continent-concept.svg)

This is a **concept map**, not final world data. Coastlines, elevations, river networks, biome boundaries, scale, traversability and settlement locations must be designed and validated during world-generation development. The image is a visual planning reference; it is not yet the in-game map.


Lost World is intended to become a persistent, systemic world simulator inspired at a high level by civilization-building fantasy fiction, including *Nebula's Civilization*. It will use an original setting, original peoples, characters, cultures, events, mechanics and visual identity; it will not reproduce the webtoon or novel's plot or protected expression.

The player acts as a deity observing and influencing a world. Civilizations must continue to make decisions and change even when the player does nothing. The central goal is **emergent history**: events should arise from population, resources, geography, institutions, technology, leadership, culture and relationships rather than from a fixed campaign script.

## Recommended team structure

The recommended production team is **eight people including the project director**. This is a target team structure, not a claim that these roles are currently staffed. One person may cover more than one role during the prototype phase, but responsibilities and ownership should remain explicit.

### 1. Project director and game designer — project owner

**Mission:** own the product vision, scope, priorities and acceptance decisions.

Responsibilities:
- Maintain the game design document, feature priorities and milestone plan.
- Define player-facing rules for divine intervention, world simulation, civilizations and progression.
- Decide what belongs in the first playable release and reject features that do not support that goal.
- Review prototypes and approve or request changes against written acceptance criteria.
- Coordinate weekly planning, risk tracking and communication between disciplines.
- Keep a decision log so major design choices are traceable.

Deliverables:
- Product vision and game design document.
- Prioritized backlog with clear definitions of done.
- Milestone plans and weekly build reviews.
- Approved feature specifications and change decisions.

The project director should not silently override technical constraints. Performance, feasibility and scope risks must be reviewed with the technical lead before a commitment is made.

### 2. Lead Godot programmer and technical architect

**Mission:** make the project technically coherent, maintainable and deployable on Android and PC.

Responsibilities:
- Audit the existing Godot project before refactoring; identify broken scenes, scripts, dependencies and configuration.
- Define code conventions, folder structure, scene boundaries, autoload services and module interfaces.
- Keep simulation logic independent from visual nodes and camera state.
- Implement core gameplay integration, input routing, UI integration and platform-specific services.
- Own save/load architecture, data migrations, error handling and build configuration.
- Review code changes, resolve integration conflicts and maintain the main branch.
- Establish automated checks for parsing, imports and headless startup.

Deliverables:
- Technical architecture document and module contracts.
- Stable Godot project structure and reusable systems.
- Versioned save/load pipeline and migration tests.
- Automated CI validation and Android/PC export presets.
- Performance budgets, profiling reports and release builds.

Acceptance criteria:
- A clean checkout imports and starts in the supported Godot version.
- Core simulation can run without depending on rendered scene nodes.
- Saves survive restart and supported schema upgrades.
- CI catches script parse errors and startup failures before integration.

### 3. Simulation, AI and systems programmer

**Mission:** build the rules that make inhabitants and civilizations behave autonomously.

Responsibilities:
- Implement individual agents with needs, age, skills, traits, goals, memory and relationships.
- Build households, births, aging, migration, mortality, genealogy, succession and dynasties.
- Implement professions, workplace assignment, production, consumption, storage and local logistics.
- Build decision-making for settlements and civilizations using goals, constraints, priorities and available information.
- Implement technology as separate knowledge domains with prerequisites, discovery, diffusion, adoption and possible loss.
- Add institutions, leadership, laws, factions, diplomacy, alliances and conflict as the simulation expands.
- Create a causal event system: historical events must be explainable by simulation conditions, not arbitrary random triggers.
- Add deterministic or reproducible tests using fixed world seeds.

Deliverables:
- Simulation modules with documented inputs, outputs and update cadence.
- Agent and settlement decision systems.
- Economy and technology models.
- Historical event records with causes and consequences.
- Automated simulation tests and long-duration stability reports.

Acceptance criteria:
- A test world can advance for many in-game years without invalid population, resource or family references.
- Every resource gain and loss has a traceable cause.
- Major historical events can be inspected with their triggering conditions.
- Fixed seeds and test settings reproduce reported simulation bugs.

### 4. Procedural world and environment programmer

**Mission:** generate large, varied and playable worlds with coherent starting conditions.

Responsibilities:
- Design seeded generation for continents, coastlines, elevation, rivers, lakes, climate and biomes.
- Generate resource deposits, fertile areas, hazards and settlement sites from terrain and climate rules.
- Create civilization starting locations with meaningful geographic advantages and disadvantages.
- Generate asymmetric starting conditions: population, infrastructure, institutions and separate technology-domain knowledge.
- Ensure starting civilizations have viable resource access without making them identical.
- Implement world regions, chunking, streaming and spatial queries for large maps.
- Provide tools to inspect seeds, generation stages and balance statistics.

Deliverables:
- Seeded world generator and reproducible seed reports.
- Terrain, climate, biome and resource distribution systems.
- Starting-civilization generator and balance diagnostics.
- Region/chunk data interface for rendering and simulation.

Acceptance criteria:
- The same seed produces the same world under the same generator version.
- Generated starts are diverse but playable under defined balance constraints.
- No starting civilization is unintentionally stranded without essential resources.
- World generation does not require the renderer to be active.

### 5. 3D environment artist

**Mission:** create the world’s visual identity and full 3D environments.

Responsibilities:
- Establish a consistent stylized art direction, scale guide, palette and material language.
- Create terrain, water, vegetation, rocks, cliffs, roads and environmental props.
- Model buildings and settlement modules for distinct peoples and cultures.
- Prepare modular assets, collision proxies, LOD variants and mobile-friendly materials.
- Work with the technical architect on import settings, batching, visibility and memory budgets.
- Create environment variations for climates, biomes, eras and levels of development.

Deliverables:
- Art bible, color/material guide and asset naming conventions.
- Modular environment and building asset library.
- Optimized terrain, vegetation and prop sets.
- Import-ready Godot scenes with documented scale and performance cost.

Acceptance criteria:
- Assets remain readable from the intended isometric camera.
- A representative settlement meets agreed mobile memory and frame-time budgets.
- Buildings and environment pieces can be reused and recombined without visual inconsistency.

### 6. Character artist and animator

**Mission:** make inhabitants, creatures and their activities visually understandable.

Responsibilities:
- Design original silhouettes and visual variation for peoples, professions, ages and social roles.
- Model and rig characters using a consistent scale and animation skeleton where practical.
- Create locomotion, idle, work, carrying, social interaction and other priority animation sets.
- Create animals and other creatures if they are included in the approved milestone.
- Produce animation states and transition guidance for gameplay programmers.
- Optimize rigs, materials, textures and animation complexity for Android.

Deliverables:
- Character style guide and model sheets.
- Reusable character rigs and animation libraries.
- Profession-specific tools, clothing and visual identifiers.
- Import-ready character scenes and animation-state documentation.

Acceptance criteria:
- Characters remain identifiable at normal gameplay zoom.
- Work and movement animations communicate the current task.
- Animation transitions do not cause obvious snapping or excessive mobile performance cost.

### 7. UI/UX and gameplay designer

**Mission:** make complex simulation systems understandable and controllable.

Responsibilities:
- Design HUD, menus, map controls, inspection panels and population/civilization screens.
- Define clear information hierarchy for inhabitants, settlements, resources, technology and history.
- Design touch-first Android interactions and equivalent mouse/keyboard workflows for PC.
- Prototype camera navigation, selection, filtering, pause and simulation-speed controls.
- Specify feedback for player actions, warnings, resource shortages and historical events.
- Run usability tests and revise confusing flows with the project director.

Deliverables:
- Wireframes and interactive UI prototypes.
- UI style guide, iconography and typography rules.
- Screen specifications and interaction flows.
- Accessibility and input behavior checklist.

Acceptance criteria:
- Core actions can be performed on a phone without precision tapping.
- The player can inspect a settlement, find a resident and understand key status information without navigating unrelated menus.
- Equivalent PC controls are documented and usable.
- Important simulation changes are communicated without overwhelming the player.

### 8. QA, compatibility and performance specialist

**Mission:** verify that the game works reliably and meets its target-device budgets.

Responsibilities:
- Convert feature specifications into test cases and regression suites.
- Test clean imports, startup, save/load, long simulations and edge cases.
- Test on representative Android devices and desktop hardware.
- Profile CPU, GPU, memory, loading, rendering and simulation update costs.
- Reproduce bugs with project version, device details, steps and world seed.
- Validate UI scaling, touch behavior, input focus, localization and accessibility basics.
- Verify release candidates and maintain a known-issues list.

Deliverables:
- Test plans, regression reports and reproducible bug tickets.
- Device compatibility matrix.
- Profiling captures and optimization recommendations.
- Release checklists and verified build reports.

Acceptance criteria:
- Every release candidate passes the agreed critical-path tests.
- Performance reports include actual device and build details.
- High-priority bugs have reproducible steps and a verified fix.
- No feature is marked fully validated based only on static code inspection.

### Team workflow and ownership

- The lead programmer owns technical integration and protects the stability of the main branch.
- Each specialist owns their deliverables and documents interfaces before parallel implementation.
- Changes should be reviewed and tested before merging; avoid several people editing the same core files at once.
- The project director owns product priorities; the technical lead owns architecture and technical release readiness.
- QA tests completed work continuously rather than waiting until the end of production.
- Use short milestones with playable builds and measurable acceptance criteria.

### Staffing sequence

Do not recruit all eight roles at once unless the budget and workload justify it. Start with the project director, lead Godot programmer, simulation programmer and a 3D environment artist. Add the procedural-world specialist when world generation becomes a production task, the character animator when the first 3D vertical slice is stable, the UI/UX specialist as core screens are defined, and dedicated QA before the project expands to longer simulations and external builds.

For a small team, some roles can be combined temporarily. Do not combine technical architecture and QA sign-off into an unchecked single-person process for release builds.

## Target visual direction: full 3D

The intended presentation is a fully 3D stylized world. An isometric-style strategic camera may be offered as one camera preset, alongside camera rotation and closer inspection views; it is not a restriction on the underlying world geometry or assets.

Target features:
- 3D terrain, elevation, water, vegetation, buildings and characters.
- Isometric camera by default, with controlled zoom and optional rotation where appropriate.
- Readable silhouettes, clear settlement layouts and a consistent stylized art direction.
- Animated inhabitants, work activities, environmental effects, seasons and weather.
- Mobile-conscious lighting, shadows, materials, visibility culling and level-of-detail.
- Android touch controls and PC mouse/keyboard controls.

### Rendering and simulation separation

The simulation must not depend on Node3D, Sprite2D, camera position, animation state or other presentation details. Simulation entities should be represented by stable IDs and data; renderers should observe that data and display it.

Planned boundaries:
- **Simulation layer:** inhabitants, families, settlements, resources, production, diplomacy, technology, culture, faith, events and world time.
- **World data layer:** coordinates, terrain cells, regions, resource deposits, ownership and persistent identifiers.
- **Presentation layer:** full 3D scene representation, models, materials, animations, particles, lighting and camera.
- **Input/UI layer:** platform-independent gameplay commands, HUD, inspection panels and accessibility settings.
- **Persistence layer:** versioned saves, deterministic world seed, simulation state and historical records.

This separation should allow a future full-3D renderer to reuse the same world and simulation data. It will not make a visual upgrade free: models, animation, camera behavior, controls, lighting, UI and performance budgets will still need dedicated work.

## Procedural world and asymmetric civilization starts

Each new game is intended to generate a distinct world from a recorded seed. Generation should cover continents, coastlines, elevation, climate, biomes, rivers, lakes, resources, habitable regions and starting locations.

Civilizations must not all begin at the same development level. Their starting conditions should be independently generated within balanced rules, including:
- Development stage and institutional complexity.
- Technology knowledge by domain, not just one global technology level.
- Population size, age distribution, family structure and settlement pattern.
- Species/people, biological traits and cultural identity.
- Available resources, geography, climate and environmental pressures.
- Economy, production specializations and infrastructure.
- Government, leadership, traditions, beliefs and social organization.
- Relationships, knowledge of neighbors and historical background.

A civilization may be technologically advanced in one field and weak in another. For example, strong metallurgy does not automatically imply advanced agriculture, medicine, navigation, administration or magic. Starting advantages must have trade-offs and remain grounded in the generated world.

## Autonomous civilizations and emergent history

Civilizations should continue to function without direct player intervention. Their development should result from connected simulation systems rather than arbitrary level-ups.

Planned interacting systems:
- Demography: births, aging, migration, mortality, households and population structure.
- Society: professions, skills, education, social status, influential individuals and institutions.
- Economy: resource extraction, storage, production chains, consumption, transport, trade and scarcity.
- Technology: prerequisites, experimentation, discovery, diffusion, adaptation, stagnation and loss of knowledge.
- Politics: leadership, succession, laws, factions, diplomacy, alliances, disputes and state formation.
- Culture and faith: language/cultural change, traditions, beliefs, religious institutions and schisms.
- Environment: climate, seasons, disasters, ecosystem pressure and resource regeneration.
- Conflict and cooperation: competition, negotiation, migration, exchange and their long-term consequences.
- Historical memory: dated events, notable people, dynasties, settlements, states and the rise or decline of civilizations.

The event system should evaluate the actual simulation state and create plausible consequences. Randomness may introduce uncertainty, but events must be constrained by causes, context and world rules. The objective is unpredictability with coherence, not a stream of unrelated random incidents.

## Technology and development model

Do not use a single linear technology ladder as the sole measure of progress. Track knowledge in separate domains (for example agriculture, construction, materials, metallurgy, medicine, transport, navigation, administration, mathematics and magic if enabled by the setting). Technologies should have prerequisites, local availability, costs, practical adoption and maintenance requirements.

Knowledge may spread through trade, migration, education, diplomacy, conquest or contact. It may also remain inaccessible, become obsolete or be lost when institutions and specialists disappear. A discovered technology should not instantly transform every settlement: infrastructure, resources, skills and political choices determine adoption.

## Scope and platform priorities

- Platforms: Android and PC.
- Engine: Godot 4; the repository currently targets Godot 4.7.
- Offline-first; no paid API or always-online service is required for the core simulation.
- Mobile performance and usability are first-class constraints, not a final optimization step.
- Large worlds should use region/chunk streaming, visibility culling and simulation levels of detail.
- Distant populations may use aggregated simulation while nearby or selected inhabitants receive detailed individual simulation.
- Save data must be versioned and resilient to future schema changes.

## Development principles

1. Preserve working prototype systems unless an audit demonstrates that replacement is necessary.
2. Separate implemented features, partially implemented features and planned features in documentation.
3. Do not describe code as runtime-verified until it has been run in the target Godot version.
4. Validate both desktop and real Android hardware; headless CI is necessary but does not replace visual or device testing.
5. Build simulation depth before expanding visual complexity indiscriminately.
6. Keep the full 3D presentation layer replaceable and avoid coupling simulation rules to visual nodes.
7. Prefer deterministic seeded generation and reproducible bug reports.
8. Profile before optimizing and define measurable population, frame-time and memory targets.

## Target roadmap

1. Audit and stabilize the existing 2D prototype; record current technical debt and runtime status.
2. Define stable simulation/world data contracts and versioned persistence.
3. Build a small full 3D vertical slice: terrain, one settlement, buildings, inhabitants, camera and mobile/desktop controls.
4. Add procedural continent generation and asymmetric civilization starting conditions.
5. Implement autonomous demographic, economic and technological simulation.
6. Add culture, politics, diplomacy, faith and event-driven historical chronicle.
7. Add multi-century persistence, dynasties, migration, state formation, decline and recovery.
8. Expand visual content, animation, lighting, world streaming and performance.
9. Expand the full-3D presentation using the same simulation and world data; do not promise a date until the first 3D vertical slice is validated.

## Inspiration and originality

The project takes broad thematic inspiration from fantasy civilization-building, including the premise of a deity guiding autonomous peoples. All storylines, characters, names, cultures, events, mechanics and assets developed for Lost World should be original. Inspiration is not a request to copy a webtoon, novel, character, scene or exact plot.


## Current milestone — First continent and four peoples

The main scene now shows a large section of a continental mainland. The mapped world is 4800×3000 logical world units: the western coastline is visible, while land continues beyond the northern, eastern and southern map edges. It is not a closed island surrounded by water. The 960×540 viewport explores this larger territory through a movable, zoomable camera.

Current scene features:
- Large mainland map, twice as wide and twice as tall as the previous map
- Irregular western coastline with bays and headlands; the land continues beyond the other map edges
- Expanded regions: western forests, central plains, northern mountain chains, southern wetlands, eastern forests and far-eastern drylands
- Multiple lakes, two long rivers, extended mountain chains, large forest clusters, grasslands and scattered rocks
- Small offshore islands along the western coast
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
- Four distinct pixel-art tree silhouettes (broadleaf, conifer, rounded and bright woodland), layered foliage palettes, ground shadows and subtle sway
- More detailed top-down character sprites with race-specific silhouettes and simple walk-cycle animation
- Four race-specific village architectures: human timber cottages, elven leaf-roof homes, orc stone houses and goblin patched burrows
- Distinct communal village details: human crop beds, elven herb gardens, orc stone-working yards and goblin mushroom plots
- Small paths connecting homes to each settlement's central square
- Off-screen culling for decorations, mountains and inhabitants to reduce unnecessary drawing work
- Fixed 0.10-second simulation steps, capped catch-up after frame stalls, and rendering targeted at 30 updates per second
- Villagers retain a facing direction and stop their walk-cycle when standing still
- Integer stretch scaling and nearest-neighbor texture filtering for sharper pixel-art presentation
- Distant birds, animated coastal foam and moving water highlights
- Generated looping ambience; no external audio files or network access required
- Decorations generated once from a fixed seed

## Current prototype and design direction

The current implementation described below is an early 2D pixel-art prototype. It is not yet the target full 3D renderer. The existing simulation and gameplay work should be audited before deciding which systems can be retained, adapted or replaced.


Lost World takes broad inspiration from fantasy civilization-building: a player acting as a distant deity, peoples with distinct cultures, faith as a resource, influential mortal leaders, and societies that develop through their own decisions. The setting, characters, names, events, mechanics and visual identity remain original; this project does not reproduce the webtoon.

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
- The logical viewport is 960×540; the explorable mainland map is 4800×3000 world units and continues beyond its mapped edges.
- Drag with one finger to explore; use two fingers to pinch-zoom. Real-device touch testing is still required.
- The Compatibility renderer is selected for broad device support.
- Ambient audio is generated in GDScript at runtime.
- This repository contains source code, not a signed Android APK.
- The pixel-art rendering and culling changes need a fresh Godot 4.7 run and real-device performance check. Integer scaling can add unused screen space on displays whose resolution is not an exact multiple of the logical viewport.

## Prototype feature roadmap (existing 2D branch)

The following list records the earlier prototype sequence; it does not supersede the target roadmap above:
1. Large continent, four regions, first inhabitants and village economies
2. Staged construction sites with visible progress, scaffolding and material placement
3. Deeper production chains, carts, inter-village logistics and resource balancing
4. Deeper culture, family trees and a persistent historical chronicle
5. Trade and diplomacy between peoples
6. Faith, spiritual leaders and first divine interventions
7. Rival divine powers, civilization milestones and local save/load

The initial prototype is offline-first and uses no paid API.


## Pixel-art character atlas

The current world renderer generates a compact RGBA pixel-art atlas at runtime for the four founding races. Each race has four facing directions and two frames. Villagers switch direction from their movement vector and animate while walking or working. The atlas is generated in memory, so no external image download or import step is required.

This is an initial character-rendering milestone, not final production art. The next visual milestones are richer race-specific silhouettes, proper terrain autotiles, and building/environment sprite atlases. Validate the rendering in Godot 4.7 on Android and desktop before treating the change as runtime-verified.


## Pixel-art terrain tiles

The continent renderer now builds a compact four-biome tile atlas in memory (grassland, forest floor, sand and marsh). It paints a 32-pixel grid only for cells inside the mainland and within the camera's visible rectangle. Biome labels, rivers, lakes, vegetation, settlements and inhabitants are drawn afterward so they remain visible above the ground layer.

This is a first tiled-surface pass, not yet a full TileMapLayer/autotile editor workflow. Each biome now has four deterministic tile variants selected from world coordinates, reducing obvious repeated patterns without introducing random changes between redraws. A first sandy shoreline transition is now selected for tiles close to ocean or lake water; more detailed coast shapes, riverbank blending and terrain editing remain future work. Runtime validation in Godot 4.7 is still required, especially on Android.


## Woodland variety

Forest trees now use four deterministic silhouettes with separate foliage palettes and layered crowns. A small wind sway is applied to the canopy while the trunk and ground shadow stay fixed. Species selection is stable for each generated tree, so the forest does not reshuffle between frames. This is still procedural placeholder art; a hand-authored sprite sheet and in-engine visual/performance validation remain future work.




## Living village gardens

Human vegetable plots and elven herb beds now show three visual growth stages. Individual plants use staggered timing so the whole garden does not change in sync. This decorative cycle is not yet linked plant-by-plant to the economy; actual food is collected from separate resource points through the villager harvesting and delivery system. Runtime validation in Godot 4.7 is still required.

## Distinct village architecture

The four founding settlements now render with race-specific house silhouettes and materials. Human homes use timber-and-plaster walls and pitched roofs; elven homes use pale walls and layered leaf-like roofs; orc homes use heavy stone walls and broad roofs; goblin homes use low burrow-like huts with patched timber. Each settlement also has a matching communal detail area and small paths. These are procedural placeholder structures, not final hand-authored art. The renderer still needs a Godot 4.7 runtime check and Android performance testing.

## Functional village buildings and profession assignments

Settlements use race-specific construction plans. Professions are linked to the structures they need: farmers and gatherers use farms, woodworkers use lumber camps, stoneworkers use quarries, blacksmiths use forges, artisans use workshops, merchants use markets, scouts use watch posts, and builders use a construction yard. Non-builder workers wait at home until their workplace has actually been built.

Builders collect the resource the settlement currently lacks most, then return to the village stockpile before working at the construction yard. Construction consumes stored wood and stone/materials. The building renderer supports farms, lumber camps, quarries, workshops, markets, forges, warehouses, watch posts and construction yards. Construction placement is still instantaneous after the required resources have been delivered; a full multi-stage construction site with scaffolding and progress remains future work.

## Resource collection and transport

Each settlement has visible local resource points for wood, stone and food. Their stocks decrease when a worker gathers them and regenerate gradually over time. Villagers travel to a selected resource point, perform a gathering action, carry a visible cargo marker back to the village stockpile, and only then add the delivered quantity to village inventory. Stone deliveries are converted into the settlement's materials stock. A worker keeps its selected node while that node remains stocked, avoiding unnecessary target switching.

The current simulation is local to each settlement. It does not yet include trade routes between villages, carts, storage buildings with physical interiors, or resource extraction across the wider continent.

## Work animations and village growth

Villagers display animated actions while working: chopping wood, cultivating food, mining stone, forging, crafting and hammering at the construction yard. Their walk cycle also animates while moving. These are procedural tool overlays and atlas walk frames, not final hand-authored animation sheets.

Population and development are tracked per settlement. Sustained food reserves and deliveries increase development; population, completed buildings and development determine the settlement tier. Each house supports up to two residents. When food reserves and growth conditions are sufficient, a new resident is generated, assigned a profession and added to the simulation. Villages construct additional houses as their population and prosperity require, up to the current prototype limits.

All of these systems are initial gameplay implementations. GDScript integration has been statically checked, but runtime parsing, actual behavior and Android performance still need validation in Godot 4.7.


## Resource logistics, work roles and settlement growth

Villagers are assigned to a workplace according to their profession. Cultivators and gatherers use farms, woodcutters use lumber camps, stoneworkers use quarries, smiths use forges, craftspeople use workshops, merchants use markets, scouts use watch posts, and builders use construction yards. A worker waits at home until their assigned workplace is available; the construction yard is the initial exception so builders can help establish the settlement.

The world creates visible local resource sites for wood, stone and food near each founding village. A worker travels to the appropriate site, performs a gathering action, removes the harvested amount from the site's stock, carries a visible cargo marker back to the village stockpile, and deposits the cargo on arrival. Resource sites slowly regenerate. Stone deliveries are converted into the village's stored construction materials.

Work visuals include chopping, cultivating, mining, forging, crafting/trading and building gestures. The work cycle also includes travel, a work shift, returning home and a short rest. These are lightweight procedural overlays on the existing character sprites, not a full set of hand-authored animation frames.

Settlement development tracks population, housing, available food, delivered resources, buildings and a development score. Villages can progress through settlement levels; when the growth threshold is reached and food and housing capacity are sufficient, a new resident is created and assigned a profession. Building plans and initial job orders are arranged so the founding workers can activate their first relevant facilities.

This is a first logistics milestone, not a complete simulation: resource sites are simplified local nodes near villages rather than a full forestry/mining/farming system distributed over the continent; pathfinding is direct and local; construction is still completed on the society timer rather than through a staged construction-progress animation; there is no inter-village transport yet. Godot 4.7 parsing, gameplay behavior and Android performance still require a real runtime test.


## Gameplay controls

The in-game HUD includes touch-friendly buttons for pause/resume, simulation speed (1x, 2x and 3x), cycling through settlements, zooming and opening the settings panel. The information overlay can be hidden independently. In the settings panel, the player can place the gameplay controls in a vertical column on the left or right edge, or in a vertical group at the bottom of the screen. The selected layout is saved locally in the Godot user settings file and restored on the next launch.

Keyboard controls on PC:
- WASD or arrow keys: move the camera
- Space: pause/resume
- 1, 2, 3: set simulation speed
- Plus / equals or keypad plus: zoom in
- Minus or keypad minus: zoom out
- Tab: focus the next settlement
- H: show or hide the information overlay
- Escape: open or close the system panel

Touchscreen map exploration remains available by dragging with one finger and pinch-zooming with two fingers. Buttons are ordinary Godot Controls and respond to touch as well as mouse clicks. These controls are implemented in source but still require Godot 4.7 runtime and physical Android device testing.


## Population register, families and demographics

The **Population** gameplay button opens the village register. Select one of the four settlements to inspect its residents, race, profession and household. The overview shows current population, settlement tier, recorded births, net change from the initial population, profession counts and a compact population history. Choosing a village in the register also moves the camera to it; tapping a village on the map opens the same register for that settlement.

Founding residents begin separate households. Births record two parents and add each child to both parent records. The population register and family tree preserve both living residents and deceased ancestors. Natural lifespan, death records, succession, regency for a minor heir, and a dated family chronicle now extend the family ledger. New independent households can migrate into settlements when housing and food are available, allowing unrelated families to form new couples and dynasties. Individual inventories and private property are still not implemented. Godot 4.7 runtime parsing and Android/PC testing remain necessary.


## Individual inhabitant profiles and aging

Selecting a resident in the population register opens an individual record with age, life stage, race, profession, village, family links, culture and values, current goal and work state, hunger, fatigue, personality traits, relationship/rivalry counts and recent memories. The population register is scrollable on smaller screens.

Inhabitants age during simulation time: one world year passes every 120 seconds of simulation time (40 seconds at simulation speed x3). Life stages are child (under 13), adolescent (13–17), adult (18–59) and elder (60+). Children younger than 16 do not receive a work assignment; they enter the workforce at 16. New births begin at age zero. Natural longevity varies by people: humans 72–96 years, elves 110–154, orcs 62–88 and goblins 54–76. Deaths remove the living agent from simulation but preserve their genealogy, age and death year in the family archive. Disease, accidents, retirement and school systems are not implemented.

## Automated Godot validation

GitHub Actions now has a Godot 4.7 headless validation workflow. It imports the project and starts the main scene headlessly on pushes and pull requests. A successful source edit is not considered runtime-verified until this workflow completes successfully.


## Performance audit

Resident family-name lookups now use a single ID-to-name index rather than repeatedly scanning the full population. Social interactions use a 48-pixel spatial grid and only inspect neighboring cells, preserving the 48-pixel interaction radius while avoiding a full all-to-all distance check on every social update. These are source-level optimizations; their real frame-time impact still needs profiling on Android and PC.


## Interactive family tree

The population register now includes a family tree for each settlement. Residents are grouped by recorded household; known parent-to-child links form successive generations. Selecting a person in the tree opens that resident's existing profile in the register. The tree uses resident IDs rather than names to keep links unambiguous, and disconnected records remain visible if a family link is incomplete. The founding population is still recorded as household members without invented parentage: historical ancestors are only shown when the simulation has actually recorded them. This feature still requires Godot 4.7 runtime and touch-device validation.


## Couples, mariages et lignées familiales

Les habitants fondateurs commencent dans des lignées distinctes. Deux adultes de même peuple et du même village peuvent former un couple lorsque leur relation réciproque devient suffisamment forte. Le système écarte les liens parent-enfant, les frères et sœurs connus et les écarts d'âge supérieurs à 18 ans. Le mariage relie les deux habitants, fusionne leurs lignées sous le nom de famille retenu et inscrit l'événement dans leurs souvenirs. Les naissances ne sont désormais possibles qu'au sein d'un couple adulte enregistré ; les enfants héritent de sa lignée et de son nom. Les fiches montrent également le conjoint et la fratrie connue.

Cette simulation reste simplifiée : elle ne modélise pas le genre, les inventaires individuels ni la propriété privée. Le mariage déclenche une cérémonie visuelle temporaire sur la carte. Les décès naturels sont archivés ; le chef d'une maison peut transmettre sa charge à un descendant adulte, au conjoint ou à un autre parent vivant. Lorsqu'un héritier est mineur, un conjoint peut assurer la régence jusqu'à sa majorité. Les migrations périodiques de nouveaux foyers, les naissances et les successions permettent à plusieurs générations de se succéder. Les ressources restent détenues par les stocks collectifs des villages : l'héritage individuel de bâtiments, de terres ou de biens n'est donc pas encore réalisé. Validation réelle sous Godot 4.7 et tests Android/PC toujours nécessaires.


## Cérémonies de mariage visibles

Lorsqu'un couple se forme, le monde affiche temporairement le lieu de l'événement avec une petite arche fleurie, deux alliances dorées, un cœur pixelisé animé et une inscription. Les effets sont dessinés uniquement pendant l'événement et disparaissent ensuite ; ils ne créent pas de nœuds permanents dans la scène. Cette première version reste légère pour limiter le coût sur Android. Les déplacements des invités, une cérémonie avec plusieurs étapes et des maisons familiales personnalisées restent à développer. Validation Godot 4.7 et tests sur appareil toujours requis.


## Décès naturels, successions et dynasties

Le monde possède une année historique qui avance au même rythme que le vieillissement : une année de simulation toutes les 120 secondes de temps simulé. La longévité est déterministe et propre à chaque peuple (humains : 72–96 ans, elfes : 110–154 ans, orcs : 62–88 ans, gobelins : 54–76 ans). Lorsqu'un habitant atteint sa longévité, son agent vivant est retiré, mais sa fiche, ses parents, ses enfants, son conjoint connu, sa génération et son année de décès restent dans l'archive. L'arbre familial peut donc afficher les ancêtres décédés.

Chaque maison possède un chef et peut avoir un héritier désigné. La succession privilégie les descendants adultes les plus proches ; à défaut, le conjoint ou un parent vivant peut prendre la direction. Un héritier mineur peut être placé sous régence, puis devenir chef à 18 ans. Si aucun héritier n'existe, la lignée est marquée sans héritier vivant au lieu d'inventer une descendance. Les mariages fusionnent les registres dynastiques, les naissances incrémentent la génération, et les événements sont conservés dans une chronique datée.

Pour permettre le renouvellement des lignées, de nouveaux foyers indépendants peuvent immigrer environ tous les dix ans dans un village disposant d'une place libre et de réserves alimentaires suffisantes. Les maisons reçoivent une bannière familiale ; les foyers plus grands ajoutent une extension, et les lignées anciennes obtiennent des détails architecturaux distinctifs. Ce sont des couches visuelles procédurales, pas encore des maisons individuelles possédées avec inventaire et titres fonciers.

Les décès sont actuellement limités à la fin de la durée de vie naturelle. Il n'y a pas encore de maladie, d'accident, de succession de propriétés privées, de titre royal politique, de tombe ou de cérémonie funéraire. Les données de dynastie existent en mémoire pendant la session ; la sauvegarde/chargement du monde et de sa chronique historique reste à développer.


## First 3D environment prototype

The isolated Godot 3D scene is at `scenes/world/environment_3d_prototype.tscn`, driven by `scripts/world/environment_3d_prototype.gd`. Its purpose is to validate the first natural environment before it replaces any part of the existing game.

Current technical blockout:
- Seeded rolling terrain with vertex-colour variation and a generated trimesh collision body.
- A lake and a winding river ribbon carved into the terrain profile.
- Repeated tree trunks and layered canopies, grass, shrubs, river reeds and rocks rendered with MultiMesh batches.
- Terrain vertex colours varied by procedural noise for more natural ground patches.
- Procedural sky, ambient light and directional sunlight with shadows.
- A free-look camera with keyboard movement, right-mouse rotation and mouse-wheel zoom.

To inspect it in Godot 4.7, open the project, open `scenes/world/environment_3d_prototype.tscn`, then run the current scene (F6). On PC, use WASD/arrows to move, right-click drag to rotate, and the wheel to zoom. On Android, one-finger drag rotates; two-finger pinch zooms and two-finger drag pans. The existing 2D main scene remains unchanged; this prototype is intentionally not wired into the game's startup scene yet.

The approved visual direction is **original anime semi-realistic 3D**. See [the visual style guide](docs/VISUAL_STYLE_GUIDE.md) and [the one-month environment vertical-slice roadmap](docs/ENVIRONMENT_3D_ROADMAP.md). The current scene still uses primitive placeholder meshes and is not yet representative of final art quality.

Still outstanding: more detailed foliage and water materials, biome transitions, terrain chunking/streaming, navigation, modular buildings, character integration, and measured Android/PC performance. The script has been updated on GitHub, but a Godot runtime test has not been run in this environment.
