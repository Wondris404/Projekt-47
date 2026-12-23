"""First facades, street kit and NPC silhouettes for Błiańsk.

The 20×16 km mass stays instanced clay in bliansk-hmota.blend.
This file dresses the Hlavná test street and builds one mesh of each
building, prop and person. Doors stay 2.1 × 0.9 m. Wall of the
townhouse stays 17.4 m. Run:

    blender --background --python dress_street.py
"""

import math
import os
import time

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "report")
os.makedirs(OUT, exist_ok=True)

# Hlavná test street. Same numbers as the massing that passed the cornice test.
HX = 11000.0
Y0 = 8210.0
PITCH = 16.0
COUNT = 24
GROUND_Z = 4.0
STREET_W = 12.0
WALK = 2.2
HOUSE_W = 16.0
HOUSE_D = 14.0
WALL = 17.4
ROOF = 3.2
GROUND_H = 4.2
FLOOR_H = 3.1
DOOR_W = 0.9
DOOR_H = 2.1
INSET = STREET_W * 0.5 + WALK + HOUSE_D * 0.5  # 15.2
WEST_X = HX - INSET
EAST_X = HX + INSET

want = None
raw = os.environ.get("BLIANSK_SHOTS", "")
if raw:
    want = set(s for s in raw.split(",") if s)


def hex_col(h):
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)) + (1,)


def make_mat(name, color, rough=0.82, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_col(color)
    bsdf.inputs["Roughness"].default_value = rough
    if emit and "Emission Color" in bsdf.inputs:
        bsdf.inputs["Emission Color"].default_value = hex_col(color)
        bsdf.inputs["Emission Strength"].default_value = emit
    return m


def cube(bm, cx, cy, cz, sx, sy, sz, mi):
    res = bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, verts=res["verts"], vec=(sx, sy, sz))
    bmesh.ops.translate(bm, verts=res["verts"], vec=(cx, cy, cz))
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mi
    return res


def cyl(bm, cx, cy, cz, r, h, segs, mi, axis="Z"):
    res = bmesh.ops.create_cone(
        bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=h
    )
    if axis == "Y":
        bmesh.ops.rotate(
            bm,
            verts=res["verts"],
            cent=(0, 0, 0),
            matrix=Matrix.Rotation(math.pi / 2, 4, "X"),
        )
    elif axis == "X":
        bmesh.ops.rotate(
            bm,
            verts=res["verts"],
            cent=(0, 0, 0),
            matrix=Matrix.Rotation(math.pi / 2, 4, "Y"),
        )
    bmesh.ops.translate(bm, verts=res["verts"], vec=(cx, cy, cz))
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mi
    return res


def gable(bm, w, d, z0, rise, mi):
    hw, hd = w * 0.5, d * 0.5
    vs = [
        bm.verts.new(c)
        for c in (
            (-hw, -hd, z0),
            (hw, -hd, z0),
            (hw, hd, z0),
            (-hw, hd, z0),
            (-hw, 0, z0 + rise),
            (hw, 0, z0 + rise),
        )
    ]
    bm.verts.ensure_lookup_table()
    for loop in ((0, 4, 5, 1), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2)):
        try:
            face = bm.faces.new([vs[i] for i in loop])
            face.material_index = mi
        except ValueError:
            pass


def finish(name, bm, mats):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    me.update()
    return me


def place(name, me, loc, rot=0.0):
    ob = bpy.data.objects.new(name, me)
    ob.location = loc
    ob.rotation_euler = (0.0, 0.0, rot)
    bpy.context.scene.collection.objects.link(ob)
    return ob


# --- scene ---
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = int(os.environ.get("BLIANSK_SAMPLES", "12"))
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 3
scene.cycles.diffuse_bounces = 1
scene.cycles.glossy_bounces = 1
scene.cycles.transmission_bounces = 0
scene.render.use_persistent_data = True
scene.view_settings.view_transform = "Filmic"
scene.view_settings.look = "Medium High Contrast"
scene.render.resolution_percentage = 100
scene.render.film_transparent = False

world = bpy.data.worlds.new("World")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get("Background")
bg.inputs["Color"].default_value = hex_col("#c5d0d6")
bg.inputs["Strength"].default_value = 0.55

