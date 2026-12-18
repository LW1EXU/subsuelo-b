#!/usr/bin/env python3
"""
gen_ui_kit.py — Procedural Endesga 32 Pixel-Art UI & Desk Props Generator (MIT)
Proyecto Archivo (Godot 4.8, 480x270 logical resolution, 1:1 pixel grid).

Reads colors strictly from docs/palette.json.
Enforces:
  - 100% Endesga 32 palette (zero out-of-palette pixels, zero #000000)
  - Strict binary alpha (0 or 255)
  - Top-left directional lighting (overhead tungsten lamp / skylight)
  - Colored sel-out outlines (#181425, #3e2731, #193c3e, #262b44)

Outputs:
  - assets/sprites/ui/       : dialog_9slice, status_bar_bg, status_bar_fill, btn_normal, btn_hover
  - assets/sprites/props/    : stamp_exhibit, stamp_reserve, stamp_destroy, notebook_closed
  - assets/sprites/preview/  : 4x Nearest Neighbor inspection copies of every sprite
"""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
from PIL import Image

REPO_ROOT = Path(__file__).resolve().parent.parent
PALETTE_JSON = REPO_ROOT / "docs" / "palette.json"
UI_OUT_DIR = REPO_ROOT / "assets" / "sprites" / "ui"
PROPS_OUT_DIR = REPO_ROOT / "assets" / "sprites" / "props"
PREVIEW_OUT_DIR = REPO_ROOT / "assets" / "sprites" / "preview"

RGBA = Tuple[int, int, int, int]
TRANSPARENT: RGBA = (0, 0, 0, 0)


class Palette:
    """Strongly typed Endesga 32 palette loader backed by docs/palette.json."""

    def __init__(self, json_path: Path) -> None:
        data = json.loads(json_path.read_text(encoding="utf-8"))
        self.by_id: Dict[str, RGBA] = {}
        self.allowed_rgb = set()
        for entry in data["colors"]:
            r, g, b = (int(v) for v in entry["rgb"])
            self.by_id[entry["id"]] = (r, g, b, 255)
            self.allowed_rgb.add((r, g, b))

    def __getitem__(self, color_id: str) -> RGBA:
        return self.by_id[color_id]


class PixelCanvas:
    """Minimal 1:1 RGBA pixel canvas with zero antialiasing and binary alpha."""

    def __init__(self, width: int, height: int) -> None:
        self.w = width
        self.h = height
        self.buf = np.zeros((height, width, 4), dtype=np.uint8)

    def px(self, x: int, y: int, color: RGBA) -> None:
        if 0 <= x < self.w and 0 <= y < self.h:
            self.buf[y, x] = color

    def hline(self, x0: int, x1: int, y: int, color: RGBA) -> None:
        if y < 0 or y >= self.h:
            return
        xa, xb = max(0, min(x0, x1)), min(self.w - 1, max(x0, x1))
        if xa <= xb:
            self.buf[y, xa : xb + 1] = color

    def vline(self, x: int, y0: int, y1: int, color: RGBA) -> None:
        if x < 0 or x >= self.w:
            return
        ya, yb = max(0, min(y0, y1)), min(self.h - 1, max(y0, y1))
        if ya <= yb:
            self.buf[ya : yb + 1, x] = color

    def rect_fill(self, x: int, y: int, w: int, h: int, color: RGBA) -> None:
        x0, y0 = max(0, x), max(0, y)
        x1, y1 = min(self.w, x + w), min(self.h, y + h)
        if x0 < x1 and y0 < y1:
            self.buf[y0:y1, x0:x1] = color

    def rect_border(self, x: int, y: int, w: int, h: int, color: RGBA) -> None:
        self.hline(x, x + w - 1, y, color)
        self.hline(x, x + w - 1, y + h - 1, color)
        self.vline(x, y, y + h - 1, color)
        self.vline(x + w - 1, y, y + h - 1, color)

    def to_image(self) -> Image.Image:
        return Image.fromarray(self.buf, mode="RGBA")


