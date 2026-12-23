"""First-pass Blender meshes for Błiańsk.

Shared meshes: every instance of a type inherits the same openings.
Windows and doors are plates on the wall, 2.1 m tall at the door.
People are block silhouettes, adult scale, no faces.
"""

import math

import bmesh
import bpy
from mathutils import Matrix, Vector


def hex_col(h):
    h = h.lstrip("#")
    return tuple(int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)) + (1,)


def make_mat(name, hexcolor, rough=0.8):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_col(hexcolor)
    bsdf.inputs["Roughness"].default_value = rough
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.22
    return m


def extra_materials():
    spec = {
        "glass_d": ("#243034", 0.18),
        "door": ("#2a221c", 0.72),
        "trim": ("#efe6d6", 0.7),
        "trim_b": ("#a86b58", 0.75),
        "skin": ("#c4a48a", 0.7),
        "hair": ("#1c1916", 0.8),
        "shoe": ("#1a1816", 0.8),
        "coat_a": ("#3a3834", 0.8),
        "coat_b": ("#2f4038", 0.8),
        "coat_w": ("#6d6a62", 0.8),
        "vest": ("#c6a03a", 0.65),
        "police": ("#2c3a44", 0.7),
        "apron": ("#8d4e3e", 0.75),
        "driver": ("#243028", 0.75),
        "metal": ("#8a8680", 0.4),
        "trunk": ("#5c4636", 0.85),
        "clock": ("#f4f1ea", 0.45),
        "cab": ("#d8d3cb", 0.55),
    }
    return {k: make_mat("d_" + k, h, r) for k, (h, r) in spec.items()}


def finish(bm, name, mats):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.update()
    for m in mats:
        if m is not None:
            me.materials.append(m)
    return me


def cube(bm, cx, cy, z0, w, d, h, mi):
    if w <= 0 or d <= 0 or h <= 0:
        return
    x0, x1 = cx - w * 0.5, cx + w * 0.5
    y0, y1 = cy - d * 0.5, cy + d * 0.5
    z1 = z0 + h
    vs = [bm.verts.new(c) for c in (
        (x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0),
        (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1),
    )]
    for idx in (
        (0, 1, 2, 3), (4, 7, 6, 5),
        (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0),
    ):
        f = bm.faces.new([vs[i] for i in idx])
        f.material_index = mi


def win_y(bm, x, y_face, sign, z, w, h, mi, t=0.07):
    cube(bm, x, y_face + sign * (t * 0.5), z, w, t, h, mi)


def win_x(bm, y, x_face, sign, z, w, h, mi, t=0.07):
    cube(bm, x_face + sign * (t * 0.5), y, z, t, w, h, mi)


def roof(bm, hw, hd, h, rise, mi):
    vs = [bm.verts.new(c) for c in (
        (-hw, -hd, h), (hw, -hd, h), (hw, hd, h), (-hw, hd, h),
        (-hw, 0, h + rise), (hw, 0, h + rise),
    )]
    for idx in ((0, 1, 5, 4), (3, 4, 5, 2), (0, 4, 3), (1, 2, 5)):
        f = bm.faces.new([vs[i] for i in idx])
        f.material_index = mi


def cols(span, pitch, margin):
    n = max(1, int(round((span - margin * 2) / pitch)))
    if n < 1:
        return [0.0]
    step = pitch
    width = (n - 1) * step
    if width > span - margin * 2:
        n = max(1, n - 1)
        width = (n - 1) * step
    start = -width * 0.5
    return [start + i * step for i in range(n)]