sun_data = bpy.data.lights.new("sun", "SUN")
sun_data.energy = 3.2
sun_data.angle = math.radians(8)
sun_data.color = (1.0, 0.93, 0.82)
sun = bpy.data.objects.new("sun", sun_data)
sun.rotation_euler = (math.radians(52), 0.0, math.radians(-38))
scene.collection.objects.link(sun)

M = {
    "brick": make_mat("brick", "#8d4e3e"),
    "brick_d": make_mat("brick_d", "#6b3b32"),
    "plaster": make_mat("plaster", "#d9c6a6"),
    "plaster_g": make_mat("plaster_g", "#c3c9ad"),
    "roof": make_mat("roof", "#3f3834"),
    "roof_red": make_mat("roof_red", "#8a3a32"),
    "glass": make_mat("glass", "#1a2428", 0.18),
    "door": make_mat("door", "#5c3a28", 0.7),
    "shutter": make_mat("shutter", "#2c3136", 0.6),
    "concrete": make_mat("concrete", "#b7b3aa"),
    "panel": make_mat("panel", "#c8c2b4"),
    "rail": make_mat("rail", "#7f96a3"),
    "hotel": make_mat("hotel", "#d8d3cb"),
    "wood": make_mat("wood", "#c4a574"),
    "crane": make_mat("crane", "#c6a03a", 0.55),
    "metal": make_mat("metal", "#8a8680", 0.45),
    "pine": make_mat("pine", "#2f4a38"),
    "bark": make_mat("bark", "#6a5344"),
    "road": make_mat("road", "#3c3936", 0.9),
    "walk": make_mat("walk", "#b7b2a6", 0.9),
    "ground": make_mat("ground", "#9aa87a"),
    "sand": make_mat("sand", "#d5c4a1"),
    "lamp": make_mat("lamp", "#ffc48a", 0.4, emit=6.0),
    "white": make_mat("white", "#f2f0ea"),
    "clock": make_mat("clock", "#f7f4ee", 0.4),
    "hand": make_mat("hand", "#1c1a18"),
    "red": make_mat("red", "#8e2e2a"),
    "coat": make_mat("coat", "#2a2724"),
    "coat_b": make_mat("coat_b", "#3d4a58"),
    "coat_w": make_mat("coat_w", "#6e4a42"),
    "work": make_mat("work", "#3e4f38"),
    "skin": make_mat("skin", "#c4a484", 0.6),
    "police": make_mat("police", "#24324a"),
    "stripe": make_mat("stripe", "#d8d2c4"),
    "boat": make_mat("boat", "#d7d2c8"),
    "tram": make_mat("tram", "#c4b07a"),
    "glass_b": make_mat("glass_b", "#8ea8b0", 0.22),
}
MI = {k: i for i, k in enumerate(M)}
MATS = [M[k] for k in M]


def mi(key):
    return MI[key]


def new_bm():
    return bmesh.new()


