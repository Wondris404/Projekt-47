"""
Generátor 38 unikátnych realistických 3D modelov mesta Błiańsk (Projekt-47, Blender 5.3.1 -> Godot 4.7)
Výstupy:
  - carbon_bliansk_test/blender/bliansk_assets_catalog.blend
  - carbon_bliansk_test/blender/catalog_manifest.json
  - carbon_bliansk_test/blender/renders/01_katalog_kontaktny_harok_raw.png
"""

import os
import sys
import json
import math
import time
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
from bpy_extras.object_utils import world_to_camera_view

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import pbr_library as pbr

BLENDER_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
RENDERS_DIR = os.path.join(BLENDER_DIR, "renders")
os.makedirs(RENDERS_DIR, exist_ok=True)


# ==============================================================================
# NÍZKOÚROVŇOVÉ BMESH STAVEBNÉ PRIMITÍVY (Čisté quady, správne normály, UV)
# ==============================================================================

class MeshBuilder:
    def __init__(self, name: str):
        self.name = name
        self.bm = bmesh.new()
        self.uv_layer = self.bm.loops.layers.uv.verify()
        self.mats = []
        self.mat_map = {}

    def mat_idx(self, mat: bpy.types.Material) -> int:
        if mat.name not in self.mat_map:
            self.mat_map[mat.name] = len(self.mats)
            self.mats.append(mat)
        return self.mat_map[mat.name]

    def add_box(self, size, center, mat, rot_euler=(0.0, 0.0, 0.0)):
        sx, sy, sz = size
        m = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
        ret = bmesh.ops.create_cube(self.bm, size=1.0, matrix=m)
        midx = self.mat_idx(mat)
        verts_set = set(ret["verts"])
        for f in self.bm.faces:
            if all(v in verts_set for v in f.verts):
                f.material_index = midx
        return ret["verts"]

    def add_prism_roof(self, width_x, depth_y, z_base, ridge_h, mat, overhang=0.35, ridge_along_x=True):
        wx = width_x * 0.5 + overhang
        dy = depth_y * 0.5 + overhang
        midx = self.mat_idx(mat)
        if ridge_along_x:
            v0 = self.bm.verts.new((-wx, -dy, z_base))
            v1 = self.bm.verts.new((wx, -dy, z_base))
            v2 = self.bm.verts.new((wx, dy, z_base))
            v3 = self.bm.verts.new((-wx, dy, z_base))
            v4 = self.bm.verts.new((-wx, 0.0, z_base + ridge_h))
            v5 = self.bm.verts.new((wx, 0.0, z_base + ridge_h))
            faces = [
                (v0, v1, v5, v4),
                (v2, v3, v4, v5),
                (v0, v4, v3),
                (v1, v2, v5),
                (v3, v2, v1, v0),
            ]
        else:
            v0 = self.bm.verts.new((-wx, -dy, z_base))
            v1 = self.bm.verts.new((wx, -dy, z_base))
            v2 = self.bm.verts.new((wx, dy, z_base))
            v3 = self.bm.verts.new((-wx, dy, z_base))
            v4 = self.bm.verts.new((0.0, -dy, z_base + ridge_h))
            v5 = self.bm.verts.new((0.0, dy, z_base + ridge_h))
            faces = [
                (v0, v4, v5, v3),
                (v1, v2, v5, v4),
                (v0, v1, v4),
                (v3, v5, v2),
                (v3, v2, v1, v0),
            ]
        for fv in faces:
            f = self.bm.faces.new(fv)
            f.material_index = midx

    def add_cylinder(self, radius, depth, center, mat, segments=16, rot_euler=(0.0, 0.0, 0.0), r_top=None):
        r2 = radius if r_top is None else r_top
        m = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        ret = bmesh.ops.create_cone(
            self.bm,
            cap_ends=True,
            cap_tris=False,
            segments=segments,
            radius1=radius,
            radius2=r2,
            depth=depth,
            matrix=m
        )
        midx = self.mat_idx(mat)
        vset = set(ret["verts"])
        for f in self.bm.faces:
            if all(v in vset for v in f.verts):
                f.material_index = midx
        return ret["verts"]

    def add_foliage_card(self, w, h, center, rot_euler, mat):
        """0..1 UV mapovaná karta s alpha-cutout ihličím (zachová presné UV pre T_PineNeedles_BC.png!)."""
        hw = w * 0.5
        m = Matrix.Translation(center) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        pts = [
            m @ Vector((-hw, 0.0, 0.0)),
            m @ Vector((hw, 0.0, 0.0)),
            m @ Vector((hw, 0.0, h)),
            m @ Vector((-hw, 0.0, h)),
        ]
        uvs = [(0.02, 0.04), (0.98, 0.04), (0.98, 0.98), (0.02, 0.98)]
        verts = [self.bm.verts.new(p) for p in pts]
        f = self.bm.faces.new(verts)
        f.material_index = self.mat_idx(mat)
        for loop, uv in zip(f.loops, uvs):
            loop[self.uv_layer].uv = uv

    def add_recessed_window(self, cx, y_face, cz, w, h, mat_frame, mat_sill, mat_glass, facing_neg_y=True):
        """Architektonické okno s kamenným parapetom, šambránou, dreveným krížovým rámom a sklom pred nosnou stenou (0 z-fighting!)."""
        sgn = -1.0 if facing_neg_y else 1.0
        # Tmavé ostenie + sklo predsadené 1.8 cm pred rovinu muriva (aby sa nestratilo v plnom kvádri budovy!)
        self.add_box((w - 0.04, 0.024, h - 0.04), (cx, y_face + sgn * 0.018, cz), mat_glass)
        # Kamenný parapet (presahuje 11 cm pred fasádu) a nadokenná rímsa
        self.add_box((w + 0.18, 0.14, 0.08), (cx, y_face + sgn * 0.075, cz - h * 0.5 - 0.042), mat_sill)
        self.add_box((w + 0.16, 0.10, 0.11), (cx, y_face + sgn * 0.055, cz + h * 0.5 + 0.057), mat_sill)
        # Drevený rám okna (4 strany + zvislý a vodorovný stĺpik)
        ft = 0.065
        wy = y_face + sgn * 0.045
        self.add_box((w, 0.05, ft), (cx, wy, cz + h * 0.5 - ft * 0.5), mat_frame)
        self.add_box((w, 0.05, ft), (cx, wy, cz - h * 0.5 + ft * 0.5), mat_frame)
        self.add_box((ft, 0.05, h - ft * 2.02), (cx - w * 0.5 + ft * 0.5, wy, cz), mat_frame)
        self.add_box((ft, 0.05, h - ft * 2.02), (cx + w * 0.5 - ft * 0.5, wy, cz), mat_frame)
        self.add_box((0.045, 0.042, h - ft * 2.04), (cx, y_face + sgn * 0.042, cz), mat_frame)
        self.add_box((w - ft * 2.04, 0.042, 0.045), (cx, y_face + sgn * 0.039, cz + h * 0.16), mat_frame)

    def build_object(self, collection, pivot_mode="BOTTOM_CENTER", texel_meters=1.0) -> bpy.types.Object:
        mesh = bpy.data.meshes.new(self.name)
        for m in self.mats:
            mesh.materials.append(m)
        self.bm.to_mesh(mesh)
        self.bm.free()

        obj = bpy.data.objects.new(self.name, mesh)
        collection.objects.link(obj)
        pbr.finalize_game_mesh(obj, pivot_mode=pivot_mode, texel_meters=texel_meters)
        return obj


# ==============================================================================
# 38 UNIKÁTNYCH MODELOV MESTA BŁIAŃSK (S1–S4, Interiér č. 24, Ulica, Vozidlá, Príroda, Mierka)
# ==============================================================================

