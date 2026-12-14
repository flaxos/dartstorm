#!/usr/bin/env python3
"""Procedural PBR texture authoring pipeline for Dartstorm UHD Showcase.

Generates genuinely periodic (seamlessly tileable) square PBR texture sets
using deterministic NumPy/Pillow procedural material recipes:
  - <key>_albedo.png : flat perceptual sRGB albedo (no baked directional light)
  - <key>_normal.png : OpenGL tangent-space normal (+X right, +Y up, +Z out)
  - <key>_orm.png    : linear RGB ORM (R=Ambient Occlusion, G=Roughness, B=Metallic)

Interface:
  python3 generate_materials.py --out-dir DIRECTORY [--preview]
"""

from __future__ import annotations

import argparse
import gc
import hashlib
import json
import math
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Dict, List, Optional, Tuple

import numpy as np
from PIL import Image


AGY_MODEL_NAME = "Gemini 4 Neon (High)"
DEFAULT_SEED = 20261207
PREVIEW_SIZE = 256


@dataclass(frozen=True)
class MaterialSpec:
    key: str
    full_size: int
    tile_size_m: float
    tint_neutral: bool
    seed_offset: int
    recipe: str


MATERIAL_SPECS: Dict[str, MaterialSpec] = {
    "timber": MaterialSpec(
        key="timber",
        full_size=4096,
        tile_size_m=1.60,
        tint_neutral=False,
        seed_offset=101,
        recipe=(
            "Staggered periodic warm pine boards with beveled seams, "
            "earlywood/latewood annual rings, delicate pin knots, fine longitudinal "
            "tracheid fibers; satin-matte sealed pine roughness (0.45-0.76 faces, "
            "0.84-0.92 seams), dielectric metallic 0.0."
        ),
    ),
    "grass": MaterialSpec(
        key="grass",
        full_size=4096,
        tile_size_m=1.20,
        tint_neutral=False,
        seed_offset=202,
        recipe=(
            "Lush natural lawn built from multi-layer periodic curved elongated "
            "grass blades with central midribs over organic soil/thatch bed; "
            "waxy cuticle roughness (0.42-0.60 blades, 0.84-0.95 thatch), "
            "dielectric metallic 0.0."
        ),
    ),
    "bark": MaterialSpec(
        key="bark",
        full_size=2048,
        tile_size_m=1.00,
        tint_neutral=False,
        seed_offset=303,
        recipe=(
            "Weathered pine/oak tree bark with vertically elongated anastomosing "
            "Worley ridges, flaky plate terraces, deep organic fissures, and faint "
            "pale lichen specks; dry matte roughness (0.76-0.96), metallic 0.0."
        ),
    ),
    "foliage": MaterialSpec(
        key="foliage",
        full_size=2048,
        tile_size_m=1.00,
        tint_neutral=False,
        seed_offset=404,
        recipe=(
            "Irregular periodic multi-layer overlapping broadleaf canopy with "
            "pointed-ovate leaf silhouettes, midribs, pinnate veins, and natural "
            "canopy depth AO; waxy leaf roughness (0.34-0.56 leaves, 0.78-0.90 gaps), "
            "metallic 0.0."
        ),
    ),
    "shingles": MaterialSpec(
        key="shingles",
        full_size=2048,
        tile_size_m=1.40,
        tint_neutral=False,
        seed_offset=505,
        recipe=(
            "Staggered periodic architectural asphalt roof shingle courses with "
            "tapered lap relief, recessed tab keyways, and fine multi-tone mineral "
            "granule aggregate; rough granular roughness (0.72-0.92), metallic 0.0."
        ),
    ),
    "slide": MaterialSpec(
        key="slide",
        full_size=2048,
        tile_size_m=0.80,
        tint_neutral=True,
        seed_offset=606,
        recipe=(
            "Neutral-albedo rotomolded HDPE playground slide plastic with gentle "
            "mold orange-peel waviness and fine longitudinal polish wear lanes; "
            "glossy-satin roughness (0.16-0.36), dielectric metallic 0.0."
        ),
    ),
    "vinyl": MaterialSpec(
        key="vinyl",
        full_size=2048,
        tile_size_m=0.40,
        tint_neutral=True,
        seed_offset=707,
        recipe=(
            "Neutral-albedo calendered PVC vinyl with fine embossed leatherette "
            "pebble micro-grain over subtle scrim weave impression; semi-glossy "
            "burnished pebble roughness (0.28-0.52), metallic 0.0."
        ),
    ),
    "anodized": MaterialSpec(
        key="anodized",
        full_size=2048,
        tile_size_m=0.25,
        tint_neutral=True,
        seed_offset=808,
        recipe=(
            "Neutral bright silver-gray satin anodized aluminum combining fine "
            "anisotropic brushing streaks and subtle bead-blast micro-pits; "
            "calibrated satin metal roughness (0.24-0.38), metallic 0.88-0.94."
        ),
    ),
    "pool": MaterialSpec(
        key="pool",
        full_size=2048,
        tile_size_m=0.60,
        tint_neutral=False,
        seed_offset=909,
        recipe=(
            "Periodic glazed ceramic mosaic swimming-pool tiles in clean aqua-cerulean "
            "glaze variations with pillowed bevels and recessed pale waterproof grout; "
            "glossy glaze roughness (0.10-0.20) vs matte grout (0.76-0.88), metallic 0.0."
        ),
    ),
    "chassis": MaterialSpec(
        key="chassis",
        full_size=4096,
        tile_size_m=0.20,
        tint_neutral=True,
        seed_offset=1010,
        recipe=(
            "First-person scale neutral-albedo injection-molded ABS blaster shell "
            "with multi-scale VDI-24 EDM bead-blast cast plastic pebble, subtle "
            "polymer flow undulation, and faint micro-burnish; satin-matte roughness "
            "(0.34-0.52), metallic 0.0."
        ),
    ),
    "grip": MaterialSpec(
        key="grip",
        full_size=2048,
        tile_size_m=0.15,
        tint_neutral=True,
        seed_offset=1111,
        recipe=(
            "First-person scale neutral-albedo overmolded TPE rubber grip with "
            "periodic tactile micro-diamond nub relief and matte elastomer stipple; "
            "high-friction rubber roughness (0.58-0.86), metallic 0.0."
        ),
    ),
    "fleece": MaterialSpec(
        key="fleece",
        full_size=2048,
        tile_size_m=0.25,
        tint_neutral=True,
        seed_offset=1212,
        recipe=(
            "Neutral-albedo brushed polar fleece fabric with subtle underlying "
            "weft-knit structure and soft multi-directional napped fiber tufts; "
            "matte fuzzy textile roughness (0.84-0.96), metallic 0.0."
        ),
    ),
    "foam": MaterialSpec(
        key="foam",
        full_size=2048,
        tile_size_m=0.12,
        tint_neutral=True,
        seed_offset=1313,
        recipe=(
            "First-person scale neutral-albedo closed-cell EVA dart foam with "
            "multi-scale periodic cellular micro-pores, rounded cell walls, and "
            "subtle extrusion sheen; velvety-matte roughness (0.64-0.92), metallic 0.0."
        ),
    ),
    "concrete": MaterialSpec(
        key="concrete",
        full_size=2048,
        tile_size_m=2.40,
        tint_neutral=True,
        seed_offset=1414,
        recipe=(
            "Monolithic power-troweled architectural concrete with rotary cement-paste "
            "variations, multi-scale quartz and limestone mineral aggregate flecks, fine "
            "broom micro-grain, and sparse shallow air-void pinholes; bright neutral albedo "
            "(~0.79-0.84) with zero artificial grid seams; roughness (0.64-0.91), metallic 0.0."
        ),
    ),
    "plaster": MaterialSpec(
        key="plaster",
        full_size=2048,
        tile_size_m=2.00,
        tint_neutral=True,
        seed_offset=1515,
        recipe=(
            "Fine troweled mineral stucco and architectural drywall plaster with soft "
            "float sweeps, fine silica stipple, and delicate warm-cool plaster depth; "
            "bright neutral off-white (~0.88-0.92), roughness (0.76-0.89), metallic 0.0."
        ),
    ),
    "asphalt": MaterialSpec(
        key="asphalt",
        full_size=1024,
        tile_size_m=2.00,
        tint_neutral=True,
        seed_offset=1616,
        recipe=(
            "Suburban asphaltic concrete with angular crushed basalt/quartz mineral "
            "aggregate facets embedded in weathered bitumen binder; balanced stone-slate "
            "albedo (~0.58-0.78) for crisp road tinting, roughness (0.54-0.91), metallic 0.0."
        ),
    ),
    "tile": MaterialSpec(
        key="tile",
        full_size=1024,
        tile_size_m=1.20,
        tint_neutral=True,
        seed_offset=1717,
        recipe=(
            "4x4 grid of 30 cm matte-satin architectural porcelain tiles with beveled edges, "
            "subtle mineral fleck ceramic body, and recessed pale sanded grout; neutral bright "
            "albedo (~0.86-0.93), satin-matte roughness (0.34-0.92), metallic 0.0."
        ),
    ),
    "carpet": MaterialSpec(
        key="carpet",
        full_size=1024,
        tile_size_m=0.60,
        tint_neutral=True,
        seed_offset=1818,
        recipe=(
            "Staggered plush tufted loop residential carpet with twisted fiber micro-pile "
            "and soft vacuum-nap directionality; bright neutral cream albedo (~0.84-0.91), "
            "deep matte textile roughness (0.83-0.95), metallic 0.0."
        ),
    ),
    "fabric": MaterialSpec(
        key="fabric",
        full_size=1024,
        tile_size_m=0.32,
        tint_neutral=True,
        seed_offset=1919,
        recipe=(
            "2/2 twill upholstery linen with interlaced warp and weft yarns, subtle spun "
            "thread slub variation, and crisp micro-weave relief; bright neutral cream (~0.87), "
            "calibrated matte textile roughness (0.80-0.94), metallic 0.0."
        ),
    ),
    "rubber": MaterialSpec(
        key="rubber",
        full_size=1024,
        tile_size_m=0.40,
        tint_neutral=True,
        seed_offset=2020,
        recipe=(
            "Fine EDM-stippled vulcanized elastomer rubber with isotropic micro-pebble grain "
            "and clean matte-satin mold relief; tint-neutral grey (~0.80) for tires, mats, "
            "and safety pads, roughness (0.56-0.85), metallic 0.0."
        ),
    ),
    "rope": MaterialSpec(
        key="rope",
        full_size=1024,
        tile_size_m=0.35,
        tint_neutral=True,
        seed_offset=2121,
        recipe=(
            "Twisted 3-strand natural manila hemp rope cables with helical strand crowns, "
            "spun sisal micro-fibers, and deep ply crevices; warm neutral flax-hemp albedo "
            "(~0.86-0.78-0.62), organic fiber roughness (0.76-0.94), metallic 0.0."
        ),
    ),
    "thatch": MaterialSpec(
        key="thatch",
        full_size=1024,
        tile_size_m=1.20,
        tint_neutral=False,
        seed_offset=2222,
        recipe=(
            "Layered golden treehouse reed thatch in staggered courses with fine bundled "
            "dried stalks, horizontal rattan lashing bands, and sunlit wheat-straw variation; "
            "warm organic roughness (0.74-0.93), metallic 0.0."
        ),
    ),
    "mulch": MaterialSpec(
        key="mulch",
        full_size=1024,
        tile_size_m=0.80,
        tint_neutral=True,
        seed_offset=2323,
        recipe=(
            "Shredded cedar bark playground woodchips layered across crossed orientations "
            "with longitudinal wood fibers, beveled splinter edges, and shaded crevices; "
            "tint-neutral pale bark (~0.80-0.72-0.63), matte wood roughness (0.78-0.95), metallic 0.0."
        ),
    ),
    "sand": MaterialSpec(
        key="sand",
        full_size=1024,
        tile_size_m=1.20,
        tint_neutral=True,
        seed_offset=2424,
        recipe=(
            "Fine wind-rippled playbox and desert silica sand with soft asymmetrical "
            "ripple crests, gentle dune undulations, and dense micro-quartz grains; bright warm "
            "neutral sand (~0.93-0.87-0.72), calibrated roughness (0.70-0.90), metallic 0.0."
        ),
    ),
    "brick": MaterialSpec(
        key="brick",
        full_size=1024,
        tile_size_m=1.20,
        tint_neutral=True,
        seed_offset=2525,
        recipe=(
            "Staggered running-bond clay architectural bricks (8x4 courses) with wire-cut "
            "surface texture, subtle kiln firing variation, and recessed sanded mortar joints; "
            "warm neutral clay (~0.86-0.76-0.70), matte ceramic roughness (0.70-0.92), metallic 0.0."
        ),
    ),
    "cobble": MaterialSpec(
        key="cobble",
        full_size=2048,
        tile_size_m=1.60,
        tint_neutral=True,
        seed_offset=2626,
        recipe=(
            "Dressed multi-size granite and limestone cobblestone pavers with worn pillowed "
            "tops, chamfered edges, mineral granite fleck, and sanded stone joints; bright "
            "neutral stone (~0.84-0.82-0.79), calibrated roughness (0.58-0.92), metallic 0.0."
        ),
    ),
    "gravel": MaterialSpec(
        key="gravel",
        full_size=1024,
        tile_size_m=0.85,
        tint_neutral=True,
        seed_offset=2727,
        recipe=(
            "Compacted washed pea-gravel and crushed park stone aggregate over fine sand "
            "bedding with multi-mineral cream, buff, and rose quartz pebbles; bright warm grey "
            "(~0.84-0.81-0.76), satin-matte pebble roughness (0.56-0.89), metallic 0.0."
        ),
    ),
    "turf": MaterialSpec(
        key="turf",
        full_size=1024,
        tile_size_m=0.80,
        tint_neutral=False,
        seed_offset=2828,
        recipe=(
            "Closely cropped athletic stadium ryegrass turf with dense fine blades, subtle "
            "crisscross grooming direction, and crumb-infill thatch depth; rich emerald "
            "(~0.28-0.54-0.17), satin blade roughness (0.48-0.78), metallic 0.0."
        ),
    ),
    "netting": MaterialSpec(
        key="netting",
        full_size=1024,
        tile_size_m=0.45,
        tint_neutral=True,
        seed_offset=2929,
        recipe=(
            "Knotted 45-degree diamond braided nylon goal netting with 3-ply twisted cords "
            "and deep shadowed diamond apertures; neutral light nylon (~0.90) over deep "
            "shadowed pockets (~0.12), fabric roughness (0.58-0.84), metallic 0.0."
        ),
    ),
    "sandstone": MaterialSpec(
        key="sandstone",
        full_size=2048,
        tile_size_m=2.40,
        tint_neutral=True,
        seed_offset=3030,
        recipe=(
            "Hand-dressed running-bond desert sandstone ashlar blocks with sedimentary strata, "
            "pitted limestone pores, weathered chamfered edges, and compacted sand mortar; "
            "warm neutral limestone (~0.84-0.78-0.67), matte roughness (0.64-0.93), metallic 0.0."
        ),
    ),
    "terracotta": MaterialSpec(
        key="terracotta",
        full_size=1024,
        tile_size_m=0.65,
        tint_neutral=True,
        seed_offset=3131,
        recipe=(
            "Kiln-fired unglazed terracotta ceramic with fine throwing striations, grog "
            "temper mineral flecks, and soft kiln patina; bright warm bisque (~0.86-0.78-0.72), "
            "calibrated clay roughness (0.56-0.88), metallic 0.0."
        ),
    ),
    "fur": MaterialSpec(
        key="fur",
        full_size=1024,
        tile_size_m=0.35,
        tint_neutral=True,
        seed_offset=3233,
        recipe=(
            "Soft plush short-pile faux-fur with layered wavy clumps, fine silky guard hairs, "
            "and soft brushed undercoat; neutral warm ivory (~0.88-0.87-0.85), plush fiber "
            "roughness (0.72-0.95), metallic 0.0."
        ),
    ),
    "denim": MaterialSpec(
        key="denim",
        full_size=1024,
        tile_size_m=0.32,
        tint_neutral=True,
        seed_offset=3337,
        recipe=(
            "3/1 right-hand diagonal twill ring-spun cotton denim with warp/weft yarn slubs, "
            "subtle washed highlights, and two-tone thread contrast; neutral slate-ivory "
            "(~0.85-0.87-0.90), woven textile roughness (0.76-0.93), metallic 0.0."
        ),
    ),
    "ice": MaterialSpec(
        key="ice",
        full_size=1024,
        tile_size_m=1.40,
        tint_neutral=True,
        seed_offset=3449,
        recipe=(
            "Glazed crystalline frozen ice sheet with faceted crystal plates, sharp frosted "
            "subsurface fracture veins, and undulating ice ripples; bright crystal ice "
            "(~0.88-0.95-0.99), glazed-vs-frosted roughness (0.05-0.46), metallic 0.0."
        ),
    ),
}

MATERIAL_ORDER: Tuple[str, ...] = tuple(MATERIAL_SPECS.keys())


# ---------------------------------------------------------------------------
# Core Periodic Math & Procedural Primitives
# ---------------------------------------------------------------------------

def clamp01(x: np.ndarray) -> np.ndarray:
    return np.clip(x, 0.0, 1.0, dtype=np.float32)


def smoothstep(edge0, edge1, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / np.maximum(edge1 - edge0, np.float32(1e-8)), 0.0, 1.0)
    return (t * t * (3.0 - 2.0 * t)).astype(np.float32)


def nyquist_weight(freq: float, size: int) -> float:
    """Smooth anti-aliasing rolloff for frequencies approaching Nyquist."""
    ratio = freq / float(size)
    if ratio <= 0.18:
        return 1.0
    if ratio >= 0.45:
        return 0.0
    t = (ratio - 0.18) / (0.45 - 0.18)
    return float(1.0 - t * t * (3.0 - 2.0 * t))


def periodic_gaussian_blur(
    img: np.ndarray,
    sigma_x: float,
    sigma_y: Optional[float] = None,
) -> np.ndarray:
    """Exact periodic (toroidal) Gaussian blur via 2D real FFT."""
    if sigma_y is None:
        sigma_y = sigma_x
    if sigma_x <= 1e-4 and sigma_y <= 1e-4:
        return img.astype(np.float32, copy=True)

    h, w = img.shape
    ky = np.fft.fftfreq(h).astype(np.float32)
    kx = np.fft.rfftfreq(w).astype(np.float32)
    two_pi_sq = np.float32(2.0 * math.pi * math.pi)
    filt_y = np.exp(-two_pi_sq * (sigma_y * sigma_y) * (ky * ky))
    filt_x = np.exp(-two_pi_sq * (sigma_x * sigma_x) * (kx * kx))

    spec = np.fft.rfft2(img.astype(np.float32))
    spec *= filt_y[:, None]
    spec *= filt_x[None, :]
    out = np.fft.irfft2(spec, s=(h, w))
    return out.astype(np.float32)


