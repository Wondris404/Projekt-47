#!/usr/bin/env python3
"""
Generátor fyzikálnych glTF-ready PBR textúr pre Błiańsk (Projekt-47, Godot 4.7 / Blender 5.3)
Každá sada vytvára:
  - T_<Name>_BC.png  (sRGB Base Color; pri ihličí RGBA s ostrým Alpha Cutout!)
  - T_<Name>_ORM.png (Non-Color: R = Ambient Occlusion, G = Roughness, B = Metallic)
  - T_<Name>_N.png   (Non-Color: OpenGL +Y Tangent Normal z výškovej mapy)

Prísne dodržiava zamknutú paletu starého mesta Błiańsk:
  - Tehla: #6B443C, tmavšia tehla: #4E332E
  - Omietka: #D9C6A6, zelenkavá omietka: #C3C9AD
  - Strechy: #3F3834, staromestská červená: #8A3A32
  - Lokálne opotrebenie: soľ pri sokli, záplaty a mokré kaluže na asfalte (nie rovnomerný šum!).
"""

import os
import math
import numpy as np
import bpy

OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "textures"))
os.makedirs(OUT_DIR, exist_ok=True)


def save_array_png(arr_u8: np.ndarray, filepath: str):
    """Uloží uint8 H×W×3 alebo H×W×4 pole ako PNG priamo cez Blender 5.3 bpy.data.images (100% bez host závislostí)."""
    h, w, c = arr_u8.shape
    # Blender image.pixels očakáva bottom-to-top float RGBA 0..1
    flipped = np.flipud(arr_u8).astype(np.float32) / 255.0
    if c == 3:
        rgba = np.concatenate([flipped, np.ones((h, w, 1), dtype=np.float32)], axis=-1)
    else:
        rgba = flipped
    img = bpy.data.images.new(name="tmp_tex", width=w, height=h, alpha=(c == 4))
    img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(rgba.ravel())
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def hex_to_rgb(h: str) -> np.ndarray:
    h = h.lstrip("#")
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float32)


def value_noise(size: int, freq: int, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    grid = rng.random((freq, freq), dtype=np.float32)
    # Tileable wrap
    grid_pad = np.pad(grid, ((0, 1), (0, 1)), mode="wrap")
    y = np.linspace(0, freq, size, endpoint=False, dtype=np.float32)
    x = np.linspace(0, freq, size, endpoint=False, dtype=np.float32)
    yi = y.astype(np.int32)
    xi = x.astype(np.int32)
    yf = y - yi
    xf = x - xi
    yf = yf * yf * (3.0 - 2.0 * yf)
    xf = xf * xf * (3.0 - 2.0 * xf)

    c00 = grid_pad[yi[:, None], xi[None, :]]
    c10 = grid_pad[yi[:, None], xi[None, :] + 1]
    c01 = grid_pad[yi[:, None] + 1, xi[None, :]]
    c11 = grid_pad[yi[:, None] + 1, xi[None, :] + 1]

    nx0 = c00 * (1 - xf[None, :]) + c10 * xf[None, :]
    nx1 = c01 * (1 - xf[None, :]) + c11 * xf[None, :]
    return nx0 * (1 - yf[:, None]) + nx1 * yf[:, None]


def fbm(size: int, base_freq: int, octaves: int, seed: int) -> np.ndarray:
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for o in range(octaves):
        f = min(size // 2, base_freq * (2 ** o))
        acc += amp * value_noise(size, max(2, f), seed + o * 31)
        norm += amp
        amp *= 0.5
    return acc / max(1e-6, norm)


def height_to_normal_gl(height: np.ndarray, strength: float = 2.5) -> np.ndarray:
    """OpenGL (+Y) tangent normal map z 0..1 výškovej mapy."""
    dx = np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)
    dy = np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)
    nx = -dx * strength
    ny = dy * strength  # +Y up convention (image row 0 is top, so +dy flips to +Y)
    nz = np.ones_like(height)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([(nx * inv_len * 0.5 + 0.5), (ny * inv_len * 0.5 + 0.5), (nz * inv_len * 0.5 + 0.5)], axis=-1)
    return np.clip(rgb * 255.0, 0, 255).astype(np.uint8)


