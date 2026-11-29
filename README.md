# God Simulator

Pixel-art 2D god simulation for Android and PC, built with Godot 4.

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
- The logical viewport is 960×540; the explorable mainland map is 4800×3000 world units and continues beyond its mapped edges.
- Drag with one finger to explore; use two fingers to pinch-zoom. Real-device touch testing is still required.
- The Compatibility renderer is selected for broad device support.
- Ambient audio is generated in GDScript at runtime.
- This repository contains source code, not a signed Android APK.
- The pixel-art rendering and culling changes need a fresh Godot 4.7 run and real-device performance check. Integer scaling can add unused screen space on displays whose resolution is not an exact multiple of the logical viewport.

## Development roadmap

1. Large continent, four regions, first inhabitants and village economies
2. Progressive visible construction sites with builders who deliver materials
3. Functional profession tasks, more building types and resource gathering
4. Deeper culture, family trees and a persistent historical chronicle
5. Trade and diplomacy between peoples
6. Faith, spiritual leaders and first divine interventions
7. Rival divine powers, civilization milestones and local save/load

The initial prototype is offline-first and uses no paid API.


## Pixel-art character atlas

The current world renderer generates a compact RGBA pixel-art atlas at runtime for the four founding races. Each race has four facing directions and two walking frames. Villagers switch direction from their movement vector and animate only while moving. The atlas is generated in memory, so no external image download or import step is required.

This is an initial character-rendering milestone, not final production art. The next visual milestones are richer race-specific silhouettes, proper terrain autotiles, and building/environment sprite atlases. Validate the rendering in Godot 4.7 on Android and desktop before treating the change as runtime-verified.


## Pixel-art terrain tiles

The continent renderer now builds a compact four-biome tile atlas in memory (grassland, forest floor, sand and marsh). It paints a 32-pixel grid only for cells inside the mainland and within the camera's visible rectangle. Biome labels, rivers, lakes, vegetation, settlements and inhabitants are drawn afterward so they remain visible above the ground layer.

This is a first tiled-surface pass, not yet a full TileMapLayer/autotile editor workflow. Each biome now has four deterministic tile variants selected from world coordinates, reducing obvious repeated patterns without introducing random changes between redraws. A first sandy shoreline transition is now selected for tiles close to ocean or lake water; more detailed coast shapes, riverbank blending and terrain editing remain future work. Runtime validation in Godot 4.7 is still required, especially on Android.


## Woodland variety

Forest trees now use four deterministic silhouettes with separate foliage palettes and layered crowns. A small wind sway is applied to the canopy while the trunk and ground shadow stay fixed. Species selection is stable for each generated tree, so the forest does not reshuffle between frames. This is still procedural placeholder art; a hand-authored sprite sheet and in-engine visual/performance validation remain future work.




## Living village gardens

Human vegetable plots and elven herb beds now show three visual growth stages. Individual plants use staggered timing so the whole garden does not change in sync. This is a visual growth cycle only: crop production is not yet connected to the village economy, and the cycle still needs runtime validation in Godot 4.7.

## Distinct village architecture

The four founding settlements now render with race-specific house silhouettes and materials. Human homes use timber-and-plaster walls and pitched roofs; elven homes use pale walls and layered leaf-like roofs; orc homes use heavy stone walls and broad roofs; goblin homes use low burrow-like huts with patched timber. Each settlement also has a matching communal detail area and small paths. These are procedural placeholder structures, not final hand-authored art. The renderer still needs a Godot 4.7 runtime check and Android performance testing.

## Functional village buildings

Settlements now follow race-specific construction plans and spend stored wood and materials to build functional farms, markets, forges, workshops and warehouses. Farms increase food production; markets add crafted-goods income; workshops and forges convert stored inputs into goods; warehouses increase each resource stock limit. Builders construct one planned building at a time, and residents record completed construction in their memories. The village renderer displays a distinct structure for each completed building.

This is a first-pass economic simulation: markets do not yet trade with other villages, buildings do not have workers assigned to them, and construction is instantaneous. Godot 4.7 runtime and Android performance validation are still required.


## Villager workday routines

Each inhabitant now follows a lightweight workday loop: travel to a role-specific workplace area, work for a shift, return to a home position, rest briefly, then leave for the next shift. Resource production from professions is counted only while the villager is in the working state; food consumption continues for every resident. Work and home positions are deterministic within each settlement, and movement reuses the existing low-cost local movement model.

This is an initial schedule simulation, not a full logistics system: villagers do not yet carry visible resource loads, collect items from distant nodes, or get assigned to individual building interiors. Completed buildings still apply their existing village-level production effects. Validate parsing and behavior in Godot 4.7 before treating this as runtime-tested.
