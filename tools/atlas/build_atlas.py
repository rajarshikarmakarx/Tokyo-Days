#!/usr/bin/env python3
"""Procedurally generate original 16x16 pixel-art voxel atlases (albedo, normal, ORM, emission)."""

from __future__ import annotations

import json
from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "assets" / "textures"

TILE_SIZE = 16
GRID_TILES = 16  # 16x16 grid = 256x256 atlas
ATLAS_PX = TILE_SIZE * GRID_TILES

TileArray = np.ndarray  # shape (16, 16, 4) uint8 RGBA


def hex_rgba(hx: str, a: int = 255) -> tuple[int, int, int, int]:
    hx = hx.lstrip("#")
    return (int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16), a)


def make_tile(fill: tuple[int, int, int, int]) -> TileArray:
    arr = np.zeros((TILE_SIZE, TILE_SIZE, 4), dtype=np.uint8)
    arr[:, :] = fill
    return arr


def make_scalar(val: float) -> np.ndarray:
    return np.full((TILE_SIZE, TILE_SIZE), float(val), dtype=np.float32)


def hash_noise(seed: int, mod: int = 4) -> np.ndarray:
    rng = np.random.default_rng(seed)
    return rng.integers(0, mod, size=(TILE_SIZE, TILE_SIZE))


def draw_pixel_bitmap(
    tile: TileArray,
    rows: list[str],
    legend: dict[str, tuple[int, int, int, int]],
    ox: int = 0,
    oy: int = 0,
) -> None:
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in legend:
                yy, xx = oy + y, ox + x
                if 0 <= yy < TILE_SIZE and 0 <= xx < TILE_SIZE:
                    tile[yy, xx] = legend[ch]