def house(name, w, d, h, rise, mats, kind="shop"):
    """mats: wall, glass, door, roof, trim. Facade on both long sides (±Y)."""
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    hw, hd = w * 0.5, d * 0.5
    # open top, closed by the roof or a flat cap
    cube(bm, 0, 0, 0, w, d, h, 0)
    if rise > 0:
        roof(bm, hw, hd, h, rise, 3)
    else:
        cube(bm, 0, 0, h - 0.25, w + 0.2, d + 0.2, 0.28, 4)

    if kind == "cottage":
        for sign, yf in ((-1, -hd), (1, hd)):
            win_y(bm, -w * 0.28, yf, sign, 0, 0.9, 2.1, 2)
            win_y(bm, w * 0.22, yf, sign, 1.15, 0.9, 1.15, 1)
            win_y(bm, -w * 0.05, yf, sign, 1.2, 0.8, 1.05, 1)
    elif kind == "villa":
        for sign, yf in ((-1, -hd), (1, hd)):
            win_y(bm, -w * 0.32, yf, sign, 0, 1.05, 2.2, 2)
            win_y(bm, w * 0.12, yf, sign, 0.7, 2.4, 2.0, 1)
            win_y(bm, -w * 0.22, yf, sign, 3.55, 1.5, 1.7, 1)
            win_y(bm, w * 0.22, yf, sign, 3.55, 1.5, 1.7, 1)
        for sign, xf in ((-1, -hw), (1, hw)):
            win_x(bm, 0, xf, sign, 0.8, 1.6, 1.8, 1)
            win_x(bm, 0, xf, sign, 3.6, 1.4, 1.6, 1)
    else:
        pitch = 2.7 if w > 11 else 2.3
        xs = [x for x in cols(w, pitch, 1.1) if abs(x) < hw - 0.7]
        if not xs:
            xs = [0.0]
        z = 4.35
        while z + 1.5 < h - 0.35:
            for sign, yf in ((-1, -hd), (1, hd)):
                for x in xs:
                    win_y(bm, x, yf, sign, z, 1.05, 1.55, 1)
            for sign, xf in ((-1, -hw), (1, hw)):
                win_x(bm, 0, xf, sign, z, 0.9, 1.45, 1)
            z += 3.1
        for sign, yf in ((-1, -hd), (1, hd)):
            door_x = -hw + 1.7
            win_y(bm, door_x, yf, sign, 0, 0.9, 2.1, 2)
            shop_w = max(1.2, w - 4.6)
            shop_x = door_x + 0.45 + 0.5 + shop_w * 0.5
            if shop_x + shop_w * 0.5 < hw - 0.4:
                win_y(bm, shop_x, yf, sign, 0.55, shop_w, 2.35, 1)
                win_y(bm, shop_x, yf, sign, 3.05, shop_w, 0.32, 2)
            cube(bm, 0, yf + sign * 0.12, h - 0.42, w + 0.16, 0.18, 0.36, 4)

    return finish(bm, name, [wall, glass, door, roof_m, trim])


def slab_block(name, w, d, h, mats, floor, strip_h, door_every, door_h=2.1):
    """Long faces are ±X when d >= w, otherwise ±Y. Strips and doors on the long faces."""
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    hw, hd = w * 0.5, d * 0.5
    cube(bm, 0, 0, 0, w, d, h, 0)
    cube(bm, 0, 0, h - 0.3, w + 0.15, d + 0.15, 0.35, 4)
    long_on_x = d >= w
    z = 0.85
    while z + strip_h < h - 0.5:
        if long_on_x:
            win_x(bm, 0, hw, 1, z, d - 2.4, strip_h, 1, t=0.08)
            win_x(bm, 0, -hw, -1, z, d - 2.4, strip_h, 1, t=0.08)
        else:
            win_y(bm, 0, hd, 1, z, w - 2.4, strip_h, 1, t=0.08)
            win_y(bm, 0, -hd, -1, z, w - 2.4, strip_h, 1, t=0.08)
        z += floor
    span = d if long_on_x else w
    y = -span * 0.5 + door_every * 0.5
    while y < span * 0.5 - 0.6:
        if long_on_x:
            win_x(bm, y, hw, 1, 0, 0.95, door_h, 2, t=0.1)
            win_x(bm, y, -hw, -1, 0, 0.95, door_h, 2, t=0.1)
        else:
            win_y(bm, y, hd, 1, 0, 0.95, door_h, 2, t=0.1)
            win_y(bm, y, -hd, -1, 0, 0.95, door_h, 2, t=0.1)
        y += door_every
    return finish(bm, name, [wall, glass, door, roof_m, trim])


