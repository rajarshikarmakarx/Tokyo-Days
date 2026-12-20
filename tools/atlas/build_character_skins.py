#!/usr/bin/env python3
"""Generate original 64x64 Minecraft-style pixel-art character skins for Nobita, Shizuka, Suneo, and Gian."""

from __future__ import annotations

from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
OUT_DIR = REPO_ROOT / "assets" / "textures" / "skins"


def rgba(hx: str, a: int = 255) -> tuple[int, int, int, int]:
    hx = hx.lstrip("#")
    return (int(hx[0:2], 16), int(hx[2:4], 16), int(hx[4:6], 16), a)


def fill_box(
    img: np.ndarray,
    uv_x: int,
    uv_y: int,
    w: int,
    h: int,
    d: int,
    base: tuple[int, int, int, int],
    top: tuple[int, int, int, int] | None = None,
    back: tuple[int, int, int, int] | None = None,
) -> None:
    # Standard 64x64 box net: top(uv_x+d, uv_y, w, d), front(uv_x+d, uv_y+d, w, h), etc.
    t_col = top if top is not None else base
    b_col = back if back is not None else base
    img[uv_y : uv_y + d, uv_x + d : uv_x + d + w] = t_col
    img[uv_y : uv_y + d, uv_x + d + w : uv_x + d + 2 * w] = base
    # Sides & front/back
    img[uv_y + d : uv_y + d + h, uv_x : uv_x + d] = base
    img[uv_y + d : uv_y + d + h, uv_x + d : uv_x + d + w] = base
    img[uv_y + d : uv_y + d + h, uv_x + d + w : uv_x + d + 2 * w] = b_col
    img[uv_y + d : uv_y + d + h, uv_x + d + w + d : uv_x + d + 2 * w + d] = b_col


def make_nobita() -> np.ndarray:
    img = np.zeros((64, 64, 4), dtype=np.uint8)
    skin = rgba("#f4cfba")
    hair = rgba("#18191e")
    shirt = rgba("#f5d33d")
    collar = rgba("#f5f7fa")
    shorts = rgba("#263354")
    shoe = rgba("#4272be")
    eye = rgba("#18191e")
    white = rgba("#ffffff")
    mouth = rgba("#b85856")
    glasses = rgba("#282c34")

    # Head base (8x8x8)
    fill_box(img, 0, 0, 8, 8, 8, skin, top=hair, back=hair)
    # Bowl-cut bangs on front (x=8..16, y=8..16) + sides
    img[8:10, 8:16] = hair
    img[8:11, 0:8] = hair
    img[8:11, 16:24] = hair
    # Big round anime-inspired eyes + smile on front face (8..16, 8..16)
    img[11:13, 9:11] = white
    img[11:13, 13:15] = white
    img[12, 10] = eye
    img[12, 13] = eye
    img[14, 11:13] = mouth

    # Head outer layer (32, 0): round pixel glasses frame!
    img[10:14, 40:43] = glasses
    img[10:14, 45:48] = glasses
    img[11:13, 41] = rgba("#ffffff", 40)
    img[11:13, 46] = rgba("#ffffff", 40)
    img[11, 43:45] = glasses

    # Torso (8x12x4 at 16, 16): yellow shirt + white collar + navy shorts bottom
    fill_box(img, 16, 16, 8, 12, 4, shirt)
    img[20:22, 22:26] = collar
    img[20:23, 23:25] = collar
    img[29:32, 16:40] = shorts

    # Arm (4x12x4 at 40, 16): yellow sleeve + skin hand
    fill_box(img, 40, 16, 4, 12, 4, shirt)
    img[27:32, 40:56] = skin

    # Leg (4x12x4 at 0, 16): shorts top + skin + white socks + blue shoes
    fill_box(img, 0, 16, 4, 12, 4, skin)
    img[20:23, 0:16] = shorts
    img[28:30, 0:16] = collar
    img[30:32, 0:16] = shoe
    return img


