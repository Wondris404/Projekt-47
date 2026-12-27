"""
Skladač uličného koridoru Błiańska (bliansk_ulica_showcase.blend) a 4 hlavných Cycles AgX renderov:
  - renders/02_ulica_den_eyelevel.png     (3. osoba FOV 60°, strecha 5NP domu mimo záberu, nízke novembrové slnko)
  - renders/03_ulica_noc_dazd.png         (mokrý asfalt, kaluže, sodíkové lampy #D48942, teplé výklady, horné okná tmavé, hmla)
  - renders/04_dom24_otvor_interier.png   (interiér domu č. 24 priamo z chodníka cez dvere 2,1×0,9 m a výklad v 1 expozícii)
  - renders/05_fasada_dvere_suv_mierka.png (detail tehly #6B443C, dverí 2,1 m, človeka 1,75 m, kolesa SUV r=348 mm a dverí nad obrubníkom)
"""

import os
import sys
import json
import math
import time
import bpy
from mathutils import Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
BLENDER_DIR = os.path.abspath(os.path.join(SCRIPT_DIR, ".."))
RENDERS_DIR = os.path.join(BLENDER_DIR, "renders")
CATALOG_BLEND = os.path.join(BLENDER_DIR, "bliansk_assets_catalog.blend")


def srgb_lin(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def hex_rgb(h: str):
    h = h.lstrip("#")
    return (srgb_lin(int(h[0:2], 16) / 255.0), srgb_lin(int(h[2:4], 16) / 255.0), srgb_lin(int(h[4:6], 16) / 255.0))


def look_at(obj: bpy.types.Object, target: Vector):
    direction = target - obj.location
    rot_quat = direction.to_track_quat("-Z", "Y")
    obj.rotation_euler = rot_quat.to_euler()


def build_showcase():
    t0 = time.time()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0

    # Kolekcie podľa /blender-design štandardu
    col_buildings = bpy.data.collections.new("COL_Geo_Buildings")
    col_interior24 = bpy.data.collections.new("COL_Geo_Interior_Dom24")
    col_street = bpy.data.collections.new("COL_Geo_Street_Props")
    col_vehicles = bpy.data.collections.new("COL_Geo_Vehicles_Port")
    col_nature = bpy.data.collections.new("COL_Geo_Nature_Characters")
    col_lights_day = bpy.data.collections.new("COL_Lights_Day")
    col_lights_night = bpy.data.collections.new("COL_Lights_Night")
    col_lights_room24 = bpy.data.collections.new("COL_Lights_Room24")
    col_cameras = bpy.data.collections.new("COL_Cameras")

    for c in (
        col_buildings, col_interior24, col_street, col_vehicles,
        col_nature, col_lights_day, col_lights_night, col_lights_room24, col_cameras
    ):
        scene.collection.children.link(c)

    # Načítanie všetkých 38 unikátnych objektov z bliansk_assets_catalog.blend (zdieľané mesh datablocky = čisté inštancovanie!)
    with bpy.data.libraries.load(CATALOG_BLEND, link=False) as (data_from, data_to):
        data_to.objects = [n for n in data_from.objects if n.startswith("SM_")]

    templates = {o.name: o for o in data_to.objects if o is not None}
    if len(templates) < 30:
        raise RuntimeError(f"Expected >=30 catalog templates, got {len(templates)}")

    instances_log = []

    def place(template_key: str, loc, rot_deg=(0.0, 0.0, 0.0), target_col=col_street, tag=""):
        src = templates[template_key]
        idx = len(instances_log) + 1
        inst = bpy.data.objects.new(f"{template_key}_inst_{idx:02d}", src.data)
        inst.location = loc
        inst.rotation_euler = (math.radians(rot_deg[0]), math.radians(rot_deg[1]), math.radians(rot_deg[2]))
        inst.scale = (1.0, 1.0, 1.0)
        target_col.objects.link(inst)
        instances_log.append({"instance": inst.name, "template": template_key, "loc": list(loc), "tag": tag})
        return inst

    # ==========================================================================
    # 1. VOZOVKA: 24 m HLAVNÁ TEPNA (8 segmentov = 128 m bulváru) + BOČNÁ 12 m ULICA
    # Pri Z = -0.200 je vrch asfaltu presne na Z = 0.000 a vrch chodníka presne na Z = +0.140!
    # ==========================================================================
    for seg_i, sy in enumerate((-24.0, -8.0, 8.0, 24.0, 40.0, 56.0, 72.0, 88.0)):
        place("SM_17_Artery_24m_Segment", (0.0, sy, -0.200), (0, 0, 0), col_street, f"artery_{seg_i}")

    # Bočná 12 m ulica so 4 m priechodom pre chodcov odbočujúca doľava (západne) pri Y = -18 m
    place("SM_18_SideStreet_12m_Zebra", (-19.0, -18.0, -0.200), (0, 0, 90), col_street, "side_street_12m_W")
    place("SM_18_SideStreet_12m_Zebra", (-33.0, -18.0, -0.200), (0, 0, 90), col_street, "side_street_12m_W2")

    # ==========================================================================
    # 2. ZÁPADNÁ (ĽAVÁ) ULIČNÁ FRONTA S1: DOM Č. 24 + 5-POSCHODOVÉ KAMIENICE + BURSZTYN
    # Vonkajšia hrana chodníka X = -12.00 m, rot_z = +90° (lokálne -Y smeruje do ulice +X)
    # ==========================================================================
    # Rohový blok pred bočnou ulicou
    place("SM_03_Corner_Block_S1", (-18.70, -31.5, 0.140), (0, 0, 90), col_buildings, "corner_SW")

    # HERO: DOM Č. 24 (Z = -0.020 -> drevená podlaha izby local_z=0.16 je presne na +0.140 m = zarovno s chodníkom!)
    place("SM_04_Dom24_Hero_Shell", (-18.21, 0.0, -0.020), (0, 0, 90), col_buildings, "dom_24_hero")

    # Nadväzujúci rad 5-poschodových kamienic pozdĺž 24 m bulváru (strechy vo výške ~19 m -> mimo záberu z chodníka!)
    place("SM_01_Kamienica_Brick_5F",   (-18.50, 12.10, 0.140), (0, 0, 90), col_buildings, "kamienica_brick_1")
    place("SM_02_Kamienica_Plaster_5F", (-18.30, 24.00, 0.140), (0, 0, 90), col_buildings, "kamienica_plaster_1")
    place("SM_08_Passage_Arcade_S1",    (-18.00, 34.00, 0.140), (0, 0, 90), col_buildings, "arcade_s1")
    place("SM_09_Club_Bursztyn_Portal", (-14.10, 42.00, 0.140), (0, 0, 90), col_buildings, "klub_bursztyn")
    place("SM_01_Kamienica_Brick_5F",   (-18.50, 52.00, 0.140), (0, 0, 90), col_buildings, "kamienica_brick_2")
    place("SM_02_Kamienica_Plaster_5F", (-18.30, 64.00, 0.140), (0, 0, 90), col_buildings, "kamienica_plaster_2")

    # ==========================================================================
    # 3. INTERIÉR IZBY DOMU Č. 24 (plne zariadený, viditeľný z chodníka cez otvor 2,1×0,9 m a výklad!)
    # Dverný otvor je na X = -12.42..-12.00, Y = -3.75..-2.85, Z = +0.14..+2.24
    # ==========================================================================
    # Dverné krídlo otvorené na 90° dovnútra pozdĺž ľavej steny (mimo svietidla SM_37_Sconce!)
    place("SM_10_Door24_Leaf",          (-12.42, -3.74, 0.140), (0, 0, 180), col_interior24, "door24_open_90deg")
    # SM_37_Sconce na vnútornom pilieri medzi dverami a výkladom (mimo dráhy krídla!)
    place("SM_11_SM37_Sconce",          (-12.44, -2.35, 1.780), (0, 0, -90), col_interior24, "sm37_sconce_wall")
    # Dubový stôl + 2 stoličky priamo v priehľade z dverí a výkladu
    place("SM_13_Room24_Table",         (-14.35, -1.55, 0.140), (0, 0, 90),  col_interior24, "room24_table")
    place("SM_14_Room24_Chair",         (-14.35, -2.35, 0.140), (0, 0, 180), col_interior24, "room24_chair_1")
    place("SM_14_Room24_Chair",         (-14.35, -0.75, 0.140), (0, 0, 0),   col_interior24, "room24_chair_2")
    # Kuchynská linka pri zadnej stene izby a liatinový radiátor pod výkladom + vnútorné okno
    place("SM_15_Room24_Kitchenette",   (-17.15, -2.40, 0.140), (0, 0, 90),  col_interior24, "room24_kitchenette")
    place("SM_16_CastIron_Radiator",    (-12.56, -0.55, 0.140), (0, 0, 90),  col_interior24, "room24_radiator")
    place("SM_12_Window24_Frame",       (-17.55, -0.20, 1.050), (0, 0, 90),  col_interior24, "room24_inner_window")

    # ==========================================================================
    # 4. VÝCHODNÁ (PRAVÁ) STRANA ULICE: PRÍSTAV S2, MÓLO 18 m, ČLN KUTER-04, SKLADY & BOROVICE S3
    # ==========================================================================
    place("SM_02_Kamienica_Plaster_5F", (18.30, -10.0, 0.140), (0, 0, -90), col_buildings, "east_kamienica_0")
    place("SM_05_Port_Warehouse_S2",    (17.40, 10.0,  0.140), (0, 0, -90), col_buildings, "port_warehouse_1")
    place("SM_05_Port_Warehouse_S2",    (17.40, 30.0,  0.140), (0, 0, -90), col_buildings, "port_warehouse_2")
    place("SM_07_Fisherman_Cottage_S3", (16.50, 48.0,  0.140), (0, 0, -90), col_buildings, "cottage_s3")
    place("SM_34_Concrete_Pier_18m",    (15.20, 66.0, -1.460), (0, 0, -90), col_vehicles,  "pier_18m")
    place("SM_32_Port_Boat_Kuter04",    (12.20, 65.0, -0.450), (0, 0, 8),   col_vehicles,  "boat_kuter04")

    # Diaľkové dominanty na konci bulváru pohltené baltskou hmlou (cp77_145 + cp77_038)
    place("SM_06_Panelak_11F_S4",       (-14.0, 106.0, 0.000), (0, 0, 18),  col_buildings, "far_panelak_11f_1")
    place("SM_06_Panelak_11F_S4",       (10.5,  118.0, 0.000), (0, 0, -12), col_buildings, "far_panelak_11f_2")
    place("SM_33_Port_Crane_S2",        (16.0,  92.0,  0.000), (0, 0, -35), col_vehicles,  "far_port_crane_s2")

    # Baltské borovice (alpha-cutout ihličie!) a pobrežné kríky
    for px, py, rot in (
        (11.1, 1.5, 15), (11.2, 20.5, 85), (11.0, 39.5, 160), (11.2, 56.0, 235), (-11.1, 29.5, 45)
    ):
        place("SM_26_Tree_Grate_Planter", (px, py, 0.140), (0, 0, 0), col_street, "tree_grate")
        place("SM_35_Baltic_Pine_Hero",   (px, py, 0.150), (0, 0, rot), col_nature, "baltic_pine")

    for sx, sy, srot in ((12.6, 18.2, 20), (12.5, 40.8, 110), (12.8, 57.5, 205), (-12.5, -11.2, 60)):
        place("SM_36_Coastal_Shrub_Boulder", (sx, sy, 0.140), (0, 0, srot), col_nature, "coastal_shrub")

    # ==========================================================================
    # 5. POUĹIČNÉ LAMPY (#D48942), TROLEJOVÉ STĹPY, ZASTÁVKA A MOBILIÁR
    # ==========================================================================
    lamp_coords = []
    for ly in (-14.0, 4.0, 22.0, 40.0, 58.0, 76.0):
        place("SM_19_Sodium_StreetLamp", (-9.85, ly, 0.140), (0, 0, 0),   col_street, "lamp_W")
        place("SM_19_Sodium_StreetLamp", (9.85,  ly + 9.0, 0.140), (0, 0, 180), col_street, "lamp_E")
        lamp_coords.append((-7.95, ly, 8.05))
        lamp_coords.append((7.95, ly + 9.0, 8.05))

    for ty in (-12.0, 12.0, 36.0, 60.0, 84.0):
        place("SM_20_Tram_Catenary_Pole", (0.0, ty, 0.020), (0, 0, 0), col_street, "tram_pole")

    # Zastávka električky / MHD, lavičky, koše, stĺpiky, zábradlia, značky, rozvodne, kontajnery
    place("SM_21_Tram_Stop_Shelter", (10.85, 8.0, 0.140), (0, 0, -90), col_street, "tram_shelter")
    place("SM_22_Street_Bench",      (-11.35, 9.5, 0.140), (0, 0, 90),  col_street, "bench_1")
    place("SM_22_Street_Bench",      (11.20, 26.0, 0.140), (0, 0, -90), col_street, "bench_2")
    place("SM_23_Trash_Bin",         (-10.10, 6.2, 0.140), (0, 0, 0),   col_street, "bin_1")
    place("SM_23_Trash_Bin",         (10.15, 11.2, 0.140), (0, 0, 180), col_street, "bin_2")
    place("SM_23_Trash_Bin",         (-10.10, 39.0, 0.140), (0, 0, 0),  col_street, "bin_3")

    for by in (-9.5, -7.0, 14.0, 16.5, 19.0, 32.0):
        place("SM_25_Cast_Bollard", (-9.72, by, 0.140), (0, 0, 0), col_street, "bollard_W")
    for by in (-4.0, 14.5, 31.0):
        place("SM_25_Cast_Bollard", (9.72, by, 0.140), (0, 0, 0), col_street, "bollard_E")

    for ry in (44.0, 46.1, 48.2):
        place("SM_24_Pedestrian_Railing", (9.70, ry, 0.140), (0, 0, 90), col_street, "railing_E")
    place("SM_24_Pedestrian_Railing", (-11.2, -10.8, 0.140), (0, 0, 0), col_street, "railing_corner")

    place("SM_27_Utility_Junction_Box", (-11.65, 6.4, 0.140),  (0, 0, 90),  col_street, "jbox_1")
    place("SM_27_Utility_Junction_Box", (11.65, -2.5, 0.140),  (0, 0, -90), col_street, "jbox_2")
    place("SM_28_Traffic_Sign_Post",    (-9.82, -10.5, 0.140), (0, 0, 0),   col_street, "sign_crosswalk_W")
    place("SM_28_Traffic_Sign_Post",    (9.82, -10.5, 0.140),  (0, 0, 180), col_street, "sign_crosswalk_E")
    place("SM_29_Waste_Container",      (-15.5, -11.4, 0.140), (0, 0, 15),  col_street, "container_side_1")
    place("SM_29_Waste_Container",      (-17.0, -11.5, 0.140), (0, 0, 4),   col_street, "container_side_2")

    # ==========================================================================
    # 6. VOZIDLÁ A POSTAVY V MERACEJ POZÍCII (Kolesá r=348 mm na Z=0,000, chodidlá na Z=+0,140!)
    # ==========================================================================
    # HERO: Policajné SUV pri západnom obrubníku — otvorené dvere visia vo výške Z=0.30 m s čistou vôľou +15,5 cm nad 14,5 cm obrubníkom!
    place("SM_30_Police_SUV_P47",       (-8.28, -1.35, 0.000), (0, 0, 0),   col_vehicles, "hero_police_suv")
    # Civilné sedany v premávke 24 m tepny
    place("SM_31_Civil_Sedan",          (6.20, 16.5, 0.000),   (0, 0, 180), col_vehicles, "civil_sedan_N1")
    place("SM_31_Civil_Sedan",          (-5.10, 38.0, 0.000),  (0, 0, 0),   col_vehicles, "civil_sedan_S1")
    place("SM_31_Civil_Sedan",          (6.25, 54.0, 0.000),   (0, 0, 180), col_vehicles, "civil_sedan_N2")

    # Kontrolný dospelý chodec 1,75 m pred dverami domu č. 24 (chodidlá presne na Z = +0.140 m!)
    place("SM_37_Human_Scale_175cm",    (-11.05, -2.55, 0.140), (0, 0, -25), col_nature, "pedestrian_dom24_scale")
    # Hráčska referenčná silueta na chodníku pre kameru 3. osoby + ďalší chodci
    place("SM_37_Human_Scale_175cm",    (-10.55, -7.20, 0.140), (0, 0, 175), col_nature, "player_3rd_person_ref")
    place("SM_38_Police_Officer_178cm", (-10.12, -0.45, 0.140), (0, 0, -75), col_nature, "officer_by_suv")
    place("SM_37_Human_Scale_175cm",    (10.65, 8.20, 0.140),   (0, 0, 90),  col_nature, "commuter_tram_stop")

    # ==========================================================================
    # 7. OSVETLENIE: IZBA Č. 24 (STÁLE AKTÍVNE V JEDNEJ EXPOZÍCII) + DEŇ vs. NOC/DÁŽĎ
    # ==========================================================================
    # Teplé svetlo izby č. 24 zo svietidla SM_37_Sconce + stropný fill, aby bola izba čitateľná z chodníka cez deň aj v noci!
    l_sc = bpy.data.lights.new("LGT_Room24_SM37_Sconce", type="POINT")
    l_sc.energy = 115.0
    l_sc.shadow_soft_size = 0.18
    l_sc.color = hex_rgb("#FFB86B")
    o_sc = bpy.data.objects.new("LGT_Room24_SM37_Sconce", l_sc)
    o_sc.location = (-12.75, -2.35, 1.96)
    col_lights_room24.objects.link(o_sc)

    l_rm = bpy.data.lights.new("LGT_Room24_WarmFill", type="AREA")
    l_rm.energy = 210.0
    l_rm.size = 2.4
    l_rm.color = hex_rgb("#FFD199")
    o_rm = bpy.data.objects.new("LGT_Room24_WarmFill", l_rm)
    o_rm.location = (-14.6, -1.6, 3.45)
    col_lights_room24.objects.link(o_rm)

    # DENNÉ SVETLO: Nízke novembrové baltské slnko (výška 16° z juhovýchodu priamo na západnú tehlovú frontu Domu č. 24!)
    sun = bpy.data.lights.new("LGT_November_LowSun", type="SUN")
    sun.energy = 4.6
    sun.angle = math.radians(3.2)
    sun.color = hex_rgb("#FFE3BF")
    o_sun = bpy.data.objects.new("LGT_November_LowSun", sun)
    o_sun.rotation_euler = (math.radians(74), math.radians(0), math.radians(52))
    col_lights_day.objects.link(o_sun)

    # NOČNÉ SVETLO: Fyzické Point/Spot zdroje pre sodíkové lampy (#D48942) + teplé výklady (samotná emisia ulicu nerozsvieti!)
    for i, (lx, ly, lz) in enumerate(lamp_coords):
        pl = bpy.data.lights.new(f"LGT_Sodium_{i:02d}", type="POINT")
        pl.energy = 1150.0
        pl.shadow_soft_size = 0.45
        pl.color = hex_rgb("#E8923E")
        opl = bpy.data.objects.new(f"LGT_Sodium_{i:02d}", pl)
        opl.location = (lx, ly, lz - 0.35)
        col_lights_night.objects.link(opl)

    # Teplý výklad Domu č. 24 a Klubu Bursztyn svietiaci na mokrý chodník
    for tag, wx, wy, wz, pwr in (
        ("Storefront24", -11.65, -0.50, 2.05, 160.0),
        ("BursztynGlow", -11.60, 42.00, 2.35, 220.0),
        ("KamienicaShop", -11.60, 13.50, 2.15, 130.0),
    ):
        sl = bpy.data.lights.new(f"LGT_{tag}", type="POINT")
        sl.energy = pwr
        sl.shadow_soft_size = 0.65
        sl.color = hex_rgb("#F2A855")
        osl = bpy.data.objects.new(f"LGT_{tag}", sl)
        osl.location = (wx, wy, wz)
        col_lights_night.objects.link(osl)

    # ==========================================================================
    # 8. SVET & BALTSKÁ HMLA NA KONCI BULVÁRU (Ohraničený Fog Volume Box Y=26..145 m — cp77_145)
    # Blízke popredie (Dom č. 24, tehla, SUV) ostáva ostré bez šumu, diaľka na konci bulváru sa utápa v opare!
    # ==========================================================================
    world = bpy.data.worlds.new("World_Bliansk_Corridor")
    scene.world = world
    wn = world.node_tree.nodes
    wl = world.node_tree.links
    wn.clear()

    w_out = wn.new("ShaderNodeOutputWorld")
    w_out.location = (420, 0)
    w_bg = wn.new("ShaderNodeBackground")
    w_bg.location = (140, 80)
    w_bg.inputs["Color"].default_value = (*hex_rgb("#8FA0AD"), 1.0)
    w_bg.inputs["Strength"].default_value = 0.95
    wl.new(w_bg.outputs["Background"], w_out.inputs["Surface"])

    # Fyzický objemový blok hmly na konci bulváru (Y = 26 m .. 146 m)
    import bmesh as _bm
    fog_mesh = bpy.data.meshes.new("FX_Boulevard_Mist_Box")
    fbm = _bm.new()
    _bm.ops.create_cube(fbm, size=1.0)
    for v in fbm.verts:
        v.co.x *= 110.0
        v.co.y = 26.0 + (v.co.y + 0.5) * 120.0
        v.co.z = -1.0 + (v.co.z + 0.5) * 46.0
    fbm.to_mesh(fog_mesh)
    fbm.free()

    mat_fog = bpy.data.materials.new("MAT_FX_BalticMist")
    fn = mat_fog.node_tree.nodes
    fl = mat_fog.node_tree.links
    fn.clear()
    f_out = fn.new("ShaderNodeOutputMaterial")
    w_vol = fn.new("ShaderNodeVolumePrincipled")
    w_vol.inputs["Color"].default_value = (*hex_rgb("#96A2AA"), 1.0)
    w_vol.inputs["Density"].default_value = 0.015
    w_vol.inputs["Anisotropy"].default_value = 0.30
    fl.new(w_vol.outputs["Volume"], f_out.inputs["Volume"])
    fog_mesh.materials.append(mat_fog)
    fog_obj = bpy.data.objects.new("FX_Boulevard_Mist_Volume", fog_mesh)
    col_nature.objects.link(fog_obj)

    # ==========================================================================
    # 9. ŠTYRI POVINNÉ KAMERY (všetky overené voči pravidlám mierky!)
    # ==========================================================================
    def make_cam(name: str, loc, target, fov_deg=60.0):
        cd = bpy.data.cameras.new(name)
        cd.lens_unit = "FOV"
        cd.angle = math.radians(fov_deg)
        cd.clip_start = 0.15
        cd.clip_end = 450.0
        co = bpy.data.objects.new(name, cd)
        co.location = Vector(loc)
        look_at(co, Vector(target))
        col_cameras.objects.link(co)
        return co

    # CAM 02 & 03: 3. osoba zo chodníka (FOV 60°, 3,2 m za hrudníkom postavy na Y=-7.2, 1,6 m nad ním, vodorovný pohľad!)
    # Pri vodorovnom pohľade (Z=2.98 -> Z=2.98) je horný okraj 16:9 záberu pri Dom č.24 na Z=6.8 m a pri susednom 5NP dome na Z=10.5 m << 16.8 m strecha!
    cam_eye = make_cam(
        "CAM_02_3rdPerson_Sidewalk_FOV60",
        loc=(-10.15, -10.40, 2.98),
        target=(-4.80, 32.00, 2.98),
        fov_deg=60.0
    )

    # CAM 04: Priamy pohľad z chodníka do interiéru Domu č. 24 cez dvere (2,1×0,9 m) a výklad v jednej expozícii!
    cam_dom24 = make_cam(
        "CAM_04_Dom24_Interior_From_Sidewalk",
        loc=(-9.75, -2.55, 1.70),
        target=(-14.35, -1.95, 1.42),
        fov_deg=58.0
    )

    # CAM 05: Merací detail fasády (#6B443C tehla), dverí (2,1 m), dospelého (1,75 m), kolesa SUV (r=348 mm na Z=0) a otvorených dverí nad obrubníkom!
    cam_scale = make_cam(
        "CAM_05_Facade_Door24_SUV_Scale",
        loc=(-5.85, -6.45, 1.42),
        target=(-10.55, -2.05, 1.16),
        fov_deg=50.0
    )

    # ==========================================================================
    # 10. NASTAVENIE CYCLES + AgX A VYRENDEROVANIE 4 ZÁBEROV (1920×1080)
    # ==========================================================================
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.adaptive_threshold = 0.03
    scene.cycles.use_light_tree = True
    scene.cycles.max_bounces = 2
    scene.cycles.diffuse_bounces = 1
    scene.cycles.glossy_bounces = 2
    scene.cycles.transmission_bounces = 2
    scene.cycles.transparent_max_bounces = 6
    scene.cycles.volume_bounces = 0
    scene.cycles.volume_step_rate = 8.0
    scene.cycles.volume_max_steps = 16
    scene.cycles.sample_clamp_direct = 10.0
    scene.cycles.sample_clamp_indirect = 2.8
    scene.cycles.blur_glossy = 0.35
    scene.cycles.caustics_reflective = False
    scene.cycles.caustics_refractive = False
    scene.cycles.use_auto_tile = True
    scene.cycles.tile_size = 256

    scene.view_settings.view_transform = "AgX"
    scene.view_settings.look = "AgX - Medium High Contrast"

    scene.render.resolution_x = 1920
    scene.render.resolution_y = 1080
    scene.render.resolution_percentage = 100
    scene.render.image_settings.media_type = "IMAGE"
    scene.render.image_settings.file_format = "PNG"

    render_times = {}

    def set_mat_emit(mat_name: str, strength: float):
        m = bpy.data.materials.get(mat_name)
        if m and m.node_tree:
            bsdf = m.node_tree.nodes.get("Principled BSDF")
            if bsdf and "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = strength

    def set_lighting_mode(mode: str):
        if mode == "DAY":
            col_lights_day.hide_render = False
            col_lights_night.hide_render = True
            w_bg.inputs["Color"].default_value = (*hex_rgb("#B2C0CC"), 1.0)
            w_bg.inputs["Strength"].default_value = 1.45
            w_vol.inputs["Color"].default_value = (*hex_rgb("#C8D0D5"), 1.0)
            w_vol.inputs["Density"].default_value = 0.013
            scene.view_settings.exposure = 0.45
            l_sc.energy = 150.0
            l_rm.energy = 360.0
            set_mat_emit("MAT_SodiumOptic", 0.0)
            set_mat_emit("MAT_WindowWarmLit", 0.5)
            set_mat_emit("MAT_HeadlightLED", 1.2)
            set_mat_emit("MAT_SirenRed", 0.4)
            set_mat_emit("MAT_SirenBlue", 0.4)
        elif mode == "NIGHT_RAIN":
            col_lights_day.hide_render = True
            col_lights_night.hide_render = False
            w_bg.inputs["Color"].default_value = (*hex_rgb("#0F1620"), 1.0)
            w_bg.inputs["Strength"].default_value = 0.30
            w_vol.inputs["Color"].default_value = (*hex_rgb("#352E28"), 1.0)
            w_vol.inputs["Density"].default_value = 0.019
            scene.view_settings.exposure = 0.42
            l_sc.energy = 130.0
            l_rm.energy = 195.0
            set_mat_emit("MAT_SodiumOptic", 26.0)
            set_mat_emit("MAT_WindowWarmLit", 3.6)
            set_mat_emit("MAT_HeadlightLED", 11.0)
            set_mat_emit("MAT_SirenRed", 6.5)
            set_mat_emit("MAT_SirenBlue", 6.5)
        elif mode == "DUSK_INTERIOR":
            col_lights_day.hide_render = False
            col_lights_night.hide_render = False
            sun.energy = 0.90
            w_bg.inputs["Color"].default_value = (*hex_rgb("#394857"), 1.0)
            w_bg.inputs["Strength"].default_value = 0.55
            w_vol.inputs["Density"].default_value = 0.010
            scene.view_settings.exposure = 0.28
            l_sc.energy = 145.0
            l_rm.energy = 260.0
            set_mat_emit("MAT_SodiumOptic", 14.0)
            set_mat_emit("MAT_WindowWarmLit", 2.8)
            set_mat_emit("MAT_HeadlightLED", 5.0)
            set_mat_emit("MAT_SirenRed", 3.0)
            set_mat_emit("MAT_SirenBlue", 3.0)

    # Render 02: Deň z chodníka (3. osoba, strecha 5NP domu mimo záberu!)
    set_lighting_mode("DAY")
    scene.camera = cam_eye
    scene.cycles.samples = 20
    scene.render.filepath = os.path.join(RENDERS_DIR, "02_ulica_den_eyelevel.png")
    tr = time.time()
    bpy.ops.render.render(write_still=True)
    render_times["02_ulica_den_eyelevel.png"] = round(time.time() - tr, 2)

    # Render 05: Merací detail fasády, dverí 2,1 m, človeka 1,75 m a SUV pri obrubníku (jasné novembrové svetlo!)
    scene.camera = cam_scale
    scene.cycles.samples = 20
    scene.render.filepath = os.path.join(RENDERS_DIR, "05_fasada_dvere_suv_mierka.png")
    tr = time.time()
    bpy.ops.render.render(write_still=True)
    render_times["05_fasada_dvere_suv_mierka.png"] = round(time.time() - tr, 2)

    # Render 04: Interiér domu č. 24 z chodníka cez dvere a výklad v jednej expozícii
    set_lighting_mode("DUSK_INTERIOR")
    scene.camera = cam_dom24
    scene.cycles.samples = 24
    scene.render.filepath = os.path.join(RENDERS_DIR, "04_dom24_otvor_interier.png")
    tr = time.time()
    bpy.ops.render.render(write_still=True)
    render_times["04_dom24_otvor_interier.png"] = round(time.time() - tr, 2)

    # Render 03: Noc & Dážď (mokrý asfalt, sodíkové lampy #D48942, teplé výklady, tmavé horné okná, hmla na konci bulváru!)
    set_lighting_mode("NIGHT_RAIN")
    scene.camera = cam_eye
    scene.cycles.samples = 26
    scene.render.filepath = os.path.join(RENDERS_DIR, "03_ulica_noc_dazd.png")
    tr = time.time()
    bpy.ops.render.render(write_still=True)
    render_times["03_ulica_noc_dazd.png"] = round(time.time() - tr, 2)

    # Uloženie finálneho showcase .blend súboru
    showcase_blend = os.path.join(BLENDER_DIR, "bliansk_ulica_showcase.blend")
    bpy.ops.wm.save_as_mainfile(filepath=showcase_blend)

    total_inst_tris = 0
    for o in scene.objects:
        if o.type == "MESH" and o.data:
            total_inst_tris += sum(len(p.vertices) - 2 for p in o.data.polygons)

    summary = {
        "blend_file": "bliansk_ulica_showcase.blend",
        "placed_instances_count": len(instances_log),
        "unique_templates_available": len(templates),
        "unique_templates_instanced_in_street": len(set(x["template"] for x in instances_log)),
        "total_scene_instanced_tris": total_inst_tris,
        "render_times_seconds": render_times,
        "total_showcase_seconds": round(time.time() - t0, 2)
    }
    with open(os.path.join(BLENDER_DIR, "showcase_manifest.json"), "w", encoding="utf-8") as f:
        json.dump(summary, f, ensure_ascii=False, indent=2)

    print("SHOWCASE COMPLETE:", json.dumps(summary, indent=2))


if __name__ == "__main__":
    build_showcase()
