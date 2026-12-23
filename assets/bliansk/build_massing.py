"""True-scale massing of Błiańsk for Blender 4.5, background, Cycles CPU.

    blender --background --python build_massing.py -- shots=03-ulica

Buildings share meshes from design_meshes.py. A door is still 2.1 m.
Openings are plates on the shared mesh, so every copy of a type carries them.
"""

import math
import os
import random
import sys

import bpy
import bmesh
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import design_meshes as D
import region_data as R

ROOT = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(ROOT, "report")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(47)

argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
want = None
for a in argv:
    if a.startswith("shots="):
        want = set(a.split("=", 1)[1].split(","))


def coast_y(x):
    return 4900 - 300 * (x / R.WORLD[0])


def river_dist(x, y):
    best = 1e9
    pts = R.RIVER
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        dx, dy = x1 - x0, y1 - y0
        L2 = dx * dx + dy * dy or 1
        t = max(0.0, min(1.0, ((x - x0) * dx + (y - y0) * dy) / L2))
        px, py = x0 + t * dx, y0 + t * dy
        best = min(best, math.hypot(x - px, y - py))
    return best


def in_spit(x, y):
    x0, y0, x1, y1 = R.SPIT
    if x0 <= x <= x1 and y0 <= y <= y1:
        return True
    x0, y0, x1, y1 = R.SPIT_NECK
    return x0 <= x <= x1 and y0 <= y <= y1


def in_island(x, y):
    cx, cy, r = R.ISLAND
    return math.hypot(x - cx, y - cy) <= r


def in_basin(x, y):
    x0, y0, x1, y1 = R.BASIN
    return x0 <= x <= x1 and y0 <= y <= y1


def in_sea(x, y):
    if in_spit(x, y) or in_island(x, y):
        return False
    if in_basin(x, y):
        return True
    return y < coast_y(x)


def in_rect(x, y, rect):
    x0, y0, x1, y1 = rect
    return x0 <= x <= x1 and y0 <= y <= y1


def skipped(x, y):
    return in_rect(x, y, R.HERO["skip"]) or river_dist(x, y) < 90


def ground_z(x, y):
    if in_sea(x, y):
        return 0.0
    if in_spit(x, y) or in_island(x, y):
        return 2.4
    if river_dist(x, y) < 46:
        return 0.35
    if 15600 <= x <= 19800 and 12400 <= y <= 15000:
        return 10.0
    if y > 12400 and 10000 < x < 15600:
        return 8 + max(0, (x - 10000) / 5600) * max(0, (y - 12400) / 3200) * 48
    if y > 12800 and x < 6800:
        return 7
    return 4.0


def hex_col(h):
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)) + (1,)


def make_mat(name, hexcolor, rough=0.82):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_col(hexcolor)
    bsdf.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25
    return m


def new_mesh(name, verts, faces):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.validate()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    me.update()
    return me


def box_mesh(name, w, d, h, z0=0.0):
    hw, hd = w * 0.5, d * 0.5
    z1 = z0 + h
    verts = [
        (-hw, -hd, z0), (hw, -hd, z0), (hw, hd, z0), (-hw, hd, z0),
        (-hw, -hd, z1), (hw, -hd, z1), (hw, hd, z1), (-hw, hd, z1),
    ]
    faces = [
        (0, 1, 2, 3), (4, 7, 6, 5),
        (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0),
    ]
    return new_mesh(name, verts, faces)


def house_mesh(name, w, d, h, roof):
    if roof <= 0:
        return box_mesh(name, w, d, h)
    hw, hd = w * 0.5, d * 0.5
    verts = [
        (-hw, -hd, 0), (hw, -hd, 0), (hw, hd, 0), (-hw, hd, 0),
        (-hw, -hd, h), (hw, -hd, h), (hw, hd, h), (-hw, hd, h),
        (-hw, 0, h + roof), (hw, 0, h + roof),
    ]
    faces = [
        (0, 1, 2, 3),
        (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0),
        (4, 5, 9, 8), (7, 8, 9, 6),
        (4, 8, 7), (5, 6, 9),
    ]
    return new_mesh(name, verts, faces)


def cyl_mesh(name, r, h, segs=16):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=h
    )
    for v in bm.verts:
        v.co.z += h * 0.5
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.update()
    return me


