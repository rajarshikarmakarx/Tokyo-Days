# Voxel Makeover Changelog

## Step 3 — Remaining 4 Districts & Foliage Polish (`ui-makeover`)
- **Recreation District (`world/blueprints/recreation/recreation_terrain.json`, `RecreationChunk.tscn`):** Rebuilt with voxel grass/dirt, LHT road markings, concrete-block Open Lot with three stacked concrete pipes (`PipeSeatInteractable`), dirt baseball diamond + metal backstop + wood dugout bench, stepped levee with concrete stairs, voxel river water, and steel truss bridge.
- **School District (`world/blueprints/school/school_terrain.json`, `SchoolChunk.tscn`):** Rebuilt elementary school with clock tower, night-lit windows, dirt sports ground, basketball court, crosswalk, and stepped green mountain backdrop with dirt hiking trail.
- **Commercial District (`world/blueprints/commercial/`, `CommercialChunk.tscn`, `GodaShouten.tscn`):** Rebuilt enterable Konbini (`konbini.json`), enterable `GodaShouten` (`goda_shouten.json` with striped awning + pixel kanji sign), adjacent Soba shop, market street, crosswalks, and `TrafficLight`/`StreetSign` integration.
- **Transport District (`world/blueprints/transport/transport_terrain.json`, `TransportChunk.tscn`):** Rebuilt arterial road, crosswalk, Coin Parking Lot, stepped concrete station platform + canopy, station building, `LevelCrossing`, and `SuburbanTrain`.
- **Grass & Flower Tufts (`world/environment/GrassTufts.gd`):** Added batched wind-swaying crossed-quad grass tufts in `WorldRoot.tscn`.
- **Verification:** Verified headless tests (`tests/run_tests.gd` + `--quit-after 10`) and captured Vulkan Forward+ screenshots of Recreation, School, and Commercial districts.

## Step 2 — VoxelBuilder, Nobita's House & Residential Vertical Slice (`ui-makeover`)
- **Greedy Voxel Builder (`tools/voxel/VoxelBuilder.gd`):** Implemented `@tool` JSON/ASCII voxel builder with greedy meshing, 4-corner baked vertex AO, automatic `grass_top` -> `grass_side`/`dirt` face resolution, separated opaque/glow surfaces (`assets/materials/voxel_opaque.tres`, `voxel_glow.tres`), tangent generation, and 3D greedy merged `BoxShape3D` collision.
- **Residential Blueprints & Scenes (`world/blueprints/residential/`):**
  - Rebuilt `NobitaHouse.tscn` (`nobita_house.json`) with concrete block diamond-vent fence, stepped terracotta roof, shuttered windows, enterable wood/tatami interior, and glowing night windows.
  - Rebuilt `ShizukaHouse.tscn` (`shizuka_house.json` mint plaster + piano bench) and `SuneoHouse.tscn` (`suneo_house.json` lavender estate + lounge sofa).
  - Rebuilt `ResidentialChunk.tscn` (`residential_terrain.json`) with voxel grass/dirt, LHT asphalt road markings, crosswalks, concrete drainage canal + water + bridges, utility poles with overhead wires, and `NightLightController` integration.
- **Blocky Voxel Trees (`world/environment/NeighborhoodTrees.gd`):** Replaced sphere MultiMesh with batched bark trunk + cube-cluster foliage MultiMeshes supporting wind sway and 4-season leaf atlas swaps.
- **Verification:** Verified headless tests (`tests/run_tests.gd` + `--quit-after 5`) and captured `ResidentialShowcase.tscn` Vulkan Forward+ screenshots at `08:00`, `18:00`, `23:00`, and in rain.

## Step 1 — Palette, Atlas, Shader & Render Settings (`ui-makeover`)
- **Palette Extraction (`tools/extract_palette.py`):** Extracted 24-color k-means palettes for all 27 images in `references/` plus a combined 24-color master palette (`assets/textures/palette.json`, `palette_preview.png`).
- **16x16 Pixel Atlas Pipeline (`tools/atlas/build_atlas.py`):** Generated 44 original 16x16 pixel-art tiles into `256x256` atlases (`atlas_albedo.png`, `atlas_normal.png` with wrap-seamless per-tile height normals, `atlas_orm.png`, `atlas_emission.png`, and `atlas_index.json`).
- **Shader-Pack Voxel Material (`assets/shaders/voxel_lit.gdshader`):** Replaced toon shading with Forward+ PBR (`diffuse_burley`, `specular_schlick_ggx`), NEAREST atlas sampling, per-face directional contrast (`1.0 / 0.82 / 0.68 / 0.50`), vertex AO, normal/ORM/emission maps, global `voxel_wetness` puddle roughness & darkening, `voxel_snow_cover`, `voxel_season_index`, and vertex `wind_sway`, while preserving all `NightLightController.gd` uniform names.
- **Sky & Forward+ Quality Presets (`assets/shaders/voxel_sky.gdshader`, `SkyLightingRig`, `QualityManager`):** Added square pixel sun/moon, drifting blocky clouds, night stars, ACES tonemapping, SDFGI, SSAO, SSIL, SSR, bloom, volumetric fog god rays, 4-split PSSM shadows, and Low/Medium/High/Ultra presets in `MinimalHUD`.
- **GreyboxGym Verification:** Migrated `world/test/GreyboxGym.tscn` to `voxel_lit.gdshader` and captured `GreyboxShowcase.tscn` at `08:00`, `12:00`, `18:00`, `23:00`, and in rain.