def glass_slab(name, w, d, h, mats, floor=3.2):
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    cube(bm, 0, 0, 0, w, d, h, 1)
    z = floor
    while z < h - 0.4:
        cube(bm, 0, 0, z - 0.12, w + 0.35, d + 0.35, 0.22, 0)
        z += floor
    win_y(bm, 0, -d * 0.5, -1, 0, 2.2, 2.6, 2, t=0.12)
    win_y(bm, 0, d * 0.5, 1, 0, 2.2, 2.6, 2, t=0.12)
    return finish(bm, name, [wall, glass, door, roof_m, trim])


def shed(name, w, d, h, mats, door_w, door_h):
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    hw, hd = w * 0.5, d * 0.5
    cube(bm, 0, 0, 0, w, d, h, 0)
    cube(bm, 0, 0, h - 0.25, w + 0.3, d + 0.3, 0.3, 3)
    for sign, yf in ((-1, -hd), (1, hd)):
        win_y(bm, 0, yf, sign, 0, min(door_w, w - 1.2), door_h, 2, t=0.1)
    z = h - 2.1
    if z > 3:
        win_x(bm, 0, hw, 1, z, max(2, d - 4), 0.9, 1, t=0.08)
        win_x(bm, 0, -hw, -1, z, max(2, d - 4), 0.9, 1, t=0.08)
    return finish(bm, name, [wall, glass, door, roof_m, trim])


def civic(name, w, d, h, mats, floor=3.2):
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    hw, hd = w * 0.5, d * 0.5
    cube(bm, 0, 0, 0, w, d, h, 0)
    cube(bm, 0, 0, h - 0.45, w + 0.25, d + 0.25, 0.5, 4)
    xs = cols(w, 2.8, 1.3)
    ys = cols(d, 2.8, 1.3)
    z = 4.5
    while z + 1.5 < h - 0.6:
        for x in xs:
            win_y(bm, x, -hd, -1, z, 1.15, 1.7, 1)
            win_y(bm, x, hd, 1, z, 1.15, 1.7, 1)
        for y in ys:
            win_x(bm, y, -hw, -1, z, 1.15, 1.7, 1)
            win_x(bm, y, hw, 1, z, 1.15, 1.7, 1)
        z += floor
    win_y(bm, 0, -hd, -1, 0, 1.4, 2.4, 2, t=0.1)
    win_y(bm, 0, hd, 1, 0, 1.4, 2.4, 2, t=0.1)
    win_x(bm, 0, -hw, -1, 0, 1.4, 2.4, 2, t=0.1)
    win_x(bm, 0, hw, 1, 0, 1.4, 2.4, 2, t=0.1)
    return finish(bm, name, [wall, glass, door, roof_m, trim])


def customs(name, mats, clock):
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    # body 22 × 28 × 12, tower 8 × 8 × 28 on the south-west, clock, flat top
    # Tower stands outside the south-west corner. A shared face with the body renders black.
    cube(bm, 0, 0, 0, 22, 28, 12, 0)
    cube(bm, -15, -18, 0, 8, 8, 28, 0)
    cube(bm, 0, 0, 11.6, 22.4, 28.4, 0.45, 4)
    cube(bm, -15, -18, 27.4, 8.6, 8.6, 0.7, 4)
    xs = cols(18, 3.0, 1.2)
    z = 4.4
    while z < 10:
        for x in xs:
            win_y(bm, x, -14, -1, z, 1.2, 1.7, 1)
            win_y(bm, x, 14, 1, z, 1.2, 1.7, 1)
        z += 3.3
    win_y(bm, 2, -14, -1, 0, 1.6, 2.6, 2, t=0.1)
    win_y(bm, 2, 14, 1, 0, 1.6, 2.6, 2, t=0.1)
    # pale clock on the south face of the tower, no hand and no cross
    cube(bm, -15, -22.2, 22.2, 3.1, 0.18, 3.1, 2)
    cube(bm, -15, -22.35, 22.45, 2.5, 0.12, 2.5, 5)
    return finish(bm, name, [wall, glass, door, roof_m, trim, clock])