def periodic_perlin(
    size: int,
    fx: int,
    fy: int,
    rng: np.random.Generator,
) -> np.ndarray:
    """Exact 2D periodic gradient (Perlin) noise normalized roughly to [-1, 1]."""
    fx = max(1, int(fx))
    fy = max(1, int(fy))

    angles = rng.uniform(0.0, 2.0 * math.pi, size=(fy, fx)).astype(np.float32)
    gx = np.cos(angles)
    gy = np.sin(angles)

    u = (np.arange(size, dtype=np.float32) * (fx / float(size)))
    v = (np.arange(size, dtype=np.float32) * (fy / float(size)))

    x0 = np.floor(u).astype(np.int32) % fx
    x1 = (x0 + 1) % fx
    tx = (u - np.floor(u)).astype(np.float32)
    tx1 = tx - 1.0
    sx = tx * tx * tx * (tx * (tx * 6.0 - 15.0) + 10.0)

    y0 = np.floor(v).astype(np.int32) % fy
    y1 = (y0 + 1) % fy
    ty = (v - np.floor(v)).astype(np.float32)
    ty1 = ty - 1.0
    sy = ty * ty * ty * (ty * (ty * 6.0 - 15.0) + 10.0)

    n00 = gx[y0[:, None], x0[None, :]] * tx[None, :] + gy[y0[:, None], x0[None, :]] * ty[:, None]
    n10 = gx[y0[:, None], x1[None, :]] * tx1[None, :] + gy[y0[:, None], x1[None, :]] * ty[:, None]
    nx0 = n00 + sx[None, :] * (n10 - n00)
    del n00, n10

    n01 = gx[y1[:, None], x0[None, :]] * tx[None, :] + gy[y1[:, None], x0[None, :]] * ty1[:, None]
    n11 = gx[y1[:, None], x1[None, :]] * tx1[None, :] + gy[y1[:, None], x1[None, :]] * ty1[:, None]
    nx1 = n01 + sx[None, :] * (n11 - n01)
    del n01, n11

    out = nx0 + sy[:, None] * (nx1 - nx0)
    return (out * np.float32(1.41421356)).astype(np.float32)


def periodic_fbm(
    size: int,
    base_fx: int,
    base_fy: int,
    octaves: int,
    rng: np.random.Generator,
    persistence: float = 0.5,
    lacunarity: int = 2,
    ridge: bool = False,
) -> np.ndarray:
    """Band-limited periodic fBm in [0, 1] with smooth Nyquist rolloff."""
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    fx = max(1, int(base_fx))
    fy = max(1, int(base_fy))

    for _ in range(octaves):
        w = nyquist_weight(max(fx, fy), size)
        if w <= 1e-4:
            # Consume deterministic RNG state so lower-res previews match phase
            _ = rng.uniform(0.0, 1.0, size=(1,))
            fx *= lacunarity
            fy *= lacunarity
            amp *= persistence
            continue

        n = periodic_perlin(size, fx, fy, rng)
        if ridge:
            n = 1.0 - np.abs(n)
            n = n * n
        else:
            n = 0.5 * n + 0.5
        eff = np.float32(amp * w)
        acc += eff * n
        norm += float(eff)
        fx *= lacunarity
        fy *= lacunarity
        amp *= persistence

    if norm > 1e-6:
        acc /= np.float32(norm)
    return clamp01(acc)


def periodic_highfreq_noise(
    size: int,
    sigma_x_frac: float,
    sigma_y_frac: float,
    rng: np.random.Generator,
) -> np.ndarray:
    """Fast resolution-calibrated periodic band-limited Gaussian noise in [-1, 1]."""
    white = rng.standard_normal((size, size)).astype(np.float32)
    sx = max(0.6, sigma_x_frac * size)
    sy = max(0.6, sigma_y_frac * size)
    blurred = periodic_gaussian_blur(white, sx, sy)
    std = float(np.std(blurred))
    if std > 1e-6:
        blurred /= np.float32(std * 2.5)
    return np.clip(blurred, -1.0, 1.0).astype(np.float32)


def periodic_worley(
    size: int,
    fx: int,
    fy: int,
    rng: np.random.Generator,
    jitter: float = 0.90,
) -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Exact 2D periodic cellular (Worley) noise.

    Returns (f1, f2, cell_id) where f1/f2 are Euclidean distances in cell units
    and cell_id is a deterministic float in [0, 1) per cell.
    """
    fx = max(2, int(fx))
    fy = max(2, int(fy))

    px = 0.5 + (rng.random((fy, fx), dtype=np.float32) - 0.5) * np.float32(jitter)
    py = 0.5 + (rng.random((fy, fx), dtype=np.float32) - 0.5) * np.float32(jitter)
    cid_table = rng.random((fy, fx), dtype=np.float32)

    u = (np.arange(size, dtype=np.float32) * (fx / float(size)))
    v = (np.arange(size, dtype=np.float32) * (fy / float(size)))

    cx = np.floor(u).astype(np.int32) % fx
    cy = np.floor(v).astype(np.int32) % fy
    fu = (u - np.floor(u)).astype(np.float32)
    fv = (v - np.floor(v)).astype(np.float32)

    d1 = np.full((size, size), 1e9, dtype=np.float32)
    d2 = np.full((size, size), 1e9, dtype=np.float32)
    best_id = np.zeros((size, size), dtype=np.float32)

    for oy in (-1, 0, 1):
        ny = (cy + oy) % fy
        for ox in (-1, 0, 1):
            nx = (cx + ox) % fx
            dx = (np.float32(ox) + px[ny[:, None], nx[None, :]]) - fu[None, :]
            dy = (np.float32(oy) + py[ny[:, None], nx[None, :]]) - fv[:, None]
            dist2 = dx * dx + dy * dy

            mask1 = dist2 < d1
            # Update second closest before overwriting closest
            d2 = np.where(mask1, d1, np.minimum(d2, dist2))
            d1 = np.where(mask1, dist2, d1)
            best_id = np.where(mask1, cid_table[ny[:, None], nx[None, :]], best_id)

    return np.sqrt(d1), np.sqrt(d2), best_id


def periodic_warp(field: np.ndarray, shift_x: np.ndarray, shift_y: np.ndarray) -> np.ndarray:
    """Bilinear periodic resampling of `field` displaced by normalized shifts."""
    n = field.shape[0]
    grid = np.arange(n, dtype=np.float32)
    ux = (grid[None, :] + shift_x * np.float32(n)) % np.float32(n)
    vy = (grid[:, None] + shift_y * np.float32(n)) % np.float32(n)

    x0 = np.floor(ux).astype(np.int32) % n
    y0 = np.floor(vy).astype(np.int32) % n
    x1 = (x0 + 1) % n
    y1 = (y0 + 1) % n

    fx = ux - np.floor(ux)
    fy = vy - np.floor(vy)

    c00 = field[y0, x0]
    c10 = field[y0, x1]
    c01 = field[y1, x0]
    c11 = field[y1, x1]
    top = c00 + fx * (c10 - c00)
    bot = c01 + fx * (c11 - c01)
    return (top + fy * (bot - top)).astype(np.float32)


def blit_periodic_zbuf(
    y0: int,
    x0: int,
    patch_h: np.ndarray,
    patch_alpha: np.ndarray,
    patch_rgb: np.ndarray,
    patch_rough: np.ndarray,
    dst_h: np.ndarray,
    dst_rgb: np.ndarray,
    dst_rough: np.ndarray,
) -> None:
    """Wrap-around z-buffered periodic blitting using contiguous slices."""
    n = dst_h.shape[0]
    ph, pw = patch_h.shape

    y_start = y0 % n
    x_start = x0 % n

    y_splits: List[Tuple[int, int, int, int]] = []
    if y_start + ph <= n:
        y_splits.append((y_start, y_start + ph, 0, ph))
    else:
        first = n - y_start
        y_splits.append((y_start, n, 0, first))
        rem = ph - first
        if rem > 0:
            y_splits.append((0, min(rem, n), first, first + min(rem, n)))

    x_splits: List[Tuple[int, int, int, int]] = []
    if x_start + pw <= n:
        x_splits.append((x_start, x_start + pw, 0, pw))
    else:
        first = n - x_start
        x_splits.append((x_start, n, 0, first))
        rem = pw - first
        if rem > 0:
            x_splits.append((0, min(rem, n), first, first + min(rem, n)))

    for dy0, dy1, py0, py1 in y_splits:
        for dx0, dx1, px0, px1 in x_splits:
            sub_a = patch_alpha[py0:py1, px0:px1]
            sub_h = patch_h[py0:py1, px0:px1]
            cur_h = dst_h[dy0:dy1, dx0:dx1]

            # Composite where patch is visible and higher than existing surface
            mask = (sub_a > 0.02) & (sub_h >= cur_h)
            if not np.any(mask):
                continue

            w = np.where(mask, sub_a, np.float32(0.0))
            inv_w = np.float32(1.0) - w
            dst_h[dy0:dy1, dx0:dx1] = cur_h * inv_w + sub_h * w
            dst_rough[dy0:dy1, dx0:dx1] = (
                dst_rough[dy0:dy1, dx0:dx1] * inv_w
                + patch_rough[py0:py1, px0:px1] * w
            )
            dst_rgb[dy0:dy1, dx0:dx1] = (
                dst_rgb[dy0:dy1, dx0:dx1] * inv_w[..., None]
                + patch_rgb[py0:py1, px0:px1] * w[..., None]
            )


# ---------------------------------------------------------------------------
# Shared PBR Map Derivation (OpenGL Normal, Isotropic AO, ORM, PNG I/O)
# ---------------------------------------------------------------------------

def height_to_normal_opengl(
    height_m: np.ndarray,
    tile_size_m: float,
    strength: float = 1.0,
) -> np.ndarray:
    """Derive OpenGL tangent-space normal (+X right, +Y up, +Z out) via periodic Scharr."""
    n = height_m.shape[0]
    px_m = float(tile_size_m) / float(n)

    # Periodic Scharr 3x3 kernels for rotationally isotropic gradients
    h_l = np.roll(height_m, 1, axis=1)
    h_r = np.roll(height_m, -1, axis=1)
    h_u = np.roll(height_m, 1, axis=0)
    h_d = np.roll(height_m, -1, axis=0)

    h_ul = np.roll(h_u, 1, axis=1)
    h_ur = np.roll(h_u, -1, axis=1)
    h_dl = np.roll(h_d, 1, axis=1)
    h_dr = np.roll(h_d, -1, axis=1)

    dh_dx_px = (
        3.0 * (h_ur - h_ul) + 10.0 * (h_r - h_l) + 3.0 * (h_dr - h_dl)
    ) / np.float32(32.0)
    dh_dy_img_px = (
        3.0 * (h_dl - h_ul) + 10.0 * (h_d - h_u) + 3.0 * (h_dr - h_ur)
    ) / np.float32(32.0)

    scale = np.float32(strength / max(px_m, 1e-8))
    dh_dx = dh_dx_px * scale
    dh_dy_img = dh_dy_img_px * scale

    # OpenGL tangent space: +X right, +Y up (-dy_img), +Z out
    nx = -dh_dx
    ny = dh_dy_img
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + np.float32(1.0))

    rgb = np.empty((n, n, 3), dtype=np.float32)
    rgb[..., 0] = 0.5 + 0.5 * (nx * inv_len)
    rgb[..., 1] = 0.5 + 0.5 * (ny * inv_len)
    rgb[..., 2] = 0.5 + 0.5 * inv_len
    return clamp01(rgb)


def height_to_ao(
    height_m: np.ndarray,
    tile_size_m: float,
    radii_fracs: Tuple[float, ...] = (0.004, 0.014, 0.040),
    weights: Tuple[float, ...] = (0.45, 0.35, 0.20),
    strength: float = 0.65,
    min_ao: float = 0.28,
) -> np.ndarray:
    """Isotropic multi-scale periodic cavity ambient occlusion (zero directional bias)."""
    n = height_m.shape[0]
    h_range = float(np.percentile(height_m, 99.0) - np.percentile(height_m, 1.0))
    ref_scale = max(h_range, tile_size_m * 1e-4)

    occ = np.zeros((n, size := n), dtype=np.float32)
    for r_frac, w in zip(radii_fracs, weights):
        sigma = max(0.75, r_frac * size)
        local_mean = periodic_gaussian_blur(height_m, sigma)
        cavity = np.clip((local_mean - height_m) / np.float32(ref_scale * 0.65), 0.0, 1.0)
        occ += np.float32(w) * cavity

    ao = 1.0 - np.float32(strength) * occ
    return np.clip(ao, min_ao, 1.0).astype(np.float32)


def pack_orm(ao: np.ndarray, roughness: np.ndarray, metallic: np.ndarray) -> np.ndarray:
    n = ao.shape[0]
    orm = np.empty((n, n, 3), dtype=np.float32)
    orm[..., 0] = clamp01(ao)
    orm[..., 1] = clamp01(roughness)
    orm[..., 2] = clamp01(metallic)
    return orm


def save_rgb_png(path: Path, rgb_float01: np.ndarray) -> None:
    arr = np.rint(np.clip(rgb_float01, 0.0, 1.0) * 255.0).astype(np.uint8)
    Image.fromarray(arr, mode="RGB").save(path, format="PNG", compress_level=6)


# ---------------------------------------------------------------------------
# Material Recipes (13 Physical Procedural Generators)
# ---------------------------------------------------------------------------

def gen_timber(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Warm pine boards with beveled periodic seams, annual rings, subtle knots & fine grain."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    num_rows = 6
    boards_per_row = 2
    row_v = v * num_rows
    row_idx = np.floor(row_v).astype(np.int32) % num_rows
    local_v = row_v - np.floor(row_v)

    # Staggered periodic horizontal joints per row
    row_offsets = np.array([0.00, 0.47, 0.19, 0.68, 0.33, 0.81], dtype=np.float32)
    row_offsets += rng.uniform(-0.04, 0.04, size=num_rows).astype(np.float32)
    row_offsets %= 1.0

    # Compute per-pixel board ID and local UV in [0, 1)
    u_shifted = (u[None, :] + row_offsets[row_idx, None]) % 1.0
    col_u = u_shifted * boards_per_row
    col_idx = np.floor(col_u).astype(np.int32) % boards_per_row
    local_u = (col_u - np.floor(col_u)).astype(np.float32)
    board_id = row_idx[:, None] * boards_per_row + col_idx
    num_boards = num_rows * boards_per_row

    # Per-board physical variation tables
    board_tone = rng.uniform(-0.055, 0.055, size=num_boards).astype(np.float32)
    board_warmth = rng.uniform(-0.025, 0.030, size=num_boards).astype(np.float32)
    board_height_step = rng.uniform(-0.00035, 0.00035, size=num_boards).astype(np.float32)
    board_ring_freq = rng.uniform(5.5, 9.5, size=num_boards).astype(np.float32)
    board_tilt = rng.uniform(-0.035, 0.035, size=num_boards).astype(np.float32)
    board_phase = rng.uniform(0.0, 2.0 * math.pi, size=num_boards).astype(np.float32)
    board_center_v = rng.uniform(0.15, 0.85, size=num_boards).astype(np.float32)
    board_rough_bias = rng.uniform(-0.035, 0.035, size=num_boards).astype(np.float32)

    # Shared seamless periodic noise fields for natural wood distortion
    warp_macro = periodic_fbm(size, 3, 6, 4, rng, persistence=0.55) - 0.5
    warp_mid = periodic_fbm(size, 6, 18, 3, rng, persistence=0.5) - 0.5
    fine_fiber = periodic_fbm(size, 6, 96, 4, rng, persistence=0.58)
    micro_pore = periodic_highfreq_noise(size, 0.009, 0.0008, rng)
    color_mottle = periodic_fbm(size, 4, 8, 3, rng)

    # Build annual growth rings (cathedral + straight pine grain) per board
    # Use periodic sin/cos of u_shifted so grain stays continuous across board tile wrap
    uu = u_shifted
    vv = local_v[:, None]

    # Subtle cathedral arch wave along board length (periodic in local_u within board)
    cathedral = (
        0.22 * np.sin(2.0 * math.pi * local_u + board_phase[board_id])
        + 0.11 * np.cos(4.0 * math.pi * local_u - 0.7 * board_phase[board_id])
    )
    dv = (vv - board_center_v[board_id]) + board_tilt[board_id] * (local_u - 0.5)
    ring_coord = (
        np.sqrt(dv * dv * 1.45 + 0.012) * board_ring_freq[board_id]
        + cathedral * 1.35
        + warp_macro * 1.15
        + warp_mid * 0.28
        + board_phase[board_id]
    )

    # Pine has wide golden earlywood and narrower crisp warm-amber latewood bands
    frac_ring = (ring_coord / (2.0 * math.pi)) % 1.0
    latewood = smoothstep(0.62, 0.86, frac_ring) * (1.0 - smoothstep(0.90, 0.99, frac_ring))
    secondary_ring = 0.5 + 0.5 * np.sin(ring_coord * 2.0 + warp_mid * 2.0)

    # Add subtle realistic pine pin-knots on a few boards (strictly inside board interiors)
    knot_mask = np.zeros((size, size), dtype=np.float32)
    knot_ring = np.zeros((size, size), dtype=np.float32)
    knot_boards = rng.choice(num_boards, size=4, replace=False)
    for kb in knot_boards:
        ku = float(rng.uniform(0.22, 0.78))
        kv = float(rng.uniform(0.28, 0.72))
        rx = float(rng.uniform(0.032, 0.052))
        ry = float(rng.uniform(0.095, 0.145))
        in_board = board_id == kb
        du_k = (local_u - ku) / rx
        dv_k = (vv - kv) / ry
        r_k = np.sqrt(du_k * du_k + dv_k * dv_k + 1e-6)
        core = np.where(in_board, 1.0 - smoothstep(0.35, 1.05, r_k), np.float32(0.0))
        halo = np.where(
            in_board,
            (0.5 + 0.5 * np.sin(r_k * 16.0)) * (1.0 - smoothstep(0.7, 1.85, r_k)),
            np.float32(0.0),
        )
        knot_mask = np.maximum(knot_mask, core)
        knot_ring = np.maximum(knot_ring, halo)

    # Board seams (beveled longitudinal + staggered butt joints)
    edge_v = np.minimum(local_v, 1.0 - local_v)[:, None]
    edge_u = np.minimum(local_u, 1.0 - local_u)
    # Physical seam widths (~4 mm longitudinal, ~3.5 mm butt joint)
    seam_v_half = 0.016
    seam_u_half = 0.0042
    bevel_v = smoothstep(seam_v_half, seam_v_half * 2.8, edge_v)
    bevel_u = smoothstep(seam_u_half, seam_u_half * 2.8, edge_u)
    board_face = bevel_v * bevel_u
    gap_v = 1.0 - smoothstep(0.0, seam_v_half, edge_v)
    gap_u = 1.0 - smoothstep(0.0, seam_u_half, edge_u)
    seam_gap = np.maximum(gap_v, gap_u)

    # Shared physical height field in meters
    height_m = (
        board_height_step[board_id] * board_face
        - np.float32(0.0032) * (1.0 - board_face)
        - np.float32(0.0018) * seam_gap
        - np.float32(0.00022) * latewood * board_face
        + np.float32(0.00018) * (fine_fiber - 0.5) * board_face
        + np.float32(0.00009) * micro_pore * board_face
        - np.float32(0.00028) * knot_mask * board_face
    ).astype(np.float32)

    # Rich warm pine albedo (sRGB flat, no directional lighting)
    earlywood_col = np.array([0.76, 0.59, 0.37], dtype=np.float32)
    latewood_col = np.array([0.52, 0.33, 0.17], dtype=np.float32)
    knot_col = np.array([0.27, 0.16, 0.09], dtype=np.float32)
    seam_col = np.array([0.22, 0.15, 0.09], dtype=np.float32)

    grain_mix = clamp01(
        latewood * 0.78
        + secondary_ring * 0.14
        + (fine_fiber - 0.5) * 0.22
        + knot_ring * 0.28
    )

    albedo = earlywood_col[None, None, :] * (1.0 - grain_mix[..., None]) + latewood_col[None, None, :] * grain_mix[..., None]

    # Per-board natural pine tone & subtle moisture/sapwood mottling
    tone = board_tone[board_id] + (color_mottle - 0.5) * 0.055 + micro_pore * 0.022
    warm = board_warmth[board_id]
    albedo[..., 0] += tone + warm * 0.8
    albedo[..., 1] += tone * 0.85 + warm * 0.25
    albedo[..., 2] += tone * 0.62 - warm * 0.35

    # Blend knots and recessed seam interiors
    albedo = albedo * (1.0 - knot_mask[..., None] * 0.85) + knot_col[None, None, :] * (knot_mask[..., None] * 0.85)
    seam_darken = clamp01((1.0 - board_face) * 0.55 + seam_gap * 0.75)
    albedo = albedo * (1.0 - seam_darken[..., None]) + seam_col[None, None, :] * seam_darken[..., None]
    albedo = clamp01(albedo)

    # Independent calibrated roughness recipe for planed outdoor pine
    roughness = (
        np.float32(0.58)
        - np.float32(0.09) * latewood
        + np.float32(0.09) * (1.0 - fine_fiber)
        + np.float32(0.04) * np.abs(micro_pore)
        - np.float32(0.08) * knot_mask
        + board_rough_bias[board_id]
        + np.float32(0.05) * (color_mottle - 0.5)
    )
    roughness = roughness * board_face + np.float32(0.86) * (1.0 - board_face)
    roughness = np.clip(roughness, 0.42, 0.94).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.22)
    ao = np.minimum(ao, 1.0 - np.float32(0.52) * seam_gap)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def _make_grass_blade_template(
    length_px: int,
    width_px: int,
    bend: float,
    angle_rad: float,
) -> Tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Generate a single curved elongated grass blade patch (alpha, profile_h, t_along, cross_u)."""
    ca = math.cos(angle_rad)
    sa = math.sin(angle_rad)

    # Compute tight oriented bounding box around the curved blade
    ts = np.linspace(0.0, 1.0, 11, dtype=np.float32)
    lx = ts * length_px
    ly = bend * (ts * ts) * length_px
    rx = lx * ca - ly * sa
    ry = lx * sa + ly * ca

    pad = max(2, int(math.ceil(width_px * 1.15)) + 2)
    xmin = int(math.floor(float(rx.min()))) - pad
    xmax = int(math.ceil(float(rx.max()))) + pad
    ymin = int(math.floor(float(ry.min()))) - pad
    ymax = int(math.ceil(float(ry.max()))) + pad

    xs = np.arange(xmin, xmax + 1, dtype=np.float32)
    ys = np.arange(ymin, ymax + 1, dtype=np.float32)
    gx, gy = np.meshgrid(xs, ys)

    # Rotate back into blade-local coordinates
    u_along = gx * ca + gy * sa
    v_perp = -gx * sa + gy * ca

    t = np.clip(u_along / max(float(length_px), 1.0), 0.0, 1.0)
    center_v = bend * (t * t) * length_px
    # Natural slender grass blade taper: steady base, fine pointed tip
    half_w = np.float32(0.5 * width_px) * np.power(np.maximum(1.0 - t * 0.94, 0.0), 0.72)
    half_w = np.maximum(half_w, np.float32(0.35))

    dist_v = np.abs(v_perp - center_v)
    in_len = smoothstep(-0.8, 0.8, u_along) * (1.0 - smoothstep(length_px - 1.2, length_px + 0.8, u_along))
    edge_soft = np.maximum(half_w * 0.22, np.float32(0.65))
    alpha = in_len * (1.0 - smoothstep(half_w - edge_soft, half_w + 0.65, dist_v))

    cross_u = np.clip((v_perp - center_v) / np.maximum(half_w, 1e-4), -1.0, 1.0)
    # Central midrib ridge + gentle arch height from base to tip
    midrib = 1.0 - np.abs(cross_u)
    venation = 0.5 + 0.5 * np.cos(cross_u * 3.0 * math.pi)
    arch_h = np.sin(t * math.pi * 0.78) * 0.80 + t * 0.25
    profile_h = arch_h + midrib * 0.14 + venation * 0.04
    return alpha.astype(np.float32), profile_h.astype(np.float32), t.astype(np.float32), cross_u.astype(np.float32)