def townhouse(name, spec, wall_color="brick"):
    """Front is local -Y. Width along X. Origin at the footprint centre, z=0 ground."""
    assert abs(DOOR_W - 0.9) < 1e-9 and abs(DOOR_H - 2.1) < 1e-9
    w, d, wall = spec.get("w", HOUSE_W), spec.get("d", HOUSE_D), spec.get("h", WALL)
    floors = spec.get("floors", 4)
    ground_h = spec.get("ground", GROUND_H)
    floor_h = spec.get("floor", FLOOR_H)
    bays = spec["bays"]
    door_bay = spec.get("door", 0) % bays
    bm = new_bm()
    cube(bm, 0, 0, wall * 0.5, w, d, wall, mi(wall_color))
    if spec.get("ground_brick"):
        cube(bm, 0, -d * 0.5 - 0.03, ground_h * 0.5, w * 0.98, 0.08, ground_h, mi("brick"))
    roof_key = "roof_red" if spec.get("roof") == "red" else "roof"
    gable(bm, w + 0.3, d + 0.3, wall, spec.get("rise", ROOF), mi(roof_key))
    # cornice on the street face
    cube(
        bm,
        0,
        -d * 0.5 - 0.12,
        wall - 0.4,
        w + 0.2,
        0.28,
        0.8,
        mi("plaster"),
    )
    pitch = w / bays
    for i in range(bays):
        x = -w * 0.5 + pitch * (i + 0.5)
        if spec.get("piers"):
            cube(bm, x - pitch * 0.5, -d * 0.5 - 0.06, wall * 0.5, 0.28, 0.12, wall, mi("brick_d"))
        for f in range(floors):
            z0 = ground_h + f * floor_h
            cube(
                bm,
                x,
                -d * 0.5 - 0.05,
                z0 + 1.15,
                min(1.25, pitch * 0.55),
                0.08,
                1.6,
                mi("glass"),
            )
        if i == door_bay:
            cube(bm, x, -d * 0.5 - 0.06, DOOR_H * 0.5, DOOR_W, 0.1, DOOR_H, mi("door"))
        elif spec.get("shutter"):
            cube(bm, x, -d * 0.5 - 0.06, 1.5, min(2.2, pitch * 0.7), 0.1, 2.8, mi("shutter"))
        elif spec.get("shop"):
            cube(bm, x, -d * 0.5 - 0.05, 1.45, min(2.4, pitch * 0.72), 0.08, 2.6, mi("glass"))
        else:
            cube(
                bm,
                x,
                -d * 0.5 - 0.05,
                1.7,
                min(1.3, pitch * 0.5),
                0.08,
                1.8,
                mi("glass"),
            )
    if spec.get("patch"):
        cube(bm, w * 0.22, -d * 0.5 - 0.04, wall * 0.62, w * 0.36, 0.06, wall * 0.28, mi("plaster"))
    if spec.get("dentil"):
        n = bays * 3
        for i in range(n):
            x = -w * 0.5 + (i + 0.5) * w / n
            cube(bm, x, -d * 0.5 - 0.22, wall - 0.95, 0.18, 0.16, 0.22, mi("plaster"))
    return finish(name, bm, MATS)


BRICK_SPECS = [
    {"bays": 4, "door": 0},
    {"bays": 3, "door": 1},
    {"bays": 4, "door": 3, "roof": "red"},
    {"bays": 3, "door": 1, "shutter": True},
    {"bays": 4, "door": 0, "patch": True},
    {"bays": 3, "door": 1, "shop": True},
    {"bays": 4, "door": 3, "piers": True},
    {"bays": 3, "door": 0, "dentil": True},
]
PLASTER_SPECS = [
    {"bays": 4, "door": 1},
    {"bays": 3, "door": 0, "ground_brick": True},
    {"bays": 4, "door": 2, "shop": True},
    {"bays": 3, "door": 1, "shutter": True},
]


def slab_building(name, w, d, h, floors, body, openings="glass", door_every=0, balcony=False):
    """Long or tall box. Front is local -Y, so pass the street frontage as w."""
    bm = new_bm()
    cube(bm, 0, 0, h * 0.5, w, d, h, mi(body))
    floor_h = h / floors
    for f in range(floors):
        z = f * floor_h + floor_h * 0.55
        if openings == "band":
            cube(bm, 0, -d * 0.5 - 0.04, z, w * 0.9, 0.06, floor_h * 0.42, mi("glass_b"))
        elif openings == "windows":
            n = max(3, int(w / 4))
            for i in range(n):
                x = -w * 0.5 + (i + 0.5) * w / n
                cube(bm, x, -d * 0.5 - 0.04, z, min(1.4, w / n * 0.55), 0.06, floor_h * 0.45, mi("glass"))
        if balcony and f > 0:
            cube(bm, 0, -d * 0.5 - 0.55, f * floor_h, w * 0.92, 1.05, 0.12, mi("concrete"))
            cube(bm, 0, -d * 0.5 - 1.02, f * floor_h + 0.5, w * 0.92, 0.08, 0.9, mi("rail"))
    if door_every:
        n = max(1, int(w / door_every))
        for i in range(n):
            x = -w * 0.5 + (i + 0.5) * w / n
            cube(bm, x, -d * 0.5 - 0.06, DOOR_H * 0.5, DOOR_W, 0.1, DOOR_H, mi("door"))
    return finish(name, bm, MATS)