def draw_rivet(cv: PixelCanvas, x: int, y: int, pal: Palette, brass: bool = True) -> None:
    """Draws a crisp 3x3 pixel shaded rivet lit from top-left."""
    if brass:
        hi = pal["lamp_highlight"]
        mid = pal["tungsten_amber"]
        sh = pal["mahogany_shadow"]
        out = pal["plum_umber"]
    else:
        hi = pal["cold_silver"]
        mid = pal["steel_light"]
        sh = pal["cabinet_indigo"]
        out = pal["abyssal_ink"]

    cv.rect_fill(x, y, 3, 3, mid)
    cv.px(x, y, hi)
    cv.px(x + 2, y + 1, sh)
    cv.px(x + 1, y + 2, sh)
    cv.px(x + 2, y + 2, out)


def gen_dialog_9slice(pal: Palette) -> PixelCanvas:
    """48x48 riveted steel-and-brass bureaucratic dialogue frame (9-slice margins: 12px)."""
    w, h = 48, 48
    cv = PixelCanvas(w, h)

    # Base recessed fill (uniform center for clean 9-slice stretching)
    cv.rect_fill(1, 1, w - 2, h - 2, pal["midnight_slate"])

    # Outer steel bezel ring (thickness 5px: indices 1..5)
    cv.rect_border(1, 1, w - 2, h - 2, pal["gunmetal_mid"])
    cv.rect_border(2, 2, w - 4, h - 4, pal["gunmetal_mid"])
    cv.rect_border(3, 3, w - 6, h - 6, pal["cabinet_indigo"])
    cv.rect_border(4, 4, w - 8, h - 8, pal["cabinet_indigo"])

    # Top-left directional bevel highlight on outer steel rim
    cv.hline(2, w - 3, 1, pal["steel_light"])
    cv.vline(1, 2, h - 3, pal["steel_light"])
    cv.hline(2, 8, 1, pal["cold_silver"])
    cv.vline(1, 2, 8, pal["cold_silver"])
    cv.px(2, 2, pal["cold_silver"])

    # Bottom-right directional bevel shadow on outer steel rim
    cv.hline(2, w - 3, h - 2, pal["cabinet_indigo"])
    cv.vline(w - 2, 2, h - 3, pal["cabinet_indigo"])
    cv.hline(3, w - 4, h - 3, pal["midnight_slate"])
    cv.vline(w - 3, 3, h - 4, pal["midnight_slate"])

    # Recessed brass trim frame (index 5..6)
    cv.rect_border(5, 5, w - 10, h - 10, pal["abyssal_ink"])
    cv.hline(6, w - 7, 6, pal["tungsten_amber"])
    cv.vline(6, 6, h - 7, pal["tungsten_amber"])
    cv.px(6, 6, pal["lamp_highlight"])
    cv.px(7, 6, pal["lamp_highlight"])
    cv.px(6, 7, pal["lamp_highlight"])
    cv.hline(7, w - 7, h - 7, pal["mahogany_shadow"])
    cv.vline(w - 7, 7, h - 7, pal["mahogany_shadow"])
    cv.px(w - 7, h - 7, pal["plum_umber"])

    # Inner recessed lip shadow (index 7)
    cv.hline(7, w - 8, 7, pal["abyssal_ink"])
    cv.vline(7, 7, h - 8, pal["abyssal_ink"])
    cv.hline(8, w - 8, h - 8, pal["cabinet_indigo"])
    cv.vline(w - 8, 8, h - 8, pal["cabinet_indigo"])

    # Corner reinforcement plates (9x9 outer corners) + brass rivets
    for cx, cy in [(2, 2), (w - 5, 2), (2, h - 5), (w - 5, h - 5)]:
        draw_rivet(cv, cx, cy, pal, brass=True)

    # Crisp outer sel-out border with chamfered 1px transparent corners
    cv.rect_border(0, 0, w, h, pal["abyssal_ink"])
    for cx, cy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        cv.px(cx, cy, TRANSPARENT)
    # Restore inner diagonal pixels of chamfer
    cv.px(1, 1, pal["abyssal_ink"])
    cv.px(w - 2, 1, pal["abyssal_ink"])
    cv.px(1, h - 2, pal["abyssal_ink"])
    cv.px(w - 2, h - 2, pal["abyssal_ink"])

    return cv


