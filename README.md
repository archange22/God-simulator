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