def warehouse():
    bm = new_bm()
    w, d, h = 40, 18, 9
    cube(bm, 0, 0, h * 0.5, w, d, h, mi("brick"))
    cube(bm, -8, -d * 0.5 - 0.06, 2.3, 4.2, 0.12, 4.6, mi("shutter"))
    cube(bm, 6, -d * 0.5 - 0.06, 2.3, 4.2, 0.12, 4.6, mi("door"))
    cube(bm, 0, -d * 0.5 - 0.04, 7.2, w * 0.8, 0.06, 1.1, mi("glass"))
    gable(bm, w, d, h, 1.4, mi("roof"))
    return finish("sklad", bm, MATS)


def hall():
    bm = new_bm()
    w, d, h = 110, 36, 12
    cube(bm, 0, 0, h * 0.5, w, d, h, mi("concrete"))
    cube(bm, 0, -d * 0.5 - 0.08, 4.2, 8, 0.16, 8, mi("shutter"))
    cube(bm, 0, -d * 0.5 - 0.04, 9.5, w * 0.85, 0.08, 1.6, mi("glass_b"))
    return finish("hala", bm, MATS)


def customs():
    bm = new_bm()
    cube(bm, 0, 0, 6, 28, 22, 12, mi("plaster"))
    # tower on the south-west corner, flat top, no spire
    cube(bm, -10, -7, 14, 8, 8, 28, mi("plaster"))
    cube(bm, -10, -11.15, 18, 3.4, 0.2, 3.4, mi("clock"))
    cube(bm, -10, -11.28, 18.4, 0.12, 0.08, 1.3, mi("hand"))
    cube(bm, -9.5, -11.28, 18.0, 0.9, 0.08, 0.1, mi("hand"))
    for f in range(3):
        z = 2.2 + f * 3.2
        for i in range(5):
            x = -8 + i * 4
            cube(bm, x, -11.05, z, 1.3, 0.06, 1.7, mi("glass"))
    cube(bm, 2, -11.06, DOOR_H * 0.5, DOOR_W * 1.4, 0.1, DOOR_H, mi("door"))
    return finish("colnica", bm, MATS)


def silo():
    bm = new_bm()
    cyl(bm, 0, 0, 27.5, 8, 55, 20, mi("concrete"))
    for z in (14, 28, 42):
        cyl(bm, 0, 0, z, 8.4, 0.6, 20, mi("metal"))
    cube(bm, 0, 0, 56.2, 6, 6, 2.4, mi("concrete"))
    return finish("silo", bm, MATS)


def tank():
    bm = new_bm()
    cyl(bm, 0, 0, 7, 12, 14, 20, mi("concrete"))
    cyl(bm, 0, 0, 14.4, 12.3, 0.5, 20, mi("metal"))
    return finish("nadrz", bm, MATS)


def crane():
    bm = new_bm()
    cube(bm, 0, 0, 16, 2.2, 2.2, 32, mi("crane"))
    cube(bm, 13, 0, 30.6, 26, 1.2, 1.3, mi("crane"))
    cube(bm, 2.2, 0, 28.6, 2.4, 2.4, 2.6, mi("crane"))
    cube(bm, 22, 0, 20, 0.08, 0.08, 20, mi("metal"))
    cube(bm, 22, 0, 9.6, 0.5, 0.3, 0.4, mi("metal"))
    return finish("zeriav", bm, MATS)


def lighthouse():
    bm = new_bm()
    cyl(bm, 0, 0, 12, 4.2, 24, 12, mi("white"))
    cyl(bm, 0, 0, 25.2, 2.6, 3.2, 12, mi("glass_b"))
    cyl(bm, 0, 0, 27.2, 3.2, 0.5, 12, mi("red"))
    return finish("majak", bm, MATS)


def mill():
    bm = new_bm()
    cube(bm, 0, 0, 8, 40, 22, 16, mi("brick_d"))
    gable(bm, 40.4, 22.4, 16, 3.2, mi("roof"))
    cyl(bm, 0, -12.2, 6, 4.2, 0.6, 16, mi("wood"), axis="Y")
    for i in range(6):
        x = -14 + i * 5.5
        cube(bm, x, -11.05, 6, 1.2, 0.06, 1.6, mi("glass"))
    cube(bm, 12, -11.06, DOOR_H * 0.5, DOOR_W, 0.1, DOOR_H, mi("door"))
    return finish("mlyn", bm, MATS)