def gen_status_bar_bg(pal: Palette) -> PixelCanvas:
    """64x12 recessed industrial gauge frame for health / family / quota bars."""
    w, h = 64, 12
    cv = PixelCanvas(w, h)

    # Outer metal frame
    cv.rect_fill(1, 1, w - 2, h - 2, pal["cabinet_indigo"])
    cv.hline(1, w - 2, 1, pal["steel_light"])
    cv.vline(1, 1, h - 2, pal["steel_light"])
    cv.px(1, 1, pal["cold_silver"])
    cv.hline(2, w - 2, h - 2, pal["midnight_slate"])
    cv.vline(w - 2, 2, h - 2, pal["midnight_slate"])

    # Recessed inner trough (x: 2..61, y: 2..9)
    cv.rect_fill(2, 2, w - 4, h - 4, pal["midnight_slate"])
    cv.hline(2, w - 3, 2, pal["abyssal_ink"])
    cv.vline(2, 2, h - 3, pal["abyssal_ink"])
    cv.hline(3, w - 3, h - 3, pal["subsuelo_teal"])

    # Analog ruler graduation notches along the recessed trough
    for tx in range(8, w - 4, 8):
        cv.px(tx, h - 3, pal["cabinet_indigo"])
        cv.px(tx, h - 4, pal["abyssal_ink"])

    # Outer sel-out outline with 1px corner chamfers
    cv.rect_border(0, 0, w, h, pal["abyssal_ink"])
    for cx, cy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        cv.px(cx, cy, TRANSPARENT)
    cv.px(1, 1, pal["abyssal_ink"])
    cv.px(w - 2, 1, pal["abyssal_ink"])
    cv.px(1, h - 2, pal["abyssal_ink"])
    cv.px(w - 2, h - 2, pal["abyssal_ink"])

    return cv


def gen_status_bar_fill(pal: Palette) -> PixelCanvas:
    """60x8 crisp segmented archival bar fill (top-left lit)."""
    w, h = 60, 8
    cv = PixelCanvas(w, h)

    cv.rect_fill(0, 0, w, h, pal["exhibit_green"])
    # Top specular strip
    cv.hline(0, w - 1, 0, pal["verdant_highlight"])
    cv.hline(0, w - 2, 1, pal["verdant_highlight"])
    # Subtle left cap catchlight
    cv.vline(0, 0, h - 2, pal["verdant_highlight"])
    # Bottom bevel shadow
    cv.hline(0, w - 1, h - 2, pal["pine_shadow"])
    cv.hline(0, w - 1, h - 1, pal["subsuelo_teal"])
    cv.vline(w - 1, 1, h - 1, pal["pine_shadow"])

    # Subtle industrial segment lines every 6px
    for sx in range(6, w, 6):
        cv.vline(sx - 1, 0, h - 1, pal["pine_shadow"])
        cv.px(sx - 1, h - 1, pal["subsuelo_teal"])
        cv.px(sx, 0, pal["verdant_highlight"])

    return cv