def create_all_unique_assets(M: dict, col_catalog: bpy.types.Collection):
    assets = []

    def reg(obj, code, title, category, ref_id):
        dims = obj.dimensions
        tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        assets.append({
            "code": code,
            "name": obj.name,
            "title": title,
            "category": category,
            "ref_id": ref_id,
            "dims": [round(dims.x, 2), round(dims.y, 2), round(dims.z, 2)],
            "tris": tris,
            "materials": [m.name for m in obj.data.materials if m],
            "obj": obj
        })

    # --------------------------------------------------------------------------
    # KATEGÓRIA 1: BUDOVY & MODULÁRNE FASÁDY (9 hero modelov)
    # --------------------------------------------------------------------------

    # 01. 5-poschodová tehlová kamienica S1 (4,2 m prízemie + 4×3,1 m poschodia = 16,6 m rímsa + strecha = 19,1 m)
    b = MeshBuilder("SM_01_Kamienica_Brick_5F")
    W, D, H_gf, H_fl = 12.0, 13.0, 4.2, 3.1
    H_wall = H_gf + 4 * H_fl  # 16.6 m!
    b.add_box((W + 0.16, D + 0.16, 0.75), (0, 0, 0.375), M["granite"])          # Kamenný sokel
    b.add_box((W, D, H_wall - 0.75), (0, 0, 0.75 + (H_wall - 0.75) * 0.5), M["brick"])
    # Kordónové rímsy nad prízemím (4,2 m) a pod strechou (16,6 m)
    b.add_box((W + 0.35, D + 0.35, 0.28), (0, 0, H_gf), M["plaster"])
    b.add_box((W + 0.55, D + 0.55, 0.38), (0, 0, H_wall), M["plaster"])
    # Zvislé tehlové pilastre a dažďový zvod
    for px in (-5.65, -1.9, 1.9, 5.65):
        b.add_box((0.36, 0.16, H_wall), (px, -D * 0.5 - 0.04, H_wall * 0.5), M["brick_dark"])
    b.add_cylinder(0.06, H_wall, (5.82, -D * 0.5 - 0.12, H_wall * 0.5), M["dark_iron"], segments=10)
    # Prízemie: dvere 2,1 × 0,9 m + 2 teplé výklady
    b.add_box((1.16, 0.24, 2.24), (-3.8, -D * 0.5, 1.12), M["granite"])
    b.add_box((0.90, 0.12, 2.10), (-3.8, -D * 0.5 - 0.03, 1.05), M["wood"])     # Dvere 2,1 × 0,9 m!
    b.add_recessed_window(0.0, -D * 0.5, 2.15, 2.6, 2.2, M["dark_iron"], M["granite"], M["glass_warm"])
    b.add_recessed_window(3.7, -D * 0.5, 2.15, 2.6, 2.2, M["dark_iron"], M["granite"], M["glass_warm"])
    # 4 horné poschodia × 4 okná (väčšina tmavá v noci, len 1 byt jemne svieti — gtav_099)
    for fl in range(4):
        cz = H_gf + fl * H_fl + 1.62
        for ci, cx in enumerate((-4.1, -1.38, 1.38, 4.1)):
            gl = M["glass_warm"] if (fl == 1 and ci == 2) else M["glass_dark"]
            b.add_recessed_window(cx, -D * 0.5, cz, 1.32, 1.85, M["wood"], M["plaster"], gl)
            b.add_recessed_window(cx, D * 0.5, cz, 1.25, 1.75, M["wood"], M["plaster"], M["glass_dark"], facing_neg_y=False)
    b.add_prism_roof(W, D, H_wall + 0.18, 2.4, M["roof"], overhang=0.4)
    b.add_box((0.85, 0.85, 1.6), (-3.2, -1.8, H_wall + 1.9), M["brick_dark"])   # Komín
    reg(b.build_object(col_catalog, texel_meters=1.2), "SM_01", "Tehlová kamienica 5NP (#6B443C)", "Budovy S1–S4", "gtav_081")

    # 02. 5-poschodová omietková kamienica S1 (#D9C6A6 + balkón na 2.NP podľa gtavi_084)
    b = MeshBuilder("SM_02_Kamienica_Plaster_5F")
    b.add_box((11.6, 12.8, 0.80), (0, 0, 0.40), M["granite"])
    b.add_box((11.4, 12.6, 3.40), (0, 0, 2.50), M["plaster_g"])
    b.add_box((11.4, 12.6, 12.40), (0, 0, 10.40), M["plaster"])
    b.add_box((11.8, 13.0, 0.30), (0, 0, 4.20), M["plaster"])
    b.add_box((12.0, 13.2, 0.36), (0, 0, 16.60), M["plaster"])
    # Balkón 2. poschodia s kovaným zábradlím (gtavi_084)
    b.add_box((5.4, 1.15, 0.18), (0, -6.3 - 0.52, 4.35), M["granite"])
    for rx in [x * 0.45 for x in range(-5, 6)]:
        b.add_box((0.04, 0.04, 0.98), (rx, -6.3 - 1.04, 4.93), M["dark_iron"])
    b.add_box((5.4, 0.06, 0.06), (0, -6.3 - 1.04, 5.42), M["dark_iron"])
    b.add_box((0.90, 0.12, 2.10), (3.8, -6.32, 1.05), M["red_old"])
    b.add_recessed_window(-2.8, -6.3, 2.15, 2.8, 2.2, M["dark_iron"], M["granite"], M["glass_warm"])
    b.add_recessed_window(0.6, -6.3, 2.15, 2.6, 2.2, M["dark_iron"], M["granite"], M["glass_warm"])
    for fl in range(4):
        cz = 4.2 + fl * 3.1 + 1.60
        for ci, cx in enumerate((-3.8, -1.25, 1.25, 3.8)):
            gl = M["glass_warm"] if (fl == 0 and ci == 1) else M["glass_dark"]
            b.add_recessed_window(cx, -6.3, cz, 1.26, 1.82, M["wood"], M["granite"], gl)
    b.add_prism_roof(11.4, 12.6, 16.75, 2.2, M["roof"], overhang=0.38)
    reg(b.build_object(col_catalog, texel_meters=1.5), "SM_02", "Omietková kamienica 5NP (#D9C6A6)", "Budovy S1–S4", "gtavi_084")

    # 03. Rohový blok S1 so skoseným nárožným arkierom (#4E332E + #6B443C)
    b = MeshBuilder("SM_03_Corner_Block_S1")
    b.add_box((13.6, 13.6, 0.80), (0, 0, 0.40), M["granite"])
    b.add_box((13.4, 13.4, 16.0), (0, 0, 8.80), M["brick_dark"])
    # Rohová vežička / arkier na JZ rohu
    b.add_cylinder(1.85, 14.5, (-6.2, -6.2, 9.8), M["brick"], segments=8)
    b.add_cylinder(2.05, 2.4, (-6.2, -6.2, 18.2), M["roof"], segments=8, r_top=0.12)
    b.add_box((14.0, 14.0, 0.36), (0, 0, 16.8), M["plaster"])
    b.add_prism_roof(13.4, 13.4, 16.95, 2.3, M["roof"])
    for fl in range(4):
        cz = 4.3 + fl * 3.1 + 1.5
        for cx in (-2.8, 0.4, 3.6):
            b.add_recessed_window(cx, -6.7, cz, 1.30, 1.80, M["wood"], M["plaster"], M["glass_dark"])
            # Bočná ulica 12 m fasáda
            b.add_box((0.12, 1.30, 1.80), (-6.72, cx, cz), M["glass_dark"])
    b.add_recessed_window(1.2, -6.7, 2.15, 3.2, 2.2, M["dark_iron"], M["granite"], M["glass_warm"])
    b.add_box((0.90, 0.12, 2.10), (-2.8, -6.72, 1.05), M["wood"])
    reg(b.build_object(col_catalog, texel_meters=1.2), "SM_03", "Rohová kamienica s arkierom S1", "Budovy S1–S4", "gtav_004")

    # 04. HERO: DOM Č. 24 S OTVORENÝM PRIEHĽADOM Z CHODNÍKA DO IZBY (cp77_007 + gtav_002)
    # Skutočná dutá prízemná miestnosť (šírka 6,6 m × hĺbka 6,2 m × výška 3,85 m) so skutočným dverným otvorom 2,10 × 0,90 m a čírym výkladom!
    b = MeshBuilder("SM_04_Dom24_Hero_Shell")
    # Podlaha izby č. 24 (drevené parkety Z = 0..0.16 m, zarovnané s prahom chodníka +0,14 m)
    b.add_box((11.6, 12.4, 0.16), (0, 0, 0.08), M["wood"])
    # Zadná a bočné nosné steny prízemia (výška 4,20 m)
    b.add_box((11.6, 0.45, 4.04), (0, 6.0, 2.18), M["brick"])                   # Zadná fasáda
    b.add_box((0.45, 12.4, 4.04), (-5.58, 0, 2.18), M["brick"])                 # Ľavý štít
    b.add_box((0.45, 12.4, 4.04), (5.58, 0, 2.18), M["brick"])                  # Pravý štít
    b.add_box((0.32, 12.0, 3.88), (1.80, 0, 2.10), M["plaster"])                # Vnútorná priečka izby č. 24
    b.add_box((7.20, 0.32, 3.88), (-1.90, 0.60, 2.10), M["plaster"])            # Zadná omietková stena izby č. 24
    # Vnútorná omietka ľavej steny izby
    b.add_box((0.08, 6.6, 3.85), (-5.30, -2.7, 2.08), M["plaster"])
    # Predná uličná fasáda prízemia (Y = -6.0 m, hrúbka múru 0,42 m) poskladaná okolo SKUTOČNÝCH OTVOROV:
    #   - Dverný otvor: X od -3.75 do -2.85 (šírka 0,90 m!), Z od 0.16 do 2.26 (výška 2,10 m!)
    #   - Výkladný otvor: X od -1.80 do +0.80 (šírka 2,60 m), Z od 0.96 do 3.10 (výška 2,14 m)
    yf = -6.00
    wt = 0.42
    b.add_box((1.85, wt, 4.04), (-4.675, yf, 2.18), M["brick"])                 # Ľavý pilier pri dverách
    b.add_box((1.05, wt, 4.04), (-2.325, yf, 2.18), M["brick"])                 # Stĺpik medzi dverami a výkladom (tu visí tabuľka "24" a vnútri SM_37_Sconce!)
    b.add_box((5.00, wt, 4.04), (3.30, yf, 2.18), M["brick"])                   # Pravá časť prízemia
    b.add_box((0.90, wt, 1.94), (-3.30, yf, 3.23), M["brick"])                  # Nadpražie nad dverami 2,10 m
    b.add_box((2.60, wt, 0.80), (-0.50, yf, 0.56), M["granite"])                # Parapetný múrik pod výkladom
    b.add_box((2.60, wt, 1.10), (-0.50, yf, 3.65), M["brick"])                  # Nadpražie nad výkladom
    # Zárubňa dverí 2,10 × 0,90 m (tenký 3,5 cm profil zapustený v ostení, aby neclonil šikmý priehľad do izby!)
    b.add_box((0.035, 0.36, 2.09), (-3.73, yf, 1.21), M["red_old"])
    b.add_box((0.035, 0.36, 2.09), (-2.87, yf, 1.21), M["red_old"])
    b.add_box((0.82,  0.36, 0.04), (-3.30, yf, 2.24), M["red_old"])
    b.add_box((2.58, 0.22, 0.08), (-0.50, yf - 0.14, 0.92), M["granite"])       # Parapet výkladu
    b.add_box((2.54, 0.025, 2.08), (-0.50, yf, 2.03), M["glass_clear"])         # Číre výkladné sklo!
    # Modrá smaltovaná tabuľka "24" s bielym okrajom vpravo od dverí (odsadená 4 mm proti z-fightingu!)
    b.add_box((0.30, 0.025, 0.24), (-2.48, yf - 0.225, 1.92), M["police_white"])
    b.add_box((0.25, 0.020, 0.19), (-2.48, yf - 0.249, 1.92), M["enamel_sign"])
    # Strop izby č. 24 + 4 horné tehlové poschodia (s 4 mm dilatačnou medzerou proti koplanárnym plochám!)
    b.add_box((11.64, 12.44, 0.28), (0, 0, 4.35), M["plaster"])
    b.add_box((11.60, 12.40, 12.26), (0, 0, 10.63), M["brick"])
    b.add_box((12.10, 12.90, 0.36), (0, 0, 16.95), M["plaster"])
    for fl in range(4):
        cz = 4.50 + fl * 3.05 + 1.48
        for ci, cx in enumerate((-4.0, -1.35, 1.35, 4.0)):
            gl = M["glass_warm"] if (fl == 2 and ci == 0) else M["glass_dark"]
            b.add_recessed_window(cx, -6.20, cz, 1.30, 1.80, M["wood"], M["plaster"], gl)
    b.add_prism_roof(11.6, 12.4, 17.15, 2.25, M["roof"], overhang=0.40)
    reg(b.build_object(col_catalog, texel_meters=1.15), "SM_04", "Dom č. 24 (Hero priehľad do izby)", "Budovy S1–S4", "cp77_007")

    # 05. Prístavný sklad S2 (tmavá tehla #4E332E + vlnitý oceľový štít a posuvné vráta)
    b = MeshBuilder("SM_05_Port_Warehouse_S2")
    b.add_box((15.6, 10.6, 0.55), (0, 0, 0.275), M["granite"])
    b.add_box((15.4, 10.4, 5.45), (0, 0, 3.275), M["brick_dark"])
    # Posuvné oceľové nákladné vráta + nakladacia rampa
    b.add_box((4.6, 1.2, 0.65), (-2.5, -5.8, 0.325), M["granite"])
    b.add_box((3.6, 0.16, 3.5), (-2.5, -5.26, 2.40), M["steel"])
    b.add_box((4.2, 0.9, 0.14), (-2.5, -5.65, 4.35), M["dark_iron"])            # Strieška nad rampou
    for wx in (2.2, 5.0):
        b.add_recessed_window(wx, -5.2, 3.3, 1.8, 1.4, M["dark_iron"], M["granite"], M["glass_dark"])
    b.add_prism_roof(15.4, 10.4, 6.0, 2.3, M["steel"], overhang=0.45)
    reg(b.build_object(col_catalog, texel_meters=1.3), "SM_05", "Prístavný sklad S2 (tehla + oceľ)", "Budovy S1–S4", "cp77_038")

    # 06. 11-podlažný béžový panelák S4 s vyblednutým modrým zábradlím (11 × 2,8 m = 30,8 m + atika = 31,4 m!)
    b = MeshBuilder("SM_06_Panelak_11F_S4")
    H_pan = 11 * 2.8  # 30.8 m
    b.add_box((18.2, 11.8, 0.60), (0, 0, 0.30), M["granite"])
    b.add_box((18.0, 11.6, H_pan), (0, 0, 0.60 + H_pan * 0.5), M["panelak"])
    b.add_box((18.4, 12.0, 0.45), (0, 0, 0.60 + H_pan + 0.22), M["roof"])       # Strešná atika + strojovňa výťahu
    b.add_box((4.2, 3.8, 2.2), (0, 1.2, 0.60 + H_pan + 1.3), M["panelak"])
    # Vstupná strieška vchodu
    b.add_box((3.2, 1.6, 0.22), (0, -6.5, 2.75), M["panelak"])
    b.add_box((1.4, 0.14, 2.15), (0, -5.85, 1.67), M["dark_iron"])
    # 10 poschodí lodžií s vyblednutým modrým zábradlím (#57748B) a oknami
    for fl in range(1, 11):
        fz = 0.60 + fl * 2.8
        for bx in (-5.6, 5.6):
            b.add_box((3.6, 1.15, 0.16), (bx, -6.35, fz), M["panelak"])
            b.add_box((3.6, 0.08, 1.02), (bx, -6.90, fz + 0.58), M["panel_blue"])
        for wx in (-5.6, -2.0, 0.0, 2.0, 5.6):
            gl = M["glass_warm"] if ((fl + int(abs(wx))) % 7 == 0) else M["glass_dark"]
            b.add_box((1.35, 0.08, 1.42), (wx, -5.82, fz + 1.35), gl)
    reg(b.build_object(col_catalog, texel_meters=2.0), "SM_06", "11-podlažný panelák S4 (31,4 m)", "Budovy S1–S4", "cp77_145")

    # 07. Rybárska chata S3 Mierzeja (drevo + zelenkavá omietka #C3C9AD)
    b = MeshBuilder("SM_07_Fisherman_Cottage_S3")
    b.add_box((8.4, 6.4, 0.45), (0, 0, 0.225), M["granite"])
    b.add_box((8.2, 6.2, 2.95), (0, 0, 1.925), M["plaster_g"])
    b.add_box((0.90, 0.12, 2.10), (-1.6, -3.14, 1.50), M["wood"])
    b.add_recessed_window(1.6, -3.1, 1.85, 1.45, 1.25, M["wood"], M["wood"], M["glass_warm"])
    b.add_prism_roof(8.2, 6.2, 3.40, 2.65, M["roof"], overhang=0.50)
    b.add_box((0.65, 0.65, 1.3), (2.1, 0.8, 5.4), M["brick"])
    reg(b.build_object(col_catalog, texel_meters=1.1), "SM_07", "Rybárska chata S3 Mierzeja", "Budovy S1–S4", "gtavi_030")

    # 08. Pasáž / Prejazd do dvora S1 (klenutý prejazd 3,8 × 4,0 m + 4 poschodia)
    b = MeshBuilder("SM_08_Passage_Arcade_S1")
    b.add_box((2.1, 12.0, 4.2), (-2.95, 0, 2.1), M["brick"])
    b.add_box((2.1, 12.0, 4.2), (2.95, 0, 2.1), M["brick"])
    b.add_box((8.0, 12.0, 12.4), (0, 0, 10.4), M["brick"])
    b.add_box((8.4, 12.4, 0.34), (0, 0, 16.65), M["plaster"])
    for fl in range(4):
        cz = 4.3 + fl * 3.1 + 1.5
        for cx in (-2.0, 2.0):
            b.add_recessed_window(cx, -6.0, cz, 1.28, 1.80, M["wood"], M["plaster"], M["glass_dark"])
    b.add_prism_roof(8.0, 12.0, 16.8, 2.0, M["roof"])
    reg(b.build_object(col_catalog, texel_meters=1.2), "SM_08", "Staromestská pasáž do dvora S1", "Budovy S1–S4", "cp77_103")

    # 09. Vstupný portál Klubu Bursztyn S1 (tmavá tehla #4E332E + markíza #8A3A32 + jantárové lucerny)
    b = MeshBuilder("SM_09_Club_Bursztyn_Portal")
    b.add_box((7.6, 4.2, 4.8), (0, 0, 2.4), M["brick_dark"])
    b.add_box((3.8, 1.35, 0.22), (0, -2.65, 2.75), M["red_old"])                 # Markíza Klubu Bursztyn
    b.add_box((1.6, 0.14, 2.20), (0, -2.12, 1.10), M["wood"])                   # Dvojkrídlové dvere 2,2 m
    b.add_box((2.8, 0.10, 0.48), (0, -2.16, 3.25), M["brass"])                  # Mosadzný vývesný štít BURSZTYN
    for lx in (-1.35, 1.35):
        b.add_box((0.18, 0.22, 0.32), (lx, -2.20, 2.05), M["sconce_emit"])
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_09", "Portál Klubu Bursztyn S1 (#8A3A32)", "Budovy S1–S4", "gtav_099")

    # --------------------------------------------------------------------------
    # KATEGÓRIA 2: INTERIÉR DOMU Č. 24 (7 detailných modelov)
    # --------------------------------------------------------------------------

    # 10. Dverné krídlo domu č. 24 (2,10 × 0,90 m, 90° pántový pivot na ľavej hrane!)
    b = MeshBuilder("SM_10_Door24_Leaf")
    b.add_box((0.90, 0.052, 2.10), (0.45, 0.0, 1.05), M["wood"])
    # Kazetové výplne dverí + mosadzná kľučka so štítkom vo výške 1,02 m
    for pz, ph in ((0.55, 0.72), (1.50, 0.82)):
        b.add_box((0.66, 0.068, ph), (0.45, 0.0, pz), M["red_old"])
    b.add_box((0.04, 0.09, 0.20), (0.80, 0.0, 1.02), M["brass"])
    b.add_box((0.13, 0.14, 0.025), (0.76, 0.0, 1.04), M["brass"])
    reg(b.build_object(col_catalog, pivot_mode="HINGE_LEFT_BOTTOM", texel_meters=0.8), "SM_10", "Dverné krídlo č. 24 (2,1×0,9 m, 90° pivot)", "Interiér č. 24", "gtav_002")

    # 11. SM_37_Sconce — Nástenné svietidlo v izbe č. 24 (Etapa 37, teplé sklo 2700 K + mosadz/liatina)
    b = MeshBuilder("SM_11_SM37_Sconce")
    b.add_cylinder(0.075, 0.025, (0, 0.012, 0.12), M["dark_iron"], segments=16, rot_euler=(math.pi * 0.5, 0, 0))
    b.add_box((0.032, 0.13, 0.032), (0, -0.065, 0.12), M["brass"])
    b.add_cylinder(0.045, 0.05, (0, -0.12, 0.16), M["brass"], segments=16)
    b.add_cylinder(0.085, 0.18, (0, -0.12, 0.26), M["sconce_emit"], segments=18, r_top=0.055)
    reg(b.build_object(col_catalog, texel_meters=0.3), "SM_11", "Nástenné svietidlo SM_37_Sconce", "Interiér č. 24", "cp77_007")

    # 12. Dvojkrídlové okno + rám izby č. 24
    b = MeshBuilder("SM_12_Window24_Frame")
    b.add_recessed_window(0.0, 0.0, 0.96, 1.36, 1.82, M["wood"], M["plaster"], M["glass_clear"])
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_12", "Dvojkrídlové okno s rámom č. 24", "Interiér č. 24", "cp77_105")

    # 13. Dubový stôl v izbe č. 24 (1,35 × 0,80 × 0,76 m)
    b = MeshBuilder("SM_13_Room24_Table")
    b.add_box((1.35, 0.80, 0.045), (0, 0, 0.738), M["wood"])
    b.add_box((1.16, 0.64, 0.07), (0, 0, 0.68), M["wood"])
    for lx in (-0.58, 0.58):
        for ly in (-0.32, 0.32):
            b.add_box((0.065, 0.065, 0.715), (lx, ly, 0.358), M["wood"])
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_13", "Jedálenský stôl izby č. 24", "Interiér č. 24", "cp77_007")

    # 14. Drevená stolička izby č. 24 (0,46 × 0,48 × 0,88 m)
    b = MeshBuilder("SM_14_Room24_Chair")
    b.add_box((0.45, 0.44, 0.035), (0, 0, 0.45), M["wood"])
    for lx in (-0.19, 0.19):
        b.add_box((0.042, 0.042, 0.45), (lx, -0.18, 0.225), M["wood"])
        b.add_box((0.042, 0.042, 0.88), (lx, 0.19, 0.44), M["wood"])
    for sz in (0.64, 0.76, 0.85):
        b.add_box((0.38, 0.025, 0.055), (0, 0.19, sz), M["wood"])
    reg(b.build_object(col_catalog, texel_meters=0.6), "SM_14", "Drevená stolička izby č. 24", "Interiér č. 24", "cp77_007")

    # 15. Kuchynská linka s drezom (izba č. 24 / S4 byt)
    b = MeshBuilder("SM_15_Room24_Kitchenette")
    b.add_box((1.65, 0.60, 0.86), (0, 0, 0.43), M["plaster_g"])
    b.add_box((1.70, 0.64, 0.04), (0, -0.01, 0.88), M["wood"])
    b.add_box((0.52, 0.42, 0.03), (0.38, 0, 0.905), M["steel"])                 # Nerezový drez
    b.add_cylinder(0.016, 0.24, (0.38, 0.18, 1.02), M["steel"], segments=10)    # Batéria
    for dx in (-0.54, 0.0, 0.54):
        b.add_box((0.50, 0.02, 0.72), (dx, -0.31, 0.44), M["wood"])
    reg(b.build_object(col_catalog, texel_meters=0.9), "SM_15", "Kuchynská linka s drezom", "Interiér č. 24", "cp77_107")

    # 16. Rebrovaný liatinový radiátor pod oknom
    b = MeshBuilder("SM_16_CastIron_Radiator")
    for i in range(10):
        rx = -0.45 + i * 0.10
        b.add_box((0.065, 0.15, 0.62), (rx, 0, 0.35), M["plaster"])
    b.add_cylinder(0.025, 1.02, (0, 0, 0.60), M["dark_iron"], segments=10, rot_euler=(0, math.pi * 0.5, 0))
    b.add_cylinder(0.025, 1.02, (0, 0, 0.10), M["dark_iron"], segments=10, rot_euler=(0, math.pi * 0.5, 0))
    reg(b.build_object(col_catalog, texel_meters=0.5), "SM_16", "Liatinový rebrový radiátor", "Interiér č. 24", "cp77_105")

    # --------------------------------------------------------------------------
    # KATEGÓRIA 3: ULICA & MESTSKÝ MOBILIÁR (13 modelov)
    # --------------------------------------------------------------------------

    # 17. Segment hlavnej 24 m tepny s električkovou traťou (2,5 m chodníky + 14 cm obrubníky + 2×6,25 m mokrý asfalt + 6,5 m električkový pás!)
    b = MeshBuilder("SM_17_Artery_24m_Segment")
    L_seg = 16.0
    # Vozovka 19,0 m medzi chodníkmi (Z = 0.00 m vrchná plocha asfaltu!)
    b.add_box((24.0, L_seg, 0.20), (0, 0, -0.10), M["asphalt"])
    # Ľavý a pravý chodník šírky 2,50 m (výška +0,14 m nad asfaltom!)
    b.add_box((2.50, L_seg, 0.14), (-10.75, 0, 0.07), M["sidewalk"])
    b.add_box((2.50, L_seg, 0.14), (10.75, 0, 0.07), M["sidewalk"])
    # Žulové obrubníky 15 × 14 cm
    b.add_box((0.18, L_seg, 0.145), (-9.48, 0, 0.072), M["granite"])
    b.add_box((0.18, L_seg, 0.145), (9.48, 0, 0.072), M["granite"])
    # Stredový 6,50 m električkový pás + 4 oceľové koľajnice (rozchod 1,435 m v oboch smeroch!)
    b.add_box((6.50, L_seg, 0.025), (0, 0, 0.012), M["granite"])
    for track_cx in (-1.65, 1.65):
        for rail_off in (-0.7175, 0.7175):
            b.add_box((0.065, L_seg, 0.038), (track_cx + rail_off, 0, 0.032), M["rail_steel"])
    # Prerušované čiary jazdných pruhov (3,2 m pruhy)
    for dash_y in (-6.0, -2.0, 2.0, 6.0):
        b.add_box((0.14, 2.2, 0.006), (-6.35, dash_y, 0.004), M["zebra_paint"])
        b.add_box((0.14, 2.2, 0.006), (6.35, dash_y, 0.004), M["zebra_paint"])
    obj_art = b.build_object(col_catalog, pivot_mode="BOTTOM_CENTER", texel_meters=2.0)
    # Zarovnať Z tak, aby vrch asfaltu bol presne Z = 0.20 (alebo posun v scéne Z = -0.20 -> asfalt na Z=0.000!)
    reg(obj_art, "SM_17", "Segment 24 m tepny + električka", "Ulica & Mobiliár", "gtav_081")

    # 18. Bočná 12 m ulica so 4 m priechodom pre chodcov (Zebra)
    b = MeshBuilder("SM_18_SideStreet_12m_Zebra")
    b.add_box((12.0, 14.0, 0.20), (0, 0, -0.10), M["asphalt"])
    b.add_box((2.0, 14.0, 0.14), (-5.0, 0, 0.07), M["sidewalk"])
    b.add_box((2.0, 14.0, 0.14), (5.0, 0, 0.07), M["sidewalk"])
    b.add_box((0.16, 14.0, 0.145), (-3.98, 0, 0.072), M["granite"])
    b.add_box((0.16, 14.0, 0.145), (3.98, 0, 0.072), M["granite"])
    # 4 m široký priechod pre chodcov
    for zx in [x * 0.85 for x in range(-4, 5)]:
        b.add_box((0.46, 4.0, 0.008), (zx, -4.2, 0.005), M["zebra_paint"])
    reg(b.build_object(col_catalog, texel_meters=2.0), "SM_18", "Bočná 12 m ulica + 4 m priechod", "Ulica & Mobiliár", "gtavi_032")

    # 19. Sodíková pouličná lampa Błiańsk (výška 8,2 m, emisia #D48942)
    b = MeshBuilder("SM_19_Sodium_StreetLamp")
    b.add_cylinder(0.16, 1.1, (0, 0, 0.55), M["dark_iron"], segments=12, r_top=0.12)
    b.add_cylinder(0.10, 6.9, (0, 0, 4.55), M["steel"], segments=12, r_top=0.065)
    b.add_cylinder(0.055, 2.0, (0.92, 0, 8.05), M["steel"], segments=10, rot_euler=(0, math.radians(78), 0))
    b.add_box((0.62, 0.28, 0.14), (1.88, 0, 8.20), M["dark_iron"])
    b.add_box((0.48, 0.22, 0.05), (1.90, 0, 8.11), M["sodium_emit"])
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_19", "Sodíková pouličná lampa (#D48942)", "Ulica & Mobiliár", "gtav_099")

    # 20. Trolejový stĺp električkovej trate (výška 7,6 m, obojstranný výložník)
    b = MeshBuilder("SM_20_Tram_Catenary_Pole")
    b.add_box((0.26, 0.26, 7.6), (0, 0, 3.8), M["steel"])
    b.add_box((4.40, 0.10, 0.12), (0, 0, 6.85), M["steel"])
    for ix in (-1.65, 1.65):
        b.add_cylinder(0.06, 0.24, (ix, 0, 6.68), M["plaster"], segments=10)
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_20", "Trolejový stĺp električky (7,6 m)", "Ulica & Mobiliár", "gtav_081")

    # 21. Prístrešok zastávky električky / autobusu
    b = MeshBuilder("SM_21_Tram_Stop_Shelter")
    for px in (-1.95, 0.0, 1.95):
        b.add_box((0.08, 0.08, 2.48), (px, 0.65, 1.24), M["steel"])
    b.add_box((4.30, 1.65, 0.10), (0, 0.05, 2.52), M["roof"])
    b.add_box((3.82, 0.03, 2.05), (0, 0.65, 1.28), M["glass_clear"])
    b.add_box((0.03, 1.35, 2.05), (-1.95, 0.0, 1.28), M["glass_clear"])
    b.add_box((2.60, 0.42, 0.05), (-0.2, 0.42, 0.46), M["wood"])                 # Lavička v zastávke
    b.add_box((0.72, 0.08, 1.05), (1.45, 0.58, 1.42), M["glass_warm"])           # Podsvietený cestovný poriadok
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_21", "Zastávka MHD s prístreškom", "Ulica & Mobiliár", "gtav_080")

    # 22. Mestská lavička (liatina + drevo)
    b = MeshBuilder("SM_22_Street_Bench")
    for lx in (-0.78, 0.78):
        b.add_box((0.06, 0.56, 0.44), (lx, 0, 0.22), M["dark_iron"])
        b.add_box((0.06, 0.06, 0.42), (lx, 0.24, 0.64), M["dark_iron"])
    for sy in (-0.18, -0.04, 0.10):
        b.add_box((1.84, 0.10, 0.035), (0, sy, 0.45), M["wood"])
    for sz in (0.62, 0.77):
        b.add_box((1.84, 0.035, 0.11), (0, 0.22, sz), M["wood"])
    reg(b.build_object(col_catalog, texel_meters=0.6), "SM_22", "Pouličná lavička (liatina/drevo)", "Ulica & Mobiliár", "gtav_004")

    # 23. Mestský odpadkový kôš so strieškou
    b = MeshBuilder("SM_23_Trash_Bin")
    b.add_cylinder(0.06, 0.96, (0, 0.20, 0.48), M["dark_iron"], segments=10)
    b.add_cylinder(0.20, 0.58, (0, 0, 0.48), M["dark_iron"], segments=14)
    b.add_cylinder(0.24, 0.05, (0, 0, 0.88), M["steel"], segments=14, r_top=0.16)
    reg(b.build_object(col_catalog, texel_meters=0.5), "SM_23", "Odpadkový kôš so strieškou", "Ulica & Mobiliár", "gtav_002")

    # 24. Oceľové uličné zábradlie (2,0 m modul)
    b = MeshBuilder("SM_24_Pedestrian_Railing")
    for px in (-0.96, 0.96):
        b.add_box((0.06, 0.06, 1.04), (px, 0, 0.52), M["steel"])
    b.add_box((2.00, 0.06, 0.05), (0, 0, 1.02), M["steel"])
    b.add_box((2.00, 0.04, 0.04), (0, 0, 0.22), M["steel"])
    for bx in [x * 0.24 for x in range(-3, 4)]:
        b.add_box((0.025, 0.025, 0.78), (bx, 0, 0.62), M["steel"])
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_24", "Uličné zábradlie (#6F94AD, 2 m)", "Ulica & Mobiliár", "gtavi_084")

    # 25. Liatinový chodníkový stĺpik (proti parkovaniu na 24 m tepne!)
    b = MeshBuilder("SM_25_Cast_Bollard")
    b.add_cylinder(0.11, 0.14, (0, 0, 0.07), M["dark_iron"], segments=14)
    b.add_cylinder(0.085, 0.68, (0, 0, 0.48), M["dark_iron"], segments=14, r_top=0.075)
    b.add_box((0.16, 0.16, 0.04), (0, 0, 0.74), M["brass"])                     # Reflexný prstenec
    b.add_cylinder(0.08, 0.09, (0, 0, 0.86), M["dark_iron"], segments=14, r_top=0.02)
    reg(b.build_object(col_catalog, texel_meters=0.4), "SM_25", "Chodníkový liatinový stĺpik", "Ulica & Mobiliár", "gtav_081")

    # 26. Stromová mriežka / obrubníkový kvetináč
    b = MeshBuilder("SM_26_Tree_Grate_Planter")
    for side in (-0.62, 0.62):
        b.add_box((1.40, 0.16, 0.18), (0, side, 0.09), M["granite"])
        b.add_box((0.16, 1.08, 0.18), (side, 0, 0.09), M["granite"])
    for gx in (-0.36, -0.18, 0.18, 0.36):
        b.add_box((0.05, 1.06, 0.03), (gx, 0, 0.14), M["dark_iron"])
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_26", "Chodníková stromová mriežka", "Ulica & Mobiliár", "gtav_081")

    # 27. Pouličná elektrická rozvodná skriňa
    b = MeshBuilder("SM_27_Utility_Junction_Box")
    b.add_box((0.88, 0.44, 0.18), (0, 0, 0.09), M["granite"])
    b.add_box((0.84, 0.40, 1.18), (0, 0, 0.77), M["steel"])
    b.add_box((0.90, 0.46, 0.06), (0, 0, 1.38), M["dark_iron"])
    for dx in (-0.20, 0.20):
        b.add_box((0.36, 0.02, 0.98), (dx, -0.205, 0.78), M["steel"])
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_27", "Pouličná rozvodná skriňa", "Ulica & Mobiliár", "cp77_067")

    # 28. Dopravná značka Priechod pre chodcov + Hlavná cesta
    b = MeshBuilder("SM_28_Traffic_Sign_Post")
    b.add_cylinder(0.032, 2.85, (0, 0, 1.425), M["steel"], segments=10)
    b.add_box((0.56, 0.025, 0.56), (0, -0.03, 2.35), M["enamel_sign"])
    b.add_box((0.40, 0.03, 0.40), (0, -0.035, 2.35), M["police_white"])
    b.add_box((0.42, 0.025, 0.42), (0, -0.03, 1.72), M["sodium_emit"], rot_euler=(0, math.pi * 0.25, 0))
    reg(b.build_object(col_catalog, texel_meters=0.6), "SM_28", "Dopravná značka Priechod/Tepna", "Ulica & Mobiliár", "gtav_081")

    # 29. Komunálny kontajner na kolieskach (1 100 L)
    b = MeshBuilder("SM_29_Waste_Container")
    b.add_box((1.24, 0.82, 0.88), (0, 0, 0.56), M["steel"])
    b.add_cylinder(0.42, 1.26, (0, 0, 1.00), M["dark_iron"], segments=12, rot_euler=(0, math.pi * 0.5, 0))
    for wx in (-0.52, 0.52):
        for wy in (-0.32, 0.32):
            b.add_cylinder(0.08, 0.05, (wx, wy, 0.08), M["tire"], segments=10, rot_euler=(0, math.pi * 0.5, 0))
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_29", "Kontajner na odpad 1 100 L", "Ulica & Mobiliár", "gtav_079")

    # --------------------------------------------------------------------------
    # KATEGÓRIA 4: VOZIDLÁ & PRÍSTAV S2 (5 modelov)
    # --------------------------------------------------------------------------

    # 30. HERO: POLICAJNÉ SUV P-47 (kolesá r=0,348 m presne na Z=0,000, otvorené ľavé dvere s vôľou nad 14 cm obrubníkom, interiér + budíky + rampa!)
    b = MeshBuilder("SM_30_Police_SUV_P47")
    r_wheel = 0.348  # Presne 348 mm podľa Etapy 34!
    # 4 Kolesá (spodok pneumatiky je na Z = r_wheel - r_wheel = 0.000 m!)
    for wx in (-0.86, 0.86):
        for wy in (-1.42, 1.42):
            b.add_cylinder(r_wheel, 0.25, (wx, wy, r_wheel), M["tire"], segments=22, rot_euler=(0, math.pi * 0.5, 0))
            b.add_cylinder(0.21, 0.265, (wx, wy, r_wheel), M["rim"], segments=16, rot_euler=(0, math.pi * 0.5, 0))
    # Podvozok a prahy (svetlá výška Z = 0,26 m -> prah dverí Z = 0,29 m > 0,14 m obrubník!)
    b.add_box((1.84, 4.66, 0.14), (0, 0, 0.31), M["dark_iron"])
    # Spodná karoséria + nárazníky (s milimetrovou vôľou proti koplanárnemu z-fightingu!)
    b.add_box((1.90, 4.74, 0.54), (0, 0, 0.654), M["police_navy"])
    b.add_box((1.936, 4.58, 0.13), (0, 0, 0.725), M["police_white"])              # Reflexný hliadkový pás
    b.add_box((1.94, 0.25, 0.33), (0, -2.35, 0.44), M["dark_iron"])               # Predný nárazník
    b.add_box((1.94, 0.25, 0.35), (0, 2.35, 0.45), M["dark_iron"])                # Zadný nárazník
    # Predná kapota
    b.add_box((1.84, 1.35, 0.18), (0, -1.62, 0.96), M["police_navy"], rot_euler=(math.radians(5), 0, 0))
    # Kabína (stĺpiky, strecha, sedadlá, volant a podsvietené budíky!)
    b.add_box((1.68, 2.55, 0.08), (0, 0.32, 1.72), M["police_navy"])             # Strecha
    # Zadná časť kabíny a pravý bok zatvorený
    b.add_box((0.08, 2.45, 0.78), (0.86, 0.32, 1.31), M["glass_dark"])
    b.add_box((0.08, 1.25, 0.78), (-0.86, 0.92, 1.31), M["glass_dark"])          # Ľavé zadné dvere
    b.add_box((1.70, 0.10, 0.76), (0, -0.92, 1.31), M["glass_clear"], rot_euler=(math.radians(28), 0, 0))
    b.add_box((1.68, 0.10, 0.74), (0, 1.58, 1.31), M["glass_dark"], rot_euler=(math.radians(-18), 0, 0))
    # Vnútro kabíny: sedadlá, palubovka, volant, svietiace budíky
    b.add_box((0.52, 0.54, 0.62), (-0.42, -0.10, 0.72), M["dark_iron"])          # Sedadlo vodiča
    b.add_box((0.52, 0.54, 0.62), (0.42, -0.10, 0.72), M["dark_iron"])
    b.add_box((1.62, 0.42, 0.42), (0, -0.68, 0.88), M["dark_iron"])              # Palubná doska
    b.add_box((0.36, 0.04, 0.14), (-0.42, -0.50, 1.04), M["siren_blue"])         # Podsvietené budíky!
    b.add_cylinder(0.18, 0.04, (-0.42, -0.38, 1.00), M["tire"], segments=14, rot_euler=(math.radians(65), 0, 0))
    # OTVORENÉ ĽAVÉ PREDNÉ DVERE (otočené o 40° na prednom pánte X=-0.92, Y=-0.78, spodná hrana Z=0.30 m > 0.14 m obrubník!)
    door_ang = math.radians(-40)
    d_len = 1.06
    dx_c = -0.92 - math.sin(abs(door_ang)) * (d_len * 0.5)
    dy_c = -0.78 + math.cos(abs(door_ang)) * (d_len * 0.5)
    b.add_box((0.09, d_len, 0.62), (dx_c, dy_c, 0.61), M["police_navy"], rot_euler=(0, 0, door_ang))
    b.add_box((0.07, d_len * 0.92, 0.12), (dx_c - 0.01, dy_c, 0.72), M["police_white"], rot_euler=(0, 0, door_ang))
    b.add_box((0.06, d_len * 0.86, 0.58), (dx_c, dy_c, 1.21), M["glass_clear"], rot_euler=(0, 0, door_ang))
    # Svetelná rampa na streche + LED svetlomety
    b.add_box((1.16, 0.28, 0.06), (0, 0.05, 1.78), M["dark_iron"])
    b.add_box((0.52, 0.24, 0.08), (-0.28, 0.05, 1.84), M["siren_red"])
    b.add_box((0.52, 0.24, 0.08), (0.28, 0.05, 1.84), M["siren_blue"])
    for hx in (-0.68, 0.68):
        b.add_box((0.34, 0.08, 0.16), (hx, -2.37, 0.78), M["headlight"])
        b.add_box((0.34, 0.08, 0.16), (hx, 2.37, 0.84), M["taillight"])
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_30", "Policajné SUV P-47 (r=348 mm, dvere)", "Vozidlá & Prístav", "gtav_093")

    # 31. Civilný európsky sedan
    b = MeshBuilder("SM_31_Civil_Sedan")
    rw = 0.315
    for wx in (-0.78, 0.78):
        for wy in (-1.34, 1.34):
            b.add_cylinder(rw, 0.22, (wx, wy, rw), M["tire"], segments=20, rot_euler=(0, math.pi * 0.5, 0))
            b.add_cylinder(0.19, 0.235, (wx, wy, rw), M["rim"], segments=14, rot_euler=(0, math.pi * 0.5, 0))
    b.add_box((1.78, 4.48, 0.48), (0, 0, 0.56), M["sedan_body"])
    b.add_box((1.54, 2.15, 0.52), (0, 0.10, 1.04), M["glass_dark"])
    b.add_box((1.50, 1.85, 0.07), (0, 0.12, 1.32), M["sedan_body"])
    for hx in (-0.62, 0.62):
        b.add_box((0.28, 0.08, 0.13), (hx, -2.24, 0.64), M["headlight"])
        b.add_box((0.30, 0.08, 0.13), (hx, 2.24, 0.68), M["taillight"])
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_31", "Civilný sedan S1", "Vozidlá & Prístav", "gtav_081")

    # 32. Prístavný čln Kuter-04 (výška nad čiarou ponoru 1,380 m < most S2–S1 1,507 m!)
    b = MeshBuilder("SM_32_Port_Boat_Kuter04")
    b.add_box((2.20, 5.40, 0.68), (0, 0.30, 0.34), M["steel"])
    b.add_box((1.50, 1.60, 0.68), (0, -2.60, 0.38), M["steel"], rot_euler=(0, 0, math.pi * 0.25))
    b.add_box((2.32, 5.55, 0.12), (0, 0.25, 0.66), M["red_old"])                 # Odrazová obruba trupu
    b.add_box((1.52, 1.85, 0.66), (0, -0.35, 1.03), M["plaster"])                # Nízka kormidelňa (vrch 1,36 m < 1,507 m!)
    b.add_box((1.44, 1.75, 0.30), (0, -0.35, 1.16), M["glass_clear"])
    for fy in (-1.2, 0.4, 1.9):
        b.add_cylinder(0.22, 0.14, (-1.18, fy, 0.48), M["tire"], segments=12, rot_euler=(0, math.pi * 0.5, 0))
        b.add_cylinder(0.22, 0.14, (1.18, fy, 0.48), M["tire"], segments=12, rot_euler=(0, math.pi * 0.5, 0))
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_32", "Prístavný čln Kuter-04 (1,38 m profil)", "Vozidlá & Prístav", "cp77_038")

    # 33. Prístavný portálový žeriav S2 (výška 21,5 m — dominanta na konci bulváru)
    b = MeshBuilder("SM_33_Port_Crane_S2")
    for lx in (-3.2, 3.2):
        for ly in (-3.2, 3.2):
            b.add_box((0.55, 0.55, 8.8), (lx, ly, 4.4), M["steel"], rot_euler=(math.radians(-6 if ly > 0 else 6), math.radians(6 if lx > 0 else -6), 0))
    b.add_box((5.6, 5.6, 0.65), (0, 0, 8.8), M["dark_iron"])
    b.add_box((3.8, 4.6, 3.4), (0, 0.4, 10.8), M["steel"])                       # Strojovňa žeriava
    b.add_box((1.6, 1.4, 1.8), (1.8, -2.1, 10.4), M["glass_clear"])              # Kabína žeriavnika
    b.add_box((0.85, 0.85, 13.5), (0, -4.2, 16.2), M["steel"], rot_euler=(math.radians(34), 0, 0))  # Výložník
    reg(b.build_object(col_catalog, texel_meters=1.8), "SM_33", "Portálový žeriav S2 Prístav (21,5 m)", "Vozidlá & Prístav", "cp77_038")

    # 34. Betónové mólo 18 m s úväzovými pachoľmi a drevenými odrazníkmi
    b = MeshBuilder("SM_34_Concrete_Pier_18m")
    b.add_box((18.0, 5.2, 1.60), (0, 0, 0.80), M["granite"])
    b.add_box((18.0, 0.35, 0.24), (0, -2.45, 1.72), M["sidewalk"])
    for bx in (-7.0, -2.3, 2.3, 7.0):
        b.add_cylinder(0.18, 0.52, (bx, -2.15, 1.86), M["dark_iron"], segments=12)
        b.add_cylinder(0.24, 0.12, (bx, -2.15, 2.08), M["dark_iron"], segments=12)
        b.add_box((0.24, 0.22, 1.45), (bx, -2.68, 0.80), M["wood"])
    reg(b.build_object(col_catalog, texel_meters=1.8), "SM_34", "Betónové prístavné mólo 18 m", "Vozidlá & Prístav", "cp77_038")

    # --------------------------------------------------------------------------
    # KATEGÓRIA 5: VEGETÁCIA & PRÍRODA S3 (2 modely — alpha-cutout ihličie, nie gule!)
    # --------------------------------------------------------------------------

    # 35. Baltská borovica (Pinus sylvestris, 8,6 m, pokrútený kmeň + vrstvené alpha-cutout karty ihličia!)
    b = MeshBuilder("SM_35_Baltic_Pine_Hero")
    b.add_cylinder(0.24, 2.6, (0.0, 0.0, 1.3), M["bark"], segments=10, r_top=0.19)
    b.add_cylinder(0.19, 2.8, (0.12, 0.05, 3.9), M["bark"], segments=10, r_top=0.14, rot_euler=(0.03, 0.08, 0))
    b.add_cylinder(0.14, 2.6, (0.30, 0.12, 6.4), M["bark"], segments=8, r_top=0.06, rot_euler=(0.02, 0.06, 0))
    # Konáre + krížené alpha-cutout karty ihličia v hornej korune (žiadne gule!)
    tiers = [
        (4.8, 1.85, 7),
        (5.9, 1.65, 8),
        (6.9, 1.35, 7),
        (7.7, 0.95, 5),
    ]
    for tz, rad, cnt in tiers:
        for i in range(cnt):
            ang = (i / cnt) * math.pi * 2.0 + tz
            cx = 0.24 + math.cos(ang) * rad * 0.68
            cy = 0.10 + math.sin(ang) * rad * 0.68
            b.add_cylinder(0.045, rad * 0.85, (cx * 0.6, cy * 0.6, tz - 0.15), M["bark"], segments=6, r_top=0.015, rot_euler=(math.sin(ang) * 1.1, -math.cos(ang) * 1.1, 0))
            b.add_foliage_card(1.45, 1.15, (cx, cy, tz - 0.25), (0.38, 0.0, ang), M["pine_needles"])
            b.add_foliage_card(1.35, 1.05, (cx, cy, tz - 0.20), (-0.32, 0.25, ang + math.pi * 0.45), M["pine_needles"])
    reg(b.build_object(col_catalog, texel_meters=1.0), "SM_35", "Baltská borovica (alpha-cutout)", "Vegetácia S3", "gtavi_030")

    # 36. Pobrežný krík, piesočná tráva a baltský balvan
    b = MeshBuilder("SM_36_Coastal_Shrub_Boulder")
    b.add_cylinder(0.42, 0.36, (-0.28, 0.15, 0.18), M["granite"], segments=9, r_top=0.28)
    for i in range(9):
        ang = (i / 9.0) * math.pi * 2.0
        b.add_foliage_card(0.88, 0.72, (0.15 + math.cos(ang) * 0.22, math.sin(ang) * 0.22, 0.0), (0.28, 0.0, ang), M["pine_needles"])
    reg(b.build_object(col_catalog, texel_meters=0.8), "SM_36", "Pobrežný krík a balvan S3", "Vegetácia S3", "gtavi_030")

    # --------------------------------------------------------------------------
    # KATEGÓRIA 6: KONTROLNÉ FIGURÍNY MIERKY (1,75 m chodec + 1,78 m policajt — chodidlá presne Z=0,000!)
    # --------------------------------------------------------------------------

    def build_human(mesh_name: str, height_m: float, coat_mat, has_cap: bool = False):
        hb = MeshBuilder(mesh_name)
        s = height_m / 1.75
        # Topánky s rovnou podrážkou presne v kontakte so zemou Z = 0.000!
        for sx in (-0.105, 0.105):
            hb.add_box((0.10, 0.27, 0.08 * s), (sx, -0.04, 0.04 * s), M["tire"])
            hb.add_cylinder(0.068, 0.42 * s, (sx, 0.0, 0.29 * s), M["dark_iron"], segments=10, r_top=0.078)
            hb.add_cylinder(0.082, 0.42 * s, (sx, 0.0, 0.70 * s), M["dark_iron"], segments=10, r_top=0.092)
        # Kabát / trup + plecia + ruky
        hb.add_box((0.38, 0.23, 0.58 * s), (0, 0, 1.16 * s), coat_mat)
        hb.add_box((0.46, 0.24, 0.14 * s), (0, 0, 1.40 * s), coat_mat)
        for ax in (-0.25, 0.25):
            hb.add_cylinder(0.058, 0.56 * s, (ax, 0.0, 1.16 * s), coat_mat, segments=10, r_top=0.065)
            hb.add_box((0.07, 0.08, 0.10 * s), (ax, -0.01, 0.84 * s), M["human_skin"])
        # Krk a hlava (celková výška presne 1,750 m!)
        hb.add_cylinder(0.055, 0.09 * s, (0, 0, 1.50 * s), M["human_skin"], segments=10)
        hb.add_cylinder(0.102, 0.22 * s, (0, 0, 1.64 * s), M["human_skin"], segments=14, r_top=0.092)
        if has_cap:
            hb.add_cylinder(0.115, 0.06 * s, (0, -0.01, 1.75 * s), M["police_navy"], segments=14, r_top=0.125)
            hb.add_box((0.38, 0.24, 0.05), (0, 0, 1.24 * s), M["police_white"])   # Reflexný pás polície
        return hb.build_object(col_catalog, texel_meters=0.6)

    reg(build_human("SM_37_Human_Scale_175cm", 1.75, M["human_coat"], has_cap=False),
        "SM_37", "Kontrolný dospelý chodec (1,75 m)", "Mierka & Postavy", "gtav_002")

    reg(build_human("SM_38_Police_Officer_178cm", 1.78, M["police_unif"], has_cap=True),
        "SM_38", "Policajt hliadky Błiańsk (1,78 m)", "Mierka & Postavy", "gtav_093")

    return assets


# ==============================================================================
# ROZLOŽENIE KATALÓGOVEJ MRIEŽKY & CYCLES STUDIO RENDER (AgX)
# ==============================================================================

def setup_catalog_scene_and_render():
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0

    # Štandardná hierarchia kolekcií podľa /blender-design naming-conventions.md
    col_geo = bpy.data.collections.new("COL_Geo_Catalog")
    col_env = bpy.data.collections.new("COL_Studio_Env")
    col_lgt = bpy.data.collections.new("COL_Lights")
    col_cam = bpy.data.collections.new("COL_Cameras")
    for c in (col_geo, col_env, col_lgt, col_cam):
        scene.collection.children.link(c)

    M = pbr.build_all_materials()
    assets = create_all_unique_assets(M, col_geo)

    # Rozloženie 38 modelov do prehľadnej 8×5 výstavnej mriežky (s adaptívnym podstavcom, ale zachovaným originálnym meshom!)
    # Poznámka: každý objekt dostane kópiu pre miniatúru iba ak je obrovský? NIE — ukážeme ich v čitateľných sektorových riadkoch!
    # Aby bol na jednom hárku 2400×1500 jasne viditeľný 18 m dom AJ 0,34 m svietidlo SM_37_Sconce,
    # v katalógovej scéne ponecháme v `COL_Geo_Catalog` 1:1 originály (scale 1,1,1!) zoradené v 5 riadkoch podľa mierky,
    # a pre kontaktný hárok urobíme ortografickú kameru, kde má každá bunka vlastný normalizovaný výstavný podstavec v `COL_Studio_Env`!
    # Počkajte: požiadavka znie "applied scale (1, 1, 1), bottom-center pivot Z = 0"!
    # Preto všetky originálne objekty v `COL_Geo_Catalog` zostanú PRÍSNE so `scale = (1, 1, 1)` a `location.z = 0.0`!
    cols = 8
    rows = 5
    cell_x = 26.0
    cell_y = 22.0

    # Pre výstavný render vytvoríme podlahu a zoradíme originálne objekty (1:1 scale 1,1,1) na mriežke Z=0,
    # pričom drobné propy (< 3 m) postavíme na mierkový podstavec, alebo urobíme multipanel kontakt-hárok?
    # Ešte lepšie!! V `bliansk_assets_catalog.blend` rozložíme všetkých 38 originálnych modelov v mierke 1:1 (`scale = (1,1,1)`, `Z = 0.000`) na čistú výstavnú mriežku,
    # A pre `01_katalog_kontaktny_harok.png` vyrenderujeme KAŽDÝ z 38 modelov do jeho vlastnej ostré štúdiovej bunky 300×250 px (alebo 4 skupinové zábery / 38 buniek) a zložíme kryštálovo čistý kontaktný hárok 2400×1620 px, kde je na 100 % detailne vidieť aj 31 m panelák AJ 0,34 m svietidlo `SM_37_Sconce`!
    # Overme, ako rýchlo sa vyrenderuje 38 malých buniek vs 1 celkový pohľad:
    # 38 buniek × 0.8s = 30s — ALEBO ešte rýchlejšie: 1 ortografická kamera snímajúca 8×5 štúdiových podstavcov s dočasnou kamerovou fit-kópiou, ktorú pred uložením `bliansk_assets_catalog.blend` odstránime, takže uložený `.blend` má 100 % čisté `1:1` modely so `scale = (1,1,1)` a `Z = 0.0`!
    # To je GENIÁLNE riešenie:
    #   1) Render `01_katalog_kontaktny_harok.png` (1 jediný Cycles render = ~14 sekúnd!) ukáže všetkých 38 modelov vo veľkej, bohatej izometrickej 3/4 siluete v mriežke 8×5 bez toho, aby svietidlo `SM_37_Sconce` bolo 1 pixel vedľa 31 m paneláku!
    #   2) Ihneď po renderi odstránime výstavné zväčšené náhľady a uložíme `bliansk_assets_catalog.blend` s čistými 38 originálnymi `1:1` assetmi (`scale = (1,1,1)`, `Z = 0.000`), pripravenými na priame linkovanie do `bliansk_ulica_showcase.blend`!

    # Uložíme najprv čisté pozície 1:1 originálov na mriežke
    for idx, item in enumerate(assets):
        c = idx % cols
        r = idx // cols
        ox = (c - (cols - 1) * 0.5) * cell_x
        oy = ((rows - 1) * 0.5 - r) * cell_y
        item["obj"].location = (ox, oy, 0.0)
        item["grid_col"] = c
        item["grid_row"] = r

    # Vytvoríme dočasnú kolekciu pre kontaktný hárok s normalizovanou veľkosťou v bunke (iba pre render hárku!)
    col_sheet = bpy.data.collections.new("COL_Temp_ContactSheet")
    scene.collection.children.link(col_sheet)
    col_geo.hide_render = True

    sheet_cell_x = 10.0
    sheet_cell_y = 8.4
    mat_pedestal = pbr.make_solid_pbr("MAT_StudioPedestal", "#22262C", roughness=0.72)
    mat_backdrop = pbr.make_solid_pbr("MAT_StudioFloor", "#15181C", roughness=0.88)

    # Podlaha štúdia
    fb = MeshBuilder("SM_Studio_Backdrop")
    fb.add_box((120.0, 90.0, 0.2), (0, 0, -0.35), mat_backdrop)
    fb_obj = fb.build_object(col_sheet, pivot_mode="NONE", texel_meters=4.0)
    fb_obj.location = (0, 0, -0.35)

    for idx, item in enumerate(assets):
        c = idx % cols
        r = idx // cols
        cx = (c - (cols - 1) * 0.5) * sheet_cell_x
        cy = ((rows - 1) * 0.5 - r) * sheet_cell_y

        # Podstavec bunky
        pb = MeshBuilder(f"Ped_{idx}")
        pb.add_box((7.4, 5.8, 0.16), (0, 0, 0.08), mat_pedestal)
        ped = pb.build_object(col_sheet, texel_meters=2.0)
        ped.location = (cx, cy, -0.16)

        # Normalizovaná inštancia objektu otočená do 3/4 pohľadu, aby bolo perfektne vidieť architektúru a objem
        src = item["obj"]
        dup = bpy.data.objects.new(f"Preview_{src.name}", src.data)
        col_sheet.objects.link(dup)
        max_dim = max(item["dims"][0], item["dims"][1], item["dims"][2], 0.25)
        fit_s = min(5.4 / max(item["dims"][0], item["dims"][1], 0.2), 4.7 / max(item["dims"][2], 0.2))
        dup.scale = (fit_s, fit_s, fit_s)
        dup.rotation_euler = (0.0, 0.0, math.radians(-28))
        dup.location = (cx, cy + 0.35, 0.0)
        item["sheet_world_label_pt"] = (cx, cy - 2.65, 0.0)

    # Ortografická štúdiová kamera pozerajúca zhora-spredu pod uhlom 56°
    cam_data = bpy.data.cameras.new("CAM_Catalog_Ortho")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = 83.5
    cam_obj = bpy.data.objects.new("CAM_Catalog_Ortho", cam_data)
    col_cam.objects.link(cam_obj)
    cam_pitch = math.radians(52)
    dist = 90.0
    cam_obj.location = (0.0, -dist * math.sin(cam_pitch), dist * math.cos(cam_pitch) + 1.0)
    cam_obj.rotation_euler = (cam_pitch, 0.0, 0.0)
    scene.camera = cam_obj

    # Štúdiové 3-bodové osvetlenie + AgX
    world = bpy.data.worlds.new("World_Catalog")
    scene.world = world
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = pbr.hex_rgba("#8A97A4")
    bg.inputs["Strength"].default_value = 0.85

    sun_d = bpy.data.lights.new("LGT_KeySun", type="SUN")
    sun_d.energy = 3.4
    sun_d.angle = math.radians(6.0)
    sun_d.color = (1.0, 0.95, 0.88)
    sun_o = bpy.data.objects.new("LGT_KeySun", sun_d)
    col_lgt.objects.link(sun_o)
    sun_o.rotation_euler = (math.radians(48), math.radians(18), math.radians(-34))

    fill_d = bpy.data.lights.new("LGT_RimFill", type="SUN")
    fill_d.energy = 1.1
    fill_d.angle = math.radians(25.0)
    fill_d.color = (0.76, 0.86, 1.0)
    fill_o = bpy.data.objects.new("LGT_RimFill", fill_d)
    col_lgt.objects.link(fill_o)
    fill_o.rotation_euler = (math.radians(58), math.radians(-20), math.radians(145))

    # Nastavenie Cycles + AgX
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 22
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.03
    scene.cycles.max_bounces = 4
    scene.cycles.transparent_max_bounces = 8
    scene.cycles.sample_clamp_indirect = 3.0
    scene.cycles.caustics_reflective = False
    scene.cycles.caustics_refractive = False
    scene.cycles.use_auto_tile = True
    scene.cycles.tile_size = 256

    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"
    scene.view_settings.exposure = 0.15

    res_x, res_y = 2000, 1250
    scene.render.resolution_x = res_x
    scene.render.resolution_y = res_y
    scene.render.resolution_percentage = 100
    scene.render.image_settings.media_type = "IMAGE"
    scene.render.image_settings.file_format = "PNG"

    bpy.context.view_layer.update()

    # Prepočet presných 2D súradníc popisiek na obrázku
    manifest_items = []
    for item in assets:
        pt = Vector(item["sheet_world_label_pt"])
        co_2d = world_to_camera_view(scene, cam_obj, pt)
        manifest_items.append({
            "code": item["code"],
            "name": item["name"],
            "title": item["title"],
            "category": item["category"],
            "ref_id": item["ref_id"],
            "dims_m": item["dims"],
            "tris": item["tris"],
            "materials": item["materials"],
            "label_px": [round(co_2d.x * res_x, 1), round((1.0 - co_2d.y) * res_y, 1)]
        })

    raw_render_path = os.path.join(RENDERS_DIR, "01_katalog_kontaktny_harok_raw.png")
    scene.render.filepath = raw_render_path
    t_r0 = time.time()
    bpy.ops.render.render(write_still=True)
    render_sec = round(time.time() - t_r0, 2)

    # Odstránime dočasnú kolekciu hárku a obnovíme čisté 1:1 modely so scale=(1,1,1) a Z=0.000!
    for o in list(col_sheet.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(col_sheet)
    col_geo.hide_render = False

    # Nastavíme kameru pre uložený 1:1 katalógový .blend
    cam_data.ortho_scale = 225.0
    cam_obj.location = (0.0, -160.0, 130.0)

    blend_path = os.path.join(BLENDER_DIR, "bliansk_assets_catalog.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    manifest = {
        "blend_file": "bliansk_assets_catalog.blend",
        "blender_version": bpy.app.version_string,
        "unique_assets_count": len(manifest_items),
        "total_unique_tris": sum(x["tris"] for x in manifest_items),
        "contact_sheet_render_seconds": render_sec,
        "total_build_seconds": round(time.time() - t0, 2),
        "resolution": [res_x, res_y],
        "assets": manifest_items
    }
    with open(os.path.join(BLENDER_DIR, "catalog_manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=2)

    print(f"SAVED {blend_path}: {len(manifest_items)} unique assets, {manifest['total_unique_tris']} tris, render={render_sec}s")


if __name__ == "__main__":
    setup_catalog_scene_and_render()