def make_shizuka() -> np.ndarray:
    img = np.zeros((64, 64, 4), dtype=np.uint8)
    skin = rgba("#f7d5c2")
    hair = rgba("#18191e")
    blouse = rgba("#f8f6fa")
    pink = rgba("#ec7a9e")
    socks = rgba("#f5f7fa")
    eye = rgba("#18191e")
    blush = rgba("#ee8e9e")

    fill_box(img, 0, 0, 8, 8, 8, skin, top=hair, back=hair)
    img[8:10, 8:16] = hair
    img[9, 9] = skin
    img[8:12, 0:8] = hair
    img[8:12, 16:24] = hair
    img[11:13, 9:11] = eye
    img[11:13, 13:15] = eye
    img[13, 9] = blush
    img[13, 14] = blush
    img[14, 11:13] = rgba("#c45c68")

    # Torso: white blouse + pink ribbon + pink skirt bottom
    fill_box(img, 16, 16, 8, 12, 4, blouse)
    img[20, 22:26] = pink
    img[21, 23:25] = pink
    img[27:32, 16:40] = pink

    # Arm: short puff sleeve + skin
    fill_box(img, 40, 16, 4, 12, 4, skin)
    img[20:23, 40:56] = blouse
    img[22, 40:56] = pink

    # Leg: skin + white socks + pink shoes
    fill_box(img, 0, 16, 4, 12, 4, skin)
    img[25:30, 0:16] = socks
    img[30:32, 0:16] = pink
    return img


def make_suneo() -> np.ndarray:
    img = np.zeros((64, 64, 4), dtype=np.uint8)
    skin = rgba("#f4cfba")
    hair = rgba("#18191e")
    shirt = rgba("#52c761")
    collar = rgba("#f5f7fa")
    shorts = rgba("#6b4f38")
    shoe = rgba("#3d8f5c")
    eye = rgba("#18191e")
    white = rgba("#ffffff")

    fill_box(img, 0, 0, 8, 8, 8, skin, top=hair, back=hair)
    img[8:10, 8:16] = hair
    img[11:13, 9:11] = white
    img[11:13, 13:15] = white
    img[12, 10] = eye
    img[12, 13] = eye
    img[14, 11:14] = rgba("#b8645c")

    # Torso: green shirt + white collar + brown shorts
    fill_box(img, 16, 16, 8, 12, 4, shirt)
    img[20:22, 22:26] = collar
    img[29:32, 16:40] = shorts

    # Arm: green sleeve + skin
    fill_box(img, 40, 16, 4, 12, 4, shirt)
    img[27:32, 40:56] = skin

    # Leg: shorts + skin + socks + green shoes
    fill_box(img, 0, 16, 4, 12, 4, skin)
    img[20:23, 0:16] = shorts
    img[28:30, 0:16] = collar
    img[30:32, 0:16] = shoe
    return img


def make_gian() -> np.ndarray:
    img = np.zeros((64, 64, 4), dtype=np.uint8)
    skin = rgba("#dea07a")
    hair = rgba("#18191e")
    shirt = rgba("#f27f29")
    stripe = rgba("#f2d9ad")
    shorts = rgba("#383b45")
    shoe = rgba("#6b4029")
    eye = rgba("#18191e")

    fill_box(img, 0, 0, 8, 8, 8, skin, top=hair, back=hair)
    # Jagged bangs
    img[8:10, 8:16] = hair
    img[9, 9] = skin
    img[9, 11] = skin
    img[9, 13] = skin
    img[10, 9:11] = hair
    img[10, 13:15] = hair
    img[11:13, 10] = eye
    img[11:13, 13] = eye
    img[14, 10:14] = rgba("#ffffff")

    # Torso: orange t-shirt + tan chest stripe + dark shorts
    fill_box(img, 16, 16, 8, 12, 4, shirt)
    img[24:27, 16:40] = stripe
    img[29:32, 16:40] = shorts

    # Arm: orange sleeve + skin
    fill_box(img, 40, 16, 4, 12, 4, shirt)
    img[25:32, 40:56] = skin

    # Leg: dark shorts + skin + brown shoes
    fill_box(img, 0, 16, 4, 12, 4, skin)
    img[20:23, 0:16] = shorts
    img[30:32, 0:16] = shoe
    return img


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "nobita_skin.png": make_nobita,
        "shizuka_skin.png": make_shizuka,
        "suneo_skin.png": make_suneo,
        "gian_skin.png": make_gian,
    }
    for fname, fn in builders.items():
        arr = fn()
        Image.fromarray(arr, mode="RGBA").save(OUT_DIR / fname)
        print(f"Generated {OUT_DIR / fname}")


if __name__ == "__main__":
    main()