def gen_button(pal: Palette, hover: bool = False) -> PixelCanvas:
    """96x24 tactile bureaucratic metal button (normal or tungsten-lit hover)."""
    w, h = 96, 24
    cv = PixelCanvas(w, h)

    if not hover:
        outer = pal["abyssal_ink"]
        top_hi = pal["steel_light"]
        corner_hi = pal["cold_silver"]
        left_hi = pal["gunmetal_mid"]
        body_top = pal["gunmetal_mid"]
        body_mid = pal["cabinet_indigo"]
        body_bot = pal["midnight_slate"]
        right_sh = pal["midnight_slate"]
        bot_sh = pal["abyssal_ink"]
        rivet_brass = False
    else:
        outer = pal["plum_umber"]
        top_hi = pal["tungsten_amber"]
        corner_hi = pal["lamp_highlight"]
        left_hi = pal["tungsten_amber"]
        body_top = pal["steel_light"]
        body_mid = pal["gunmetal_mid"]
        body_bot = pal["cabinet_indigo"]
        right_sh = pal["mahogany_shadow"]
        bot_sh = pal["plum_umber"]
        rivet_brass = True

    # Main button face
    cv.rect_fill(1, 1, w - 2, h - 2, body_mid)

    # Subtle stepped horizontal band (zero smooth gradient, pure pixel art)
    cv.rect_fill(2, 3, w - 4, 4, body_top)
    cv.rect_fill(2, h - 6, w - 4, 3, body_bot)

    # Raised 2px bevel on top-left
    cv.hline(2, w - 3, 1, top_hi)
    cv.hline(2, w - 4, 2, top_hi if hover else left_hi)
    cv.vline(1, 2, h - 3, left_hi)
    cv.vline(2, 2, h - 4, top_hi if hover else left_hi)
    cv.px(2, 2, corner_hi)
    cv.px(3, 1, corner_hi)
    cv.px(1, 3, corner_hi)

    # Shadow bevel on bottom-right
    cv.hline(2, w - 3, h - 2, bot_sh)
    cv.hline(3, w - 3, h - 3, right_sh)
    cv.vline(w - 2, 2, h - 3, right_sh)
    cv.vline(w - 3, 3, h - 3, body_bot)

    # Inner recessed border groove
    groove_col = pal["ochre_sand"] if hover else pal["midnight_slate"]
    cv.hline(8, w - 9, 4, groove_col)
    cv.hline(8, w - 9, h - 5, pal["abyssal_ink"] if not hover else pal["mahogany_shadow"])

    # Four corner fasteners
    for rx, ry in [(4, 4), (w - 7, 4), (4, h - 7), (w - 7, h - 7)]:
        draw_rivet(cv, rx, ry, pal, brass=rivet_brass)

    # Outer chamfered sel-out border
    cv.rect_border(0, 0, w, h, outer)
    for cx, cy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
        cv.px(cx, cy, TRANSPARENT)
    cv.px(1, 1, outer)
    cv.px(w - 2, 1, outer)
    cv.px(1, h - 2, outer)
    cv.px(w - 2, h - 2, outer)

    return cv


