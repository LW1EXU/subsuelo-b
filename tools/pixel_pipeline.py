#!/usr/bin/env python3
"""
pixel_pipeline.py — Strict Endesga 32 Pixel-Art Processing Pipeline (MIT)
Proyecto Archivo (Godot 4.8, 480x270 logical base, 32x32 grid, binary alpha).

Converts raw high-res artwork, external sheets, or concept renders (assets/raw/)
into crisp, mixel-free, binary-alpha, Endesga 32-quantized PNGs (assets/sprites/).
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path
from typing import Iterable, List, Optional, Sequence, Tuple

import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_PALETTE_JSON = REPO_ROOT / "docs" / "palette.json"
DEFAULT_ART_STYLE_MD = REPO_ROOT / "docs" / "art_style.md"

SUPPORTED_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".bmp", ".tga"}

# Canonical 4x4 ordered Bayer dithering matrix centered around 0 in [-0.46875, +0.46875]
BAYER_4X4 = (
    np.array(
        [
            [0, 8, 2, 10],
            [12, 4, 14, 6],
            [3, 11, 1, 9],
            [15, 7, 13, 5],
        ],
        dtype=np.float32,
    )
    / 16.0
    - 0.5
    + (1.0 / 32.0)
)


def hex_to_rgb(hex_code: str) -> Tuple[int, int, int]:
    cleaned = hex_code.strip().lstrip("#")
    if len(cleaned) != 6:
        raise ValueError(f"Invalid HEX color: {hex_code!r}")
    return (
        int(cleaned[0:2], 16),
        int(cleaned[2:4], 16),
        int(cleaned[4:6], 16),
    )


def parse_palette_from_markdown(md_path: Path) -> List[Tuple[int, int, int]]:
    """Fallback loader: extracts unique Endesga 32 HEX colors from docs/art_style.md."""
    text = md_path.read_text(encoding="utf-8")
    # Match table rows like "| `#181425` |" to avoid picking up forbidden #000000 notes
    table_matches = re.findall(r"^\|\s*`(#[0-9a-fA-F]{6})`\s*\|", text, flags=re.MULTILINE)
    hex_codes = table_matches if table_matches else re.findall(r"#[0-9a-fA-F]{6}", text)

    seen = set()
    palette: List[Tuple[int, int, int]] = []
    for h in hex_codes:
        hl = h.lower()
        if hl == "#000000" or hl in seen:
            continue
        seen.add(hl)
        palette.append(hex_to_rgb(hl))

    if not palette:
        raise RuntimeError(f"No palette colors found in {md_path}")
    return palette


def load_palette(palette_path: Optional[Path] = None) -> Tuple[np.ndarray, str]:
    """
    Loads the fixed Endesga 32 palette as an (N, 3) uint8 numpy array.
    Prefers docs/palette.json; falls back automatically to docs/art_style.md.
    """
    if palette_path is not None:
        p = palette_path
        if not p.exists():
            raise FileNotFoundError(f"Palette file not found: {p}")
        if p.suffix.lower() == ".json":
            data = json.loads(p.read_text(encoding="utf-8"))
            colors = [hex_to_rgb(c["hex"]) for c in data["colors"]]
            return np.array(colors, dtype=np.uint8), str(p)
        colors = parse_palette_from_markdown(p)
        return np.array(colors, dtype=np.uint8), str(p)

    if DEFAULT_PALETTE_JSON.exists():
        data = json.loads(DEFAULT_PALETTE_JSON.read_text(encoding="utf-8"))
        colors = [hex_to_rgb(c["hex"]) for c in data["colors"]]
        return np.array(colors, dtype=np.uint8), str(DEFAULT_PALETTE_JSON)

    if DEFAULT_ART_STYLE_MD.exists():
        colors = parse_palette_from_markdown(DEFAULT_ART_STYLE_MD)
        return np.array(colors, dtype=np.uint8), f"{DEFAULT_ART_STYLE_MD} (fallback)"

    raise FileNotFoundError(
        f"Neither {DEFAULT_PALETTE_JSON} nor {DEFAULT_ART_STYLE_MD} was found."
    )


def srgb_to_lab(rgb_u8: np.ndarray) -> np.ndarray:
    """
    Vectorized sRGB [0..255] -> CIE L*a*b* (D65 illuminant) conversion.
    Accepts shape (..., 3) float or uint8 and returns float32 (..., 3).
    """
    srgb = np.clip(rgb_u8.astype(np.float32) / 255.0, 0.0, 1.0)
    linear = np.where(
        srgb <= 0.04045,
        srgb / 12.92,
        np.power((srgb + 0.055) / 1.055, 2.4),
    )

    # sRGB to CIE XYZ (D65)
    r, g, b = linear[..., 0], linear[..., 1], linear[..., 2]
    x = r * 0.4124564 + g * 0.3575761 + b * 0.1804375
    y = r * 0.2126729 + g * 0.7151522 + b * 0.0721750
    z = r * 0.0193339 + g * 0.1191920 + b * 0.9503041

    # Normalize by D65 reference white
    xn = x / 0.95047
    yn = y / 1.00000
    zn = z / 1.08883

    eps = 216.0 / 24389.0  # (6/29)^3
    kappa = 24389.0 / 27.0  # (29/3)^3

    def _f(t: np.ndarray) -> np.ndarray:
        return np.where(t > eps, np.cbrt(np.maximum(t, 0.0)), (kappa * t + 16.0) / 116.0)

    fx, fy, fz = _f(xn), _f(yn), _f(zn)
    L = 116.0 * fy - 16.0
    a = 500.0 * (fx - fy)
    b_ch = 200.0 * (fy - fz)
    return np.stack([L, a, b_ch], axis=-1).astype(np.float32)


def trim_transparent(rgba: np.ndarray, alpha_threshold: int) -> np.ndarray:
    """Trims outer rows/columns whose alpha is below alpha_threshold."""
    mask = rgba[..., 3] >= alpha_threshold
    if not np.any(mask):
        return rgba
    ys = np.where(np.any(mask, axis=1))[0]
    xs = np.where(np.any(mask, axis=0))[0]
    return rgba[ys[0] : ys[-1] + 1, xs[0] : xs[-1] + 1]


def resize_pixel_clean(
    img: Image.Image,
    target_w: Optional[int],
    target_h: Optional[int],
    resample_mode: str = "box",
) -> Image.Image:
    """
    Resizes an RGBA image cleanly for pixel art:
    - Preserves aspect ratio if only one of width/height is supplied.
    - Uses premultiplied-alpha BOX area averaging when downscaling with 'box'
      so transparent background colors NEVER bleed halos onto sprite edges.
    - Uses NEAREST when upscaling or when resample_mode == 'nearest'.
    """
    src_w, src_h = img.size
    if target_w is None and target_h is None:
        return img

    if target_w is not None and target_h is None:
        out_w = max(1, int(target_w))
        out_h = max(1, int(round(src_h * (out_w / float(src_w)))))
    elif target_h is not None and target_w is None:
        out_h = max(1, int(target_h))
        out_w = max(1, int(round(src_w * (out_h / float(src_h)))))
    else:
        out_w = max(1, int(target_w))  # type: ignore[arg-type]
        out_h = max(1, int(target_h))  # type: ignore[arg-type]

    if (out_w, out_h) == (src_w, src_h):
        return img

    is_downscale = out_w < src_w or out_h < src_h
    if resample_mode == "nearest" or not is_downscale:
        return img.resize((out_w, out_h), resample=Image.Resampling.NEAREST)

    # Premultiplied-alpha BOX resize eliminates black/white edge fringing
    arr = np.asarray(img.convert("RGBA"), dtype=np.float32)
    alpha = arr[..., 3:4] / 255.0
    premul_rgb = arr[..., :3] * alpha

    # Resize each channel with BOX filter via float32 Pillow images
    ch_out = []
    for c in range(3):
        ch_img = Image.fromarray(premul_rgb[..., c], mode="F")
        ch_res = ch_img.resize((out_w, out_h), resample=Image.Resampling.BOX)
        ch_out.append(np.asarray(ch_res, dtype=np.float32))

    alpha_img = Image.fromarray(arr[..., 3], mode="F")
    alpha_res = np.asarray(
        alpha_img.resize((out_w, out_h), resample=Image.Resampling.BOX),
        dtype=np.float32,
    )

    rgb_res = np.stack(ch_out, axis=-1)
    safe_alpha = np.where(alpha_res > 1e-4, alpha_res / 255.0, 1.0)[..., None]
    unpremul_rgb = np.where(alpha_res[..., None] > 1e-4, rgb_res / safe_alpha, 0.0)

    out_rgba = np.zeros((out_h, out_w, 4), dtype=np.uint8)
    out_rgba[..., :3] = np.clip(np.round(unpremul_rgb), 0, 255).astype(np.uint8)
    out_rgba[..., 3] = np.clip(np.round(alpha_res), 0, 255).astype(np.uint8)
    return Image.fromarray(out_rgba, mode="RGBA")


def quantize_to_palette(
    rgba: np.ndarray,
    palette_rgb: np.ndarray,
    space: str = "lab",
    dither: str = "none",
    dither_strength: float = 28.0,
    alpha_threshold: int = 128,
) -> np.ndarray:
    """
    Enforces strict binary alpha (0 or 255) and maps every opaque pixel
    to the closest color in palette_rgb using CIE-LAB or RGB distance,
    with optional 4x4 ordered Bayer dithering.
    """
    h, w, _ = rgba.shape
    out = np.zeros((h, w, 4), dtype=np.uint8)

    opaque_mask = rgba[..., 3] >= alpha_threshold
    if not np.any(opaque_mask):
        return out

    rgb_work = rgba[..., :3].astype(np.float32)

    if dither == "bayer":
        bayer_tile = np.tile(BAYER_4X4, ((h + 3) // 4, (w + 3) // 4))[:h, :w]
        rgb_work = np.clip(rgb_work + bayer_tile[..., None] * float(dither_strength), 0.0, 255.0)

    opaque_rgb = rgb_work[opaque_mask]  # shape (M, 3)

    if space == "lab":
        src_pts = srgb_to_lab(opaque_rgb)
        pal_pts = srgb_to_lab(palette_rgb.astype(np.float32))
    else:
        src_pts = opaque_rgb
        pal_pts = palette_rgb.astype(np.float32)

    # Chunked nearest-neighbor lookup to keep peak RAM tiny even on large canvases
    num_pixels = src_pts.shape[0]
    nearest_idx = np.empty(num_pixels, dtype=np.int32)
    chunk_size = 65536
    for start in range(0, num_pixels, chunk_size):
        end = min(start + chunk_size, num_pixels)
        diff = src_pts[start:end, None, :] - pal_pts[None, :, :]
        dist_sq = np.sum(diff * diff, axis=-1)
        nearest_idx[start:end] = np.argmin(dist_sq, axis=-1)

    mapped_rgb = palette_rgb[nearest_idx]
    out[opaque_mask, :3] = mapped_rgb
    out[opaque_mask, 3] = 255
    return out


def verify_sprite(rgba: np.ndarray, palette_rgb: np.ndarray) -> Tuple[bool, bool, int]:
    """Returns (palette_ok, alpha_ok, unique_opaque_color_count)."""
    alphas = set(np.unique(rgba[..., 3]).tolist())
    alpha_ok = alphas.issubset({0, 255})

    opaque = rgba[rgba[..., 3] == 255, :3]
    if opaque.size == 0:
        return True, alpha_ok, 0

    allowed = {tuple(int(v) for v in row) for row in palette_rgb}
    unique_colors = {tuple(int(v) for v in row) for row in np.unique(opaque, axis=0)}
    palette_ok = unique_colors.issubset(allowed)
    return palette_ok, alpha_ok, len(unique_colors)


def process_single_image(
    src_path: Path,
    dst_path: Path,
    palette_rgb: np.ndarray,
    width: Optional[int],
    height: Optional[int],
    trim: bool,
    resample_mode: str,
    space: str,
    dither: str,
    dither_strength: float,
    alpha_threshold: int,
    preview_scale: int,
    preview_path: Optional[Path],
) -> Tuple[Tuple[int, int], int, bool, bool]:
    with Image.open(src_path) as im:
        rgba_im = im.convert("RGBA")

    if trim:
        trimmed_arr = trim_transparent(np.asarray(rgba_im, dtype=np.uint8), alpha_threshold)
        rgba_im = Image.fromarray(trimmed_arr, mode="RGBA")

    resized_im = resize_pixel_clean(rgba_im, width, height, resample_mode=resample_mode)
    resized_arr = np.asarray(resized_im, dtype=np.uint8)

    quantized = quantize_to_palette(
        resized_arr,
        palette_rgb=palette_rgb,
        space=space,
        dither=dither,
        dither_strength=dither_strength,
        alpha_threshold=alpha_threshold,
    )

    if trim:
        quantized = trim_transparent(quantized, alpha_threshold=255)

    pal_ok, alpha_ok, num_colors = verify_sprite(quantized, palette_rgb)
    out_im = Image.fromarray(quantized, mode="RGBA")

    dst_path.parent.mkdir(parents=True, exist_ok=True)
    out_im.save(dst_path, format="PNG", optimize=True)

    if preview_scale > 1 and preview_path is not None:
        preview_path.parent.mkdir(parents=True, exist_ok=True)
        pw = out_im.width * preview_scale
        ph = out_im.height * preview_scale
        preview_im = out_im.resize((pw, ph), resample=Image.Resampling.NEAREST)
        preview_im.save(preview_path, format="PNG", optimize=True)

    return out_im.size, num_colors, pal_ok, alpha_ok


def collect_jobs(
    input_path: Path,
    output_path: Path,
    preview_scale: int,
    preview_dir: Optional[Path],
) -> List[Tuple[Path, Path, Optional[Path]]]:
    """Resolves single-file or batch-directory processing pairs."""
    jobs: List[Tuple[Path, Path, Optional[Path]]] = []

    if input_path.is_file():
        if output_path.suffix.lower() == ".png":
            dst_file = output_path
        else:
            dst_file = output_path / f"{input_path.stem}.png"

        prev_file: Optional[Path] = None
        if preview_scale > 1:
            base_prev = preview_dir if preview_dir is not None else (dst_file.parent / "preview")
            prev_file = base_prev / f"{dst_file.stem}_x{preview_scale}.png"
        jobs.append((input_path, dst_file, prev_file))
        return jobs

    if input_path.is_dir():
        out_root = output_path
        base_prev_root = (
            preview_dir
            if preview_dir is not None
            else out_root.parent / f"{out_root.name}_preview"
        )
        for src_file in sorted(input_path.rglob("*")):
            if not src_file.is_file() or src_file.suffix.lower() not in SUPPORTED_EXTENSIONS:
                continue
            rel = src_file.relative_to(input_path).with_suffix(".png")
            dst_file = out_root / rel
            prev_file = None
            if preview_scale > 1:
                prev_file = (base_prev_root / rel).with_name(
                    f"{rel.stem}_x{preview_scale}.png"
                )
            jobs.append((src_file, dst_file, prev_file))
        return jobs

    raise FileNotFoundError(f"Input path does not exist: {input_path}")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Proyecto Archivo Pixel-Art Pipeline — Quantizes images strictly to "
            "Endesga 32 (docs/palette.json) with binary alpha and zero mixels."
        )
    )
    parser.add_argument(
        "--input",
        required=True,
        type=Path,
        help="Input image file or directory (processed recursively).",
    )
    parser.add_argument(
        "--output",
        required=True,
        type=Path,
        help="Output PNG file or directory.",
    )
    parser.add_argument(
        "--width",
        type=int,
        default=None,
        help="Target pixel width (preserves aspect ratio if --height is omitted).",
    )
    parser.add_argument(
        "--height",
        type=int,
        default=None,
        help="Optional target pixel height.",
    )
    parser.add_argument(
        "--trim",
        action="store_true",
        help="Auto-trim empty transparent borders around the sprite.",
    )
    parser.add_argument(
        "--resample",
        choices=["box", "nearest"],
        default="box",
        help="Downscale pre-filter: 'box' (premultiplied area, default) or 'nearest'.",
    )
    parser.add_argument(
        "--space",
        choices=["lab", "rgb"],
        default="lab",
        help="Color distance metric for Endesga 32 quantization (default: lab).",
    )
    parser.add_argument(
        "--dither",
        choices=["none", "bayer"],
        default="none",
        help="Dithering algorithm: 'none' (default) or 'bayer' (4x4 ordered).",
    )
    parser.add_argument(
        "--dither-strength",
        type=float,
        default=28.0,
        help="4x4 Bayer dithering amplitude in RGB units (default: 28.0).",
    )
    parser.add_argument(
        "--alpha-threshold",
        type=int,
        default=128,
        help="Binary alpha cutoff: < threshold -> 0, else 255 (default: 128).",
    )
    parser.add_argument(
        "--palette",
        type=Path,
        default=None,
        help="Optional custom palette path (.json or .md). Defaults to docs/palette.json.",
    )
    parser.add_argument(
        "--preview-scale",
        type=int,
        default=0,
        help="Optional integer Nearest Neighbor preview zoom (e.g. 4).",
    )
    parser.add_argument(
        "--preview-dir",
        type=Path,
        default=None,
        help="Optional explicit directory for zoomed preview copies.",
    )
    return parser


def main(argv: Optional[Sequence[str]] = None) -> int:
    args = build_parser().parse_args(argv)
    palette_rgb, palette_source = load_palette(args.palette)
    jobs = collect_jobs(args.input, args.output, args.preview_scale, args.preview_dir)

    if not jobs:
        print(f"[pixel_pipeline] No supported images found in {args.input}", file=sys.stderr)
        return 1

    print(
        f"[pixel_pipeline] Palette: {len(palette_rgb)} colors from {palette_source} | "
        f"space={args.space} dither={args.dither} resample={args.resample}"
    )

    all_ok = True
    for src, dst, prev in jobs:
        size, num_colors, pal_ok, alpha_ok = process_single_image(
            src_path=src,
            dst_path=dst,
            palette_rgb=palette_rgb,
            width=args.width,
            height=args.height,
            trim=args.trim,
            resample_mode=args.resample,
            space=args.space,
            dither=args.dither,
            dither_strength=args.dither_strength,
            alpha_threshold=args.alpha_threshold,
            preview_scale=args.preview_scale,
            preview_path=prev,
        )
        status = "OK" if (pal_ok and alpha_ok) else "FAIL"
        if status != "OK":
            all_ok = False
        prev_msg = f" | preview={prev}" if prev is not None else ""
        print(
            f"  [{status}] {src.name} -> {dst} ({size[0]}x{size[1]} px, "
            f"{num_colors} colors, palette_ok={pal_ok}, binary_alpha={alpha_ok}){prev_msg}"
        )

    return 0 if all_ok else 2


if __name__ == "__main__":
    raise SystemExit(main())