def cone_mesh(name, r, h, segs=10):
    bm = bmesh.new()
    bmesh.ops.create_cone(
        bm, cap_ends=True, segments=segs, radius1=r, radius2=0.0, depth=h
    )
    for v in bm.verts:
        v.co.z += h * 0.5
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return me


from mathutils import Matrix


def join_parts(name, parts):
    """parts: (mesh, matrix 4x4 or None). Returns one mesh."""
    bm = bmesh.new()
    for me, mat in parts:
        tmp = bmesh.new()
        tmp.from_mesh(me)
        if mat is not None:
            tmp.transform(mat)
        offset = len(bm.verts)
        bm.verts.ensure_lookup_table()
        for v in tmp.verts:
            bm.verts.new(v.co)
        bm.verts.ensure_lookup_table()
        for f in tmp.faces:
            try:
                bm.faces.new([bm.verts[offset + v.index] for v in f.verts])
            except ValueError:
                pass
        tmp.free()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    out = bpy.data.meshes.new(name)
    bm.to_mesh(out)
    bm.free()
    out.update()
    return out


def crane_mesh():
    mast = box_mesh("crane_mast", 2.0, 2.0, 32)
    arm = box_mesh("crane_arm", 26, 1.2, 1.4)
    arm_m = Matrix.Translation(Vector((15, 0, 30)))
    return join_parts("zeriav", [(mast, None), (arm, arm_m)])


def customs_mesh():
    body = box_mesh("col_body", 22, 28, 12)
    tower = box_mesh("col_tower", 8, 8, 28)
    # tower on the south-west corner, sitting on the ground, taller than the body
    tw = Matrix.Translation(Vector((-7, -10, 0)))
    return join_parts("colnica", [(body, None), (tower, tw)])


def pine_mesh():
    trunk = cyl_mesh("pine_trunk", 0.35, 4, 8)
    crown = cone_mesh("pine_crown", 3.4, 11, 8)
    return join_parts(
        "borovica",
        [(trunk, None), (crown, Matrix.Translation(Vector((0, 0, 4))))],
    )


def bind(me, mat):
    me.materials.append(mat)
    return me


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def add_obj(name, me, x, y, z, rot=0.0, col=None):
    ob = bpy.data.objects.new(name, me)
    ob.location = (x, y, z)
    ob.rotation_euler = (0, 0, rot)
    (col or bpy.context.scene.collection).objects.link(ob)
    return ob


# --- scene ---
clear_scene()
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 16
scene.render.use_persistent_data = True
scene.cycles.use_denoising = False
scene.cycles.max_bounces = 3
scene.cycles.diffuse_bounces = 2
scene.cycles.glossy_bounces = 1
scene.cycles.transmission_bounces = 0
scene.cycles.transparent_max_bounces = 0
scene.cycles.sample_clamp_indirect = 4
scene.view_settings.view_transform = "Filmic"
scene.view_settings.look = "Medium High Contrast"
scene.render.resolution_x = 1600
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.film_transparent = False
try:
    scene.cycles.use_auto_tile = False
except Exception:
    pass

world = scene.world or bpy.data.worlds.new("World")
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
sun.rotation_euler = (math.radians(52), 0, math.radians(-38))
scene.collection.objects.link(sun)

# materials
M = {
    "sea": make_mat("m_sea", "#8aa4ab", 0.35),
    "sand": make_mat("m_sand", "#d5c4a1"),
    "quay": make_mat("m_quay", "#b7b3aa"),
    "road": make_mat("m_road", "#3c3936", 0.9),
    "brick": make_mat("m_brick", "#8d4e3e"),
    "brick_d": make_mat("m_brick_d", "#6b3b32"),
    "plaster": make_mat("m_plaster", "#d9c6a6"),
    "green": make_mat("m_green", "#c3c9ad"),
    "panel": make_mat("m_panel", "#c8c2b4"),
    "panel_b": make_mat("m_panel_b", "#b7c0c6"),
    "glass": make_mat("m_glass", "#a9bcc2", 0.28),
    "concrete": make_mat("m_concrete", "#b5b0a6"),
    "roof": make_mat("m_roof", "#6e4e44"),
    "roof_d": make_mat("m_roof_d", "#3f3834"),
    "wood": make_mat("m_wood", "#c4a574"),
    "hotel": make_mat("m_hotel", "#d8d3cb"),
    "pine": make_mat("m_pine", "#3e5a44"),
    "field": make_mat("m_field", "#c6b56e"),
    "meadow": make_mat("m_meadow", "#8ea36e"),
    "forest_g": make_mat("m_forest_g", "#6e8a62"),
    "dune": make_mat("m_dune", "#d2c3a2"),
    "crane": make_mat("m_crane", "#c6a03a", 0.55),
    "person": make_mat("m_person", "#2a2724"),
    "truck": make_mat("m_truck", "#e7e2d8"),
    "boat": make_mat("m_boat", "#d7d2c8"),
    "grass": make_mat("m_grass", "#9aa87a"),
    "urban": make_mat("m_urban", "#cfc6b4"),
}
M.update(D.extra_materials())
P = D.build_all(M)