def lighthouse(name, mats):
    wall, glass, door, roof_m, trim = mats
    bm = bmesh.new()
    cube(bm, 0, 0, 0, 6.4, 6.4, 22, 0)
    cube(bm, 0, 0, 22, 5.2, 5.2, 3.2, 1)
    cube(bm, 0, 0, 25.2, 6.4, 6.4, 0.6, 4)
    cube(bm, 0, 0, 21.4, 7.2, 7.2, 0.35, 4)
    win_y(bm, 0, -3.2, -1, 0, 0.9, 2.1, 2, t=0.1)
    # dark band
    cube(bm, 0, 0, 10.5, 6.7, 6.7, 1.1, 3)
    return finish(bm, name, [wall, glass, door, roof_m, trim])


def crane(name, mats):
    wall = mats[0]
    bm = bmesh.new()
    cube(bm, 0, 0, 0, 2.0, 2.0, 32, 0)
    cube(bm, 13, 0, 30, 26, 1.2, 1.4, 0)
    cube(bm, 0.6, 0, 28.5, 2.2, 2.2, 2.4, 0)  # cab
    cube(bm, 24, 0, 28.6, 0.3, 0.3, 2.6, 0)  # hook line
    return finish(bm, name, [wall])


def tank(name, r, h, mats):
    wall, glass, door, roof_m, trim = mats
    me_name = name
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=r, radius2=r, depth=h)
    for v in bm.verts:
        v.co.z += h * 0.5
    for f in bm.faces:
        f.material_index = 0
    tmp = bmesh.new()
    bmesh.ops.create_cone(tmp, cap_ends=False, segments=16, radius1=r + 0.18, radius2=r + 0.18, depth=0.8)
    for v in tmp.verts:
        v.co.z += h - 1.2
    tmp.verts.ensure_lookup_table()
    tmp.faces.ensure_lookup_table()
    vert_map = {}
    for v in tmp.verts:
        vert_map[v.index] = bm.verts.new(v.co)
    bm.verts.ensure_lookup_table()
    for f in tmp.faces:
        nf = bm.faces.new([vert_map[v.index] for v in f.verts])
        nf.material_index = 3
    tmp.free()
    return finish(bm, me_name, [wall, glass, door, roof_m, trim])


def pine(name, mats):
    trunk, crown = mats
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.32, radius2=0.22, depth=4.2)
    for v in bm.verts:
        v.co.z += 2.1
    for f in bm.faces:
        f.material_index = 0
    for i, (z, rad, ht) in enumerate(((3.6, 2.6, 5.5), (6.4, 1.7, 4.6))):
        tmp = bmesh.new()
        bmesh.ops.create_cone(tmp, cap_ends=True, segments=8, radius1=rad, radius2=0.05, depth=ht)
        for v in tmp.verts:
            v.co.z += z + ht * 0.5
        vmap = {}
        for v in tmp.verts:
            vmap[v.index] = bm.verts.new(v.co)
        bm.verts.ensure_lookup_table()
        for f in tmp.faces:
            nf = bm.faces.new([vmap[v.index] for v in f.verts])
            nf.material_index = 1
        tmp.free()
    return finish(bm, name, [trunk, crown])


def boat(name, mats):
    hull, cabin = mats
    bm = bmesh.new()
    cube(bm, 0, 0.3, 0.15, 2.2, 6.4, 0.7, 0)
    cube(bm, 0, -1.3, 0.85, 1.5, 2.2, 0.85, 1)
    win_y(bm, 0, -2.4, -1, 1.0, 0.7, 0.4, 1, t=0.06)
    return finish(bm, name, [hull, cabin])


def truck(name, mats):
    body, cab, glass, tire = mats
    bm = bmesh.new()
    cube(bm, 0, -0.4, 0.55, 2.3, 4.6, 1.35, 0)
    cube(bm, 0, 2.5, 0.55, 2.25, 2.1, 1.9, 1)
    win_y(bm, 0, 3.55, 1, 1.35, 1.8, 0.7, 2, t=0.06)
    for x in (-0.85, 0.85):
        for y in (-1.8, 0.4, 2.3):
            tmp = bmesh.new()
            bmesh.ops.create_cone(tmp, cap_ends=True, segments=10, radius1=0.42, radius2=0.42, depth=0.3)
            rot = Matrix.Rotation(math.radians(90), 4, "Y")
            tmp.transform(rot)
            for v in tmp.verts:
                v.co.x += x
                v.co.y += y
                v.co.z += 0.42
            vmap = {}
            for v in tmp.verts:
                vmap[v.index] = bm.verts.new(v.co)
            bm.verts.ensure_lookup_table()
            for f in tmp.faces:
                nf = bm.faces.new([vmap[v.index] for v in f.verts])
                nf.material_index = 3
            tmp.free()
    return finish(bm, name, [body, cab, glass, tire])