def gen_stamp(pal: Palette, variant: str) -> PixelCanvas:
    """
    32x32 physical wooden-handled rubber stamp (top-left lit, 3/4 POV desk view).
    Variants: 'exhibit' (green), 'reserve' (navy blue), 'destroy' (crimson red).
    """
    cv = PixelCanvas(32, 32)

    if variant == "exhibit":
        ink_out = pal["subsuelo_teal"]
        ink_sh = pal["pine_shadow"]
        ink_mid = pal["exhibit_green"]
        ink_hi = pal["verdant_highlight"]
        wood_sh = pal["mahogany_shadow"]
        wood_mid = pal["walnut_mid"]
        wood_hi = pal["ochre_sand"]
        wood_spec = pal["archival_paper"]
    elif variant == "reserve":
        ink_out = pal["abyssal_ink"]
        ink_sh = pal["midnight_slate"]
        ink_mid = pal["reserve_navy"]
        ink_hi = pal["clear_zone_blue"]
        wood_sh = pal["mahogany_shadow"]
        wood_mid = pal["cardboard_taupe"]
        wood_hi = pal["aged_parchment_mid"]
        wood_spec = pal["archival_paper"]
    elif variant == "destroy":
        ink_out = pal["plum_umber"]
        ink_sh = pal["wax_crimson"]
        ink_mid = pal["destroy_vermilion"]
        ink_hi = pal["coral_flush"]
        wood_sh = pal["plum_umber"]
        wood_mid = pal["mahogany_shadow"]
        wood_hi = pal["rust_sienna"]
        wood_spec = pal["terracotta_light"]
    else:
        raise ValueError(f"Unknown stamp variant: {variant}")

    outline_wood = pal["plum_umber"]

    # 1. Contact shadow under rubber base (grounding on desk, shifted bottom-right)
    cv.hline(5, 28, 29, pal["abyssal_ink"])
    cv.hline(6, 27, 30, pal["abyssal_ink"])

    # 2. Turned wooden handle knob (top dome: y=2..11, centered at x=15..16)
    knob_rows = [
        (2, 13, 18),
        (3, 11, 20),
        (4, 10, 21),
        (5, 10, 21),
        (6, 10, 21),
        (7, 10, 21),
        (8, 11, 20),
        (9, 12, 19),
        (10, 13, 18),
        (11, 13, 18),
        (12, 13, 18),
        (13, 12, 19),
    ]
    # Outline silhouette first
    for y, x0, x1 in knob_rows:
        cv.hline(x0 - 1, x1 + 1, y, outline_wood)
    cv.hline(13, 18, 1, outline_wood)

    # Fill wooden handle with top-left shading
    for y, x0, x1 in knob_rows:
        for x in range(x0, x1 + 1):
            if x >= x1 - 2 or (y >= 9 and x >= x1 - 3):
                col = wood_sh
            elif x <= x0 + 2 and y <= 7:
                col = wood_hi
            else:
                col = wood_mid
            cv.px(x, y, col)

    # Specular highlight curve on upper-left wooden dome
    cv.px(12, 3, wood_spec)
    cv.px(13, 3, wood_spec)
    cv.px(11, 4, wood_spec)
    cv.px(12, 4, wood_spec)
    cv.px(11, 5, wood_hi)
    # Turned wooden neck ring crease
    cv.hline(13, 18, 10, wood_sh)
    cv.hline(13, 15, 10, wood_mid)

    # 3. Brass ferrule collar (y=14..15)
    cv.hline(10, 21, 14, pal["plum_umber"])
    cv.hline(10, 21, 15, pal["plum_umber"])
    cv.hline(11, 20, 14, pal["tungsten_amber"])
    cv.hline(11, 20, 15, pal["ochre_sand"])
    cv.hline(11, 13, 14, pal["lamp_highlight"])
    cv.hline(18, 20, 14, pal["mahogany_shadow"])
    cv.hline(18, 20, 15, pal["mahogany_shadow"])

    # 4. Sloped wooden stamp body / mount (y=16..22, flares out to x=4..27)
    mount_rows = [
        (16, 8, 23),
        (17, 6, 25),
        (18, 5, 26),
        (19, 4, 27),
        (20, 4, 27),
        (21, 4, 27),
        (22, 4, 27),
    ]
    for y, x0, x1 in mount_rows:
        cv.hline(x0 - 1, x1 + 1, y, outline_wood)
    cv.hline(8, 23, 15, outline_wood)
    # Re-apply bright brass collar center above mount
    cv.hline(11, 20, 15, pal["ochre_sand"])
    cv.hline(11, 13, 15, pal["tungsten_amber"])
    cv.hline(18, 20, 15, pal["mahogany_shadow"])

    for y, x0, x1 in mount_rows:
        for x in range(x0, x1 + 1):
            if y <= 18:
                # Top sloped face catching overhead lamp
                if x <= x0 + 6:
                    col = wood_hi
                elif x >= x1 - 4:
                    col = wood_sh
                else:
                    col = wood_mid
            else:
                # Vertical front bevel face
                if x <= x0 + 2:
                    col = wood_mid
                elif x >= x1 - 4:
                    col = wood_sh
                else:
                    col = wood_mid if y == 19 else pal["cardboard_taupe"] if variant != "destroy" else pal["mahogany_shadow"]
            cv.px(x, y, col)

    # Crisp ridge highlight along front-top corner of wooden block
    cv.hline(5, 19, 19, wood_hi)
    cv.hline(5, 10, 19, wood_spec)

    # Front painted color-coded bureaucratic stripe & miniature glyph (y=20..21)
    cv.hline(7, 24, 20, ink_out)
    cv.hline(7, 24, 21, ink_out)
    cv.hline(8, 23, 20, ink_mid)
    cv.hline(8, 23, 21, ink_sh)
    cv.hline(8, 13, 20, ink_hi)

    # Distinct micro-emblem pixel accent on the stamp front plate
    if variant == "exhibit":
        # Check/approve gleam
        cv.px(15, 20, pal["archival_paper"])
        cv.px(16, 21, pal["archival_paper"])
        cv.px(17, 20, pal["archival_paper"])
    elif variant == "reserve":
        # Keyhole / secret vault dot
        cv.px(15, 20, pal["glass_cyan"])
        cv.px(16, 20, pal["glass_cyan"])
        cv.px(15, 21, pal["clear_zone_blue"])
        cv.px(16, 21, pal["clear_zone_blue"])
    elif variant == "destroy":
        # Strike / cross mark
        cv.px(14, 20, pal["archival_paper"])
        cv.px(17, 20, pal["archival_paper"])
        cv.px(15, 21, pal["archival_paper"])
        cv.px(16, 21, pal["archival_paper"])

    # 5. Inked rubber cushion & die base (y=23..28)
    # Dark rubber gasket separator line
    cv.hline(4, 27, 23, pal["abyssal_ink"])
    cv.hline(4, 27, 24, pal["midnight_slate"])
    cv.hline(5, 14, 24, pal["cabinet_indigo"])
    cv.px(3, 23, ink_out)
    cv.px(28, 23, ink_out)
    cv.px(3, 24, ink_out)
    cv.px(28, 24, ink_out)

    # Thick colored rubber ink pad base (y=25..28)
    for y in range(25, 29):
        cv.px(3, y, ink_out)
        cv.px(28, y, ink_out)
        for x in range(4, 28):
            if y == 28:
                col = ink_out
            elif x <= 9 and y == 25:
                col = ink_hi
            elif x <= 6:
                col = ink_hi if y == 25 else ink_mid
            elif x >= 23 or y == 27:
                col = ink_sh
            else:
                col = ink_mid
            cv.px(x, y, col)

    # Tiny specular wet-ink pixel on bottom-left corner of rubber pad
    cv.px(5, 25, pal["glass_cyan"] if variant == "reserve" else ink_hi)
    cv.px(6, 25, ink_hi)

    return cv


