# Lost World — Technical audit (Phase 0)

**Audit date:** 2026-12-01  
**Branch inspected:** `main`  
**Purpose:** establish a safe, evidence-based baseline before structural refactoring.

> This is an initial source audit, not a certification that the complete repository is error-free. The GitHub code-search index did not return usable file results during this pass, and a complete repository tree inventory plus Godot runtime execution remain outstanding.

## 1. Baseline

- Repository: `archange22/God-simulator`
- Default branch: `main`
- Engine target declared in `project.godot`: Godot 4.7, GL Compatibility.
- Main scene: `scenes/world/world.tscn`, a `Node2D` using `scripts/world/world.gd`.
- Recovery branch created before this audit: `backup/pre-audit-baseline`.
- HUD branding correction committed during this audit: `1ac6a9dec8ddf0e68e210609d952bf01b335fc00`.

## 2. Files directly inspected

- `README.md`
- `docs/REFACTOR_PLAN.md`
- `project.godot`
- `scenes/world/world.tscn`
- `scripts/world/world.gd` (1,664 lines)
- `scripts/society/society_system.gd` (1,441 lines)
- `scripts/characters/villager.gd` (288 lines)
- `scripts/ui/world_hud.gd` (669 lines)
- `scripts/world/terrain_tile_atlas.gd`
- `scripts/characters/pixel_art_atlas.gd`
- `.github/workflows/godot-validation.yml`
- Checked for `export_presets.cfg`; the file is absent from `main` (GitHub returned 404).

This is a focused inspection of the main execution path, not yet a full inventory of every asset, scene, script, import, preset or dependency.

## 3. Confirmed findings

### F-01 — World controller has excessive responsibilities

**Severity: High — architectural risk**

`scripts/world/world.gd` currently owns:
- continent and biome geometry generation;
- decoration and resource-node placement;
- camera setup, keyboard/mouse/touch input and selection;
- simulation scheduling and villager updates;
- society-system orchestration and HUD updates;
- drawing of terrain, settlements, resources, inhabitants and ambience setup.

At 1,664 lines, this creates a high-coupling change surface. New world, simulation and rendering features will become increasingly difficult to test independently.

**Action:** extract by responsibility only after defining data contracts and preserving behavior with tests. Do not replace the entire file in one pass.

### F-02 — Society system combines independent simulation domains

**Severity: High — correctness and maintainability risk**

`scripts/society/society_system.gd` (1,441 lines) contains demographic aging/death, family and dynasty succession, migration, relationships, profession assignment, logistics, economy, construction and settlement development.

These systems share mutable inhabitant arrays, settlement dictionaries and economy dictionaries. Their update order is therefore important and must be documented and tested before separation.

**Action:** establish invariants for population, family references, succession and resource accounting; then split the domains into small systems.

### F-03 — Simulation state and presentation state are mixed

**Severity: High — architecture risk**

`scripts/characters/villager.gd` combines identity, age, family, needs, work assignment, resource carrying, movement targets and animation state in one mutable object.

**Action:** progressively move authoritative inhabitant state into renderer-independent data. Keep movement interpolation and animation state in presentation-layer objects.

### F-04 — HUD is a large, stateful subsystem

**Severity: Medium**

`scripts/ui/world_hud.gd` builds gameplay controls, population lists, resident profiles and family-tree presentation in one script (669 lines). This is manageable for the current prototype but will become a bottleneck as civilization, history and technology inspection screens are added.

**Action:** separate reusable HUD controls from population/family inspection panels and pass read-only view data to them.

### F-05 — CI validation is incomplete for a growing codebase

**Severity: High — regression risk**

The current workflow (updated during this audit):
- imports the project with Godot 4.7 headlessly;
- loops over every discovered `.gd` file and runs `--check-only`;
- starts the main scene headlessly for a short smoke test;
- scans logs for selected error patterns.

It does not explicitly parse every GDScript file, run a dedicated automated test suite, export Android/desktop builds, or validate device behavior. The workflow file alone does not prove that the latest run passed.