def lamp(name, metal, glass):
    bm = bmesh.new()
    cube(bm, 0, 0, 0, 0.16, 0.16, 4.6, 0)
    cube(bm, 0, 0.55, 4.45, 0.18, 1.1, 0.12, 0)
    cube(bm, 0, 1.0, 4.15, 0.45, 0.7, 0.28, 1)
    return finish(bm, name, [metal, glass])


def bench(name, wood, metal):
    bm = bmesh.new()
    cube(bm, 0, 0, 0.42, 1.6, 0.42, 0.08, 0)
    cube(bm, 0, -0.16, 0.55, 1.6, 0.08, 0.45, 0)
    for x in (-0.65, 0.65):
        cube(bm, x, 0, 0, 0.08, 0.36, 0.42, 1)
    return finish(bm, name, [wood, metal])


def bollard(name, metal):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.16, radius2=0.16, depth=0.95)
    for v in bm.verts:
        v.co.z += 0.48
    for f in bm.faces:
        f.material_index = 0
    return finish(bm, name, [metal])


def person(name, H, mats, stride=0.0, hat=False, vest=False):
    """Adult block figure. Front is −Y. Height is H metres. mats: cloth, skin, hair, shoe, accent."""
    cloth, skin, hair, shoe, accent = mats
    bm = bmesh.new()
    s = H / 1.75
    for side, sx in ((-1, -0.11 * s), (1, 0.11 * s)):
        sy = -stride * side
        cube(bm, sx, sy, 0, 0.16 * s, 0.28 * s, 0.08 * s, 3)
        cube(bm, sx, sy, 0.08 * s, 0.15 * s, 0.18 * s, 0.76 * s, 0)
    torso_mi = 4 if vest else 0
    cube(bm, 0, 0, 0.78 * s, 0.44 * s, 0.24 * s, 0.38 * s, torso_mi)
    cube(bm, 0, 0, 1.12 * s, 0.48 * s, 0.26 * s, 0.36 * s, 0)
    for side in (-1, 1):
        sy = stride * side * 0.65
        cube(bm, side * 0.32 * s, sy, 1.05 * s, 0.11 * s, 0.11 * s, 0.42 * s, 0)
        cube(bm, side * 0.32 * s, sy, 1.02 * s, 0.1 * s, 0.1 * s, 0.08 * s, 1)
    cube(bm, 0, 0, 1.48 * s, 0.2 * s, 0.2 * s, 0.2 * s, 1)
    cube(bm, 0, 0, 1.64 * s, 0.21 * s, 0.21 * s, 0.1 * s, 2)
    if hat:
        cube(bm, 0, 0, 1.70 * s, 0.26 * s, 0.26 * s, 0.09 * s, 4)
        cube(bm, 0, -0.1 * s, 1.69 * s, 0.26 * s, 0.18 * s, 0.035 * s, 4)
    return finish(bm, name, [cloth, skin, hair, shoe, accent])


def _hm(M, kind_roof, kind_trim):
    return (M["wall"] if False else None)