def gen_notebook_closed(pal: Palette) -> PixelCanvas:
    """
    40x48 physical leather-bound archivist notebook resting on the Subsuelo B desk.
    Top-left lighting, stitched leather spine, stacked paper edges, brass corners,
    paper label, and woven crimson bookmark ribbon.
    """
    w, h = 40, 48
    cv = PixelCanvas(w, h)

    sel_out = pal["plum_umber"]
    shadow = pal["abyssal_ink"]

    # Ground contact shadow (shifted +2px down-right)
    cv.rect_fill(6, 44, 31, 2, shadow)
    cv.rect_fill(35, 6, 2, 39, shadow)

    # Outer silhouette border of book body (x=3..35, y=2..43)
    cv.rect_fill(4, 3, 31, 40, pal["walnut_mid"])
    cv.rect_border(3, 2, 33, 42, sel_out)
    # Round off outer spine corners on top-left and bottom-left
    cv.px(3, 2, TRANSPARENT)
    cv.px(3, 43, TRANSPARENT)
    cv.px(4, 3, sel_out)
    cv.px(4, 42, sel_out)

    # Stacked archival paper block visible along right (x=33..34) and bottom (y=40..42)
    cv.rect_fill(33, 5, 2, 36, pal["archival_paper"])
    cv.rect_fill(6, 40, 29, 3, pal["archival_paper"])
    # Page striations
    for py in range(6, 41, 2):
        cv.px(34, py, pal["ochre_sand"])
    for px in range(7, 34, 3):
        cv.px(px, 41, pal["ochre_sand"])
    cv.hline(6, 34, 42, pal["cardboard_taupe"])
    cv.hline(6, 33, 40, pal["plum_umber"])  # Under-cover overhang shadow
    cv.vline(32, 4, 40, pal["plum_umber"])  # Right cover edge border

    # Front leather cover (x=4..31, y=3..39)
    cv.rect_fill(4, 3, 28, 37, pal["mahogany_shadow"])
    # Main lit leather field (x=9..30, y=4..38)
    cv.rect_fill(9, 4, 22, 35, pal["walnut_mid"])
    # Top-left warm lamp sheen on leather cover (organic diagonal step)
    cv.rect_fill(9, 4, 16, 4, pal["cardboard_taupe"])
    cv.rect_fill(9, 8, 10, 2, pal["cardboard_taupe"])
    cv.hline(9, 27, 4, pal["ochre_sand"])
    cv.vline(9, 4, 37, pal["cardboard_taupe"])
    # Subtle bottom-right edge bevel shadow on leather cover
    cv.hline(9, 30, 38, pal["mahogany_shadow"])
    cv.hline(12, 30, 37, pal["mahogany_shadow"])
    cv.vline(30, 8, 38, pal["mahogany_shadow"])
    cv.vline(31, 4, 38, pal["mahogany_shadow"])

    # Stitched leather spine on left (x=4..8, y=3..41)
    cv.rect_fill(4, 4, 5, 37, pal["mahogany_shadow"])
    cv.vline(4, 5, 40, pal["plum_umber"])
    cv.vline(5, 4, 40, pal["walnut_mid"])  # Curved spine highlight catching top-left lamp
    cv.vline(6, 4, 40, pal["cardboard_taupe"])
    cv.vline(8, 4, 39, pal["plum_umber"])  # Spine hinge crease

    # Raised leather spine cords (4 horizontal ribs)
    for ry in (9, 17, 25, 33):
        cv.hline(4, 8, ry, pal["plum_umber"])
        cv.hline(5, 7, ry - 1, pal["ochre_sand"])
        cv.hline(4, 8, ry + 1, pal["mahogany_shadow"])

    # Subtle vertical stitching ticks next to hinge (x=10)
    for sy in range(6, 38, 3):
        cv.px(10, sy, pal["plum_umber"])
        cv.px(10, sy + 1, pal["ochre_sand"])

    # Triangular brass corner protectors on top-right & bottom-right cover corners
    # Top-right brass triangle (x=27..31, y=3..7)
    for step in range(5):
        cv.hline(27 + step, 31, 3 + step, pal["tungsten_amber"])
    cv.hline(27, 31, 3, pal["lamp_highlight"])
    cv.px(28, 4, pal["lamp_highlight"])
    cv.vline(31, 5, 7, pal["mahogany_shadow"])
    cv.px(30, 6, pal["plum_umber"])
    cv.px(29, 5, pal["plum_umber"])

    # Bottom-right brass triangle (x=27..31, y=35..39)
    for step in range(5):
        cv.hline(31 - step, 31, 35 + step, pal["tungsten_amber"])
    cv.px(30, 36, pal["lamp_highlight"])
    cv.px(29, 37, pal["lamp_highlight"])
    cv.hline(27, 31, 39, pal["mahogany_shadow"])
    cv.vline(31, 35, 39, pal["mahogany_shadow"])
    cv.px(31, 39, pal["plum_umber"])

    # Centered archival paper cover label (x=13..27, y=12..24)
    cv.rect_fill(13, 12, 15, 13, pal["archival_paper"])
    cv.rect_border(12, 11, 17, 15, pal["plum_umber"])
    cv.hline(13, 27, 12, pal["specular_white"])  # Crisp top paper edge catchlight
    cv.hline(13, 27, 24, pal["ochre_sand"])      # Aged bottom paper edge
    cv.vline(27, 13, 24, pal["ochre_sand"])

    # Simulated typed title lines & miniature archive seal on label
    cv.hline(15, 25, 15, pal["abyssal_ink"])
    cv.hline(16, 24, 17, pal["mahogany_shadow"])
    # Tiny 3-dot / ring motif representing Archivo Único
    cv.px(17, 20, pal["wax_crimson"])
    cv.px(19, 20, pal["wax_crimson"])
    cv.px(21, 20, pal["wax_crimson"])
    cv.px(23, 20, pal["wax_crimson"])
    cv.hline(16, 24, 22, pal["cardboard_taupe"])

    # Elastic closure strap wrapping vertically near right edge (x=29..30, subtle detail)
    # Instead, keep the iconic tucked crimson bookmark ribbon emerging at bottom!
    # Bookmark ribbon (x=22..25, y=42..47, notched V-tail)
    cv.rect_fill(22, 42, 4, 5, pal["destroy_vermilion"])
    cv.vline(21, 42, 46, pal["plum_umber"])
    cv.vline(26, 42, 46, pal["plum_umber"])
    cv.vline(22, 42, 45, pal["coral_flush"])      # Top-left light on ribbon
    cv.vline(25, 42, 45, pal["wax_crimson"])      # Right shadow on ribbon
    # Notched V-cut at bottom of ribbon
    cv.px(23, 46, TRANSPARENT)
    cv.px(24, 46, TRANSPARENT)
    cv.px(22, 46, pal["plum_umber"])
    cv.px(25, 46, pal["plum_umber"])
    cv.px(23, 45, pal["plum_umber"])
    cv.px(24, 45, pal["plum_umber"])

    # Clean outer spine outline reinforcement
    cv.vline(3, 3, 42, sel_out)

    return cv


