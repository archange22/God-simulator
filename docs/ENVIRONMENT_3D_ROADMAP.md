# Lost World — One-month 3D environment sprint

**Period:** 2026-12-03 to 2027-01-02  
**Engine:** Godot 4.7  
**Targets:** Android and PC  
**Visual direction:** anime semi-realistic 3D  
**Delivery target:** a tested first-environment vertical slice, followed by polish where time permits.

## Scope boundary

One month is not a realistic commitment for completing every production-quality 3D asset, every biome, a continent-scale world, every character animation and final Android/PC optimization. The achievable target is to turn the isolated environment blockout into a small, coherent and testable 3D vertical slice. Continue polishing after that only while the project has not crossed the agreed quality and validation gates.

The former 2D main scene and pixel-art generators are now isolated under `legacy_2d/`. The default startup is 3D, but simulation systems remain transitional and are not yet fully connected to 3D inhabitants, buildings or navigation. Do not delete legacy logic until equivalent 3D features pass acceptance tests.

## Work sequence

### Stage 1 — Environment foundation
- Validate the active 3D startup scene in Godot 4.7.
- Refine terrain shape, river channel, lake shoreline and ground colour variation.
- Improve tree silhouettes, grass, shrubs, reeds and rock placement.
- Check terrain collision and camera navigation.
- Correct parser, import and runtime errors before adding more content.

### Stage 2 — Biome and environment assets
- Add one coherent temperate woodland/river-valley biome.
- Create reusable original terrain, foliage, rock, shoreline and environmental-prop scenes.
- Improve material response, foliage variation, water appearance and lighting.
- Establish consistent scale for characters, doors, trees, paths and buildings.
- Avoid expensive per-object scripts for repeated decorative content.

### Stage 3 — First settlement integration
- Add a small modular settlement footprint, roads and a limited set of buildings.
- Add one representative rigged character or placeholder rig if a verified asset pipeline is ready.
- Keep visual scene instances separate from authoritative simulation data.
- Confirm that settlement placement, terrain access and camera readability work together.

### Stage 4 — Mobile/PC controls and performance
- Complete touch and mouse/keyboard camera behavior.
- Add collision and navigation suitable for the first playable area.
- Profile geometry, draw calls, frame time, memory and load time.
- Compare renderer options only with reproducible device measurements.
- Test on an actual Android device and desktop before claiming platform readiness.

### Stage 5 — Acceptance and polish
- Fix visual seams, floating props, collision gaps, camera edge cases and import warnings.
- Verify reproducibility from a fixed terrain seed.
- Run Godot 4.7 editor import, GDScript parse, headless startup and scene tests where available.
- Record device, renderer, resolution and measured performance for hardware tests.
- Improve lighting, silhouettes, foliage density, riverbanks and material consistency without hiding known defects.

## Daily working rule

At each daily session:
1. Inspect the current main branch and recent commits.
2. Choose one bounded improvement based on actual project state.
3. Implement and review the change; preserve existing features.
4. Run only tests that are genuinely available and report their actual results.
5. Commit only coherent changes whose relevant checks are satisfactory.
6. Record blockers and the next highest-priority task.

## Completion gates for the vertical slice

The first environment vertical slice is not complete until:
- The dedicated 3D scene opens and runs in Godot 4.7 without errors.
- Terrain, water, vegetation, rocks and the first settlement are visually coherent.
- Terrain collision and navigation work for the tested area.
- Camera controls work on PC and Android touch.
- The scene is reproducible from a fixed seed.
- At least one representative Android device and one PC have real performance measurements.
- The test configuration, results and remaining limitations are documented.

Passing a code parse or headless startup test alone does not satisfy the visual or device-performance gates.