def build_all(M):
    g, door, trim = M["glass_d"], M["door"], M["trim"]
    tb = M["trim_b"]
    roof = M["roof"]
    roof_d = M["roof_d"]

    def HM(wall, rf, tr):
        return (wall, g, door, rf, tr)

    P = {}
    P["dom_b"] = house("dom_b", 16, 14, 17.4, 3.2, HM(M["brick"], roof, tb), "shop")
    P["dom_p"] = house("dom_p", 16, 14, 17.4, 3.2, HM(M["plaster"], roof, trim), "shop")
    P["dom_g"] = house("dom_g", 14, 13, 14.3, 3.0, HM(M["green"], roof_d, trim), "shop")
    P["dom_u"] = house("dom_u", 9, 14, 17.4, 3.0, HM(M["brick"], roof, tb), "shop")
    P["dom_v"] = house("dom_v", 16, 14, 23.6, 2.4, HM(M["plaster"], roof_d, trim), "shop")
    P["dom_dark"] = house("dom_dark", 14, 12, 11.2, 3.4, HM(M["brick_d"], roof_d, tb), "shop")
    P["chata"] = house("chata", 8, 10, 5.6, 2.4, HM(M["wood"], roof, trim), "cottage")
    P["chata_d"] = house("chata_d", 8, 10, 5.6, 2.6, HM(M["brick_d"], roof_d, tb), "cottage")
    P["vila"] = house("vila", 14, 18, 7.0, 2.2, HM(M["plaster"], roof, trim), "villa")
    P["sklad"] = shed("sklad", 18, 40, 9, HM(M["brick"], roof, tb), 4.2, 4.2)
    P["hala"] = shed("hala", 36, 110, 12, HM(M["concrete"], roof_d, trim), 8.0, 6.0)
    P["logi"] = shed("logi", 40, 90, 8, HM(M["panel"], roof_d, trim), 5.0, 4.0)
    P["panel_l"] = slab_block("panel_l", 14, 60, 31, HM(M["panel"], roof_d, trim), 2.8, 1.15, 15)
    P["panel_c"] = slab_block("panel_c", 12, 40, 25, HM(M["panel_b"], roof_d, trim), 2.8, 1.15, 15)
    P["panel_t"] = slab_block("panel_t", 18, 18, 45, HM(M["panel"], roof_d, trim), 3.0, 1.2, 18)
    P["hotel"] = slab_block("hotel", 18, 52, 48, HM(M["hotel"], roof_d, trim), 3.0, 1.35, 26, door_h=2.8)
    P["sklo"] = glass_slab("sklo", 22, 36, 36, HM(M["concrete"], roof_d, trim))
    P["stred"] = civic("stred", 20, 28, 22, HM(M["concrete"], roof_d, trim))
    P["banka"] = civic("banka", 22, 22, 20.8, HM(M["plaster"], roof, trim))
    P["klin"] = slab_block("klin", 24, 60, 16, HM(M["hotel"], roof_d, trim), 3.2, 1.3, 20, door_h=2.4)
    P["hangar"] = shed("hangar", 40, 56, 10, HM(M["concrete"], roof_d, trim), 16, 6.5)
    P["mlyn"] = civic("mlyn", 22, 40, 16, HM(M["brick_d"], roof_d, tb), floor=3.4)
    P["nadrz"] = tank("nadrz", 12, 14, HM(M["concrete"], roof_d, trim))
    P["zeriav"] = crane("zeriav", (M["crane"],))
    P["colnica"] = customs("colnica", HM(M["plaster"], roof_d, trim), M["clock"])
    P["majak"] = lighthouse("majak", HM(M["hotel"], roof_d, trim))
    P["borovica"] = pine("borovica", (M["trunk"], M["pine"]))
    P["cln"] = boat("cln", (M["boat"], M["cab"]))
    P["kamion"] = truck("kamion", (M["truck"], M["cab"], g, M["shoe"]))
    P["lampa"] = lamp("lampa", M["metal"], g)
    P["lavica"] = bench("lavica", M["wood"], M["metal"])
    P["poller"] = bollard("poller", M["metal"])

    def npc(key, cloth, H, stride=0, hat=False, vest=False):
        P[key] = person(
            key, H,
            (cloth, M["skin"], M["hair"], M["shoe"], M["vest"] if vest else cloth),
            stride=stride, hat=hat, vest=vest,
        )

    npc("npc_chodec", M["coat_a"], 1.78)
    npc("npc_chodkyne", M["coat_b"], 1.66)
    npc("npc_robotnik", M["coat_w"], 1.76, hat=True, vest=True)
    npc("npc_policajt", M["police"], 1.82, hat=True)
    npc("npc_predavac", M["apron"], 1.7)
    npc("npc_vodic", M["driver"], 1.76)
    npc("npc_krok", M["coat_a"], 1.78, stride=0.22)
    P["clovek"] = P["npc_chodec"]
    return P