def bank():
    bm = new_bm()
    cube(bm, 0, 0, 10.4, 22, 22, 20.8, mi("plaster"))
    for i in range(5):
        x = -8 + i * 4
        cube(bm, x, -11.3, 4.2, 0.7, 0.7, 8.4, mi("concrete"))
    cube(bm, 0, -11.1, DOOR_H * 0.5, 1.6, 0.12, DOOR_H, mi("door"))
    for f in range(4):
        z = 9 + f * 2.8
        for i in range(4):
            x = -6 + i * 4
            cube(bm, x, -11.05, z, 1.4, 0.06, 1.6, mi("glass"))
    return finish("banka", bm, MATS)


def clinic():
    bm = new_bm()
    cube(bm, 0, 0, 8, 60, 24, 16, mi("white"))
    cube(bm, 0, -12.1, 9, 2.2, 0.12, 6, mi("red"))
    cube(bm, 0, -12.16, 9, 6, 0.12, 2.2, mi("red"))
    for i in range(8):
        x = -24 + i * 7
        cube(bm, x, -12.06, DOOR_H * 0.5 if i == 3 else 4, DOOR_W if i == 3 else 2.2, 0.08, DOOR_H if i == 3 else 1.6, mi("door" if i == 3 else "glass"))
    return finish("klinika", bm, MATS)


def hangar():
    bm = new_bm()
    cube(bm, 0, 0, 5, 56, 40, 10, mi("concrete"))
    cube(bm, 0, -20.1, 4.2, 18, 0.2, 8, mi("shutter"))
    return finish("hangar", bm, MATS)


def market():
    bm = new_bm()
    cube(bm, 0, 0, 4, 80, 24, 8, mi("plaster"))
    gable(bm, 80.2, 24.2, 8, 2.2, mi("roof"))
    for i in range(8):
        x = -35 + i * 10
        cube(bm, x, -12.08, 1.6, 3.2, 0.1, 3.0, mi("glass" if i % 2 else "shutter"))
    return finish("trznica", bm, MATS)


def kiosk():
    bm = new_bm()
    cube(bm, 0, 0, 1.3, 3, 3, 2.6, mi("wood"))
    cube(bm, 0, -1.55, 1.3, 2.2, 0.08, 1.6, mi("glass"))
    cube(bm, 0, -1.7, 2.5, 3.4, 1.2, 0.12, mi("roof_red"))
    return finish("kiosk", bm, MATS)


def cottage():
    return townhouse(
        "chata",
        {"bays": 2, "door": 0, "w": 8, "d": 10, "h": 5.6, "floors": 1, "ground": 3.2, "floor": 2.4, "rise": 2.4},
        "wood",
    )


def villa():
    me = townhouse(
        "vila",
        {"bays": 3, "door": 1, "w": 14, "d": 18, "h": 7.0, "floors": 1, "ground": 3.4, "floor": 3.0, "rise": 2.2},
        "plaster",
    )
    return me


def villa_wall():
    bm = new_bm()
    # three sides, gap toward the street (-Y). Footprint larger than the house.
    cube(bm, 0, 12, 1.1, 22, 0.35, 2.2, mi("plaster"))
    cube(bm, -11, 2, 1.1, 0.35, 20, 2.2, mi("plaster"))
    cube(bm, 11, 2, 1.1, 0.35, 20, 2.2, mi("plaster"))
    return finish("mur", bm, MATS)


def narrow():
    return townhouse(
        "uzky",
        {"bays": 2, "door": 0, "w": 9, "d": 14, "h": WALL, "floors": 4},
        "brick",
    )


def tall():
    return townhouse(
        "vysoky",
        {"bays": 3, "door": 1, "w": 16, "d": 14, "h": 23.6, "floors": 6, "rise": 2.4},
        "plaster",
    )


def glass_slab():
    return slab_building("sklo", 36, 22, 36, 12, "glass_b", openings="band")


def panel():
    # 60 m frontage, 14 m deep, 11 floors of 2.8 m = 30.8, parapet to 31.
    return slab_building("panel", 60, 14, 31, 11, "panel", openings="band", door_every=15, balcony=True)


def hotel():
    return slab_building("hotel", 52, 18, 48, 16, "hotel", openings="windows", door_every=52)