def save_pbr_set(name: str, bc: np.ndarray, ao: np.ndarray, rough: np.ndarray, metal: np.ndarray, height: np.ndarray, normal_strength: float = 2.6):
    bc_u8 = np.clip(bc, 0, 255).astype(np.uint8)
    save_array_png(bc_u8, os.path.join(OUT_DIR, f"T_{name}_BC.png"))

    orm = np.stack([
        np.clip(ao * 255.0, 0, 255),
        np.clip(rough * 255.0, 0, 255),
        np.clip(metal * 255.0, 0, 255)
    ], axis=-1).astype(np.uint8)
    save_array_png(orm, os.path.join(OUT_DIR, f"T_{name}_ORM.png"))

    nrm = height_to_normal_gl(height, strength=normal_strength)
    save_array_png(nrm, os.path.join(OUT_DIR, f"T_{name}_N.png"))


def build_brick_set(name: str, hex_main: str, hex_dark: str, seed: int):
    """Reálny väzbový modul baltskej tehly (1 m × 1 m dlaždica = ~13 vrstiev × 4.5 tehly, škáry + výkvet soli dole)."""
    S = 512
    c_main = hex_to_rgb(hex_main)
    c_dark = hex_to_rgb(hex_dark)
    c_mortar = hex_to_rgb("#8C8275")

    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    rows = 13.0
    cols = 4.5
    row_idx = np.floor(yy * rows)
    row_f = (yy * rows) - row_idx
    stagger = (row_idx % 2) * 0.5
    col_val = xx * cols + stagger
    col_idx = np.floor(col_val)
    col_f = col_val - col_idx

    # Škáry malty (10–12 mm v 1 m dlaždici)
    joint_y = (row_f < 0.11) | (row_f > 0.94)
    joint_x = (col_f < 0.045) | (col_f > 0.975)
    is_mortar = joint_y | joint_x

    # Kusová variácia každej tehly
    brick_hash = np.sin(row_idx * 12.9898 + col_idx * 78.233 + seed) * 43758.5453
    brick_var = brick_hash - np.floor(brick_hash)  # 0..1

    grain = fbm(S, 16, 4, seed)
    salt_band = np.clip((yy - 0.72) / 0.28, 0.0, 1.0) * fbm(S, 8, 3, seed + 99)

    bc = np.zeros((S, S, 3), dtype=np.float32)
    mix_t = (brick_var * 0.55 + grain * 0.35)[..., None]
    brick_col = c_main * (1.0 - mix_t * 0.55) + c_dark * (mix_t * 0.55)
    # Jemný soľný výkvet pri spodnej časti muriva
    brick_col = brick_col * (1.0 - salt_band[..., None] * 0.25) + hex_to_rgb("#CFC8BC") * (salt_band[..., None] * 0.25)

    bc = np.where(is_mortar[..., None], c_mortar * (0.85 + 0.25 * grain[..., None]), brick_col)

    height = np.where(is_mortar, 0.22 + 0.15 * grain, 0.78 + 0.18 * grain - 0.06 * brick_var)
    ao = np.where(is_mortar, 0.62, 0.94 - 0.08 * grain)
    rough = np.where(is_mortar, 0.92, 0.74 + 0.12 * grain - 0.12 * salt_band)
    metal = np.zeros((S, S), dtype=np.float32)
    save_pbr_set(name, bc, ao, rough, metal, height, normal_strength=3.6)


def build_wet_asphalt():
    """Baltský asfalt s lokálnymi mokrými kalužami (G=Roughness 0.06 v kaluži vs 0.72 na suchu), záplatami a soľou."""
    S = 512
    grain = fbm(S, 32, 4, 201)
    macro = fbm(S, 5, 4, 207)
    patch_mask = (fbm(S, 3, 2, 219) > 0.63).astype(np.float32)

    # Lokálne kaluže (nie rovnomerný šum!)
    puddle_field = fbm(S, 4, 3, 233)
    puddle = np.clip((puddle_field - 0.54) / 0.09, 0.0, 1.0)

    base_dry = hex_to_rgb("#3A3D42") * (0.82 + 0.32 * grain[..., None])
    tar_patch = hex_to_rgb("#26292D") * (0.88 + 0.20 * grain[..., None])
    bc = base_dry * (1.0 - patch_mask[..., None]) + tar_patch * patch_mask[..., None]
    # Mokrý asfalt stmavne (fyzikálna porózna absorpcia vody!)
    bc = bc * (1.0 - 0.38 * puddle[..., None])

    # V kaluži je vodná hladina rovná -> potlačená výšková mapa a nízka drsnosť!
    height = (0.45 + 0.45 * grain - 0.12 * patch_mask) * (1.0 - 0.88 * puddle) + 0.50 * (0.88 * puddle)
    ao = 0.86 + 0.12 * grain
    rough = (0.74 + 0.14 * grain - 0.12 * patch_mask) * (1.0 - puddle) + 0.06 * puddle
    metal = np.zeros((S, S), dtype=np.float32)
    save_pbr_set("AsphaltWet", bc, ao, rough, metal, height, normal_strength=2.8)