def gen_grass(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Lush natural lawn with multi-layer periodic fine elongated grass blades."""
    # Rich dark soil & fine organic thatch underlayer
    soil_macro = periodic_fbm(size, 6, 6, 4, rng, persistence=0.55)
    thatch_fine = periodic_fbm(size, 24, 24, 3, rng, persistence=0.55)
    micro_soil = periodic_highfreq_noise(size, 0.005, 0.005, rng)

    dst_h = (
        np.float32(0.0015) * soil_macro
        + np.float32(0.0012) * thatch_fine
        + np.float32(0.0004) * micro_soil
    ).astype(np.float32)

    soil_dark = np.array([0.11, 0.13, 0.06], dtype=np.float32)
    thatch_col = np.array([0.24, 0.26, 0.11], dtype=np.float32)
    thatch_mix = clamp01(thatch_fine * 0.75 + soil_macro * 0.25)
    dst_rgb = (
        soil_dark[None, None, :] * (1.0 - thatch_mix[..., None])
        + thatch_col[None, None, :] * thatch_mix[..., None]
    ).astype(np.float32)
    dst_rough = np.clip(0.89 - 0.07 * thatch_fine + 0.03 * micro_soil, 0.80, 0.96).astype(np.float32)

    # Macro lushness variation across the lawn (subtle healthy chlorophyll patches)
    lush_patch = periodic_fbm(size, 3, 3, 3, rng)

    # Pre-build a rich bank of 72 curved elongated blade archetypes (varied angles, lengths, bends)
    num_templates = 72
    templates = []
    for i in range(num_templates):
        angle = (i / float(num_templates)) * 2.0 * math.pi + float(rng.uniform(-0.04, 0.04))
        len_frac = float(rng.uniform(0.055, 0.115))
        wid_frac = float(rng.uniform(0.0065, 0.0115))
        length_px = max(12, int(round(len_frac * size)))
        width_px = max(2, int(round(wid_frac * size)))
        bend = float(rng.uniform(-0.34, 0.34))
        templates.append(_make_grass_blade_template(length_px, width_px, bend, angle))

    # Stamp 4 progressive height layers of dense elongated blades (strictly periodic!)
    # Blade count is resolution-independent in normalized coverage so 256 & 4096 match closely.
    layers = [
        # (count, base_h_m, height_span_m, base_rgb, tip_rgb, rough_base, dry_prob)
        (950, 0.0035, 0.0055, np.array([0.10, 0.19, 0.06]), np.array([0.19, 0.32, 0.09]), 0.56, 0.14),
        (1150, 0.0070, 0.0075, np.array([0.13, 0.26, 0.07]), np.array([0.24, 0.41, 0.11]), 0.50, 0.07),
        (1050, 0.0115, 0.0085, np.array([0.16, 0.31, 0.08]), np.array([0.30, 0.49, 0.13]), 0.46, 0.04),
        (550, 0.0165, 0.0085, np.array([0.19, 0.36, 0.09]), np.array([0.36, 0.56, 0.15]), 0.43, 0.03),
    ]

    for count, base_h, span_h, base_c, tip_c, rough_base, dry_prob in layers:
        ys = rng.integers(0, size, size=count)
        xs = rng.integers(0, size, size=count)
        t_ids = rng.integers(0, num_templates, size=count)
        h_jit = rng.uniform(0.82, 1.18, size=count).astype(np.float32)
        hue_shift = rng.uniform(-0.035, 0.035, size=count).astype(np.float32)
        val_shift = rng.uniform(-0.04, 0.04, size=count).astype(np.float32)
        r_jit = rng.uniform(-0.04, 0.05, size=count).astype(np.float32)
        is_dry = rng.random(count) < dry_prob

        for idx in range(count):
            alpha, prof_h, t_along, cross_u = templates[int(t_ids[idx])]
            ph, pw = alpha.shape
            y0 = int(ys[idx]) - ph // 2
            x0 = int(xs[idx]) - pw // 2

            patch_h = np.float32(base_h) + prof_h * np.float32(span_h * h_jit[idx])

            if is_dry[idx]:
                c0 = np.array([0.29, 0.31, 0.13], dtype=np.float32)
                c1 = np.array([0.46, 0.44, 0.21], dtype=np.float32)
                r0 = np.float32(0.68)
            else:
                hs = hue_shift[idx]
                vs = val_shift[idx]
                c0 = np.clip(base_c + np.array([hs * 0.6 + vs, vs * 1.1, -hs * 0.3 + vs * 0.4]), 0.04, 0.85).astype(np.float32)
                c1 = np.clip(tip_c + np.array([hs * 0.9 + vs, vs * 1.2, -hs * 0.2 + vs * 0.4]), 0.06, 0.90).astype(np.float32)
                r0 = np.float32(rough_base + r_jit[idx])

            # Subtle central midrib brightness + chlorophyll base-to-tip gradient
            rib_tint = (1.0 - np.abs(cross_u)) * np.float32(0.035)
            patch_rgb = (
                c0[None, None, :] * (1.0 - t_along[..., None])
                + c1[None, None, :] * t_along[..., None]
                + rib_tint[..., None]
            )
            patch_rough = np.clip(
                r0 + np.float32(0.09) * t_along - np.float32(0.05) * (1.0 - np.abs(cross_u)),
                0.36,
                0.85,
            )

            blit_periodic_zbuf(
                y0, x0, patch_h, alpha, patch_rgb, patch_rough,
                dst_h, dst_rgb, dst_rough,
            )

    # Subtle macro lawn tint modulation & high-res leaf micro-texture
    micro_blade = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)
    dst_rgb[..., 0] += (lush_patch - 0.5) * 0.045 + micro_blade * 0.012
    dst_rgb[..., 1] += (lush_patch - 0.5) * 0.055 + micro_blade * 0.015
    dst_rgb[..., 2] += (lush_patch - 0.5) * 0.015
    dst_rgb = clamp01(dst_rgb)

    dst_h += np.float32(0.00018) * micro_blade
    dst_rough = np.clip(dst_rough + np.float32(0.03) * micro_blade, 0.38, 0.95).astype(np.float32)

    ao = height_to_ao(
        dst_h,
        spec.tile_size_m,
        radii_fracs=(0.003, 0.011, 0.032),
        strength=0.72,
        min_ao=0.25,
    )
    # Extra natural canopy depth occlusion in low thatch crevices
    h_norm = clamp01((dst_h - dst_h.min()) / max(float(dst_h.max() - dst_h.min()), 1e-6))
    ao = np.clip(ao * (0.62 + 0.38 * smoothstep(0.05, 0.55, h_norm)), 0.22, 1.0).astype(np.float32)
    metallic = np.zeros((size, size), dtype=np.float32)
    return dst_rgb, dst_h, ao, dst_rough, metallic


def gen_bark(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Weathered natural tree bark with anastomosing vertical fissures and flaky plates."""
    # Domain warp for organic vertical bark flow
    wx = (periodic_fbm(size, 3, 2, 4, rng, persistence=0.55) - 0.5) * 0.075
    wy = (periodic_fbm(size, 3, 4, 3, rng, persistence=0.50) - 0.5) * 0.035

    f1_a, f2_a, cid_a = periodic_worley(size, 14, 4, rng, jitter=0.92)
    f1_b, f2_b, _ = periodic_worley(size, 28, 7, rng, jitter=0.92)

    fissure_a = periodic_warp(clamp01(f2_a - f1_a), wx, wy)
    fissure_b = periodic_warp(clamp01(f2_b - f1_b), wx * 0.7, wy * 0.7)
    plate_id = periodic_warp(cid_a, wx, wy)

    # Vertical fibrous wood/bark striation + horizontal plate cracks
    fibers = periodic_fbm(size, 36, 8, 4, rng, persistence=0.6)
    horiz_cracks = periodic_fbm(size, 6, 26, 3, rng, persistence=0.55, ridge=True)
    lichen_noise = periodic_fbm(size, 7, 7, 4, rng, persistence=0.58)
    micro_grit = periodic_highfreq_noise(size, 0.0025, 0.0014, rng)

    # Primary deep furrows + terraced outer bark plates
    deep_ridge = smoothstep(0.04, 0.34, fissure_a)
    sec_ridge = smoothstep(0.05, 0.30, fissure_b)
    plate_step = (
        deep_ridge * 0.68
        + sec_ridge * 0.24
        + smoothstep(0.55, 0.85, horiz_cracks) * 0.08 * deep_ridge
    )
    # Terraced flaking profile
    plate_height = (
        plate_step
        + 0.08 * (plate_id - 0.5) * deep_ridge
        + 0.09 * (fibers - 0.5) * (0.35 + 0.65 * deep_ridge)
        + 0.025 * micro_grit
    )
    height_m = (plate_height * np.float32(0.018)).astype(np.float32)

    # Natural pine/oak bark color palette (no directional light)
    fissure_col = np.array([0.16, 0.12, 0.09], dtype=np.float32)
    inner_bark_col = np.array([0.31, 0.22, 0.16], dtype=np.float32)
    outer_plate_col = np.array([0.39, 0.34, 0.29], dtype=np.float32)
    lichen_col = np.array([0.46, 0.50, 0.42], dtype=np.float32)

    t_mid = smoothstep(0.12, 0.52, plate_step)
    t_top = smoothstep(0.45, 0.88, plate_step)
    albedo = fissure_col[None, None, :] * (1.0 - t_mid[..., None]) + inner_bark_col[None, None, :] * t_mid[..., None]
    albedo = albedo * (1.0 - t_top[..., None]) + outer_plate_col[None, None, :] * t_top[..., None]

    # Subtle per-plate variation & fine fibrous streaks
    var = (plate_id - 0.5) * 0.065 + (fibers - 0.5) * 0.06 + micro_grit * 0.025
    albedo[..., 0] += var
    albedo[..., 1] += var * 0.92
    albedo[..., 2] += var * 0.82

    # Subtle pale-sage lichen patches only on weathered upper ridge plates
    lichen_mask = smoothstep(0.66, 0.82, lichen_noise) * smoothstep(0.58, 0.82, deep_ridge) * 0.45
    albedo = albedo * (1.0 - lichen_mask[..., None]) + lichen_col[None, None, :] * lichen_mask[..., None]
    albedo = clamp01(albedo)

    # Dry matte organic bark roughness
    roughness = (
        np.float32(0.93)
        - np.float32(0.11) * t_top
        + np.float32(0.05) * (1.0 - fibers)
        + np.float32(0.04) * np.abs(micro_grit)
        + np.float32(0.05) * lichen_mask
    )
    roughness = np.clip(roughness, 0.74, 0.97).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.78, min_ao=0.20)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def _make_leaf_template(
    length_px: int,
    width_px: int,
    angle_rad: float,
    asym: float,
) -> Tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    """Generate a natural pointed-ovate broadleaf patch (alpha, profile_h, vein_mask, u_norm)."""
    ca = math.cos(angle_rad)
    sa = math.sin(angle_rad)

    diag = int(math.ceil(math.hypot(length_px, width_px))) + 4
    half = diag // 2 + 2
    xs = np.arange(-half, half + 1, dtype=np.float32)
    ys = np.arange(-half, half + 1, dtype=np.float32)
    gx, gy = np.meshgrid(xs, ys)

    u = (gx * ca + gy * sa) / max(float(length_px) * 0.5, 1.0)
    v = (-gx * sa + gy * ca) / max(float(width_px) * 0.5, 1.0)

    # Slight organic curvature along leaf centerline
    v_bent = v - asym * (u * u - 0.3)

    # Pointed ovate silhouette: wider near base-middle, tapering smoothly to tip
    u01 = np.clip(0.5 * (u + 1.0), 0.0, 1.0)
    envelope = np.sin(np.power(u01, 0.78) * math.pi)
    # Gentle organic leaf margin serration
    serr = 1.0 + 0.045 * np.sin(u01 * 22.0) * smoothstep(0.12, 0.30, u01) * (1.0 - smoothstep(0.82, 0.98, u01))
    half_w = envelope * serr

    inside = (u >= -1.02) & (u <= 1.02)
    dist_edge = np.abs(v_bent) - half_w
    aa = max(2.2 / max(float(width_px), 4.0), 0.035)
    alpha = np.where(inside, 1.0 - smoothstep(-aa, aa, dist_edge), np.float32(0.0))

    # Central midrib + angled pinnate lateral veins
    midrib = np.exp(-np.square(v_bent / 0.085)) * smoothstep(0.0, 0.1, u01) * (1.0 - smoothstep(0.88, 1.0, u01))
    vein_phase = (u01 * 7.5 - np.abs(v_bent) * 2.4) * math.pi
    lat_veins = np.power(np.maximum(0.0, np.cos(vein_phase)), 10.0) * (1.0 - np.abs(v_bent) * 0.65)
    vein_mask = clamp01(midrib * 0.95 + lat_veins * 0.42)

    # Natural leaf cupping + gentle dome + raised midrib
    edge_norm = np.clip(np.abs(v_bent) / np.maximum(half_w, 0.05), 0.0, 1.0)
    cup = (1.0 - edge_norm * edge_norm) * 0.45 + np.sin(u01 * math.pi) * 0.45
    profile_h = cup + midrib * 0.16 + lat_veins * 0.05
    return alpha.astype(np.float32), profile_h.astype(np.float32), vein_mask.astype(np.float32), u01.astype(np.float32)