city = bpy.data.collections.new("mesto")
scene.collection.children.link(city)
kit_col = bpy.data.collections.new("sada")
scene.collection.children.link(kit_col)

counts = {}
clouds = {}


def put(key, x, y, rot=0.0, z=None, col=None):
    """Collect a vertex instance. Tens of thousands of real objects exhaust memory."""
    if z is None:
        z = ground_z(x, y)
    q = round(rot, 3)
    clouds.setdefault((key, q), []).append((x, y, z))
    counts[key] = counts.get(key, 0) + 1


def flush_instances():
    for (key, rot), pts in clouds.items():
        me = bpy.data.meshes.new(f"pts_{key}_{rot}")
        me.from_pydata(pts, [], [])
        me.update()
        parent = bpy.data.objects.new(f"pole_{key}_{rot}", me)
        parent.instance_type = "VERTS"
        parent.show_instancer_for_viewport = False
        parent.show_instancer_for_render = False
        if hasattr(parent, "use_instance_vertices_rotation"):
            parent.use_instance_vertices_rotation = False
        city.objects.link(parent)
        child = bpy.data.objects.new(f"inst_{key}_{rot}", P[key])
        child.parent = parent
        child.rotation_euler = (0.0, 0.0, rot)
        city.objects.link(child)
    print("INSTANCE_CLOUDS", len(clouds), flush=True)


def fill(x0, y0, x1, y1, step_x, step_y, keys, rot_choices=(0.0,), z_fn=None, extra_skip=None):
    y = y0
    row = 0
    while y < y1:
        x = x0 + (step_x * 0.5 if row % 2 else 0)
        while x < x1:
            if extra_skip and extra_skip(x, y):
                x += step_x
                continue
            if in_sea(x, y) or skipped(x, y):
                x += step_x
                continue
            key = keys[rng.randrange(len(keys))]
            rot = rot_choices[rng.randrange(len(rot_choices))]
            z = z_fn(x, y) if z_fn else None
            put(key, x, y, rot, z)
            x += step_x
        y += step_y
        row += 1


# terrain
STEP = 55
nx = int(R.WORLD[0] / STEP)
ny = int(R.WORLD[1] / STEP)
verts = []
for j in range(ny + 1):
    for i in range(nx + 1):
        x, y = i * STEP, j * STEP
        verts.append((x, y, ground_z(x, y)))
faces = []
for j in range(ny):
    for i in range(nx):
        a = j * (nx + 1) + i
        faces.append((a, a + 1, a + nx + 2, a + nx + 1))
terrain = new_mesh("teren", verts, faces)
# material slots in a fixed order
ground_mats = [
    M["sea"], M["sand"], M["field"], M["meadow"], M["forest_g"],
    M["dune"], M["urban"], M["grass"], M["quay"],
]
for m in ground_mats:
    terrain.materials.append(m)
idx = {m.name: i for i, m in enumerate(ground_mats)}