def build_sidewalk_pavers():
    """Betónová chodníková dlažba 50×50 cm so škárami a vlhkým okrajom."""
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    tiles = 4.0
    fy = (yy * tiles) % 1.0
    fx = (xx * tiles) % 1.0
    joint = (fy < 0.035) | (fy > 0.965) | (fx < 0.035) | (fx > 0.965)

    grain = fbm(S, 20, 4, 305)
    damp = np.clip((fbm(S, 4, 3, 311) - 0.52) / 0.18, 0.0, 1.0)
    c_slab = hex_to_rgb("#7D7E7A") * (0.88 + 0.22 * grain[..., None])
    c_slab = c_slab * (1.0 - 0.25 * damp[..., None])
    c_joint = hex_to_rgb("#3C3E3B")
    bc = np.where(joint[..., None], c_joint, c_slab)

    height = np.where(joint, 0.20, 0.80 + 0.14 * grain)
    ao = np.where(joint, 0.55, 0.93)
    rough = np.where(joint, 0.94, 0.76 - 0.38 * damp)
    metal = np.zeros((S, S), dtype=np.float32)
    save_pbr_set("SidewalkPavers", bc, ao, rough, metal, height, normal_strength=3.0)


def build_plaster(name: str, hex_col: str, seed: int):
    S = 512
    yy, _ = np.mgrid[0:S, 0:S].astype(np.float32) / S
    grain = fbm(S, 18, 4, seed)
    weather = fbm(S, 5, 3, seed + 17)
    grime_bottom = np.clip((yy - 0.68) / 0.32, 0.0, 1.0) * weather

    col = hex_to_rgb(hex_col) * (0.90 + 0.16 * grain[..., None])
    col = col * (1.0 - 0.32 * grime_bottom[..., None]) + hex_to_rgb("#5A554C") * (0.32 * grime_bottom[..., None])
    height = 0.55 + 0.30 * grain - 0.15 * grime_bottom
    ao = 0.90 + 0.08 * grain - 0.12 * grime_bottom
    rough = 0.82 + 0.10 * grain
    metal = np.zeros((S, S), dtype=np.float32)
    save_pbr_set(name, col, ao, rough, metal, height, normal_strength=1.9)


def build_roof_and_metals():
    S = 512
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    grain = fbm(S, 16, 4, 401)

    # Strecha falcovaný plech / bridlica #3F3834
    seams = np.abs(np.sin(xx * math.pi * 12.0)) > 0.96
    c_roof = hex_to_rgb("#3F3834") * (0.86 + 0.24 * grain[..., None])
    bc_r = np.where(seams[..., None], c_roof * 1.15, c_roof)
    h_r = np.where(seams, 0.92, 0.50 + 0.14 * grain)
    ao_r = np.where(seams, 0.96, 0.88)
    rough_r = 0.56 + 0.18 * grain
    metal_r = np.full((S, S), 0.35, dtype=np.float32)
    save_pbr_set("RoofSlate", bc_r, ao_r, rough_r, metal_r, h_r, normal_strength=2.6)

    # Prístavná oceľ #6F94AD s lokálnou hrdzou na hranách
    rust_mask = np.clip((fbm(S, 7, 4, 433) - 0.60) / 0.14, 0.0, 1.0)
    c_steel = hex_to_rgb("#5D7E94") * (0.85 + 0.22 * grain[..., None])
    c_rust = hex_to_rgb("#6E3E2C") * (0.85 + 0.25 * grain[..., None])
    bc_s = c_steel * (1.0 - rust_mask[..., None]) + c_rust * rust_mask[..., None]
    h_s = 0.55 + 0.18 * grain - 0.20 * rust_mask
    ao_s = 0.90 - 0.12 * rust_mask
    rough_s = 0.38 * (1.0 - rust_mask) + 0.86 * rust_mask
    metal_s = 0.85 * (1.0 - rust_mask) + 0.08 * rust_mask
    save_pbr_set("PortSteel", bc_s, ao_s, rough_s, metal_s, h_s, normal_strength=2.2)

    # Drevo (dvere č. 24, stôl, lavičky, mólo)
    wood_streak = fbm(S, 8, 4, 467)
    rings = 0.5 + 0.5 * np.sin((yy * 3.0 + xx * 18.0 + wood_streak * 2.5) * math.pi)
    c_wood = hex_to_rgb("#5A3B2E") * (0.78 + 0.32 * rings[..., None])
    save_pbr_set("BalticWood", c_wood, np.full((S, S), 0.92, np.float32), 0.58 + 0.16 * rings, np.zeros((S, S), np.float32), 0.5 + 0.3 * rings, 2.0)

    # Staromestská akcentná červená #8A3A32 (dvere / markíza Bursztyn)
    c_red = hex_to_rgb("#8A3A32") * (0.88 + 0.18 * grain[..., None])
    save_pbr_set("OldTownRed", c_red, np.full((S, S), 0.93, np.float32), 0.52 + 0.14 * grain, np.zeros((S, S), np.float32), 0.5 + 0.16 * grain, 1.5)

    # Panelák S4 béžový betón so škárami panelov
    p_joint = (yy * 4.0 % 1.0 < 0.025) | (xx * 3.0 % 1.0 < 0.025)
    c_pan = hex_to_rgb("#C5B8A2") * (0.90 + 0.16 * grain[..., None])
    bc_p = np.where(p_joint[..., None], hex_to_rgb("#6E675C"), c_pan)
    save_pbr_set("PanelakConcrete", bc_p, np.where(p_joint, 0.58, 0.92), np.full((S, S), 0.86, np.float32), np.zeros((S, S), np.float32), np.where(p_joint, 0.18, 0.78 + 0.12 * grain), 2.8)