def build_tiles() -> dict[str, dict[str, np.ndarray]]:
    tiles: dict[str, dict[str, np.ndarray]] = {}

    def register(
        name: str,
        albedo: TileArray,
        height: np.ndarray | None = None,
        ao: np.ndarray | None = None,
        rough: float | np.ndarray = 0.82,
        metal: float | np.ndarray = 0.0,
        emission: TileArray | None = None,
    ) -> None:
        h = height if height is not None else (
            0.299 * albedo[:, :, 0] + 0.587 * albedo[:, :, 1] + 0.114 * albedo[:, :, 2]
        ).astype(np.float32) / 255.0
        ao_arr = ao if ao is not None else make_scalar(1.0)
        rough_arr = make_scalar(rough) if isinstance(rough, (int, float)) else rough.astype(np.float32)
        metal_arr = make_scalar(metal) if isinstance(metal, (int, float)) else metal.astype(np.float32)
        em_arr = emission if emission is not None else make_tile((0, 0, 0, 255))
        tiles[name] = {
            "albedo": albedo,
            "height": h,
            "ao": ao_arr,
            "rough": rough_arr,
            "metal": metal_arr,
            "emission": em_arr,
        }

    # Palette anchors extracted from references/
    c_grass_1 = hex_rgba("#79ba6d")
    c_grass_2 = hex_rgba("#a3cd75")
    c_grass_3 = hex_rgba("#588752")
    c_dirt_1 = hex_rgba("#7c6555")
    c_dirt_2 = hex_rgba("#6a5344")
    c_dirt_3 = hex_rgba("#917764")

    # 1. grass_top
    n = hash_noise(101, 5)
    t = make_tile(c_grass_1)
    t[n == 0] = c_grass_2
    t[n == 1] = c_grass_3
    register("grass_top", t, rough=0.92)

    # 2. grass_side
    n = hash_noise(102, 5)
    t = make_tile(c_dirt_1)
    t[n == 0] = c_dirt_2
    t[n == 1] = c_dirt_3
    for x in range(TILE_SIZE):
        overhang = 3 + ((x * 7 + 3) % 3)
        t[:overhang, x] = c_grass_1 if x % 2 == 0 else c_grass_2
        t[overhang - 1, x] = c_grass_3
    register("grass_side", t, rough=0.92)

    # 3. dirt
    n = hash_noise(103, 5)
    t = make_tile(c_dirt_1)
    t[n == 0] = c_dirt_2
    t[n == 1] = c_dirt_3
    register("dirt", t, rough=0.94)

    # 4-7. asphalt & road markings
    c_asp_1 = hex_rgba("#2a3238")
    c_asp_2 = hex_rgba("#202b31")
    c_asp_3 = hex_rgba("#353e46")
    c_line_w = hex_rgba("#e6ecee")
    n = hash_noise(104, 6)
    base_asp = make_tile(c_asp_1)
    base_asp[n == 0] = c_asp_2
    base_asp[n == 1] = c_asp_3
    register("asphalt", base_asp.copy(), rough=0.80)

    t = base_asp.copy()
    t[2:14, 7:9] = c_line_w
    register("asphalt_center_line", t, rough=0.76)

    t = base_asp.copy()
    for y in range(1, 15, 4):
        t[y:y + 2, 2:14] = c_line_w
    register("asphalt_crosswalk", t, rough=0.76)

    t = base_asp.copy()
    t[:, 13:15] = c_line_w
    register("asphalt_edge_line", t, rough=0.76)

    t = base_asp.copy()
    t[7:9, 2:14] = c_line_w
    register("asphalt_center_ew", t, rough=0.76)

    t = base_asp.copy()
    t[13:15, :] = c_line_w
    register("asphalt_edge_ew", t, rough=0.76)

    # 8. concrete & 9. concrete_block_vent (Nobita house perimeter wall!)
    c_conc_1 = hex_rgba("#a4a7ac")
    c_conc_2 = hex_rgba("#b7c9ce")
    c_conc_dark = hex_rgba("#7a8e98")
    n = hash_noise(108, 6)
    t = make_tile(c_conc_1)
    t[n == 0] = c_conc_2
    t[n == 1] = c_conc_dark
    t[0, :] = c_conc_dark
    t[8, :] = c_conc_dark
    t[:8, 0] = c_conc_dark
    t[8:, 8] = c_conc_dark
    ao = make_scalar(1.0)
    ao[0, :] = 0.72
    ao[8, :] = 0.72
    register("concrete", t, ao=ao, rough=0.84)

    # Concrete block with diamond vent cutout
    t_vent = t.copy()
    ao_vent = ao.copy()
    h_vent = make_scalar(0.75)
    diamond = [
        "....DD....",
        "...DXXD...",
        "..DXXXXD..",
        "...DXXD...",
        "....DD....",
    ]
    draw_pixel_bitmap(t_vent, diamond, {"D": c_conc_dark, "X": hex_rgba("#3a464d")}, ox=3, oy=10)
    draw_pixel_bitmap(t_vent, diamond, {"D": c_conc_dark, "X": hex_rgba("#3a464d")}, ox=3, oy=2)
    for yy in (2, 10):
        for dy, row in enumerate(diamond):
            for dx, ch in enumerate(row):
                if ch == "X":
                    h_vent[yy + dy, 3 + dx] = 0.12
                    ao_vent[yy + dy, 3 + dx] = 0.55
    register("concrete_block_vent", t_vent, height=h_vent, ao=ao_vent, rough=0.84)

    # 10. roof_tile (terracotta) & 11. roof_tile_slate
    for rname, c_hi, c_mid, c_sh in [
        ("roof_tile", hex_rgba("#cc837e"), hex_rgba("#b87774"), hex_rgba("#874d4a")),
        ("roof_tile_slate", hex_rgba("#6c7aa6"), hex_rgba("#546783"), hex_rgba("#314364")),
    ]:
        t = make_tile(c_mid)
        h = make_scalar(0.6)
        ao = make_scalar(1.0)
        for y in range(TILE_SIZE):
            if y % 4 == 0:
                t[y, :] = c_sh
                h[y, :] = 0.25
                ao[y, :] = 0.72
            elif y % 4 == 1:
                t[y, :] = c_hi
                h[y, :] = 0.85
        for x in range(0, TILE_SIZE, 4):
            t[:, x] = c_sh
            h[:, x] = np.minimum(h[:, x], 0.35)
        register(rname, t, height=h, ao=ao, rough=0.45)

    # 12. wood_plank
    c_wd_1 = hex_rgba("#b98d4b")
    c_wd_2 = hex_rgba("#c79f88")
    c_wd_sh = hex_rgba("#7c5a32")
    t = make_tile(c_wd_1)
    h = make_scalar(0.65)
    ao = make_scalar(1.0)
    for y in range(TILE_SIZE):
        if y % 4 == 0:
            t[y, :] = c_wd_sh
            h[y, :] = 0.25
            ao[y, :] = 0.75
        elif y % 4 == 2 and y % 8 == 2:
            t[y, :] = c_wd_2
    t[2, 3] = c_wd_sh
    t[6, 11] = c_wd_sh
    t[10, 5] = c_wd_sh
    t[14, 13] = c_wd_sh
    register("wood_plank", t, height=h, ao=ao, rough=0.72)

    # 13. shoji_frosted & 14. glass
    t = make_tile(hex_rgba("#e8eadb"))
    for p in (0, 5, 10, 15):
        t[p, :] = c_wd_sh
        t[:, p] = c_wd_sh
    register("shoji_frosted", t, rough=0.55)

    t = make_tile(hex_rgba("#8fd2ee", 135))
    frame = hex_rgba("#7a8e98", 255)
    t[0, :] = frame
    t[-1, :] = frame
    t[:, 0] = frame
    t[:, -1] = frame
    for d in range(3, 7):
        t[d, 10 - d] = hex_rgba("#eef8fc", 210)
    register("glass", t, rough=0.12, metal=0.1)

    # 15. brick
    c_br_1 = hex_rgba("#a8584c")
    c_br_2 = hex_rgba("#8c443a")
    c_mor = hex_rgba("#b7c9ce")
    t = make_tile(c_br_1)
    h = make_scalar(0.75)
    ao = make_scalar(1.0)
    for y in range(TILE_SIZE):
        if y % 4 == 0:
            t[y, :] = c_mor
            h[y, :] = 0.25
            ao[y, :] = 0.72
        else:
            offset = 4 if (y // 4) % 2 == 1 else 0
            for x in range(TILE_SIZE):
                if (x + offset) % 8 == 0:
                    t[y, x] = c_mor
                    h[y, x] = 0.25
                    ao[y, x] = 0.72
                elif (x + y) % 5 == 0:
                    t[y, x] = c_br_2
    register("brick", t, height=h, ao=ao, rough=0.84)

    # 16-18. plaster walls (cream, mint, lavender)
    for pname, c1, c2 in [
        ("plaster_wall", hex_rgba("#d7c79e"), hex_rgba("#ccbb92")),
        ("plaster_mint", hex_rgba("#9bbfa6"), hex_rgba("#8ab096")),
        ("plaster_lavender", hex_rgba("#c8c6de"), hex_rgba("#b5b3cc")),
    ]:
        n = hash_noise(hash(pname) & 0xFFFF, 6)
        t = make_tile(c1)
        t[n == 0] = c2
        register(pname, t, rough=0.86)

    # 19. tatami & 20. wood_floor
    t = make_tile(hex_rgba("#a1a174"))
    for y in range(TILE_SIZE):
        if y % 2 == 0:
            t[y, :] = hex_rgba("#b2b284")
    t[0, :] = hex_rgba("#314364")
    t[-1, :] = hex_rgba("#314364")
    register("tatami", t, rough=0.88)

    t = make_tile(hex_rgba("#c79f88"))
    for x in range(0, TILE_SIZE, 4):
        t[:, x] = hex_rgba("#9e7862")
    register("wood_floor", t, rough=0.45)

    # 21. metal & 22. rust
    t = make_tile(hex_rgba("#8b9ca6"))
    t[0, :] = hex_rgba("#a4a7ac")
    t[:, 0] = hex_rgba("#a4a7ac")
    t[15, :] = hex_rgba("#546783")
    t[:, 15] = hex_rgba("#546783")
    t[2, 2] = hex_rgba("#546783")
    t[2, 13] = hex_rgba("#546783")
    t[13, 2] = hex_rgba("#546783")
    t[13, 13] = hex_rgba("#546783")
    register("metal", t, rough=0.28, metal=0.88)

    n = hash_noise(122, 4)
    t = make_tile(hex_rgba("#8d4e38"))
    t[n == 0] = hex_rgba("#6e3c2a")
    t[n == 1] = hex_rgba("#a86544")
    register("rust", t, rough=0.68, metal=0.65)

    # 23. water
    t = make_tile(hex_rgba("#45a6d7", 210))
    for y in range(0, TILE_SIZE, 4):
        for x in range(TILE_SIZE):
            if (x + y) % 6 < 3:
                t[y, x] = hex_rgba("#7bc2e8", 220)
    register("water", t, rough=0.08, metal=0.05)

    # 24-28. leaves (spring, summer, autumn, bare, snow) & 29. bark
    leaf_specs = [
        ("leaves_spring", hex_rgba("#f5a7c0"), hex_rgba("#fbd1df"), hex_rgba("#d97c9c")),
        ("leaves_summer", hex_rgba("#588752"), hex_rgba("#79ba6d"), hex_rgba("#4a5243")),
        ("leaves_autumn", hex_rgba("#d46b28"), hex_rgba("#e8963a"), hex_rgba("#9e441c")),
        ("leaves_snow", hex_rgba("#b7c9ce"), hex_rgba("#eef5f8"), hex_rgba("#7a8e98")),
    ]
    for lname, c1, c2, c3 in leaf_specs:
        n = hash_noise(hash(lname) & 0xFFFF, 6)
        t = make_tile(c1)
        t[n == 0] = c2
        t[n == 1] = c3
        t[n == 2] = hex_rgba("#000000", 0)
        register(lname, t, rough=0.88)

    t_bare = make_tile((0, 0, 0, 0))
    for i in range(TILE_SIZE):
        t_bare[i, 7] = hex_rgba("#5e493b")
        if i % 3 == 0:
            t_bare[i, (i * 3) % 14 + 1] = hex_rgba("#7c6555")
    register("leaves_bare", t_bare, rough=0.90)

    t_bark = make_tile(hex_rgba("#5e493b"))
    for x in range(0, TILE_SIZE, 3):
        t_bark[:, x] = hex_rgba("#4a382c")
    for y in range(2, TILE_SIZE, 5):
        t_bark[y, 1::4] = hex_rgba("#7c6555")
    register("bark", t_bark, rough=0.90)

    # 30. snow & 31. sand_baseball
    n = hash_noise(130, 6)
    t = make_tile(hex_rgba("#eef5f8"))
    t[n == 0] = hex_rgba("#d3e2e6")
    t[n == 1] = hex_rgba("#ffffff")
    register("snow", t, rough=0.85)

    n = hash_noise(131, 6)
    t = make_tile(hex_rgba("#d7c79e"))
    t[n == 0] = hex_rgba("#c79f88")
    t[n == 1] = hex_rgba("#b98d4b")
    register("sand_baseball", t, rough=0.92)

    # 32-34. lamp_glow, window_glow, window_dark
    t = make_tile(hex_rgba("#fff0b0"))
    t[0, :] = hex_rgba("#546783")
    t[-1, :] = hex_rgba("#546783")
    em = make_tile(hex_rgba("#ffdf88"))
    em[0, :] = (0, 0, 0, 255)
    em[-1, :] = (0, 0, 0, 255)
    register("lamp_glow", t, rough=0.3, emission=em)

    t_wg = make_tile(hex_rgba("#ffd884"))
    em_wg = make_tile(hex_rgba("#ffcb66"))
    frame_w = hex_rgba("#4a5243")
    for p in (0, 7, 8, 15):
        t_wg[p, :] = frame_w
        t_wg[:, p] = frame_w
        em_wg[p, :] = (0, 0, 0, 255)
        em_wg[:, p] = (0, 0, 0, 255)
    register("window_glow", t_wg, rough=0.25, emission=em_wg)

    t_wd = make_tile(hex_rgba("#243446"))
    for p in (0, 7, 8, 15):
        t_wd[p, :] = frame_w
        t_wd[:, p] = frame_w
    register("window_dark", t_wd, rough=0.22)

    # 35. shop_awning (Goda Shouten pink/green stripes!)
    t = make_tile(hex_rgba("#d86080"))
    for x in range(TILE_SIZE):
        if (x // 4) % 2 == 1:
            t[:, x] = hex_rgba("#62a86b")
    t[14:16, :] = hex_rgba("#b04864")
    register("shop_awning", t, rough=0.80)

    # 36. vending_red & 37. vending_display
    t = make_tile(hex_rgba("#d63632"))
    t[:, 0] = hex_rgba("#9c2220")
    t[:, -1] = hex_rgba("#9c2220")
    t[11:14, 3:13] = hex_rgba("#202b31")
    register("vending_red", t, rough=0.35, metal=0.25)

    t_vd = make_tile(hex_rgba("#e4f2fc"))
    em_vd = make_tile(hex_rgba("#c8e4fa"))
    t_vd[0, :] = hex_rgba("#d63632")
    t_vd[-1, :] = hex_rgba("#d63632")
    em_vd[0, :] = (0, 0, 0, 255)
    em_vd[-1, :] = (0, 0, 0, 255)
    can_cols = [hex_rgba("#3888d4"), hex_rgba("#58b864"), hex_rgba("#e49830"), hex_rgba("#d63632")]
    for row_y in (3, 9):
        t_vd[row_y + 3, 1:15] = hex_rgba("#546783")
        for idx, cx in enumerate((2, 5, 9, 12)):
            t_vd[row_y:row_y + 3, cx:cx + 2] = can_cols[(idx + row_y) % 4]
    register("vending_display", t_vd, rough=0.2, emission=em_vd)

    # 38-40. Pixel-art kanji / shop signs
    t_goda = make_tile(hex_rgba("#d7c79e"))
    t_goda[0, :] = hex_rgba("#5e493b")
    t_goda[-1, :] = hex_rgba("#5e493b")
    goda_bm = [
        "KKK.KKK.KKK.KKK",
        "K.K.K.K..K..K.K",
        "KKK.K.K.KKK.KKK",
        "K.K.KKK..K..K.K",
        "K.K.K.K.KKK.KKK",
    ]
    draw_pixel_bitmap(t_goda, goda_bm, {"K": hex_rgba("#202b31")}, ox=1, oy=5)
    register("kanji_goda", t_goda, rough=0.78)

    t_soba = make_tile(hex_rgba("#b98d4b"))
    soba_bm = [
        "KKK..K..KK..KK.",
        "..K.K.K.K.K.K.K",
        ".K..KKK.KK..KKK",
        "K...K.K.K.K.K.K",
        "KKK.K.K.KK..K.K",
    ]
    draw_pixel_bitmap(t_soba, soba_bm, {"K": hex_rgba("#202b31")}, ox=1, oy=5)
    register("kanji_soba", t_soba, rough=0.78)

    t_kon = make_tile(hex_rgba("#eef5f8"))
    t_kon[0:4, :] = hex_rgba("#1e78c8")
    t_kon[12:16, :] = hex_rgba("#e87828")
    em_kon = make_tile(hex_rgba("#557088"))
    em_kon[0:4, :] = hex_rgba("#1864a8")
    em_kon[12:16, :] = hex_rgba("#b85a1a")
    register("kanji_konbini", t_kon, rough=0.35, emission=em_kon)

    # 41. concrete_pipe & 42. sky_cloud
    t_pipe = make_tile(hex_rgba("#9aa0a6"))
    t_pipe[0:3, :] = hex_rgba("#b7c9ce")
    t_pipe[13:16, :] = hex_rgba("#6a737b")
    t_pipe[:, 0] = hex_rgba("#6a737b")
    register("concrete_pipe", t_pipe, rough=0.82)

    t_cloud = make_tile(hex_rgba("#f5f9fc"))
    register("sky_cloud", t_cloud, rough=0.95)

    # 43-44. Crossed-quad grass_tuft & flower_tuft (alpha cutout)
    t_tuft = make_tile((0, 0, 0, 0))
    tuft_bm = [
        "..G......G......",
        "...G....G...G...",
        ".G.G...G...G....",
        "..GG..GG..GG....",
        "...GGGGGGGG...G.",
        "..GGGGGGGGGG.G..",
        "...GGGGGGGGGG...",
        "..GGGGGGGGGGG...",
    ]
    draw_pixel_bitmap(t_tuft, tuft_bm, {"G": c_grass_1}, ox=0, oy=8)
    register("grass_tuft", t_tuft, rough=0.9)

    t_flower = t_tuft.copy()
    t_flower[7:9, 2:4] = hex_rgba("#fbd1df")
    t_flower[8:10, 9:11] = hex_rgba("#fff0a8")
    t_flower[7, 13] = hex_rgba("#ffffff")
    register("flower_tuft", t_flower, rough=0.9)

    return tiles


def tile_height_to_normal(tile_h: np.ndarray, strength: float = 2.4) -> np.ndarray:
    padded = np.pad(tile_h, ((1, 1), (1, 1)), mode="wrap")
    dx = (padded[1:-1, 2:] - padded[1:-1, :-2]) * strength
    dy = (padded[2:, 1:-1] - padded[:-2, 1:-1]) * strength
    nx = -dx
    ny = -dy
    nz = np.ones_like(nx)
    length = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx /= length
    ny /= length
    nz /= length
    out = np.zeros((TILE_SIZE, TILE_SIZE, 3), dtype=np.uint8)
    out[:, :, 0] = np.clip((nx * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 1] = np.clip((ny * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    out[:, :, 2] = np.clip((nz * 0.5 + 0.5) * 255.0, 0, 255).astype(np.uint8)
    return out


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    tiles = build_tiles()

    albedo_atlas = np.zeros((ATLAS_PX, ATLAS_PX, 4), dtype=np.uint8)
    normal_atlas = np.zeros((ATLAS_PX, ATLAS_PX, 3), dtype=np.uint8)
    orm_atlas = np.zeros((ATLAS_PX, ATLAS_PX, 3), dtype=np.uint8)
    emission_atlas = np.zeros((ATLAS_PX, ATLAS_PX, 3), dtype=np.uint8)

    index_map: dict[str, dict[str, object]] = {}

    for idx, (name, data) in enumerate(tiles.items()):
        col = idx % GRID_TILES
        row = idx // GRID_TILES
        x0, y0 = col * TILE_SIZE, row * TILE_SIZE
        x1, y1 = x0 + TILE_SIZE, y0 + TILE_SIZE

        albedo_atlas[y0:y1, x0:x1] = data["albedo"]
        normal_atlas[y0:y1, x0:x1] = tile_height_to_normal(data["height"])
        orm_atlas[y0:y1, x0:x1, 0] = np.clip(data["ao"] * 255.0, 0, 255).astype(np.uint8)
        orm_atlas[y0:y1, x0:x1, 1] = np.clip(data["rough"] * 255.0, 0, 255).astype(np.uint8)
        orm_atlas[y0:y1, x0:x1, 2] = np.clip(data["metal"] * 255.0, 0, 255).astype(np.uint8)
        emission_atlas[y0:y1, x0:x1] = data["emission"][:, :, :3]

        index_map[name] = {
            "index": idx,
            "col": col,
            "row": row,
            "uv_offset": [col / GRID_TILES, row / GRID_TILES],
            "uv_size": [1.0 / GRID_TILES, 1.0 / GRID_TILES],
        }

    Image.fromarray(albedo_atlas, mode="RGBA").save(OUT_DIR / "atlas_albedo.png")
    Image.fromarray(normal_atlas, mode="RGB").save(OUT_DIR / "atlas_normal.png")
    Image.fromarray(orm_atlas, mode="RGB").save(OUT_DIR / "atlas_orm.png")
    Image.fromarray(emission_atlas, mode="RGB").save(OUT_DIR / "atlas_emission.png")

    atlas_meta = {
        "tile_size_px": TILE_SIZE,
        "grid_tiles": GRID_TILES,
        "atlas_size_px": ATLAS_PX,
        "tiles": index_map,
    }
    (OUT_DIR / "atlas_index.json").write_text(json.dumps(atlas_meta, indent=2), encoding="utf-8")
    print(f"Built {len(tiles)} 16x16 tiles into {OUT_DIR} (256x256 atlases)")


if __name__ == "__main__":
    main()