def face_mat(cx, cy):
    if in_sea(cx, cy):
        return idx[M["sea"].name]
    if in_spit(cx, cy) or in_island(cx, cy):
        return idx[M["sand"].name]
    for d in R.DISTRICTS:
        if in_rect(cx, cy, d["rect"]):
            p = d["pattern"]
            if p in ("fields",):
                return idx[M["field"].name]
            if p in ("meadow",):
                return idx[M["meadow"].name]
            if p in ("forest", "dunes"):
                return idx[M["forest_g"].name] if p == "forest" else idx[M["dune"].name]
            if p in ("spit", "island", "fishing", "resort"):
                return idx[M["sand"].name]
            return idx[M["urban"].name]
    if cy > 12400 and cx > 10000:
        return idx[M["forest_g"].name]
    if cy > 12600:
        return idx[M["field"].name]
    return idx[M["grass"].name]

for poly in terrain.polygons:
    c = poly.center
    poly.material_index = face_mat(c.x, c.y)
add_obj("teren", terrain, 0, 0, 0)

# roads
def road_strip(pts, width):
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy) or 1
        ang = math.atan2(dy, dx)
        # box is centered, depth along Y before rotation; we build length along Y
        mx, my = (x0 + x1) * 0.5, (y0 + y1) * 0.5
        me = bind(box_mesh(f"road_{L:.0f}_{width}", width, L, 0.06), M["road"])
        add_obj("cesta", me, mx, my, ground_z(mx, my) + 0.02, ang - math.pi / 2)

for road in R.ROADS:
    road_strip(road["pts"], road["width"])

# quay slab on the north lip of the basin
quay = bind(box_mesh("nabrezna_hrana", 3400, 70, 1.2), M["quay"])
add_obj("molo", quay, 7800, 6960, 1.2)
for i in range(12):
    put("poller", 6400 + i * 260, 6938, 0, z=2.42)

# explicit landmarks
put("colnica", 7900, 7600, 0)
put("hotel", 13600, 5900, -math.pi / 2)
put("banka", 11200, 8600, 0)
put("mlyn", 4300, 10900, math.pi / 2)
put("majak", 18840, 2140, 0, z=2.4)
put("majak", 17000, 780, 0, z=2.4)
for i, x in enumerate((6600, 7300, 8400, 9100)):
    put("zeriav", x, 6880, math.pi / 2, z=1.4)
for i, x in enumerate((3200, 3900, 4700)):
    put("zeriav", x, 5300, 0, z=4)
    put("nadrz", x, 6100, 0)

# hero street, both facades, true 12 m street
hx = R.HERO["x"]
inset = R.HERO["street_m"] * 0.5 + R.HERO["sidewalk_m"] + R.HERO["house_d"] * 0.5
y = R.HERO["y0"] + 10
while y < R.HERO["y1"] - 8:
    put("dom_b", hx - inset, y, math.pi / 2)
    put("dom_p" if int(y) % 32 else "dom_g", hx + inset, y, math.pi / 2)
    y += R.HERO["house_w"]
sw_y = (R.HERO["y0"] + R.HERO["y1"]) * 0.5
sw_len = R.HERO["y1"] - R.HERO["y0"]
sw = bind(box_mesh("chodnik", 2.2, sw_len, 0.08), M["quay"])
add_obj("chodnik_z", sw, hx - 7.1, sw_y, 4.04)
add_obj("chodnik_v", sw, hx + 7.1, sw_y, 4.04)
y = R.HERO["y0"] + 18
side = -1
while y < R.HERO["y1"] - 10:
    put("lampa", hx + side * 6.3, y, 0, z=4.1)
    side *= -1
    y += 32
# adults on the sidewalk, front along the street. Limit: the cast, not a city crowd.
for key, dx, yy, rot in (
    ("npc_chodec", 7.05, 8290, math.pi),
    ("npc_chodkyne", -7.05, 8324, 0),
    ("npc_krok", 7.05, 8366, math.pi),
    ("npc_predavac", -7.05, 8408, 0),
    ("npc_policajt", 6.7, 8452, math.pi),
    ("npc_robotnik", -7.05, 8496, 0),
    ("npc_vodic", -3.6, 8524, 0),
):
    put(key, hx + dx, yy, rot, z=4.12)
put("kamion", hx - 3.4, 8548, 0, z=4.1)
put("lavica", hx + 7.15, 8344, math.pi / 2, z=4.12)