def gen_foliage(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Dense irregular periodic overlapping broadleaf shrub/tree foliage canopy."""
    # Deep canopy shadow/twig backing bed
    bg_noise = periodic_fbm(size, 8, 8, 4, rng)
    dst_h = (bg_noise * np.float32(0.003)).astype(np.float32)
    dst_rgb = np.empty((size, size, 3), dtype=np.float32)
    dst_rgb[..., 0] = 0.06 + 0.04 * bg_noise
    dst_rgb[..., 1] = 0.12 + 0.07 * bg_noise
    dst_rgb[..., 2] = 0.04 + 0.03 * bg_noise
    dst_rough = np.clip(0.84 - 0.08 * bg_noise, 0.74, 0.90).astype(np.float32)

    # Build 64 irregular broadleaf templates
    num_templates = 64
    templates = []
    for i in range(num_templates):
        angle = (i / float(num_templates)) * 2.0 * math.pi + float(rng.uniform(-0.08, 0.08))
        len_px = max(14, int(round(float(rng.uniform(0.085, 0.145)) * size)))
        wid_px = max(8, int(round(len_px * float(rng.uniform(0.46, 0.64)))))
        asym = float(rng.uniform(-0.14, 0.14))
        templates.append(_make_leaf_template(len_px, wid_px, angle, asym))

    # 4 dense overlapping canopy layers (strictly periodic via toroidal blitting)
    layers = [
        (170, 0.005, 0.006, np.array([0.09, 0.20, 0.06]), np.array([0.14, 0.27, 0.08]), 0.48),
        (190, 0.011, 0.007, np.array([0.12, 0.27, 0.07]), np.array([0.19, 0.36, 0.09]), 0.43),
        (175, 0.017, 0.008, np.array([0.16, 0.34, 0.08]), np.array([0.24, 0.44, 0.11]), 0.39),
        (115, 0.024, 0.008, np.array([0.21, 0.41, 0.10]), np.array([0.30, 0.51, 0.13]), 0.36),
    ]

    for count, base_h, span_h, col_a, col_b, rough_base in layers:
        ys = rng.integers(0, size, size=count)
        xs = rng.integers(0, size, size=count)
        t_ids = rng.integers(0, num_templates, size=count)
        h_jit = rng.uniform(0.84, 1.18, size=count).astype(np.float32)
        c_mix = rng.random(count).astype(np.float32)
        hue_j = rng.uniform(-0.03, 0.03, size=count).astype(np.float32)
        r_jit = rng.uniform(-0.04, 0.05, size=count).astype(np.float32)

        for idx in range(count):
            alpha, prof_h, vein_mask, u01 = templates[int(t_ids[idx])]
            ph, pw = alpha.shape
            y0 = int(ys[idx]) - ph // 2
            x0 = int(xs[idx]) - pw // 2

            patch_h = np.float32(base_h) + prof_h * np.float32(span_h * h_jit[idx])
            leaf_col = (
                col_a * (1.0 - c_mix[idx]) + col_b * c_mix[idx]
                + np.array([hue_j[idx] * 0.8, hue_j[idx] * 0.4, -hue_j[idx] * 0.3])
            ).astype(np.float32)
            vein_col = np.clip(leaf_col * np.array([1.22, 1.18, 1.05], dtype=np.float32) + 0.03, 0.0, 0.92)

            # Subtle tip freshness gradient + distinct pale veins
            tip_boost = (u01 - 0.5) * np.float32(0.04)
            patch_rgb = (
                leaf_col[None, None, :] * (1.0 - vein_mask[..., None] * 0.45)
                + vein_col[None, None, :] * (vein_mask[..., None] * 0.45)
                + tip_boost[..., None]
            )
            patch_rough = np.clip(
                np.float32(rough_base + r_jit[idx]) + np.float32(0.11) * vein_mask,
                0.30,
                0.68,
            )

            blit_periodic_zbuf(
                y0, x0, patch_h, alpha, patch_rgb, patch_rough,
                dst_h, dst_rgb, dst_rough,
            )

    micro = periodic_highfreq_noise(size, 0.0028, 0.0028, rng)
    dst_rgb = clamp01(dst_rgb + micro[..., None] * 0.012)
    dst_h += np.float32(0.0002) * micro
    dst_rough = np.clip(dst_rough + np.float32(0.03) * micro, 0.32, 0.90).astype(np.float32)

    ao = height_to_ao(
        dst_h,
        spec.tile_size_m,
        radii_fracs=(0.005, 0.018, 0.048),
        strength=0.76,
        min_ao=0.22,
    )
    h_norm = clamp01((dst_h - dst_h.min()) / max(float(dst_h.max() - dst_h.min()), 1e-6))
    ao = np.clip(ao * (0.58 + 0.42 * smoothstep(0.05, 0.55, h_norm)), 0.20, 1.0).astype(np.float32)
    metallic = np.zeros((size, size), dtype=np.float32)
    return dst_rgb, dst_h, ao, dst_rough, metallic


def gen_shingles(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Architectural asphalt roof shingles with mineral granules and staggered periodic courses."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    num_courses = 8
    tabs_per_course = 5
    course_v = v * num_courses
    course_idx = np.floor(course_v).astype(np.int32) % num_courses
    local_v = (course_v - np.floor(course_v)).astype(np.float32)

    # Stagger each course periodically
    stagger = ((np.arange(num_courses, dtype=np.float32) * 0.41) % 1.0)
    u_shifted = (u[None, :] + stagger[course_idx, None]) % 1.0
    tab_u = u_shifted * tabs_per_course
    tab_idx = np.floor(tab_u).astype(np.int32) % tabs_per_course
    local_u = (tab_u - np.floor(tab_u)).astype(np.float32)

    shingle_id = course_idx[:, None] * tabs_per_course + tab_idx
    num_tabs = num_courses * tabs_per_course

    # Subtle per-tab tone, architectural thickness variation, and slight warp
    tab_val = rng.uniform(-0.055, 0.055, size=num_tabs).astype(np.float32)
    tab_warm = rng.uniform(-0.018, 0.022, size=num_tabs).astype(np.float32)
    tab_thick = rng.uniform(0.85, 1.18, size=num_tabs).astype(np.float32)
    tab_rough_j = rng.uniform(-0.035, 0.035, size=num_tabs).astype(np.float32)

    # Mineral aggregate granules (two scales of crisp stone grit + subtle weathering)
    f1_grit, f2_grit, grit_id = periodic_worley(size, min(220, max(44, size // 8)), min(220, max(44, size // 8)), rng, jitter=0.95)
    granule_bump = clamp01(1.0 - f1_grit * 1.15)
    fine_grit = periodic_highfreq_noise(size, 0.0018, 0.0018, rng)
    weathering = periodic_fbm(size, 5, 5, 4, rng)

    # Tab keyway slots & course overlap edges
    slot_half = 0.024
    edge_u = np.minimum(local_u, 1.0 - local_u)
    in_tab_x = smoothstep(slot_half * 0.55, slot_half * 1.45, edge_u)
    # Keyway only cuts through lower ~72% of course exposure (architectural lap)
    slot_cut = (1.0 - in_tab_x) * smoothstep(0.18, 0.30, local_v[:, None])

    # Crisp horizontal butt edge at bottom of each course (local_v near 1.0 -> wraps to 0.0)
    butt_edge = smoothstep(0.0, 0.055, local_v[:, None]) * (1.0 - smoothstep(0.955, 1.0, local_v[:, None]))
    # Overlapping wedge slope (thicker at bottom edge of each shingle)
    wedge = (0.35 + 0.65 * local_v[:, None]) * tab_thick[shingle_id]

    shingle_mask = clamp01(butt_edge * (1.0 - slot_cut))
    height_m = (
        np.float32(0.0052) * wedge * shingle_mask
        + np.float32(0.00075) * granule_bump * (0.35 + 0.65 * shingle_mask)
        + np.float32(0.00028) * fine_grit
        + np.float32(0.00060) * (weathering - 0.5)
    ).astype(np.float32)

    # Weathered charcoal / warm slate-brown architectural shingle albedo
    base_col = np.array([0.27, 0.26, 0.25], dtype=np.float32)
    slot_col = np.array([0.11, 0.11, 0.11], dtype=np.float32)

    albedo = np.broadcast_to(base_col, (size, size, 3)).astype(np.float32).copy()
    # Per-tab shade + multi-tone mineral granule speckles
    speckle = (grit_id - 0.5) * 0.11 + fine_grit * 0.045
    t_shift = tab_val[shingle_id] + (weathering - 0.5) * 0.045 + speckle
    tw = tab_warm[shingle_id]
    albedo[..., 0] += t_shift + tw * 0.9
    albedo[..., 1] += t_shift + tw * 0.35
    albedo[..., 2] += t_shift - tw * 0.5

    # Darken recessed keyways & asphalt under-lap
    recess = clamp01(1.0 - shingle_mask)
    albedo = albedo * (1.0 - recess[..., None] * 0.72) + slot_col[None, None, :] * (recess[..., None] * 0.72)
    albedo = clamp01(albedo)

    # Independent calibrated mineral-granule roughness (rough matte grit + slightly smoother tar slots)
    roughness = (
        np.float32(0.84)
        + np.float32(0.06) * (granule_bump - 0.5)
        + np.float32(0.05) * (grit_id - 0.5)
        + np.float32(0.03) * fine_grit
        + tab_rough_j[shingle_id]
    )
    roughness = roughness * shingle_mask + np.float32(0.74) * (1.0 - shingle_mask)
    roughness = np.clip(roughness, 0.70, 0.95).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.74, min_ao=0.22)
    ao = np.minimum(ao, 1.0 - np.float32(0.45) * recess)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_slide(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Neutral-albedo glossy-satin rotomolded HDPE playground slide plastic."""
    orange_peel = periodic_fbm(size, 6, 6, 4, rng, persistence=0.52)
    fine_pebble = periodic_fbm(size, 28, 28, 3, rng, persistence=0.5)
    # Subtle longitudinal slide-polish lanes & micro-scuffs along V
    polish_lanes = periodic_fbm(size, 18, 2, 4, rng, persistence=0.55)
    fine_streaks = periodic_highfreq_noise(size, 0.0022, 0.022, rng)
    micro_grain = periodic_highfreq_noise(size, 0.0025, 0.0025, rng)

    # Smooth HDPE surface height (very subtle orange-peel + delicate wear hairlines)
    height_m = (
        np.float32(0.00018) * (orange_peel - 0.5)
        + np.float32(0.000045) * (fine_pebble - 0.5)
        - np.float32(0.000032) * np.maximum(0.0, fine_streaks - 0.25)
        + np.float32(0.000015) * micro_grain
    ).astype(np.float32)

    # Strictly neutral light-gray albedo for clean playground color tinting
    luma = (
        np.float32(0.86)
        + np.float32(0.016) * (orange_peel - 0.5)
        + np.float32(0.010) * (polish_lanes - 0.5)
        + np.float32(0.006) * micro_grain
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Calibrated glossy-satin HDPE roughness (smoother polished lanes, slightly duller micro-scratches)
    scuff_mask = smoothstep(0.32, 0.78, fine_streaks)
    roughness = (
        np.float32(0.24)
        - np.float32(0.065) * (polish_lanes - 0.5)
        + np.float32(0.030) * (fine_pebble - 0.5)
        + np.float32(0.11) * scuff_mask
        + np.float32(0.018) * np.abs(micro_grain)
    )
    roughness = np.clip(roughness, 0.14, 0.42).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.18, min_ao=0.88)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_vinyl(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Neutral-albedo embossed soft PVC vinyl with fine leatherette pebble grain & subtle scrim."""
    # Gentle organic warp for leatherette embossing
    wx = (periodic_fbm(size, 5, 5, 3, rng) - 0.5) * 0.015
    wy = (periodic_fbm(size, 5, 5, 3, rng) - 0.5) * 0.015

    pebble_freq = min(140, max(36, size // 12))
    f1, f2, cid = periodic_worley(size, pebble_freq, pebble_freq, rng, jitter=0.90)
    edge_dist = periodic_warp(clamp01(f2 - f1), wx, wy)
    pebble_dome = smoothstep(0.02, 0.24, edge_dist) * (1.0 - 0.28 * clamp01(f1))

    # Faint periodic woven scrim backing impression underneath calendered vinyl
    u = np.arange(size, dtype=np.float32) / float(size)
    scrim_freq = min(96, max(24, size // 16))
    scrim = (
        0.5 * np.cos(2.0 * math.pi * scrim_freq * u[None, :])
        + 0.5 * np.cos(2.0 * math.pi * scrim_freq * u[:, None])
    ).astype(np.float32) * np.float32(nyquist_weight(scrim_freq, size))

    macro_sheen = periodic_fbm(size, 4, 4, 3, rng)
    micro_crepe = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)

    height_m = (
        np.float32(0.00042) * pebble_dome
        + np.float32(0.00004) * scrim
        + np.float32(0.00009) * (macro_sheen - 0.5)
        + np.float32(0.00002) * micro_crepe
    ).astype(np.float32)

    # Neutral light-gray albedo for player/prop tinting
    luma = (
        np.float32(0.845)
        + np.float32(0.028) * (pebble_dome - 0.5)
        + np.float32(0.010) * (macro_sheen - 0.5)
        + np.float32(0.006) * micro_crepe
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Calibrated PVC vinyl roughness: burnished pebble tops vs softer matte creases
    roughness = (
        np.float32(0.46)
        - np.float32(0.14) * pebble_dome
        + np.float32(0.045) * (macro_sheen - 0.5)
        + np.float32(0.025) * (cid - 0.5)
        + np.float32(0.018) * np.abs(micro_crepe)
    )
    roughness = np.clip(roughness, 0.26, 0.56).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.45, min_ao=0.68)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_anodized(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Neutral satin brushed & bead-blasted anodized aluminum."""
    # Fine anisotropic horizontal satin brush lines (periodic in both X and Y)
    brush_fine = periodic_highfreq_noise(size, 0.032, 0.0009, rng)
    brush_mid = periodic_highfreq_noise(size, 0.085, 0.0024, rng)
    # Subtle micro bead-blasted aluminum oxide texture
    bead_blast = periodic_highfreq_noise(size, 0.0020, 0.0020, rng)
    anodize_mottle = periodic_fbm(size, 4, 4, 3, rng)

    height_m = (
        np.float32(0.000042) * brush_fine
        + np.float32(0.000032) * brush_mid
        + np.float32(0.000028) * bead_blast
        + np.float32(0.000020) * (anodize_mottle - 0.5)
    ).astype(np.float32)

    # Neutral bright metallic aluminum base color (physically accurate & cleanly tintable)
    luma = (
        np.float32(0.83)
        + np.float32(0.022) * brush_fine
        + np.float32(0.016) * brush_mid
        + np.float32(0.014) * (anodize_mottle - 0.5)
        + np.float32(0.010) * bead_blast
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Calibrated satin anodized roughness
    roughness = (
        np.float32(0.30)
        + np.float32(0.045) * brush_fine
        + np.float32(0.025) * bead_blast
        + np.float32(0.035) * (anodize_mottle - 0.5)
    )
    roughness = np.clip(roughness, 0.22, 0.42).astype(np.float32)

    # Anodized aluminum: thin oxide film over metallic aluminum (0.88-0.94 metallic)
    metallic = np.clip(
        np.float32(0.91) - np.float32(0.025) * np.abs(bead_blast) + np.float32(0.015) * (anodize_mottle - 0.5),
        0.87,
        0.95,
    ).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.22, min_ao=0.86)
    return albedo, height_m, ao, roughness, metallic


def gen_pool(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Glazed ceramic mosaic swimming-pool tiles with pillowed bevels and matte grout."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    tiles_n = 12
    tu = u * tiles_n
    tv = v * tiles_n
    ix = np.floor(tu).astype(np.int32) % tiles_n
    iy = np.floor(tv).astype(np.int32) % tiles_n
    lu = (tu - np.floor(tu)).astype(np.float32)
    lv = (tv - np.floor(tv)).astype(np.float32)

    # Per-tile deterministic glaze variation & subtle seating tilt
    tile_tone = rng.uniform(-0.075, 0.075, size=(tiles_n, tiles_n)).astype(np.float32)
    tile_hue = rng.uniform(-0.045, 0.045, size=(tiles_n, tiles_n)).astype(np.float32)
    tile_h_off = rng.uniform(-0.00018, 0.00018, size=(tiles_n, tiles_n)).astype(np.float32)
    tile_r_off = rng.uniform(-0.020, 0.025, size=(tiles_n, tiles_n)).astype(np.float32)

    # Rounded square tile bevel & slight ceramic glaze pillowing
    grout_half = 0.052
    bevel_w = 0.065
    dx = np.maximum(np.abs(lu[None, :] - 0.5) - (0.5 - grout_half - bevel_w), 0.0)
    dy = np.maximum(np.abs(lv[:, None] - 0.5) - (0.5 - grout_half - bevel_w), 0.0)
    corner_d = np.sqrt(dx * dx + dy * dy)
    tile_mask = 1.0 - smoothstep(bevel_w * 0.25, bevel_w * 1.15, corner_d)
    grout_mask = 1.0 - tile_mask

    # Gentle glazed pillow convexity + subtle glaze ripple
    du_c = (lu[None, :] - 0.5) * 2.0
    dv_c = (lv[:, None] - 0.5) * 2.0
    pillow = clamp01(1.0 - 0.22 * (du_c * du_c + dv_c * dv_c))
    glaze_ripple = periodic_fbm(size, 18, 18, 3, rng)
    grout_grit = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)

    height_m = (
        tile_mask * (np.float32(0.0022) * pillow + tile_h_off[iy[:, None], ix[None, :]] + np.float32(0.00010) * glaze_ripple)
        + grout_mask * (np.float32(0.00022) * grout_grit)
    ).astype(np.float32)

    # Clean swimming-pool aqua-cerulean ceramic glaze + pale waterproof grout
    glaze_base = np.array([0.34, 0.67, 0.77], dtype=np.float32)
    grout_col = np.array([0.79, 0.82, 0.83], dtype=np.float32)

    tt = tile_tone[iy[:, None], ix[None, :]]
    th = tile_hue[iy[:, None], ix[None, :]]
    # Slight kiln glaze edge pooling near tile perimeter
    edge_pool = (1.0 - pillow) * 0.12
    tile_rgb = np.empty((size, size, 3), dtype=np.float32)
    tile_rgb[..., 0] = glaze_base[0] + tt * 0.85 - th * 0.6 - edge_pool * 0.45 + (glaze_ripple - 0.5) * 0.03
    tile_rgb[..., 1] = glaze_base[1] + tt * 0.95 + th * 0.55 - edge_pool * 0.25 + (glaze_ripple - 0.5) * 0.03
    tile_rgb[..., 2] = glaze_base[2] + tt * 0.75 + th * 0.25 - edge_pool * 0.15 + (glaze_ripple - 0.5) * 0.02

    grout_rgb = grout_col[None, None, :] + grout_grit[..., None] * 0.035
    albedo = clamp01(tile_rgb * tile_mask[..., None] + grout_rgb * grout_mask[..., None])

    # Strong realistic PBR contrast: glossy ceramic glaze (0.10-0.20) vs porous matte grout (0.76-0.88)
    glaze_r = np.clip(
        np.float32(0.14) + tile_r_off[iy[:, None], ix[None, :]] + np.float32(0.035) * (glaze_ripple - 0.5),
        0.09,
        0.22,
    )
    grout_r = np.clip(np.float32(0.83) + np.float32(0.045) * grout_grit, 0.74, 0.92)
    roughness = (glaze_r * tile_mask + grout_r * grout_mask).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.62, min_ao=0.38)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_chassis(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """First-person scale neutral injection-molded ABS blaster shell (VDI-24 bead-blast)."""
    # Multi-scale cast plastic EDM bead-blast pebble (band-limited so 256 & 4096 both look crisp)
    f_coarse = min(140, max(44, size // 24))
    f_fine = min(320, max(64, size // 12))
    f1_c, f2_c, cid_c = periodic_worley(size, f_coarse, f_coarse, rng, jitter=0.92)
    w_fine = nyquist_weight(f_fine, size)
    if w_fine > 0.05:
        f1_f, _, _ = periodic_worley(size, f_fine, f_fine, rng, jitter=0.94)
        pebble_fine = clamp01(1.0 - f1_f * 1.15) * np.float32(w_fine)
    else:
        pebble_fine = np.zeros((size, size), dtype=np.float32)

    pebble_coarse = smoothstep(0.02, 0.25, clamp01(f2_c - f1_c)) * (1.0 - 0.35 * clamp01(f1_c))
    # Subtle polymer mold flow undulation + delicate micro-sparkle grain
    mold_flow = periodic_fbm(size, 5, 5, 4, rng, persistence=0.52)
    micro_blast = periodic_highfreq_noise(size, 0.0014, 0.0014, rng)
    burnish_patch = periodic_fbm(size, 3, 3, 3, rng)

    # First-person physical micro-relief (tile = 0.20 m, VDI-24 grain ~0.04-0.08 mm)
    height_m = (
        np.float32(0.000075) * pebble_coarse
        + np.float32(0.000038) * pebble_fine
        + np.float32(0.000035) * (mold_flow - 0.5)
        + np.float32(0.000018) * micro_blast
    ).astype(np.float32)

    # Strictly neutral light-gray albedo for crisp player/blaster color tinting
    luma = (
        np.float32(0.855)
        + np.float32(0.015) * (pebble_coarse - 0.5)
        + np.float32(0.010) * (mold_flow - 0.5)
        + np.float32(0.006) * micro_blast
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Independent calibrated satin-matte ABS roughness:
    # Sleeker on rounded EDM pebble crowns, slightly diffuser in micro-valleys & handling zones
    roughness = (
        np.float32(0.45)
        - np.float32(0.075) * pebble_coarse
        - np.float32(0.025) * pebble_fine
        - np.float32(0.045) * (burnish_patch - 0.5)
        + np.float32(0.022) * (cid_c - 0.5)
        + np.float32(0.018) * np.abs(micro_blast)
    )
    roughness = np.clip(roughness, 0.32, 0.54).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.35, min_ao=0.76)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_grip(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """First-person scale neutral overmolded TPE rubber grip with micro-diamond nubs."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    # Periodic 45-degree diamond knurl lattice (integer frequency guarantees exact periodicity)
    freq = 28
    d1 = ((u[None, :] + v[:, None]) * freq) % 1.0
    d2 = ((u[None, :] - v[:, None]) * freq) % 1.0

    # Distance from center of each diamond cell
    c1 = np.abs(d1 - 0.5) * 2.0
    c2 = np.abs(d2 - 0.5) * 2.0
    pyr = np.maximum(c1, c2)

    # Tactile rounded-crown diamond nubs separated by crisp recessed grip channels
    nub_body = 1.0 - smoothstep(0.68, 0.94, pyr)
    nub_crown = clamp01(1.0 - np.power(pyr / 0.85, 2.2)) * nub_body

    # Fine vulcanized elastomer micro-stipple over both nubs and channels
    rubber_stipple = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)
    wear_var = periodic_fbm(size, 4, 4, 3, rng)

    height_m = (
        np.float32(0.00072) * nub_crown
        + np.float32(0.00018) * nub_body
        + np.float32(0.000045) * rubber_stipple
        + np.float32(0.000040) * (wear_var - 0.5)
    ).astype(np.float32)

    # Neutral light-mid gray albedo (tints cleanly to charcoal black OR team accent colors)
    luma = (
        np.float32(0.80)
        + np.float32(0.032) * (nub_crown - 0.4)
        + np.float32(0.012) * (wear_var - 0.5)
        + np.float32(0.010) * rubber_stipple
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Calibrated high-friction soft-touch TPE rubber roughness
    roughness = (
        np.float32(0.82)
        - np.float32(0.16) * nub_crown
        - np.float32(0.05) * (wear_var - 0.5)
        + np.float32(0.035) * np.abs(rubber_stipple)
    )
    roughness = np.clip(roughness, 0.56, 0.88).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.68, min_ao=0.35)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_fleece(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Neutral-albedo brushed polar fleece fabric with soft fiber nap and knit backing."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    # Gentle domain warp so knitted backing feels soft and organic, never rigid
    wx = (periodic_fbm(size, 5, 5, 3, rng) - 0.5) * 0.025
    wy = (periodic_fbm(size, 5, 5, 3, rng) - 0.5) * 0.025

    # Subtle underlying jersey weft-knit wales & courses
    knit_f = min(64, max(24, size // 16))
    knit = (
        0.55 * (0.5 + 0.5 * np.cos(2.0 * math.pi * knit_f * u[None, :]))
        + 0.45 * (0.5 + 0.5 * np.cos(2.0 * math.pi * knit_f * v[:, None]))
    ).astype(np.float32)
    knit = periodic_warp(knit, wx, wy)

    # Soft napped fleece tuft clusters (multi-scale pillowy fiber clumps)
    nap_macro = periodic_fbm(size, 10, 10, 4, rng, persistence=0.58)
    f1_tuft, _, cid_tuft = periodic_worley(size, min(56, max(24, size // 24)), min(56, max(24, size // 24)), rng, jitter=0.95)
    tuft_soft = periodic_gaussian_blur(clamp01(1.0 - f1_tuft * 1.05), max(0.8, size * 0.0035))

    # Multi-directional fine brushed micro-fibers (3 crossed anisotropic Gaussian noise fields)
    fib_a = periodic_highfreq_noise(size, 0.011, 0.0018, rng)
    fib_b = periodic_highfreq_noise(size, 0.0018, 0.011, rng)
    fib_c = periodic_warp(periodic_highfreq_noise(size, 0.008, 0.0022, rng), wx * 2.0, wy * 2.0)
    fiber_fuzz = (fib_a + fib_b + fib_c) * np.float32(1.0 / 3.0)

    height_m = (
        np.float32(0.00065) * tuft_soft
        + np.float32(0.00055) * (nap_macro - 0.5)
        + np.float32(0.00018) * (knit - 0.5)
        + np.float32(0.00022) * fiber_fuzz
    ).astype(np.float32)

    # Neutral off-white/light-gray albedo for player cloth tinting
    luma = (
        np.float32(0.865)
        + np.float32(0.032) * (tuft_soft - 0.5)
        + np.float32(0.022) * (nap_macro - 0.5)
        + np.float32(0.014) * fiber_fuzz
        + np.float32(0.010) * (cid_tuft - 0.5)
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Ultra-matte fuzzy textile roughness (0.84-0.96)
    roughness = (
        np.float32(0.91)
        - np.float32(0.045) * tuft_soft
        + np.float32(0.035) * (1.0 - nap_macro)
        + np.float32(0.025) * np.abs(fiber_fuzz)
    )
    roughness = np.clip(roughness, 0.83, 0.97).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.58, min_ao=0.50)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_foam(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """First-person scale neutral closed-cell EVA dart foam microstructure."""
    # Gentle organic domain warp so cellular bubbles look naturally foamed/extruded
    wx = (periodic_fbm(size, 5, 5, 3, rng) - 0.5) * 0.012
    wy = (periodic_fbm(size, 5, 5, 3, rng) - 0.5) * 0.012

    # Primary closed-cell foam bubbles & smaller interstitial micro-pores
    freq_a = min(130, max(38, size // 14))
    freq_b = min(240, max(54, size // 8))
    f1_a, f2_a, cid_a = periodic_worley(size, freq_a, freq_a, rng, jitter=0.92)
    f1_a = periodic_warp(f1_a, wx, wy)
    f2_a = periodic_warp(f2_a, wx, wy)

    # Smooth cupped micro-pores at cell centers surrounded by soft extruded foam walls
    wall_a = smoothstep(0.03, 0.28, clamp01(f2_a - f1_a))
    # Only a natural subset of surface bubbles are sliced open as visible micro-pores
    open_gate = smoothstep(0.32, 0.72, periodic_warp(cid_a, wx, wy))
    pore_a = (1.0 - smoothstep(0.05, 0.46, f1_a)) * (0.35 + 0.65 * open_gate)

    w_b = nyquist_weight(freq_b, size)
    if w_b > 0.05:
        f1_b, _, _ = periodic_worley(size, freq_b, freq_b, rng, jitter=0.95)
        pore_b = (1.0 - smoothstep(0.05, 0.42, f1_b)) * np.float32(w_b)
    else:
        pore_b = np.zeros((size, size), dtype=np.float32)

    # Subtle extruded dart-foam skin undulation & faint longitudinal draw lines
    foam_skin = periodic_fbm(size, 6, 6, 3, rng)
    extrude_streaks = periodic_highfreq_noise(size, 0.0022, 0.020, rng)
    micro_cell = periodic_highfreq_noise(size, 0.0018, 0.0018, rng)

    # First-person EVA foam relief (tile = 0.12 m -> pores ~0.12-0.25 mm deep, soft velvety walls)
    height_m = (
        np.float32(0.00018) * wall_a
        - np.float32(0.00024) * pore_a
        - np.float32(0.00010) * pore_b
        + np.float32(0.00009) * (foam_skin - 0.5)
        + np.float32(0.000025) * extrude_streaks
        + np.float32(0.000018) * micro_cell
    ).astype(np.float32)

    # Neutral off-white/light-gray albedo for vibrant neon dart/team color tinting
    luma = (
        np.float32(0.875)
        - np.float32(0.042) * pore_a
        - np.float32(0.018) * pore_b
        + np.float32(0.015) * (foam_skin - 0.5)
        + np.float32(0.008) * extrude_streaks
    )
    albedo = np.repeat(clamp01(luma)[..., None], 3, axis=2)

    # Calibrated velvety-matte EVA foam roughness:
    # Smooth extruded cell skins (0.66-0.74) vs matte recessed pore interiors (0.84-0.92)
    roughness = (
        np.float32(0.71)
        + np.float32(0.18) * pore_a
        + np.float32(0.07) * pore_b
        - np.float32(0.04) * (foam_skin - 0.5)
        - np.float32(0.02) * extrude_streaks
        + np.float32(0.02) * np.abs(micro_cell)
    )
    roughness = np.clip(roughness, 0.62, 0.93).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.55, min_ao=0.52)
    ao = np.minimum(ao, 1.0 - np.float32(0.24) * pore_a)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_concrete(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Clean power-troweled architectural concrete with mineral aggregate and micro-pores."""
    # Gentle multi-scale periodic cement-paste clouding & rotary trowel sweep (zero grid seams)
    warp_u = (periodic_fbm(size, 4, 4, 3, rng) - 0.5) * 0.085
    warp_v = (periodic_fbm(size, 4, 4, 3, rng) - 0.5) * 0.085
    paste_macro = periodic_warp(periodic_fbm(size, 4, 4, 4, rng), warp_u, warp_v)
    trowel_sweep = periodic_warp(periodic_fbm(size, 8, 5, 4, rng), warp_u * 1.45, warp_v * 1.45)

    # Multi-scale crushed limestone & quartz aggregate flecks (exposed just under cement cream)
    coarse_freq = min(64, max(20, size // 36))
    f1_peb, _, peb_id = periodic_worley(size, coarse_freq, coarse_freq, rng, jitter=0.92)
    pebble_exposed = (peb_id < 0.28).astype(np.float32)
    pebble = (1.0 - smoothstep(0.05, 0.28, f1_peb)) * pebble_exposed

    sand_freq = min(140, max(44, size // 16))
    f1_sand, _, sand_id = periodic_worley(size, sand_freq, sand_freq, rng, jitter=0.95)
    sand_grain = 1.0 - smoothstep(0.04, 0.36, f1_sand)

    # Sparse small troweled air-void pinholes
    pore_freq = min(44, max(16, size // 48))
    f1_pore, _, pore_id = periodic_worley(size, pore_freq, pore_freq, rng, jitter=0.90)
    pore_mask = (pore_id < 0.18).astype(np.float32)
    pinhole = (1.0 - smoothstep(0.025, 0.125, f1_pore)) * pore_mask

    fine_grit = periodic_highfreq_noise(size, 0.0021, 0.0021, rng)
    broom_line = periodic_highfreq_noise(size, 0.0014, 0.014, rng)

    height_m = (
        np.float32(0.00052) * (paste_macro - 0.5)
        + np.float32(0.00026) * (trowel_sweep - 0.5)
        + np.float32(0.00022) * pebble * (0.4 + 0.6 * peb_id)
        + np.float32(0.00017) * sand_grain
        + np.float32(0.000095) * fine_grit
        + np.float32(0.000045) * broom_line
        - np.float32(0.00046) * pinhole
    ).astype(np.float32)

    base_col = np.array([0.818, 0.815, 0.808], dtype=np.float32)
    warm_pebble = (peb_id - 0.14) * 0.055 * pebble
    tone = (
        np.float32(0.072) * (paste_macro - 0.5)
        + np.float32(0.044) * (trowel_sweep - 0.5)
        + np.float32(0.058) * sand_grain * (sand_id - 0.5)
        + np.float32(0.024) * fine_grit
        + np.float32(0.010) * broom_line
        - np.float32(0.068) * pinhole
    )
    albedo = np.empty((size, size, 3), dtype=np.float32)
    albedo[..., 0] = base_col[0] + tone + warm_pebble * 1.15 + np.float32(0.009) * (paste_macro - 0.5)
    albedo[..., 1] = base_col[1] + tone + warm_pebble * 0.85 + np.float32(0.004) * (paste_macro - 0.5)
    albedo[..., 2] = base_col[2] + tone - warm_pebble * 0.45 - np.float32(0.006) * (paste_macro - 0.5)
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.76)
        - np.float32(0.090) * (paste_macro - 0.5)
        - np.float32(0.055) * (trowel_sweep - 0.5)
        + np.float32(0.048) * sand_grain
        - np.float32(0.035) * pebble
        + np.float32(0.032) * np.abs(fine_grit)
        + np.float32(0.13) * pinhole
    )
    roughness = np.clip(roughness, 0.64, 0.92).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.64, min_ao=0.38)
    ao = np.minimum(ao, 1.0 - np.float32(0.20) * pinhole)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_plaster(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Fine hand-troweled mineral stucco and matte interior drywall plaster."""
    warp_u = (periodic_fbm(size, 4, 4, 3, rng) - 0.5) * 0.080
    warp_v = (periodic_fbm(size, 4, 4, 3, rng) - 0.5) * 0.080
    float_sweep = periodic_warp(periodic_fbm(size, 5, 5, 4, rng), warp_u, warp_v)
    trowel_lap = periodic_warp(periodic_fbm(size, 9, 6, 3, rng), warp_u * 1.3, warp_v * 1.3)

    sand_freq = min(180, max(44, size // 12))
    f1_sand, _, sand_id = periodic_worley(size, sand_freq, sand_freq, rng, jitter=0.95)
    sand_stipple = 1.0 - smoothstep(0.05, 0.36, f1_sand)
    fine_grain = periodic_highfreq_noise(size, 0.0018, 0.0018, rng)

    height_m = (
        np.float32(0.00038) * (float_sweep - 0.5)
        + np.float32(0.00018) * (trowel_lap - 0.5)
        + np.float32(0.00011) * sand_stipple
        + np.float32(0.000055) * fine_grain
    ).astype(np.float32)

    base_col = np.array([0.904, 0.899, 0.889], dtype=np.float32)
    tone = (
        np.float32(0.042) * (float_sweep - 0.5)
        + np.float32(0.026) * (trowel_lap - 0.5)
        + np.float32(0.024) * sand_stipple * (sand_id - 0.5)
        + np.float32(0.012) * fine_grain
    )
    albedo = np.empty((size, size, 3), dtype=np.float32)
    albedo[..., 0] = base_col[0] + tone + np.float32(0.005) * (float_sweep - 0.5)
    albedo[..., 1] = base_col[1] + tone + np.float32(0.003) * (float_sweep - 0.5)
    albedo[..., 2] = base_col[2] + tone - np.float32(0.004) * (float_sweep - 0.5)
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.83)
        - np.float32(0.060) * (float_sweep - 0.5)
        - np.float32(0.035) * (trowel_lap - 0.5)
        + np.float32(0.035) * sand_stipple
        + np.float32(0.024) * np.abs(fine_grain)
    )
    roughness = np.clip(roughness, 0.74, 0.91).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.45, min_ao=0.70)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_asphalt(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Crushed basalt and quartz mineral aggregate asphaltic road surface."""
    f1_a, f2_a, stone_id = periodic_worley(size, max(48, size // 12), max(48, size // 12), rng, jitter=0.92)
    facet_a = clamp01((f2_a - f1_a) * 1.45)
    stone_crown = smoothstep(np.float32(0.08), np.float32(0.46), facet_a) * smoothstep(np.float32(0.65), np.float32(0.18), f1_a)

    f1_b, f2_b, grit_id = periodic_worley(size, max(80, size // 7), max(80, size // 7), rng, jitter=0.95)
    stone_b = (1.0 - smoothstep(0.05, 0.36, f1_b)) * clamp01((f2_b - f1_b) * 1.3)

    macro_wave = periodic_fbm(size, 4, 4, 4, rng)
    bitumen_grain = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)

    height_m = (
        np.float32(0.00058) * stone_crown
        + np.float32(0.00028) * stone_b
        + np.float32(0.00026) * (macro_wave - 0.5)
        + np.float32(0.000095) * bitumen_grain
    ).astype(np.float32)

    binder_col = np.array([0.60, 0.61, 0.63], dtype=np.float32)
    mineral_var = (stone_id - 0.5) * 0.22 + (grit_id - 0.5) * 0.12
    tone = (
        np.float32(0.055) * (macro_wave - 0.5)
        + stone_crown * (np.float32(0.14) + np.float32(0.16) * (stone_id - 0.5))
        + stone_b * (np.float32(0.06) + np.float32(0.08) * (grit_id - 0.5))
        + np.float32(0.022) * bitumen_grain
    )
    albedo = np.empty((size, size, 3), dtype=np.float32)
    albedo[..., 0] = binder_col[0] + tone + mineral_var * 0.14
    albedo[..., 1] = binder_col[1] + tone + mineral_var * 0.08
    albedo[..., 2] = binder_col[2] + tone - mineral_var * 0.06
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.86)
        - np.float32(0.24) * stone_crown
        - np.float32(0.10) * stone_b
        - np.float32(0.04) * (macro_wave - 0.5)
        + np.float32(0.035) * np.abs(bitumen_grain)
    )
    roughness = np.clip(roughness, 0.54, 0.92).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.68, min_ao=0.40)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_tile(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """4x4 grid of satin ceramic architectural floor tiles with beveled seams and sanded grout."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    tiles_n = 4
    tu = u * tiles_n
    tv = v * tiles_n
    ix = np.floor(tu).astype(np.int32) % tiles_n
    iy = np.floor(tv).astype(np.int32) % tiles_n
    lu = (tu - np.floor(tu)).astype(np.float32)
    lv = (tv - np.floor(tv)).astype(np.float32)

    tile_tone = rng.uniform(-0.024, 0.024, size=(tiles_n, tiles_n)).astype(np.float32)
    tile_warm = rng.uniform(-0.010, 0.012, size=(tiles_n, tiles_n)).astype(np.float32)
    tile_h_off = rng.uniform(-0.00010, 0.00010, size=(tiles_n, tiles_n)).astype(np.float32)
    tile_r_off = rng.uniform(-0.018, 0.018, size=(tiles_n, tiles_n)).astype(np.float32)

    grout_half = 0.018
    bevel_w = 0.024
    dx = np.maximum(np.abs(lu[None, :] - 0.5) - (0.5 - grout_half - bevel_w), 0.0)
    dy = np.maximum(np.abs(lv[:, None] - 0.5) - (0.5 - grout_half - bevel_w), 0.0)
    corner_d = np.sqrt(dx * dx + dy * dy)
    tile_mask = 1.0 - smoothstep(bevel_w * 0.18, bevel_w * 1.10, corner_d)
    grout_mask = 1.0 - tile_mask

    fleck = periodic_fbm(size, 14, 14, 3, rng)
    mineral_speck = (periodic_highfreq_noise(size, 0.0028, 0.0028, rng) > 0.55).astype(np.float32)
    grout_grit = periodic_highfreq_noise(size, 0.0020, 0.0020, rng)

    height_m = (
        tile_mask * (np.float32(0.0016) + tile_h_off[iy[:, None], ix[None, :]] + np.float32(0.00008) * (fleck - 0.5))
        + grout_mask * (np.float32(0.00018) * grout_grit)
    ).astype(np.float32)

    tile_base = np.array([0.905, 0.900, 0.892], dtype=np.float32)
    grout_col = np.array([0.76, 0.755, 0.74], dtype=np.float32)
    tt = tile_tone[iy[:, None], ix[None, :]]
    tw = tile_warm[iy[:, None], ix[None, :]]
    tile_rgb = np.empty((size, size, 3), dtype=np.float32)
    tile_rgb[..., 0] = tile_base[0] + tt + tw + (fleck - 0.5) * 0.026 - mineral_speck * 0.045
    tile_rgb[..., 1] = tile_base[1] + tt + tw * 0.4 + (fleck - 0.5) * 0.024 - mineral_speck * 0.042
    tile_rgb[..., 2] = tile_base[2] + tt - tw * 0.5 + (fleck - 0.5) * 0.022 - mineral_speck * 0.038

    grout_rgb = grout_col[None, None, :] + grout_grit[..., None] * 0.028
    albedo = clamp01(tile_rgb * tile_mask[..., None] + grout_rgb * grout_mask[..., None])

    tile_rough = (
        np.float32(0.39)
        + tile_r_off[iy[:, None], ix[None, :]]
        + np.float32(0.045) * (fleck - 0.5)
    )
    grout_rough = np.float32(0.89) + np.float32(0.025) * grout_grit
    roughness = np.clip(tile_rough * tile_mask + grout_rough * grout_mask, 0.30, 0.94).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.60, min_ao=0.38)
    ao = np.minimum(ao, 1.0 - np.float32(0.24) * grout_mask)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_carpet(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Dense plush tufted loop-pile residential carpet with soft nap directionality."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    rows = 52
    cols = 52
    yv = v * rows
    row_idx = np.floor(yv).astype(np.int32) % rows
    stagger = (row_idx % 2) * 0.5
    xu = (u[None, :] * cols + stagger[:, None]) % cols

    dx = (xu - np.floor(xu)) - 0.5
    dy = (yv[:, None] - np.floor(yv[:, None])) - 0.5
    tuft_dist = np.sqrt(dx * dx + dy * dy)
    tuft_dome = clamp01(1.0 - smoothstep(0.08, 0.52, tuft_dist))

    tuft_col_idx = np.floor(xu).astype(np.int32) % cols
    tuft_var = rng.uniform(-0.045, 0.045, size=(rows, cols)).astype(np.float32)[row_idx[:, None], tuft_col_idx]
    nap_macro = periodic_fbm(size, 4, 4, 3, rng)
    fiber_twist = periodic_highfreq_noise(size, 0.0026, 0.0026, rng)

    height_m = (
        np.float32(0.0012) * tuft_dome
        + np.float32(0.00028) * (nap_macro - 0.5)
        + np.float32(0.00014) * fiber_twist
    ).astype(np.float32)

    base_col = np.array([0.885, 0.880, 0.870], dtype=np.float32)
    luma_off = (
        tuft_var * 0.75
        + np.float32(0.055) * (tuft_dome - 0.5)
        + np.float32(0.052) * (nap_macro - 0.5)
        + np.float32(0.022) * fiber_twist
    )
    albedo = clamp01(base_col[None, None, :] + luma_off[..., None])

    roughness = (
        np.float32(0.90)
        - np.float32(0.045) * tuft_dome
        - np.float32(0.035) * (nap_macro - 0.5)
        + np.float32(0.032) * np.abs(fiber_twist)
    )
    roughness = np.clip(roughness, 0.82, 0.96).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.45)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_fabric(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """2/2 twill upholstery linen with interlaced warp and weft yarn texture."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)
    UU, VV = np.meshgrid(u, v)

    threads = 64
    phase_u = UU * threads * 2.0 * math.pi
    phase_v = VV * threads * 2.0 * math.pi
    diag = np.sin((UU + VV) * (threads * 0.5) * 2.0 * math.pi)
    twill_mask = np.float32(0.5) + np.float32(0.5) * np.tanh(diag * 2.2)

    warp_ridge = np.float32(0.5) + np.float32(0.5) * np.cos(phase_u)
    weft_ridge = np.float32(0.5) + np.float32(0.5) * np.cos(phase_v)
    weave_height = warp_ridge * twill_mask + weft_ridge * (1.0 - twill_mask)

    slub_u = periodic_fbm(size, 6, 36, 2, rng)
    slub_v = periodic_fbm(size, 36, 6, 2, rng)
    yarn_fuzz = periodic_highfreq_noise(size, 0.0024, 0.0024, rng)
    macro_drape = periodic_fbm(size, 4, 4, 3, rng)

    height_m = (
        np.float32(0.00032) * weave_height
        + np.float32(0.00010) * ((slub_u - 0.5) * twill_mask + (slub_v - 0.5) * (1.0 - twill_mask))
        + np.float32(0.000065) * yarn_fuzz
        + np.float32(0.00014) * (macro_drape - 0.5)
    ).astype(np.float32)

    base_col = np.array([0.888, 0.882, 0.870], dtype=np.float32)
    thread_tone = (
        np.float32(0.055) * (weave_height - 0.5)
        + np.float32(0.036) * ((slub_u - 0.5) * twill_mask + (slub_v - 0.5) * (1.0 - twill_mask))
        + np.float32(0.030) * (macro_drape - 0.5)
        + np.float32(0.018) * yarn_fuzz
    )
    albedo = clamp01(base_col[None, None, :] + thread_tone[..., None])

    roughness = (
        np.float32(0.87)
        - np.float32(0.050) * (weave_height - 0.5)
        + np.float32(0.035) * np.abs(yarn_fuzz)
        - np.float32(0.025) * (macro_drape - 0.5)
    )
    roughness = np.clip(roughness, 0.78, 0.95).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.62, min_ao=0.52)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_rubber(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Vulcanized elastomer rubber with fine EDM micro-pebble grain and matte-satin mold relief."""
    pebble_freq = min(140, max(48, size // 8))
    f1_peb, f2_peb, peb_id = periodic_worley(size, pebble_freq, pebble_freq, rng, jitter=0.92)
    pebble = clamp01(1.0 - smoothstep(0.06, 0.44, f1_peb))
    edge_ridge = clamp01((f2_peb - f1_peb) * 1.6)

    mold_mottle = periodic_fbm(size, 6, 6, 3, rng)
    micro_elastomer = periodic_highfreq_noise(size, 0.0020, 0.0020, rng)

    height_m = (
        np.float32(0.00018) * pebble
        + np.float32(0.00008) * (1.0 - edge_ridge)
        + np.float32(0.00007) * (mold_mottle - 0.5)
        + np.float32(0.000035) * micro_elastomer
    ).astype(np.float32)

    base_luma = (
        np.float32(0.815)
        + np.float32(0.032) * (pebble - 0.5)
        + np.float32(0.022) * (peb_id - 0.5) * pebble
        + np.float32(0.024) * (mold_mottle - 0.5)
        + np.float32(0.012) * micro_elastomer
    )
    albedo = np.repeat(clamp01(base_luma)[..., None], 3, axis=2)

    roughness = (
        np.float32(0.68)
        - np.float32(0.09) * (pebble - 0.5)
        - np.float32(0.04) * (mold_mottle - 0.5)
        + np.float32(0.035) * np.abs(micro_elastomer)
    )
    roughness = np.clip(roughness, 0.55, 0.86).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.52, min_ao=0.60)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_rope(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Twisted 3-strand natural manila hemp rope cables with spun sisal fiber detail."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)
    UU, VV = np.meshgrid(u, v)

    ropes_n = 8
    tv = VV * ropes_n
    rope_idx = np.floor(tv).astype(np.int32) % ropes_n
    lv = (tv - np.floor(tv)).astype(np.float32)

    # Cylindrical rope envelope & 3 helical strands wrapping cleanly around u=[0, 1)
    rope_env = np.sqrt(clamp01(1.0 - np.square((lv - 0.5) * 2.0)))
    twist_angle = np.arcsin(np.clip((lv - 0.5) * 1.92, -0.98, 0.98))
    ply_phase = 2.0 * math.pi * (UU * 12.0 + twist_angle / (2.0 * math.pi) * 3.0)
    ply_wave = np.abs(np.sin(ply_phase * 0.5))
    ply_crown = np.power(ply_wave, 0.65)

    # Fine spun sisal fiber striations aligned along the twisted strand helix
    fiber_phase = 2.0 * math.pi * (UU * 54.0 + twist_angle / (2.0 * math.pi) * 14.0)
    fibers = np.float32(0.5) + np.float32(0.5) * np.cos(fiber_phase)
    rope_tone_var = rng.uniform(-0.04, 0.04, size=ropes_n).astype(np.float32)[rope_idx]
    hemp_fuzz = periodic_highfreq_noise(size, 0.0024, 0.0024, rng)
    weather = periodic_fbm(size, 6, 8, 3, rng)

    height_m = (
        np.float32(0.0036) * rope_env * (np.float32(0.55) + np.float32(0.45) * ply_crown)
        + np.float32(0.00028) * rope_env * fibers
        + np.float32(0.00009) * hemp_fuzz
    ).astype(np.float32)

    base_col = np.array([0.86, 0.78, 0.62], dtype=np.float32)
    fiber_shift = (
        rope_tone_var
        + np.float32(0.075) * (ply_crown - 0.5) * rope_env
        + np.float32(0.045) * (fibers - 0.5)
        + np.float32(0.035) * (weather - 0.5)
        + np.float32(0.020) * hemp_fuzz
        - np.float32(0.22) * (1.0 - rope_env)
    )
    albedo = np.empty((size, size, 3), dtype=np.float32)
    albedo[..., 0] = base_col[0] + fiber_shift * 1.0
    albedo[..., 1] = base_col[1] + fiber_shift * 0.92
    albedo[..., 2] = base_col[2] + fiber_shift * 0.78
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.84)
        - np.float32(0.055) * ply_crown * rope_env
        + np.float32(0.040) * (1.0 - rope_env)
        + np.float32(0.035) * np.abs(hemp_fuzz)
    )
    roughness = np.clip(roughness, 0.74, 0.95).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.28)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_thatch(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Layered golden treehouse reed thatch with staggered courses and straw bundles."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    courses = 6
    cv = v * courses
    course_idx = np.floor(cv).astype(np.int32) % courses
    local_v = (cv - np.floor(cv)).astype(np.float32)

    stems = 84
    stagger = ((np.arange(courses, dtype=np.float32) * 0.37) % 1.0)
    warp_u = (periodic_fbm(size, 6, 6, 3, rng) - 0.5) * 0.018
    su = ((u[None, :] + stagger[course_idx, None] + warp_u) % 1.0) * stems
    stem_idx = np.floor(su).astype(np.int32) % stems
    ls_u = (su - np.floor(su)).astype(np.float32)

    stem_id = course_idx[:, None] * stems + stem_idx
    total_stems = courses * stems
    stem_tone = rng.uniform(-0.075, 0.075, size=total_stems).astype(np.float32)[stem_id]
    stem_warm = rng.uniform(-0.025, 0.030, size=total_stems).astype(np.float32)[stem_id]
    stem_h = rng.uniform(0.70, 1.15, size=total_stems).astype(np.float32)[stem_id]
    stem_len = rng.uniform(0.86, 1.00, size=total_stems).astype(np.float32)[stem_id]

    reed_cylinder = clamp01(1.0 - np.square((ls_u - 0.5) * 2.0))
    course_wedge = smoothstep(0.0, 0.08, local_v[:, None]) * (0.35 + 0.65 * local_v[:, None])
    butt_cut = 1.0 - smoothstep(stem_len - 0.06, stem_len, local_v[:, None])

    # Subtle horizontal rattan binder cord holding upper reed lap
    lash_band = np.exp(-np.square((local_v[:, None] - 0.24) / 0.035))
    straw_fuzz = periodic_highfreq_noise(size, 0.0020, 0.0065, rng)

    height_m = (
        np.float32(0.0042) * course_wedge * butt_cut * (np.float32(0.55) + np.float32(0.45) * reed_cylinder * stem_h)
        + np.float32(0.0014) * lash_band
        + np.float32(0.00018) * straw_fuzz
    ).astype(np.float32)

    base_col = np.array([0.82, 0.69, 0.42], dtype=np.float32)
    albedo = np.empty((size, size, 3), dtype=np.float32)
    tone = stem_tone + np.float32(0.065) * (reed_cylinder - 0.5) + np.float32(0.030) * straw_fuzz - np.float32(0.16) * (1.0 - course_wedge * butt_cut)
    albedo[..., 0] = base_col[0] + tone + stem_warm * 0.9 - lash_band * 0.14
    albedo[..., 1] = base_col[1] + tone * 0.94 + stem_warm * 0.35 - lash_band * 0.16
    albedo[..., 2] = base_col[2] + tone * 0.72 - stem_warm * 0.45 - lash_band * 0.18
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.83)
        - np.float32(0.055) * reed_cylinder
        + np.float32(0.065) * (1.0 - course_wedge * butt_cut)
        + np.float32(0.035) * np.abs(straw_fuzz)
    )
    roughness = np.clip(roughness, 0.72, 0.95).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.30)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_mulch(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Overlapping shredded cedar playground woodchips with fibrous bark grain."""
    # Layer 1 (horizontal bias), Layer 2 (vertical bias), Layer 3 (diagonal micro-chips)
    f1_a, f2_a, id_a = periodic_worley(size, 12, 28, rng, jitter=0.92)
    f1_b, f2_b, id_b = periodic_worley(size, 28, 12, rng, jitter=0.92)
    f1_c, f2_c, id_c = periodic_worley(size, 20, 20, rng, jitter=0.95)

    edge_a = smoothstep(np.float32(0.03), np.float32(0.18), f2_a - f1_a) * (np.float32(0.55) + np.float32(0.45) * id_a)
    edge_b = smoothstep(np.float32(0.03), np.float32(0.18), f2_b - f1_b) * (np.float32(0.55) + np.float32(0.45) * id_b)
    edge_c = smoothstep(np.float32(0.04), np.float32(0.20), f2_c - f1_c) * (np.float32(0.50) + np.float32(0.50) * id_c)

    h_a = edge_a * (np.float32(0.75) + np.float32(0.25) * id_a)
    h_b = edge_b * (np.float32(0.75) + np.float32(0.25) * id_b)
    h_c = edge_c * (np.float32(0.70) + np.float32(0.25) * id_c)

    top_id = np.where(h_a >= h_b, id_a, id_b)
    top_h = np.maximum(h_a, h_b)
    top_id = np.where(h_c > top_h, id_c, top_id)
    top_h = np.maximum(top_h, h_c)

    fiber_u = periodic_highfreq_noise(size, 0.0018, 0.022, rng)
    fiber_v = periodic_highfreq_noise(size, 0.022, 0.0018, rng)
    fiber = np.where(h_a >= h_b, fiber_u, fiber_v)
    bark_speck = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)
    pocket = smoothstep(np.float32(0.05), np.float32(0.35), top_h)

    height_m = (
        np.float32(0.0044) * top_h
        + np.float32(0.00035) * fiber * pocket
        + np.float32(0.00014) * bark_speck
    ).astype(np.float32)

    base_col = np.array([0.81, 0.74, 0.65], dtype=np.float32)
    chip_var = (top_id - 0.5) * 0.16
    tone = chip_var + np.float32(0.042) * fiber + np.float32(0.024) * bark_speck - np.float32(0.22) * (1.0 - pocket)
    albedo = np.empty((size, size, 3), dtype=np.float32)
    albedo[..., 0] = base_col[0] + tone + chip_var * 0.18
    albedo[..., 1] = base_col[1] + tone * 0.96
    albedo[..., 2] = base_col[2] + tone * 0.88 - chip_var * 0.12
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.86)
        - np.float32(0.04) * top_h
        + np.float32(0.045) * np.abs(fiber)
        + np.float32(0.06) * (1.0 - pocket)
    )
    roughness = np.clip(roughness, 0.76, 0.95).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.76, min_ao=0.22)
    ao = np.minimum(ao, np.float32(0.32) + np.float32(0.68) * pocket)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_sand(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Wind-rippled playbox and desert silica sand with crisp quartz micro-grains."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)
    UU, VV = np.meshgrid(u, v)

    ripple_warp = (periodic_fbm(size, 4, 4, 4, rng) - 0.5) * 0.42
    cross_warp = (periodic_fbm(size, 6, 3, 3, rng) - 0.5) * 0.22
    phase_a = 2.0 * math.pi * ((UU * 4.0 + VV * 1.0) + ripple_warp)
    phase_b = 2.0 * math.pi * ((UU * 2.0 + VV * 3.0) + cross_warp)
    ripple = (
        np.float32(0.65) * (np.float32(0.5) + np.float32(0.5) * np.sin(phase_a + np.float32(0.28) * np.sin(phase_a)))
        + np.float32(0.35) * (np.float32(0.5) + np.float32(0.5) * np.sin(phase_b))
    )
    dune_macro = periodic_fbm(size, 3, 3, 4, rng)

    grain_freq = min(220, max(56, size // 6))
    f1_sand, _, sand_id = periodic_worley(size, grain_freq, grain_freq, rng, jitter=0.95)
    grains = 1.0 - smoothstep(0.05, 0.42, f1_sand)
    fine_quartz = periodic_highfreq_noise(size, 0.0018, 0.0018, rng)

    height_m = (
        np.float32(0.0016) * ripple
        + np.float32(0.0013) * (dune_macro - 0.5)
        + np.float32(0.00018) * grains
        + np.float32(0.00009) * fine_quartz
    ).astype(np.float32)

    base_col = np.array([0.93, 0.87, 0.72], dtype=np.float32)
    tone = (
        np.float32(0.032) * (ripple - 0.5)
        + np.float32(0.036) * (dune_macro - 0.5)
        + np.float32(0.052) * grains * (sand_id - 0.5)
        + np.float32(0.025) * fine_quartz
    )
    albedo = np.empty((size, size, 3), dtype=np.float32)
    albedo[..., 0] = base_col[0] + tone
    albedo[..., 1] = base_col[1] + tone * 0.94
    albedo[..., 2] = base_col[2] + tone * 0.80
    albedo = clamp01(albedo)

    sparkle = (grains > 0.75).astype(np.float32) * (sand_id > 0.65).astype(np.float32)
    roughness = (
        np.float32(0.83)
        - np.float32(0.035) * (ripple - 0.5)
        + np.float32(0.04) * np.abs(fine_quartz)
        - np.float32(0.14) * sparkle
    )
    roughness = np.clip(roughness, 0.66, 0.91).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.58, min_ao=0.54)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_brick(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Running-bond architectural clay bricks with beveled edges and sanded mortar."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)

    rows = 8
    cols = 4
    rv = v * rows
    row_idx = np.floor(rv).astype(np.int32) % rows
    lv = (rv - np.floor(rv)).astype(np.float32)

    stagger = (row_idx % 2) * 0.5
    bu = ((u[None, :] * cols + stagger[:, None]) % cols)
    col_idx = np.floor(bu).astype(np.int32) % cols
    lu = (bu - np.floor(bu)).astype(np.float32)

    brick_id = row_idx[:, None] * cols + col_idx
    total_bricks = rows * cols
    b_tone = rng.uniform(-0.075, 0.075, size=total_bricks).astype(np.float32)[brick_id]
    b_warm = rng.uniform(-0.028, 0.032, size=total_bricks).astype(np.float32)[brick_id]
    b_h = rng.uniform(-0.00028, 0.00028, size=total_bricks).astype(np.float32)[brick_id]
    b_r = rng.uniform(-0.035, 0.035, size=total_bricks).astype(np.float32)[brick_id]

    mortar_u = 0.022
    mortar_v = 0.055
    bevel_u = 0.020
    bevel_v = 0.042
    edge_u = np.minimum(lu, 1.0 - lu)
    edge_v = np.minimum(lv[:, None], 1.0 - lv[:, None])
    mask_u = smoothstep(mortar_u, mortar_u + bevel_u, edge_u)
    mask_v = smoothstep(mortar_v, mortar_v + bevel_v, edge_v)
    brick_mask = mask_u * mask_v
    mortar_mask = 1.0 - brick_mask

    wire_cut = periodic_highfreq_noise(size, 0.0022, 0.014, rng)
    clay_mottle = periodic_fbm(size, 6, 6, 4, rng)
    mortar_sand = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)

    height_m = (
        brick_mask * (np.float32(0.0032) + b_h + np.float32(0.00028) * (clay_mottle - 0.5) + np.float32(0.00018) * wire_cut)
        + mortar_mask * (np.float32(0.00024) * mortar_sand)
    ).astype(np.float32)

    clay_col = np.array([0.86, 0.75, 0.69], dtype=np.float32)
    mortar_col = np.array([0.81, 0.79, 0.74], dtype=np.float32)
    brick_rgb = np.empty((size, size, 3), dtype=np.float32)
    m_shift = b_tone + np.float32(0.055) * (clay_mottle - 0.5) + np.float32(0.026) * wire_cut
    brick_rgb[..., 0] = clay_col[0] + m_shift + b_warm * 1.1
    brick_rgb[..., 1] = clay_col[1] + m_shift * 0.92 + b_warm * 0.4
    brick_rgb[..., 2] = clay_col[2] + m_shift * 0.82 - b_warm * 0.5

    mortar_rgb = mortar_col[None, None, :] + mortar_sand[..., None] * 0.032
    albedo = clamp01(brick_rgb * brick_mask[..., None] + mortar_rgb * mortar_mask[..., None])

    brick_r = np.float32(0.79) + b_r - np.float32(0.05) * (clay_mottle - 0.5) + np.float32(0.03) * np.abs(wire_cut)
    mortar_r = np.float32(0.90) + np.float32(0.025) * mortar_sand
    roughness = np.clip(brick_r * brick_mask + mortar_r * mortar_mask, 0.68, 0.94).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.34)
    ao = np.minimum(ao, 1.0 - np.float32(0.26) * mortar_mask)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_cobble(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Dressed multi-size granite and limestone cobblestone pavers with sanded stone joints."""
    f1_raw, f2_raw, id_raw = periodic_worley(size, 8, 8, rng, jitter=0.98)
    edge_warp_u = (periodic_fbm(size, 7, 7, 3, rng) - 0.5) * 0.028
    edge_warp_v = (periodic_fbm(size, 7, 7, 3, rng) - 0.5) * 0.028
    f1 = periodic_warp(f1_raw, edge_warp_u, edge_warp_v)
    f2 = periodic_warp(f2_raw, edge_warp_u, edge_warp_v)
    stone_id = periodic_warp(id_raw, edge_warp_u, edge_warp_v)
    # Break periodicity slightly between stones by hashing stone_id smoothly
    stone_hue_hash = np.sin(stone_id * 37.0) * 0.5 + 0.5
    joint_d = f2 - f1
    stone_mask = smoothstep(np.float32(0.026), np.float32(0.115), joint_d)
    joint_mask = 1.0 - stone_mask

    # Gently worn rounded stone crowns + micro-crystalline stone grain
    pillow = clamp01(1.0 - np.power(clamp01(f1 * 1.35), 1.6))
    stone_fbm = periodic_fbm(size, 10, 10, 4, rng)
    mineral_fleck = periodic_highfreq_noise(size, 0.0020, 0.0020, rng)
    grout_sand = periodic_highfreq_noise(size, 0.0024, 0.0024, rng)

    height_m = (
        stone_mask * (np.float32(0.0024) + np.float32(0.0036) * pillow + np.float32(0.00055) * (stone_fbm - 0.5) + np.float32(0.00018) * mineral_fleck)
        + joint_mask * (np.float32(0.00028) * grout_sand)
    ).astype(np.float32)

    stone_col = np.array([0.84, 0.82, 0.79], dtype=np.float32)
    grout_col = np.array([0.66, 0.64, 0.60], dtype=np.float32)
    id_shift = (stone_hue_hash - 0.5) * 0.14
    tone = id_shift + np.float32(0.065) * (stone_fbm - 0.5) + np.float32(0.032) * mineral_fleck - np.float32(0.04) * (1.0 - pillow)
    stone_rgb = np.empty((size, size, 3), dtype=np.float32)
    stone_rgb[..., 0] = stone_col[0] + tone + (stone_id - 0.5) * 0.04
    stone_rgb[..., 1] = stone_col[1] + tone + (stone_id - 0.5) * 0.02
    stone_rgb[..., 2] = stone_col[2] + tone - (stone_id - 0.5) * 0.03

    grout_rgb = grout_col[None, None, :] + grout_sand[..., None] * 0.035
    albedo = clamp01(stone_rgb * stone_mask[..., None] + grout_rgb * joint_mask[..., None])

    stone_r = np.float32(0.67) - np.float32(0.11) * pillow + np.float32(0.05) * (stone_fbm - 0.5) + np.float32(0.035) * np.abs(mineral_fleck)
    grout_r = np.float32(0.90) + np.float32(0.02) * grout_sand
    roughness = np.clip(stone_r * stone_mask + grout_r * joint_mask, 0.52, 0.94).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.30)
    ao = np.minimum(ao, 1.0 - np.float32(0.32) * joint_mask)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_gravel(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Compacted washed pea-gravel and crushed park stone aggregate over sand bed."""
    # Three staggered rounded river-pebble Worley layers (domes from f1)
    f1_a, _, id_a = periodic_worley(size, max(32, size // 26), max(32, size // 26), rng, jitter=0.95)
    f1_b, _, id_b = periodic_worley(size, max(48, size // 18), max(48, size // 18), rng, jitter=0.95)
    f1_c, _, id_c = periodic_worley(size, max(68, size // 12), max(68, size // 12), rng, jitter=0.95)

    # Solid circular/oval pebble domes without Voronoi cell creases inside pebbles
    rad_a = np.float32(0.36) + np.float32(0.16) * id_a
    rad_b = np.float32(0.34) + np.float32(0.16) * id_b
    rad_c = np.float32(0.32) + np.float32(0.16) * id_c
    dome_a = np.sqrt(clamp01(1.0 - np.square(f1_a / rad_a))) * (np.float32(0.75) + np.float32(0.25) * id_a)
    dome_b = np.sqrt(clamp01(1.0 - np.square(f1_b / rad_b))) * (np.float32(0.70) + np.float32(0.25) * id_b)
    dome_c = np.sqrt(clamp01(1.0 - np.square(f1_c / rad_c))) * (np.float32(0.60) + np.float32(0.25) * id_c)

    peb_top = np.maximum(dome_a, dome_b)
    peb_id = np.where(dome_a >= dome_b, id_a, id_b)
    peb_id = np.where(dome_c > peb_top, id_c, peb_id)
    peb_top = np.maximum(peb_top, dome_c)

    sand_bed = periodic_fbm(size, 6, 6, 3, rng)
    micro_stone = periodic_highfreq_noise(size, 0.0020, 0.0020, rng)

    height_m = (
        np.float32(0.0036) * peb_top
        + np.float32(0.00040) * (sand_bed - 0.5)
        + np.float32(0.00014) * micro_stone
    ).astype(np.float32)

    stone_base = np.array([0.84, 0.81, 0.76], dtype=np.float32)
    bed_col = np.array([0.74, 0.69, 0.61], dtype=np.float32)
    mineral_var = np.sin(peb_id * 29.0) * 0.5 + 0.5
    pebble_tone = (mineral_var - 0.5) * 0.18 + (peb_id - 0.5) * 0.08 + np.float32(0.028) * micro_stone
    peb_rgb = np.empty((size, size, 3), dtype=np.float32)
    peb_rgb[..., 0] = stone_base[0] + pebble_tone * 1.12
    peb_rgb[..., 1] = stone_base[1] + pebble_tone * 0.96
    peb_rgb[..., 2] = stone_base[2] + pebble_tone * 0.74

    peb_mask = smoothstep(np.float32(0.02), np.float32(0.22), peb_top)
    bed_rgb = bed_col[None, None, :] + (sand_bed - 0.5)[..., None] * 0.045
    albedo = clamp01(peb_rgb * peb_mask[..., None] + bed_rgb * (1.0 - peb_mask[..., None]))

    roughness = (
        np.float32(0.86)
        - np.float32(0.26) * peb_top
        - np.float32(0.04) * (sand_bed - 0.5)
        + np.float32(0.032) * np.abs(micro_stone)
    )
    roughness = np.clip(roughness, 0.54, 0.92).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.72, min_ao=0.30)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_turf(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Closely cropped manicured athletic stadium ryegrass turf."""
    pass_a = periodic_fbm(size, max(48, size // 14), max(14, size // 64), 4, rng)
    pass_b = periodic_fbm(size, max(14, size // 64), max(48, size // 14), 4, rng)
    tuft_f1, _, tuft_id = periodic_worley(size, max(44, size // 20), max(44, size // 20), rng, jitter=0.92)
    blade_f1, _, blade_id = periodic_worley(size, max(80, size // 11), max(80, size // 11), rng, jitter=0.95)
    macro_var = periodic_fbm(size, 4, 4, 3, rng)
    micro_tex = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)

    blades_a = clamp01(1.0 - tuft_f1 * 1.45) * (0.65 + 0.35 * tuft_id)
    blades_b = clamp01(1.0 - blade_f1 * 1.55) * (0.55 + 0.45 * blade_id)
    dense_weave = (0.55 * pass_a + 0.45 * pass_b)

    height_m = (
        np.float32(0.0014) * blades_a
        + np.float32(0.0011) * blades_b
        + np.float32(0.0007) * dense_weave
        + np.float32(0.00018) * micro_tex
    ).astype(np.float32)

    blade_tip = clamp01(0.45 * blades_a + 0.40 * blades_b + 0.25 * (dense_weave - 0.5) + 0.15)
    # Match grass_albedo calibrated range while giving vibrant athletic stadium emerald greens
    dark_infill = np.array([0.13, 0.29, 0.08], dtype=np.float32)
    mid_emerald = np.array([0.23, 0.49, 0.14], dtype=np.float32)
    bright_tip = np.array([0.36, 0.65, 0.20], dtype=np.float32)

    albedo = dark_infill * (1.0 - smoothstep(0.05, 0.45, blade_tip))[..., None]
    albedo += mid_emerald * smoothstep(0.05, 0.45, blade_tip)[..., None] * (1.0 - smoothstep(0.55, 0.92, blade_tip))[..., None]
    albedo += bright_tip * smoothstep(0.55, 0.92, blade_tip)[..., None]
    # Preserve blended base color across mid-range
    blend_mid = smoothstep(0.10, 0.85, blade_tip)[..., None]
    albedo = dark_infill[None, None, :] * (1.0 - blend_mid) + (mid_emerald[None, None, :] * 0.60 + bright_tip[None, None, :] * 0.40) * blend_mid
    albedo += (bright_tip - mid_emerald)[None, None, :] * smoothstep(0.65, 0.96, blade_tip)[..., None] * 0.75
    albedo += (macro_var - 0.5)[..., None] * np.array([0.04, 0.06, 0.02], dtype=np.float32)
    albedo += micro_tex[..., None] * 0.025
    albedo = clamp01(albedo)

    roughness = (
        np.float32(0.76)
        - np.float32(0.24) * blade_tip
        + np.float32(0.03) * np.abs(micro_tex)
    )
    roughness = np.clip(roughness, 0.46, 0.84).astype(np.float32)
    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.68, min_ao=0.38)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_netting(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Braided 45-degree diamond nylon goal netting with over-under knot intersections."""
    coords = np.linspace(0.0, 1.0, size, endpoint=False, dtype=np.float32)
    v, u = np.meshgrid(coords, coords, indexing="ij")

    n_cells = 5
    warp_u = (periodic_fbm(size, 4, 4, 2, rng) - 0.5) * np.float32(0.012)
    warp_v = (periodic_fbm(size, 4, 4, 2, rng) - 0.5) * np.float32(0.012)
    uu = u + warp_u
    vv = v + warp_v

    d1 = (uu + vv) * n_cells
    d2 = (uu - vv) * n_cells

    f1 = d1 - np.floor(d1)
    f2 = d2 - np.floor(d2)
    dist1 = np.abs(f1 - 0.5)
    dist2 = np.abs(f2 - 0.5)

    cord_r = np.float32(0.135)
    p1 = np.sqrt(clamp01(1.0 - np.square(dist1 / cord_r)))
    p2 = np.sqrt(clamp01(1.0 - np.square(dist2 / cord_r)))

    # 3-ply twisted filament texture along each diagonal cord
    twist1 = np.sin(2.0 * np.pi * (d2 * 3.5 + (f1 - 0.5) * 4.5)) * np.float32(0.10)
    twist2 = np.sin(2.0 * np.pi * (d1 * 3.5 + (f2 - 0.5) * 4.5)) * np.float32(0.10)

    # Alternating over-under knot crossing + thickened knot collar at intersections
    over = ((np.floor(d1).astype(np.int32) + np.floor(d2).astype(np.int32)) & 1) == 0
    knot_bump = np.minimum(p1, p2) * np.float32(0.32)

    h1 = np.where(p1 > 0.0, p1 + twist1 * p1, np.float32(0.0))
    h2 = np.where(p2 > 0.0, p2 + twist2 * p2, np.float32(0.0))
    both = (p1 > 0.0) & (p2 > 0.0)
    cord_h = np.maximum(h1, h2)
    cord_h = np.where(both & over, np.maximum(h1 + np.float32(0.12), h2), cord_h)
    cord_h = np.where(both & (~over), np.maximum(h2 + np.float32(0.12), h1), cord_h)
    cord_h = clamp01((cord_h + knot_bump) / np.float32(1.25))

    fine_fiber = periodic_highfreq_noise(size, 0.0025, 0.0025, rng)
    height_m = (np.float32(0.0042) * cord_h + np.float32(0.00012) * fine_fiber * cord_h).astype(np.float32)

    cord_mask = smoothstep(np.float32(0.02), np.float32(0.18), cord_h)
    nylon_rgb = np.array([0.92, 0.93, 0.95], dtype=np.float32)[None, None, :]
    nylon_rgb = nylon_rgb * (0.86 + 0.14 * cord_h[..., None]) + fine_fiber[..., None] * 0.025
    shadow_gap = np.array([0.11, 0.13, 0.16], dtype=np.float32)[None, None, :]
    albedo = clamp01(nylon_rgb * cord_mask[..., None] + shadow_gap * (1.0 - cord_mask[..., None]))

    roughness = (
        np.float32(0.84)
        - np.float32(0.22) * cord_mask
        + np.float32(0.03) * np.abs(fine_fiber)
    )
    roughness = np.clip(roughness, 0.56, 0.88).astype(np.float32)
    ao = clamp01(height_to_ao(height_m, spec.tile_size_m, strength=0.80, min_ao=0.20) * (0.24 + 0.76 * cord_mask))
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_sandstone(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Hand-dressed ashlar desert sandstone masonry blocks with sedimentary strata."""
    coords = np.linspace(0.0, 1.0, size, endpoint=False, dtype=np.float32)
    v, u = np.meshgrid(coords, coords, indexing="ij")

    # Asymmetric running-bond ashlar grid (6 courses; varying block counts wrap cleanly)
    n_rows = 6
    warp_v = (periodic_fbm(size, 6, 6, 3, rng) - 0.5) * np.float32(0.010)
    warp_u = (periodic_fbm(size, 6, 6, 3, rng) - 0.5) * np.float32(0.010)
    vv = (v + warp_v) * n_rows
    row_idx = np.floor(vv).astype(np.int32) % n_rows
    ry = vv - np.floor(vv)

    # Variable block widths & staggered phase per course (all integer divisions on [0,1))
    cols_per_row = np.array([3, 4, 3, 5, 4, 3], dtype=np.float32)
    phase_per_row = np.array([0.00, 0.37, 0.62, 0.19, 0.51, 0.28], dtype=np.float32)
    row_cols = cols_per_row[row_idx]
    row_phase = phase_per_row[row_idx]
    uu_scaled = ((u + warp_u) + row_phase) * row_cols
    col_idx = np.floor(uu_scaled).astype(np.int32) % row_cols.astype(np.int32)
    rx = uu_scaled - np.floor(uu_scaled)

    # Distance from horizontal & vertical mortar seams (in roughly metric-equal units)
    edge_y = np.minimum(ry, 1.0 - ry)
    edge_x = np.minimum(rx, 1.0 - rx) * (np.float32(n_rows) / row_cols)
    edge_d = np.minimum(edge_x, edge_y)

    # Chisel irregularity along edges
    chip_noise = periodic_fbm(size, 24, 24, 3, rng)
    eff_edge = edge_d + (chip_noise - 0.5) * np.float32(0.032)
    block_mask = smoothstep(np.float32(0.032), np.float32(0.095), eff_edge)
    bevel = smoothstep(np.float32(0.030), np.float32(0.140), eff_edge)

    # Unique per-block hash & subtle independent block tilt/elevation
    block_hash = np.sin((row_idx * 17.3 + col_idx * 31.7 + 1.5)) * 0.5 + 0.5
    strata = periodic_fbm(size, 4, 42, 3, rng)
    pit_noise = periodic_worley(size, max(36, size // 28), max(36, size // 28), rng, jitter=0.95)[0]
    pits = smoothstep(np.float32(0.06), np.float32(0.22), pit_noise)
    fine_sand = periodic_highfreq_noise(size, 0.0020, 0.0020, rng)

    stone_face = (
        np.float32(0.55)
        + np.float32(0.25) * (strata - 0.5)
        + np.float32(0.14) * (block_hash - 0.5)
        + np.float32(0.10) * (pits - 0.85)
    )
    height_m = (
        np.float32(0.0048) * block_mask * (np.float32(0.65) + np.float32(0.35) * bevel)
        + np.float32(0.0012) * block_mask * stone_face
        + np.float32(0.00020) * fine_sand
    ).astype(np.float32)

    # Warm buff limestone-sandstone palette (neutral-warm so SANDSTONE tint stays golden-sunny)
    stone_base = np.array([0.85, 0.79, 0.69], dtype=np.float32)[None, None, :]
    stone_var = (block_hash - 0.5)[..., None] * np.array([0.07, 0.055, 0.04], dtype=np.float32)
    strata_var = (strata - 0.5)[..., None] * np.array([0.08, 0.065, 0.045], dtype=np.float32)
    stone_rgb = stone_base + stone_var + strata_var - (1.0 - pits)[..., None] * 0.06 + fine_sand[..., None] * 0.025
    mortar_rgb = np.array([0.72, 0.65, 0.54], dtype=np.float32)[None, None, :] + (chip_noise - 0.5)[..., None] * 0.04
    albedo = clamp01(stone_rgb * block_mask[..., None] + mortar_rgb * (1.0 - block_mask[..., None]))

    roughness = (
        np.float32(0.84)
        - np.float32(0.12) * block_mask * bevel
        + np.float32(0.08) * (1.0 - block_mask)
        + np.float32(0.04) * np.abs(fine_sand)
    )
    roughness = np.clip(roughness, 0.62, 0.94).astype(np.float32)
    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.78, min_ao=0.32)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_terracotta(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Kiln-fired unglazed terracotta ceramic with fine throwing grooves & mineral grog."""
    wheel_rings = periodic_fbm(size, 3, max(36, size // 20), 4, rng)
    clay_tone = periodic_fbm(size, 3, 3, 3, rng)
    grog_f1, _, grog_id = periodic_worley(size, max(56, size // 14), max(56, size // 14), rng, jitter=0.95)
    grog_specks = smoothstep(np.float32(0.14), np.float32(0.03), grog_f1)
    fine_bisque = periodic_highfreq_noise(size, 0.0018, 0.0018, rng)

    height_m = (
        np.float32(0.0012) * (wheel_rings - 0.5)
        + np.float32(0.00030) * (clay_tone - 0.5)
        + np.float32(0.00022) * grog_specks * (grog_id - 0.45)
        + np.float32(0.00014) * fine_bisque
    ).astype(np.float32)

    base = np.array([0.88, 0.79, 0.72], dtype=np.float32)[None, None, :]
    ring_var = (wheel_rings - 0.5)[..., None] * np.array([0.055, 0.045, 0.038], dtype=np.float32)
    tone_var = (clay_tone - 0.5)[..., None] * np.array([0.035, 0.028, 0.024], dtype=np.float32)
    grog_var = grog_specks[..., None] * (grog_id[..., None] - 0.5) * np.array([0.075, 0.055, 0.042], dtype=np.float32)
    albedo = clamp01(base + ring_var + tone_var + grog_var + fine_bisque[..., None] * 0.020)

    roughness = (
        np.float32(0.73)
        - np.float32(0.08) * (wheel_rings - 0.5)
        + np.float32(0.04) * (clay_tone - 0.5)
        + np.float32(0.030) * np.abs(fine_bisque)
    )
    roughness = np.clip(roughness, 0.56, 0.88).astype(np.float32)
    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.62, min_ao=0.56)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_fur(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Soft plush short-pile faux-fur with shingled wavy hair locks and silky guard hairs."""
    # Strong wavy lock sway and gentle vertical clump offset (no cellular bubble borders)
    sway_x = (periodic_fbm(size, 7, 4, 3, rng) - 0.5) * 0.065
    sway_y = (periodic_fbm(size, 5, 6, 3, rng) - 0.5) * 0.025

    # Vertically-elongated shingled fur tuft clusters (18x7 harmonic ratio)
    clump_macro = periodic_warp(periodic_fbm(size, 18, 7, 4, rng, persistence=0.58), sway_x * 0.5, sway_y * 0.5)
    clump_mid = periodic_warp(periodic_fbm(size, 30, 11, 3, rng, persistence=0.55), sway_x * 0.8, sway_y * 0.8)

    # Multi-scale directional fur strands flowing vertically with wavy brushed lock curl
    strand_coarse = periodic_warp(periodic_highfreq_noise(size, 0.0022, 0.024, rng), sway_x * 1.4, sway_y)
    strand_mid = periodic_warp(periodic_highfreq_noise(size, 0.0013, 0.014, rng), sway_x * 1.0, sway_y * 0.7)
    strand_fine = periodic_warp(periodic_highfreq_noise(size, 0.0008, 0.007, rng), sway_x * 0.6, sway_y * 0.5)
    soft_undercoat = periodic_fbm(size, 10, 10, 4, rng)

    strands = (
        np.float32(0.46) * strand_coarse
        + np.float32(0.34) * strand_mid
        + np.float32(0.20) * strand_fine
    )
    lock_loft = clamp01(0.55 * clump_macro + 0.45 * clump_mid)
    height_m = (
        np.float32(0.00085) * (lock_loft - 0.5)
        + np.float32(0.00055) * strands * (0.45 + 0.75 * lock_loft)
        + np.float32(0.00028) * (soft_undercoat - 0.5)
    ).astype(np.float32)

    # Neutral bright warm ivory-cream plush tone so puppy tan and ear whites tint cleanly
    base_col = np.array([0.885, 0.870, 0.848], dtype=np.float32)
    sheen_mask = clamp01(0.5 + 0.5 * strands) * (0.45 + 0.55 * lock_loft)
    luma_shift = (
        np.float32(0.052) * (sheen_mask - 0.40)
        + np.float32(0.036) * (lock_loft - 0.5)
        + np.float32(0.022) * (soft_undercoat - 0.5)
    )
    albedo = clamp01(base_col[None, None, :] + luma_shift[..., None])

    roughness = (
        np.float32(0.87)
        - np.float32(0.11) * sheen_mask
        - np.float32(0.04) * (lock_loft - 0.5)
        + np.float32(0.045) * (1.0 - soft_undercoat)
    )
    roughness = np.clip(roughness, 0.72, 0.95).astype(np.float32)
    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.60, min_ao=0.46)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_denim(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """3/1 right-hand diagonal twill ring-spun cotton denim with two-tone warp/weft."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)
    UU, VV = np.meshgrid(u, v)

    # 64 threads per tile (divisible by 4 so 3/1 diagonal twill repeats seamlessly)
    threads = 64.0
    twill_phase = 2.0 * math.pi * (UU - VV) * (threads * 0.25)
    twill_wave = np.cos(twill_phase) + np.float32(0.45) * np.cos(2.0 * twill_phase)
    warp_over = clamp01(np.float32(0.56) + np.float32(0.46) * np.tanh(twill_wave * 1.9))

    warp_ridge = np.float32(0.5) + np.float32(0.5) * np.cos(2.0 * math.pi * threads * UU)
    weft_ridge = np.float32(0.5) + np.float32(0.5) * np.cos(2.0 * math.pi * threads * VV)
    weave_h = warp_ridge * warp_over + weft_ridge * (np.float32(1.0) - warp_over)

    # Ring-spun directional yarn slubs + light stonewash fade
    slub_warp = periodic_fbm(size, 6, 40, 2, rng)
    slub_weft = periodic_fbm(size, 40, 6, 2, rng)
    wash_macro = periodic_fbm(size, 5, 5, 3, rng)
    micro_lint = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)

    height_m = (
        np.float32(0.00038) * weave_h
        + np.float32(0.00012) * ((slub_warp - 0.5) * warp_over + (slub_weft - 0.5) * (1.0 - warp_over))
        + np.float32(0.00010) * (wash_macro - 0.5)
        + np.float32(0.00006) * micro_lint
    ).astype(np.float32)

    # Two-tone warp vs undyed weft thread contrast for vivid tinted jeans
    warp_col = np.array([0.815, 0.840, 0.880], dtype=np.float32)
    weft_col = np.array([0.925, 0.930, 0.935], dtype=np.float32)
    base_rgb = warp_col[None, None, :] * warp_over[..., None] + weft_col[None, None, :] * (1.0 - warp_over[..., None])
    yarn_mod = (
        np.float32(0.055) * (weave_h - 0.5)
        + np.float32(0.042) * ((slub_warp - 0.5) * warp_over + (slub_weft - 0.5) * (1.0 - warp_over))
        + np.float32(0.032) * (wash_macro - 0.5)
        + np.float32(0.015) * micro_lint
    )
    albedo = clamp01(base_rgb + yarn_mod[..., None])

    roughness = (
        np.float32(0.85)
        - np.float32(0.055) * (weave_h - 0.5)
        + np.float32(0.035) * np.abs(micro_lint)
        - np.float32(0.030) * (wash_macro - 0.5)
    )
    roughness = np.clip(roughness, 0.75, 0.93).astype(np.float32)
    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.62, min_ao=0.50)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


def gen_ice(size: int, rng: np.random.Generator, spec: MaterialSpec):
    """Glazed crystalline ice sheet with jagged stress fractures and frosted drifts."""
    u = np.arange(size, dtype=np.float32) / float(size)
    v = np.arange(size, dtype=np.float32) / float(size)
    UU, VV = np.meshgrid(u, v)

    # Strong angular warp breaks geometric crystal regularity into jagged natural shards
    wx = (periodic_fbm(size, 5, 5, 4, rng, persistence=0.62) - 0.5) * 0.11
    wy = (periodic_fbm(size, 5, 5, 4, rng, persistence=0.62) - 0.5) * 0.11

    f1_a, f2_a, cid_a = periodic_worley(size, 5, 5, rng, jitter=0.95)
    f1_b, f2_b, cid_b = periodic_worley(size, 13, 13, rng, jitter=0.92)

    edge_a = periodic_warp(np.maximum(f2_a - f1_a, 0.0), wx, wy)
    edge_b = periodic_warp(np.maximum(f2_b - f1_b, 0.0), wx * 0.75, wy * 0.75)

    # Irregular fracture veins + two crossing long sheet stress fissures
    vein_major = np.exp(-edge_a * 28.0).astype(np.float32)
    vein_minor = np.exp(-edge_b * 40.0).astype(np.float32)
    crack_w1 = (periodic_fbm(size, 4, 4, 4, rng) - 0.5) * 0.35
    crack_w2 = (periodic_fbm(size, 6, 6, 4, rng) - 0.5) * 0.30
    shear_a = np.exp(-np.abs(np.sin(2.0 * math.pi * (UU * 1.0 + VV * 1.0 + crack_w1))) * 32.0).astype(np.float32)
    shear_b = np.exp(-np.abs(np.sin(2.0 * math.pi * (UU * 2.0 - VV * 1.0 + crack_w2))) * 38.0).astype(np.float32)
    fractures = clamp01(vein_major * 0.65 + vein_minor * 0.35 + shear_a * 0.90 + shear_b * 0.70)

    glaze_ripple = periodic_fbm(size, 6, 6, 4, rng, persistence=0.55)
    frost_cloud = periodic_fbm(size, 9, 9, 4, rng, persistence=0.58)
    micro_frost = periodic_highfreq_noise(size, 0.0022, 0.0022, rng)
    frost_patch = clamp01(smoothstep(0.50, 0.80, frost_cloud) * 0.75 + fractures * 0.65)

    height_m = (
        np.float32(0.00125) * (glaze_ripple - 0.5)
        + np.float32(0.00075) * (cid_a - 0.5)
        + np.float32(0.00028) * (cid_b - 0.5)
        - np.float32(0.00120) * clamp01(shear_a * 0.85 + shear_b * 0.65 + vein_major * 0.50)
        + np.float32(0.00038) * frost_patch * micro_frost
    ).astype(np.float32)

    plate_col = np.array([0.58, 0.85, 0.98], dtype=np.float32)
    frost_col = np.array([0.99, 0.998, 1.00], dtype=np.float32)
    base_ice = plate_col[None, None, :] + np.float32(0.065) * (cid_a[..., None] - 0.5) + np.float32(0.045) * (glaze_ripple[..., None] - 0.5)
    frost_blend = clamp01(fractures * 0.92 + np.float32(0.32) * smoothstep(0.50, 0.80, frost_cloud))
    albedo = clamp01(base_ice * (1.0 - frost_blend[..., None]) + frost_col[None, None, :] * frost_blend[..., None])

    roughness = (
        np.float32(0.065)
        + np.float32(0.045) * glaze_ripple
        + np.float32(0.34) * fractures
        + np.float32(0.22) * frost_patch
        + np.float32(0.07) * frost_patch * np.abs(micro_frost)
    )
    roughness = np.clip(roughness, 0.04, 0.58).astype(np.float32)

    ao = height_to_ao(height_m, spec.tile_size_m, strength=0.35, min_ao=0.70)
    metallic = np.zeros((size, size), dtype=np.float32)
    return albedo, height_m, ao, roughness, metallic


GENERATORS: Dict[str, Callable] = {
    "timber": gen_timber,
    "grass": gen_grass,
    "bark": gen_bark,
    "foliage": gen_foliage,
    "shingles": gen_shingles,
    "slide": gen_slide,
    "vinyl": gen_vinyl,
    "anodized": gen_anodized,
    "pool": gen_pool,
    "chassis": gen_chassis,
    "grip": gen_grip,
    "fleece": gen_fleece,
    "foam": gen_foam,
    "concrete": gen_concrete,
    "plaster": gen_plaster,
    "asphalt": gen_asphalt,
    "tile": gen_tile,
    "carpet": gen_carpet,
    "fabric": gen_fabric,
    "rubber": gen_rubber,
    "rope": gen_rope,
    "thatch": gen_thatch,
    "mulch": gen_mulch,
    "sand": gen_sand,
    "brick": gen_brick,
    "cobble": gen_cobble,
    "gravel": gen_gravel,
    "turf": gen_turf,
    "netting": gen_netting,
    "sandstone": gen_sandstone,
    "terracotta": gen_terracotta,
    "fur": gen_fur,
    "denim": gen_denim,
    "ice": gen_ice,
}


# ---------------------------------------------------------------------------
# Orchestration & Provenance Output
# ---------------------------------------------------------------------------

def generate_one(
    key: str,
    out_dir: Path,
    preview: bool,
    base_seed: int,
) -> Dict[str, object]:
    spec = MATERIAL_SPECS[key]
    size = PREVIEW_SIZE if preview else spec.full_size
    mat_seed = int(base_seed + spec.seed_offset)
    rng = np.random.default_rng(mat_seed)

    t0 = time.perf_counter()
    albedo, height_m, ao, roughness, metallic = GENERATORS[key](size, rng, spec)
    normal = height_to_normal_opengl(height_m, spec.tile_size_m)
    orm = pack_orm(ao, roughness, metallic)

    albedo_name = f"{key}_albedo.png"
    normal_name = f"{key}_normal.png"
    orm_name = f"{key}_orm.png"

    save_rgb_png(out_dir / albedo_name, albedo)
    save_rgb_png(out_dir / normal_name, normal)
    save_rgb_png(out_dir / orm_name, orm)

    hashes = {
        channel: hashlib.sha256((out_dir / fname).read_bytes()).hexdigest()
        for channel, fname in (
            ("albedo", albedo_name),
            ("normal", normal_name),
            ("orm", orm_name),
        )
    }
    edge_wrap_max_diff = round(float(max(
        np.max(np.abs(albedo[0, :, :] - albedo[-1, :, :])),
        np.max(np.abs(albedo[:, 0, :] - albedo[:, -1, :])),
    )), 4)

    elapsed = time.perf_counter() - t0
    stats = {
        "roughness_mean": round(float(np.mean(roughness)), 4),
        "metallic_mean": round(float(np.mean(metallic)), 4),
        "ao_mean": round(float(np.mean(ao)), 4),
        "edge_wrap_max_diff": edge_wrap_max_diff,
    }

    del albedo, height_m, ao, roughness, metallic, normal, orm
    gc.collect()

    print(
        f"[{key:8s}] {size}x{size}  "
        f"ao={stats['ao_mean']:.3f} rough={stats['roughness_mean']:.3f} "
        f"metal={stats['metallic_mean']:.3f}  ({elapsed:.2f}s)",
        flush=True,
    )

    return {
        "name": key,
        "dimensions": [size, size],
        "full_dimensions": [spec.full_size, spec.full_size],
        "tile_size_meters": spec.tile_size_m,
        "tint_neutral": spec.tint_neutral,
        "seed": mat_seed,
        "method": "Deterministic periodic PBR (Python + NumPy + Pillow)",
        "recipe": spec.recipe,
        "files": {
            "albedo": albedo_name,
            "normal": normal_name,
            "orm": orm_name,
        },
        "sha256": hashes,
        "calibration_means": stats,
    }


def write_provenance(
    out_dir: Path,
    preview: bool,
    base_seed: int,
    entries: List[Dict[str, object]],
) -> Path:
    prov_path = out_dir / "provenance.json"
    merged: Dict[str, Dict[str, object]] = {}
    if prov_path.is_file():
        try:
            old = json.loads(prov_path.read_text(encoding="utf-8"))
            for item in old.get("materials", []):
                if isinstance(item, dict) and "name" in item:
                    merged[str(item["name"])] = item
        except (OSError, json.JSONDecodeError):
            pass
    for item in entries:
        merged[str(item["name"])] = item
    ordered_entries = [merged[k] for k in MATERIAL_ORDER if k in merged]
    for k, item in merged.items():
        if k not in MATERIAL_ORDER:
            ordered_entries.append(item)
    prov = {
        "project": "Dartstorm UHD Expansion",
        "generator": "generate_materials.py",
        "method": "Deterministic periodic PBR (Python + NumPy + Pillow)",
        "agy_model": AGY_MODEL_NAME,
        "image_generator_fallback": "gemini-3.1-flash-image unavailable (HTTP 503) during concrete pilot; deterministic toroidal PBR used",
        "mode": "preview" if preview else "full",
        "seed": base_seed,
        "conventions": {
            "albedo": "Flat sRGB RGB PNG (no baked directional lighting)",
            "normal": "OpenGL tangent-space RGB PNG (+X right, +Y up, +Z out)",
            "orm": "Linear RGB PNG (R=ambient_occlusion, G=roughness, B=metallic)",
            "tiling": "Genuinely periodic (toroidal wrap on [0, 1)^2)",
        },
        "materials": ordered_entries,
    }
    prov_path.write_text(json.dumps(prov, indent=2) + "\n", encoding="utf-8")
    return prov_path


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Procedural PBR texture generator for Dartstorm UHD Showcase.",
    )
    parser.add_argument(
        "--out-dir",
        type=Path,
        required=True,
        help="Destination directory for generated PNGs and provenance.json.",
    )
    parser.add_argument(
        "--preview",
        action="store_true",
        help=f"Render all materials at {PREVIEW_SIZE}x{PREVIEW_SIZE} for fast preview.",
    )
    parser.add_argument(
        "--seed",
        type=int,
        default=DEFAULT_SEED,
        help=f"Base deterministic RNG seed (default: {DEFAULT_SEED}).",
    )
    parser.add_argument(
        "--materials",
        nargs="+",
        choices=MATERIAL_ORDER,
        default=list(MATERIAL_ORDER),
        help="Optional subset of material keys to generate (default: all 13).",
    )
    return parser.parse_args()


def main() -> None:
    args = parse_args()
    out_dir: Path = args.out_dir
    out_dir.mkdir(parents=True, exist_ok=True)

    t_start = time.perf_counter()
    entries: List[Dict[str, object]] = []
    for key in args.materials:
        entries.append(generate_one(key, out_dir, args.preview, args.seed))

    prov_path = write_provenance(out_dir, args.preview, args.seed, entries)
    total = time.perf_counter() - t_start
    print(
        f"Done: generated {len(entries)} materials ({len(entries) * 3} PNGs) "
        f"+ {prov_path.name} in {total:.2f}s -> {out_dir}",
        flush=True,
    )


if __name__ == "__main__":
    main()