def build_pine_alpha_cutout():
    """Ostrá RGBA Alpha-Cutout textúra vetvičiek baltskej borovice (žiadne gule ani polopriehľadná hmla!)."""
    S = 512
    bc = np.zeros((S, S, 4), dtype=np.float32)
    height = np.full((S, S), 0.5, dtype=np.float32)
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S

    # Stredová vetvička
    stem = (np.abs(xx - 0.5) < 0.018 * (1.15 - yy)) & (yy > 0.08) & (yy < 0.96)
    bc[stem, :3] = hex_to_rgb("#4A3427")
    bc[stem, 3] = 255.0
    height[stem] = 0.85

    # Zväzky ihličia pod uhlom (borovica lesná — Pinus sylvestris)
    rng = np.random.default_rng(777)
    for b in range(74):
        by = 0.14 + (b / 74.0) * 0.78
        side = 1.0 if (b % 2 == 0) else -1.0
        bx = 0.5 + side * 0.01
        base_ang = (-0.65 if side > 0 else math.pi + 0.65) + rng.uniform(-0.18, 0.18)
        for n in range(7):
            ang = base_ang + (n - 3) * 0.11
            length = rng.uniform(0.16, 0.34) * (1.12 - 0.55 * by)
            steps = 64
            t = np.linspace(0.0, 1.0, steps)
            px = np.clip(((bx + np.cos(ang) * length * t) * S).astype(np.int32), 1, S - 2)
            py = np.clip(((by + np.sin(ang) * length * t * 0.75 - 0.04 * t) * S).astype(np.int32), 1, S - 2)
            shade = rng.uniform(0.82, 1.18)
            col = np.clip(hex_to_rgb("#2E4638") * shade, 0, 255)
            for dx in (-1, 0, 1):
                for dy in (-1, 0, 1):
                    bc[py + dy, px + dx, :3] = col
                    bc[py + dy, px + dx, 3] = 255.0
                    height[py + dy, px + dx] = 0.72

    ao = np.where(bc[..., 3] > 127, 0.88, 1.0).astype(np.float32)
    rough = np.full((S, S), 0.66, dtype=np.float32)
    metal = np.zeros((S, S), dtype=np.float32)
    save_pbr_set("PineNeedles", bc, ao, rough, metal, height, normal_strength=2.0)


if __name__ == "__main__":
    build_brick_set("BrickOld", "#6B443C", "#4E332E", seed=101)
    build_brick_set("BrickDark", "#4E332E", "#382420", seed=113)
    build_wet_asphalt()
    build_sidewalk_pavers()
    build_plaster("PlasterWarm", "#D9C6A6", seed=331)
    build_plaster("PlasterGreen", "#C3C9AD", seed=347)
    build_roof_and_metals()
    build_pine_alpha_cutout()
    print(f"Generated PBR sets in {OUT_DIR}: {len(os.listdir(OUT_DIR))} PNG texture files.")