# district fills
OLD = ["dom_b", "dom_p", "dom_g", "dom_u", "dom_b", "dom_p", "dom_v"]
for d in R.DISTRICTS:
    x0, y0, x1, y1 = d["rect"]
    p = d["pattern"]
    if p == "old":
        fill(x0 + 20, y0 + 20, x1 - 20, y1 - 20, 30, 26, OLD, (0, math.pi / 2))
    elif p == "market":
        fill(x0 + 12, y0 + 12, x1 - 12, y1 - 12, 20, 18, ["dom_u", "dom_b", "dom_p", "chata"], (0, math.pi / 2))
    elif p == "new":
        fill(x0 + 30, y0 + 30, x1 - 30, y1 - 30, 48, 44, ["stred", "stred", "sklo", "dom_v"], (0, math.pi / 2))
    elif p == "promenade":
        fill(x0 + 20, y0 + 40, x1 - 20, y1 - 20, 36, 32, ["dom_p", "dom_g", "stred"], (0,))
    elif p == "resort":
        fill(x0 + 16, y0 + 16, x1 - 16, y1 - 16, 42, 36, ["chata", "chata", "vila"], (rng.random() * 0,))
        fill(x0, y0, x1, y1, 28, 26, ["borovica"], (0,))
    elif p == "shipyard":
        fill(x0 + 40, y0 + 80, x1 - 40, y1 - 40, 90, 140, ["hala", "sklad"], (0, math.pi / 2))
    elif p == "port":
        fill(x0 + 30, y0 + 40, x1 - 30, y1 - 30, 55, 70, ["sklad", "sklad", "hala"], (0, math.pi / 2))
    elif p == "panels_long":
        fill(x0 + 40, y0 + 40, x1 - 40, y1 - 40, 70, 110, ["panel_l"], (0, math.pi / 2))
    elif p == "panels_court":
        cy = y0 + 90
        while cy < y1 - 90:
            cx = x0 + 90
            while cx < x1 - 90:
                if not (in_sea(cx, cy) or skipped(cx, cy)):
                    put("panel_c", cx, cy - 34, 0)
                    put("panel_c", cx, cy + 34, 0)
                    put("panel_c", cx - 32, cy, math.pi / 2)
                    put("panel_c", cx + 32, cy, math.pi / 2)
                    if rng.random() < 0.22:
                        put("panel_t", cx, cy, 0)
                cx += 170
            cy += 160
    elif p == "villas":
        fill(x0 + 20, y0 + 20, x1 - 20, y1 - 20, 70, 64, ["vila"], (0, math.pi / 2, 0.4, -0.3))
        fill(x0, y0, x1, y1, 36, 34, ["borovica"])
    elif p == "mill":
        fill(x0 + 18, y0 + 18, x1 - 18, y1 - 18, 34, 30, ["dom_dark", "chata_d", "dom_dark"], (0, math.pi / 2))
    elif p == "fishing":
        fill(x0 + 16, y0 + 20, x1 - 16, y1 - 16, 28, 26, ["chata", "chata_d"], (0,))
        for i in range(14):
            put("cln", x0 + 80 + i * 110, coast_y(x0) - 30, 0.2, z=0.2)
    elif p == "logistics":
        fill(x0 + 30, y0 + 30, x1 - 30, y1 - 30, 110, 120, ["logi"], (0, math.pi / 2))
    elif p == "campus":
        put("klin", 7600, 12600, 0)
        put("klin", 7600, 13400, 0)
        put("klin", 8600, 13000, math.pi / 2)
        put("stred", 9000, 12400, 0)
    elif p == "fields":
        pass
    elif p == "forest":
        fill(x0, y0, x1, y1, 70, 64, ["borovica"])
    elif p == "dunes":
        fill(x0, y0, x1, y1, 80, 72, ["borovica"])
    elif p == "spit":
        x = x0 + 200
        while x < x1 - 80:
            if rng.random() < 0.55:
                put("chata", x, 1980, 0, z=2.4)
            if rng.random() < 0.7:
                put("borovica", x + 20, 2320, 0, z=2.4)
            x += 180
    elif p == "island":
        put("sklad", 16840, 760, 0.4, z=2.4)
        put("sklad", 17160, 900, -0.4, z=2.4)
        put("chata", 16920, 980, 0, z=2.4)
    elif p == "airfield":
        strip = bind(box_mesh("draha", 1700, 40, 0.2), M["road"])
        add_obj("draha", strip, 17600, 13600, ground_z(17600, 13600) + 0.15)
        put("hangar", 16600, 13840, 0)
        put("hangar", 17200, 13840, 0)
        put("hangar", 18400, 13340, math.pi / 2)
    elif p == "meadow":
        pass

