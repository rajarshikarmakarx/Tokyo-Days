#!/usr/bin/env python3
"""Extract a 24-color k-means palette from each image in references/ and summarize the shared palette."""

from __future__ import annotations

import json
from pathlib import Path
import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent
REF_DIR = REPO_ROOT / "references"
OUT_JSON = REPO_ROOT / "assets" / "textures" / "palette.json"
OUT_SWATCH = REPO_ROOT / "assets" / "textures" / "palette_preview.png"


def kmeans_palette(pixels: np.ndarray, k: int = 24, iters: int = 18, seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    if len(pixels) > 6000:
        idx = rng.choice(len(pixels), size=6000, replace=False)
        sample = pixels[idx].astype(np.float32)
    else:
        sample = pixels.astype(np.float32)

    init_idx = rng.choice(len(sample), size=min(k, len(sample)), replace=False)
    centers = sample[init_idx].copy()

    for _ in range(iters):
        dists = np.sum((sample[:, None, :] - centers[None, :, :]) ** 2, axis=2)
        labels = np.argmin(dists, axis=1)
        new_centers = centers.copy()
        for c in range(len(centers)):
            mask = labels == c
            if np.any(mask):
                new_centers[c] = sample[mask].mean(axis=0)
        if np.allclose(new_centers, centers, atol=0.5):
            centers = new_centers
            break
        centers = new_centers

    # Sort by luminance for readable swatches
    lum = 0.299 * centers[:, 0] + 0.587 * centers[:, 1] + 0.114 * centers[:, 2]
    order = np.argsort(lum)
    return np.clip(np.round(centers[order]), 0, 255).astype(np.uint8)


def rgb_to_hex(rgb: np.ndarray) -> str:
    return f"#{int(rgb[0]):02x}{int(rgb[1]):02x}{int(rgb[2]):02x}"


def main() -> None:
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    image_files = sorted(
        p for p in REF_DIR.iterdir()
        if p.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}
    )
    if not image_files:
        raise RuntimeError(f"No reference images found in {REF_DIR}")

    per_image: dict[str, list[str]] = {}
    all_samples: list[np.ndarray] = []

    for img_path in image_files:
        with Image.open(img_path) as im:
            rgb = im.convert("RGB")
            rgb.thumbnail((160, 160))
            arr = np.asarray(rgb).reshape(-1, 3)
        centers = kmeans_palette(arr, k=24)
        per_image[img_path.name] = [rgb_to_hex(c) for c in centers]
        all_samples.append(centers.astype(np.float32))

    master_centers = kmeans_palette(np.vstack(all_samples), k=24, iters=24, seed=7)
    master_hex = [rgb_to_hex(c) for c in master_centers]

    payload = {
        "master_palette_24": master_hex,
        "per_image_palettes": per_image,
    }
    OUT_JSON.write_text(json.dumps(payload, indent=2), encoding="utf-8")

    # Render swatch sheet: top row = master 24, subsequent rows = each reference image
    tile = 20
    rows = 1 + len(image_files)
    cols = 24
    sheet = Image.new("RGB", (cols * tile, rows * tile), (16, 16, 20))

    def draw_row(row_idx: int, hex_list: list[str]) -> None:
        for col_idx, hx in enumerate(hex_list[:cols]):
            r = int(hx[1:3], 16)
            g = int(hx[3:5], 16)
            b = int(hx[5:7], 16)
            block = Image.new("RGB", (tile - 1, tile - 1), (r, g, b))
            sheet.paste(block, (col_idx * tile, row_idx * tile))

    draw_row(0, master_hex)
    for idx, img_path in enumerate(image_files, start=1):
        draw_row(idx, per_image[img_path.name])

    sheet.save(OUT_SWATCH)
    print(f"Extracted palettes for {len(image_files)} reference images -> {OUT_JSON}")
    print("Master 24-color palette:", " ".join(master_hex))


if __name__ == "__main__":
    main()
