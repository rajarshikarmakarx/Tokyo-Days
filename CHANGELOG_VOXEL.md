# Voxel Makeover Changelog

## Step 1 — Palette, Atlas, Shader & Render Settings (`ui-makeover`)
- **Palette Extraction (`tools/extract_palette.py`):** Extracted 24-color k-means palettes for all 27 images in `references/` plus a combined 24-color master palette (`assets/textures/palette.json`, `palette_preview.png`).
- **16x16 Pixel Atlas Pipeline (`tools/atlas/build_atlas.py`):** Generated 44 original 16x16 pixel-art tiles into `256x256` atlases (`atlas_albedo.png`, `atlas_normal.png` with wrap-seamless per-tile height normals, `atlas_orm.png`, `atlas_emission.png`, and `atlas_index.json`).
- **Shader-Pack Voxel Material (`assets/shaders/voxel_lit.gdshader`):** Replaced toon shading with Forward+ PBR (`diffuse_burley`, `specular_schlick_ggx`), NEAREST atlas sampling, per-face directional contrast (`1.0 / 0.82 / 0.68 / 0.50`), vertex AO, normal/ORM/emission maps, global `voxel_wetness` puddle roughness & darkening, `voxel_snow_cover`, `voxel_season_index`, and vertex `wind_sway`, while preserving all `NightLightController.gd` uniform names.
- **Sky & Forward+ Quality Presets (`assets/shaders/voxel_sky.gdshader`, `SkyLightingRig`, `QualityManager`):** Added square pixel sun/moon, drifting blocky clouds, night stars, ACES tonemapping, SDFGI, SSAO, SSIL, SSR, bloom, volumetric fog god rays, 4-split PSSM shadows, and Low/Medium/High/Ultra presets in `MinimalHUD`.
- **GreyboxGym Verification:** Migrated `world/test/GreyboxGym.tscn` to `voxel_lit.gdshader` and captured `GreyboxShowcase.tscn` at `08:00`, `12:00`, `18:00`, `23:00`, and in rain.