for h in R.HAMLETS:
    hx_, hy_ = h["xy"]
    for k in range(8):
        put("chata_d", hx_ + (k % 4) * 16 - 24, hy_ + (k // 4) * 18 - 10, 0)
    put("dom_dark", hx_ + 10, hy_ + 36, 0)

# inspection yard, south of the map. One of every designed type.
small_keys = [
    "dom_b", "dom_p", "dom_g", "dom_u", "dom_v", "dom_dark", "chata", "chata_d", "vila",
    "borovica", "cln", "kamion", "lampa", "lavica", "poller",
    "npc_chodec", "npc_chodkyne", "npc_robotnik", "npc_policajt",
    "npc_predavac", "npc_vodic", "npc_krok",
]
big_keys = [
    "sklad", "hala", "logi", "panel_l", "panel_c", "panel_t", "hotel", "sklo",
    "stred", "banka", "klin", "hangar", "mlyn", "nadrz", "zeriav", "colnica", "majak",
]
pad = bind(box_mesh("sada_podlaha", 1100, 220, 0.2), M["quay"])
add_obj("sada_podlaha", pad, 520, -3000, -0.2, col=kit_col)
x = 20
for key in small_keys:
    add_obj(key, P[key], x, -2920, 0, 0, kit_col)
    x += 22 if key.startswith("npc") else 28
    counts["sada"] = counts.get("sada", 0) + 1
x = 40
for key in big_keys:
    add_obj(key, P[key], x, -3080, 0, 0, kit_col)
    x += 70
    counts["sada"] = counts.get("sada", 0) + 1

flush_instances()
print("COUNTS", counts, "TOTAL", sum(v for k, v in counts.items() if k != "sada"), flush=True)

blend_path = os.path.join(ROOT, "bliansk-hmota.blend")
bpy.ops.wm.save_as_mainfile(filepath=blend_path)
print("SAVED", blend_path, flush=True)


def look_at(obj, target):
    direction = Vector(target) - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def shot(name, loc, target, lens=35, ortho=None, res=(1600, 900)):
    if want is not None and name not in want:
        return
    cam_data = bpy.data.cameras.new(name)
    cam_data.lens = lens
    cam_data.clip_start = 0.05
    cam_data.clip_end = 80000
    cam = bpy.data.objects.new(name, cam_data)
    scene.collection.objects.link(cam)
    cam.location = loc
    if ortho:
        cam_data.type = "ORTHO"
        cam_data.ortho_scale = ortho
        cam_data.sensor_fit = "VERTICAL"
        cam.rotation_euler = (0, 0, 0)
    else:
        look_at(cam, target)
    scene.camera = cam
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.filepath = os.path.join(OUT, name + ".png")
    print("RENDER", name, flush=True)
    bpy.ops.render.render(write_still=True)
    print("WROTE", scene.render.filepath, flush=True)


# north is up: camera at identity looks down -Z, camera up is +Y
shot("01-mapa", (10000, 8000, 30000), (10000, 8000, 0), ortho=17200, res=(1600, 1280))
shot("02-zaliv", (21000, -1800, 4200), (10000, 8500, 0), lens=32)
shot("03-ulica", (11000, 8346.8, 6.7), (11000, 8600, 6.7), lens=32, res=(1600, 900))
shot("04-pristav", (5200, 4800, 90), (7900, 7300, 8), lens=40)
shot("05-lodenice", (1800, 4300, 160), (4300, 6400, 6), lens=36)
shot("06-sidlisko", (6200, 9200, 180), (9800, 11000, 15), lens=36)
shot("07-gorki", (600, 9400, 140), (3600, 11000, 6), lens=38)
shot("08-mierzeja", (9800, 400, 90), (15000, 2100, 2), lens=40)
shot("09-sosenki", (20000, 4200, 120), (17200, 5800, 4), lens=40)
shot("10-sada", (500, -4600, 260), (500, -2800, 10), lens=32, res=(1800, 700))

print("DONE", flush=True)