def verify_and_save(
    cv: PixelCanvas,
    out_path: Path,
    preview_path: Path,
    pal: Palette,
    preview_scale: int = 4,
) -> Tuple[bool, bool, int]:
    arr = cv.buf
    alphas = set(np.unique(arr[..., 3]).tolist())
    alpha_ok = alphas.issubset({0, 255})

    opaque = arr[arr[..., 3] == 255, :3]
    unique_rgb = {tuple(int(v) for v in row) for row in np.unique(opaque, axis=0)}
    palette_ok = unique_rgb.issubset(pal.allowed_rgb) and ((0, 0, 0) not in unique_rgb)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    preview_path.parent.mkdir(parents=True, exist_ok=True)

    im = cv.to_image()
    im.save(out_path, format="PNG", optimize=True)

    prev = im.resize(
        (im.width * preview_scale, im.height * preview_scale),
        resample=Image.Resampling.NEAREST,
    )
    prev.save(preview_path, format="PNG", optimize=True)
    return palette_ok, alpha_ok, len(unique_rgb)


def main() -> int:
    if not PALETTE_JSON.exists():
        print(f"[gen_ui_kit] ERROR: {PALETTE_JSON} not found.", file=sys.stderr)
        return 1

    pal = Palette(PALETTE_JSON)
    print(f"[gen_ui_kit] Loaded {len(pal.by_id)} Endesga 32 colors from {PALETTE_JSON}")

    assets: List[Tuple[str, Path, PixelCanvas]] = [
        ("dialog_9slice.png", UI_OUT_DIR / "dialog_9slice.png", gen_dialog_9slice(pal)),
        ("status_bar_bg.png", UI_OUT_DIR / "status_bar_bg.png", gen_status_bar_bg(pal)),
        ("status_bar_fill.png", UI_OUT_DIR / "status_bar_fill.png", gen_status_bar_fill(pal)),
        ("btn_normal.png", UI_OUT_DIR / "btn_normal.png", gen_button(pal, hover=False)),
        ("btn_hover.png", UI_OUT_DIR / "btn_hover.png", gen_button(pal, hover=True)),
        ("stamp_exhibit.png", PROPS_OUT_DIR / "stamp_exhibit.png", gen_stamp(pal, "exhibit")),
        ("stamp_reserve.png", PROPS_OUT_DIR / "stamp_reserve.png", gen_stamp(pal, "reserve")),
        ("stamp_destroy.png", PROPS_OUT_DIR / "stamp_destroy.png", gen_stamp(pal, "destroy")),
        ("notebook_closed.png", PROPS_OUT_DIR / "notebook_closed.png", gen_notebook_closed(pal)),
    ]

    all_ok = True
    for name, out_path, canvas in assets:
        prev_path = PREVIEW_OUT_DIR / f"{out_path.stem}_x4.png"
        pal_ok, alpha_ok, n_cols = verify_and_save(canvas, out_path, prev_path, pal, preview_scale=4)
        status = "OK" if (pal_ok and alpha_ok) else "FAIL"
        if status != "OK":
            all_ok = False
        print(
            f"  [{status}] {out_path.relative_to(REPO_ROOT)} "
            f"({canvas.w}x{canvas.h} px, {n_cols} colors, "
            f"endesga32={pal_ok}, binary_alpha={alpha_ok}) -> {prev_path.relative_to(REPO_ROOT)}"
        )

    return 0 if all_ok else 2


if __name__ == "__main__":
    raise SystemExit(main())