**Action:** extend CI to validate every script and scene, add headless unit/integration tests, and add export checks once export presets are confirmed.

### F-06 — No export presets are present

**Severity: High — release-readiness blocker**

The expected root file `export_presets.cfg` is absent from `main`. The project targets Android and PC in its product documentation, but this repository snapshot does not contain saved Godot export presets. This does not prove export is impossible, but reproducible one-click exports are not configured in the repository.

**Action:** define supported Android and desktop targets, install matching export templates, create presets and verify actual builds before claiming distribution readiness.

### F-07 — HUD still contained old product branding

**Severity: Low — corrected**

The HUD draw routine displayed “GOD SIMULATOR” although the project and README had been renamed Lost World. The label is now “LOST WORLD • CONTINENT”.

## 4. Important limitations not yet verified

- No Godot 4.7 executable was run in this audit session. Parsing, import, startup and runtime behavior are therefore **not independently verified here**. The expanded GitHub Actions workflow has been committed, but its result has not yet been observed.
- No Android or desktop device performance measurement was performed.
- The full repository file inventory and all scene/resource references have not yet been enumerated. GitHub code search returned no indexed source results in this pass, so repository-wide searches for persistence, dynamic loading and project-wide dependencies could not be relied upon.
- The files inspected in this pass do not establish a complete versioned save/load pipeline. This must be confirmed by a repository-wide inventory before implementation decisions are made.
- No claim is made that all gameplay systems work correctly simply because their code exists.

## 5. Recommended refactor order

1. Complete the repository inventory: scripts, scenes, resources, assets, plugins, export presets and workflows.
2. Establish a reproducible Godot 4.7 baseline using CI logs and a local/editor run where available.
3. Add tests for the existing simulation contracts before moving code.
4. Introduce renderer-independent world/settlement/inhabitant data models.
5. Extract simulation scheduling, demographics, economy/logistics and construction incrementally.
6. Separate presentation, input and HUD from simulation state.
7. Only then begin the 2.5D/isometric vertical slice.

## 6. First acceptance gates

- Every project script and scene is covered by automated validation.
- A seeded test settlement can advance through a controlled simulation interval.
- Population totals reconcile after birth, death and migration.
- Family parent/child and partner references remain valid after death and succession.
- Resource totals reconcile across extraction, delivery, consumption and construction.
- The existing main scene remains launchable throughout the migration.
- Android and desktop smoke tests are recorded separately from headless CI.

## 7. Current decision

**Proceed with a staged refactor. Do not start the full 2.5D rebuild yet.**

The project is feasible, but the target scope is substantial for one developer. The immediate priority is a testable simulation foundation and a playable vertical slice, not adding more civilization features to the current monolithic scripts.


## 8. Godot 4.7 CI result and corrective changes (2026-12-02)

The push workflow for commit `d53a601632d331e89570ae90711518396719b01d` completed with **failure**. The editor import step succeeded, but the expanded per-script check exposed static type-inference parse errors:
- `scripts/world/world.gd`: untyped inferred values for `distance`, `puff_size`, `hand`, `axe_tip`, `hoe_tip` and `pick_tip`.
- `scripts/characters/pixel_art_atlas.gd`: untyped inferred color values `skin`, `clothes` and `hair`.

The affected local variables were given explicit GDScript types in commits:
- `7172bed174cd4ccf0592b8075204df9d066771b2`
- `a2f95dea204367be449a7626cad789be30f2e321`

**Verification status:** the fixes are committed, but a successful workflow run against the corrected main revision has not yet been observed. Do not treat the parser issue as resolved until CI passes.

## 9. Full 3D product decision (2026-12-02)

The approved target is now a full 3D game, superseding the former 2.5D-only presentation target. See `docs/FULL_3D_MIGRATION.md` for scope, renderer evaluation, architecture, phases and acceptance gates.

The existing project remains a 2D prototype. No renderer switch, 3D terrain conversion, character conversion, Android export or runtime benchmark is claimed complete. The production renderer must be selected only after comparing Godot Mobile and Compatibility renderers on representative Android and PC hardware.