def pine():
    bm = new_bm()
    cyl(bm, 0, 0, 2, 0.35, 4, 8, mi("bark"))
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=3.2, radius2=0.05, depth=10)
    bmesh.ops.translate(bm, verts=res["verts"], vec=(0, 0, 8))
    for v in res["verts"]:
        for f in v.link_faces:
            f.material_index = mi("pine")
    return finish("borovica", bm, MATS)


def lamp():
    bm = new_bm()
    cyl(bm, 0, 0, 2.3, 0.08, 4.6, 8, mi("metal"))
    cube(bm, 0, 0, 4.7, 0.7, 0.35, 0.22, mi("lamp"))
    return finish("lampa", bm, MATS)


def bench():
    bm = new_bm()
    cube(bm, 0, 0, 0.48, 1.8, 0.45, 0.08, mi("wood"))
    cube(bm, 0, -0.2, 0.85, 1.8, 0.08, 0.5, mi("wood"))
    cube(bm, -0.8, 0, 0.24, 0.08, 0.45, 0.48, mi("metal"))
    cube(bm, 0.8, 0, 0.24, 0.08, 0.45, 0.48, mi("metal"))
    return finish("lavicka", bm, MATS)


def boat():
    bm = new_bm()
    cube(bm, 0, 0, 0.45, 2.2, 5.4, 0.7, mi("boat"))
    cube(bm, 0, 2.6, 0.7, 1.2, 1.6, 0.55, mi("boat"))
    cube(bm, 0, -0.4, 1.15, 1.6, 1.8, 0.7, mi("wood"))
    return finish("cln", bm, MATS)


def tram():
    bm = new_bm()
    cube(bm, 0, 0, 1.7, 2.5, 16, 3.2, mi("tram"))
    cube(bm, 0, 0, 2.3, 2.2, 14.5, 1.1, mi("glass"))
    cube(bm, 0, 0, 4.5, 0.08, 0.08, 1.4, mi("metal"))
    cube(bm, 0, 0, 5.15, 1.2, 0.08, 0.08, mi("metal"))
    return finish("elektricka", bm, MATS)


def truck():
    bm = new_bm()
    cube(bm, 0, 1.6, 1.5, 2.45, 4.6, 2.6, mi("white"))
    cube(bm, 0, -2.4, 1.35, 2.3, 2.4, 2.3, mi("coat_b"))
    cube(bm, 0, -2.5, 1.7, 2.1, 0.08, 0.9, mi("glass"))
    return finish("kamion", bm, MATS)


def person(name, body, legs, extra=None):
    """Standing silhouette, 1.75 m. Origin at the feet."""
    bm = new_bm()
    cube(bm, -0.1, 0, 0.42, 0.16, 0.18, 0.84, mi(legs))
    cube(bm, 0.1, 0, 0.42, 0.16, 0.18, 0.84, mi(legs))
    cube(bm, 0, 0, 1.16, 0.44, 0.22, 0.62, mi(body))
    cube(bm, -0.32, 0, 1.12, 0.12, 0.14, 0.58, mi(body))
    cube(bm, 0.32, 0, 1.12, 0.12, 0.14, 0.58, mi(body))
    cube(bm, 0, 0, 1.62, 0.22, 0.22, 0.26, mi("skin"))
    if extra == "cap":
        cube(bm, 0, -0.04, 1.78, 0.26, 0.26, 0.08, mi(body))
    if extra == "stripe":
        cube(bm, 0, -0.12, 1.2, 0.46, 0.04, 0.08, mi("stripe"))
        cube(bm, 0, -0.02, 1.8, 0.24, 0.24, 0.06, mi(body))
    if extra == "coat":
        cube(bm, 0, 0, 0.85, 0.5, 0.26, 0.7, mi(body))
    return finish(name, bm, MATS)


# ---------- build ----------
front_west = WEST_X + HOUSE_D * 0.5
front_east = EAST_X - HOUSE_D * 0.5
assert abs(front_west - (HX - STREET_W * 0.5 - WALK)) < 1e-6
assert abs(front_east - (HX + STREET_W * 0.5 + WALK)) < 1e-6
assert abs((GROUND_H + 4 * FLOOR_H + 0.8) - WALL) < 1e-6

