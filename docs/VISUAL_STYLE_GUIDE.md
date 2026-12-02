# Lost World — Visual Style Guide

**Decision date:** 2026-12-02  
**Status:** approved art direction for the 3D migration  
**Engine:** Godot 4.7  
**Platforms:** Android and PC

## 1. Art direction

The target is an **original anime semi-realistic 3D fantasy world**. The game should combine expressive, stylized characters with believable environments, readable architecture and natural lighting.

This is not photorealism and it is not a super-deformed or toy-like cartoon. The world should feel inhabited, geographically coherent and atmospheric while remaining visually stylized.

The art direction is an original visual identity. It may use broad genre conventions, but must not reproduce the protected characters, designs, maps, scenes, costumes, logos or distinctive assets of another game, anime or webtoon.

## 2. Visual hierarchy

### Characters
- Expressive, anime-influenced faces with controlled proportions.
- Clear silhouettes and readable clothing at normal gameplay distance.
- Believable anatomy and body proportions; avoid extreme caricature.
- Profession, culture, age group and social role should be readable through original clothing, tools and accessories.
- Character materials should be stylized and carefully shaded, not glossy plastic.
- Animation should communicate intent: walking, working, carrying, resting and interacting.

### Natural environments
- Terrain should have believable elevation, slopes, valleys, river basins and shorelines.
- Forests should use varied tree silhouettes, canopy sizes and spacing; avoid a repetitive grid.
- Grass, shrubs, rocks and fallen branches should create layered ground cover without obscuring navigation.
- Water should have readable shorelines, depth variation, controlled transparency and subtle reflections where the selected renderer supports them.
- Biome transitions should be gradual and driven by climate, elevation, moisture and geography.
- Environment colors can be rich, but should retain natural variation and avoid oversaturation.

### Buildings and settlements
- Architecture should be more grounded than the character designs.
- Use coherent construction logic, scale, materials and structural details.
- Buildings should have readable entrances, roofs, supports and profession-specific features.
- Cultural and technological variation must come from original designs.
- Modular pieces must connect cleanly and support settlement growth.

## 3. Materials, palette and lighting

- Prefer tactile, moderately rough materials over mirror-like or plastic surfaces.
- Use hand-authored or procedurally varied surface details; do not rely on a single flat color for large objects.
- Establish palette families for forest, plains, mountains, wetlands, arid terrain, snow and volcanic regions.
- Use warm sunlight, cooler ambient fill and atmospheric perspective as a starting point, then validate under different times of day.
- Shadows should support depth and composition without overwhelming mobile devices.
- Water, foliage and terrain must remain visually distinct at the normal strategic camera zoom.

## 4. Scale and camera readability

Provisional scale convention for the first prototype:
- 1 Godot world unit represents approximately 1 metre.
- Human characters should read around 1.7–1.9 units tall.
- Doors and common building openings should be sized for that character scale.
- Trees should vary substantially in height and crown spread.
- Props and resources should use consistent scale relative to inhabitants and buildings.

These are working values for the first vertical slice and may be adjusted after the first character and building assets are placed together.

The world must be readable in both close inspection and strategic views. Important residents, buildings, resources and road connections should remain identifiable without excessive zoom.

## 5. Android and PC production constraints

- Use modular assets and shared materials.
- Use MultiMesh for repeated vegetation, rocks and other suitable repeated objects.
- Add level-of-detail or distance-based density reduction before scaling the world.
- Avoid per-object scripts for large populations of decorative props.
- Keep collision meshes simpler than visual meshes.
- Profile draw calls, frame time, memory and thermal behavior on representative Android devices.
- Use scalable quality settings; PC may enable additional shadows, foliage density and material features.
- Do not select the renderer or claim a performance target has been met without measured results on actual target hardware.

## 6. First environment vertical slice

The first representative scene is a temperate river valley with:
- rolling hills and varied ground elevation;
- a lake connected to a winding river;
- grass, shrubs and a mixed forest canopy;
- rock clusters and readable riverbanks;
- an original small settlement added only after terrain and camera scale are stable;
- a sun, sky and atmospheric lighting that keep the scene legible.

The current prototype is only a technical blockout. Its primitive meshes and procedural colors validate scene structure and scale, not the final anime semi-realistic art quality.

## 7. Acceptance criteria

The style is ready to expand only when a representative test scene:
1. Has coherent terrain, water, vegetation and prop scale.
2. Reads clearly from the strategic and close camera views.
3. Uses a consistent palette and material language.
4. Avoids obvious repetition in procedural placement.
5. Keeps collision and visual geometry separate where useful.
6. Can be profiled on Android and PC with documented test conditions.
7. Preserves original designs and does not imitate another protected visual identity.