brick_meshes = [townhouse(f"tehla_{i}", spec, "brick") for i, spec in enumerate(BRICK_SPECS)]
plaster_meshes = []
for i, spec in enumerate(PLASTER_SPECS):
    color = "plaster_g" if i == 2 else "plaster"
    plaster_meshes.append(townhouse(f"omietka_{i}", spec, color))

for i in range(COUNT):
    y = Y0 + i * PITCH
    place(f"zapad_{i}", brick_meshes[i % 8], (WEST_X, y, GROUND_Z), math.pi / 2)
    place(f"vychod_{i}", plaster_meshes[i % 4], (EAST_X, y, GROUND_Z), -math.pi / 2)

# street furniture on the real coordinates
cube_mesh_cache = {}


def pad(name, sx, sy, sz, matkey):
    bm = new_bm()
    cube(bm, 0, 0, sz * 0.5, sx, sy, sz, mi(matkey))
    return finish(name, bm, MATS)


y_mid = Y0 + (COUNT - 1) * PITCH * 0.5
street_len = (COUNT - 1) * PITCH + HOUSE_W + 8
place("teren_ulica", pad("teren_ulica", 90, street_len, 0.4, "ground"), (HX, y_mid, GROUND_Z - 0.4))
place("vozovka", pad("vozovka", STREET_W, street_len, 0.06, "road"), (HX, y_mid, GROUND_Z))
place(
    "chodnik_z",
    pad("chodnik_z", WALK, street_len, 0.12, "walk"),
    (HX - STREET_W * 0.5 - WALK * 0.5, y_mid, GROUND_Z),
)
place(
    "chodnik_v",
    pad("chodnik_v", WALK, street_len, 0.12, "walk"),
    (HX + STREET_W * 0.5 + WALK * 0.5, y_mid, GROUND_Z),
)

lamp_me = lamp()
for i, y in enumerate(range(int(Y0), int(Y0 + COUNT * PITCH), 32)):
    place(f"lampa_z_{i}", lamp_me, (HX - STREET_W * 0.5 - 1.1, y, GROUND_Z))
    place(f"lampa_v_{i}", lamp_me, (HX + STREET_W * 0.5 + 1.1, y, GROUND_Z))

people = {
    "chodec": person("chodec", "coat", "coat", None),
    "zena": person("zena", "coat_w", "coat", "coat"),
    "robotnik": person("robotnik", "work", "work", "cap"),
    "policia": person("policia", "police", "police", "stripe"),
}
place("npc_chodec", people["chodec"], (HX - STREET_W * 0.5 - 1.1, 8390, GROUND_Z))
place("npc_zena", people["zena"], (HX + STREET_W * 0.5 + 1.1, 8424, GROUND_Z))
place("npc_policia", people["policia"], (HX + 1.4, 8505, GROUND_Z))
place("kamion", truck(), (HX - 2.6, 8472, GROUND_Z))

# design yard, far from the street camera (the street camera looks north)
# fronts face -Y
# Brick row stays near the origin. Everything else is 2 km east, so the
# facade camera cannot see the catalogue over the roofs.
place("sada_teren_tehla", pad("sada_teren_tehla", 240, 90, 0.3, "ground"), (70, 0, -0.3))
place("sada_teren_dvere", pad("sada_teren_dvere", 90, 40, 0.3, "ground"), (-24, -82, -0.3))
place("sada_teren", pad("sada_teren", 620, 360, 0.3, "ground"), (2300, 120, -0.3))

for i, me in enumerate(brick_meshes):
    place(f"sada_tehla_{i}", me, (i * 20 + 8, 7, 0))

OX = 2100
place("sada_omietka_0", plaster_meshes[0], (OX + 10, 7, 0))
place("sada_omietka_1", plaster_meshes[1], (OX + 30, 7, 0))
place("sada_omietka_2", plaster_meshes[2], (OX + 50, 7, 0))
place("sada_omietka_3", plaster_meshes[3], (OX + 70, 7, 0))
place("sada_uzky", narrow(), (OX + 100, 7, 0))
place("sada_vysoky", tall(), (OX + 124, 7, 0))
place("sada_chata", cottage(), (OX + 148, 6, 0))
place("sada_vila", villa(), (OX + 176, 9, 0))
place("sada_mur", villa_wall(), (OX + 176, 9, 0))
place("sada_borovica", pine(), (OX + 200, 6, 0))
place("sada_borovica_b", pine(), (OX + 212, 8, 0))

place("sada_panel", panel(), (OX + 40, 70, 0))
place("sada_hotel", hotel(), (OX + 130, 78, 0))
place("sada_colnica", customs(), (OX + 200, 70, 0))
place("sada_silo", silo(), (OX + 250, 70, 0))
place("sada_banka", bank(), (OX + 290, 70, 0))
place("sada_majak", lighthouse(), (OX + 330, 70, 0))

place("sada_sklad", warehouse(), (OX + 30, 160, 0))
place("sada_hala", hall(), (OX + 140, 170, 0))
place("sada_zeriav", crane(), (OX + 230, 150, 0))
place("sada_nadrz", tank(), (OX + 280, 160, 0))
place("sada_mlyn", mill(), (OX + 340, 165, 0))
place("sada_cln", boat(), (OX + 20, 190, 0.15))

place("sada_sklo", glass_slab(), (OX + 40, 250, 0))
place("sada_klinika", clinic(), (OX + 130, 250, 0))
place("sada_hangar", hangar(), (OX + 220, 250, 0))
place("sada_trznica", market(), (OX + 320, 250, 0))
place("sada_kiosk", kiosk(), (OX + 380, 240, 0))

# Door and people, south of the brick row and outside that camera's frame.
place("sada_dvere_dom", brick_meshes[0], (-30, -80, 0))
place("sada_npc_chodec", people["chodec"], (-38, -86, 0))
place("sada_npc_zena", people["zena"], (-35.6, -86, 0))
place("sada_npc_robotnik", people["robotnik"], (-33.2, -86, 0))
place("sada_npc_policia", people["policia"], (-30.8, -86, 0))
place("sada_lampa", lamp_me, (-42, -84, 0))
place("sada_lavicka", bench(), (-26, -84, 0))
place("sada_elektricka", tram(), (-8, -80, 0))

blend_path = os.path.join(ROOT, "bliansk-navrh.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path, compress=True)
print("SAVED", blend_path, flush=True)
print(
    f"SCALE wall={WALL} door={DOOR_W}x{DOOR_H} ground_floor={GROUND_H} "
    f"west_front_x={front_west} east_front_x={front_east} houses={COUNT * 2}",
    flush=True,
)


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def shot(name, loc, target, lens=35, res=(1280, 720)):
    if want is not None and name not in want:
        return
    cam_data = bpy.data.cameras.new(name)
    cam_data.lens = lens
    cam_data.clip_start = 0.05
    cam_data.clip_end = 8000
    cam = bpy.data.objects.new(name, cam_data)
    scene.collection.objects.link(cam)
    cam.location = loc
    look_at(cam, target)
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = os.path.join(OUT, name + ".png")
    print("RENDER", name, flush=True)
    t0 = time.time()
    bpy.ops.render.render(write_still=True)
    print("WROTE", name, round(time.time() - t0, 1), flush=True)


# Same eye line as the clay cornice test: camera 2.7 m above the roadway.
shot("11-ulica", (HX, 8346.8, 6.7), (HX, 8600, 6.7), lens=32, res=(1600, 900))
# Door of the first west house. After +90° the local door of variant 0
# sits near the south edge of that house. A dedicated yard door is clearer.
# Variant 0 door is the west bay: local x = -6, world x = -36. Front y = -87.
shot("12-dvere", (-36, -94, 1.6), (-36, -87, 1.3), lens=42, res=(1280, 720))
shot("13-tehla", (70, -170, 18), (70, 8, 8), lens=28, res=(1600, 900))
shot("14-panel", (OX + 40, -20, 18), (OX + 40, 70, 14), lens=28, res=(1280, 720))
shot("15-orientacia", (OX + 185, -80, 34), (OX + 190, 75, 22), lens=24, res=(1600, 900))
shot("16-priemysel", (OX + 120, 40, 48), (OX + 180, 165, 10), lens=26, res=(1600, 900))
shot("17-dalsie", (OX + 160, 150, 40), (OX + 200, 250, 12), lens=26, res=(1600, 900))
shot("18-npc", (-34, -96, 2.0), (-34, -84, 1.2), lens=38, res=(1600, 900))

print("DRESS_DONE", flush=True)
