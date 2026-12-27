"""
Knižnica PBR materiálov a UV mapovania pre Błiańsk (Blender 5.3.1 -> Godot 4.7 glTF 2.0)
Používa fyzikálne sady BaseColor (sRGB) + ORM (Non-Color: R=AO, G=Roughness, B=Metallic) + Normal (+Y, Non-Color)
vrátane uzlovej skupiny 'glTF Material Output' pre export Ambient Occlusion kanála.
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector

TEX_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "textures"))


def srgb_to_linear(c: float) -> float:
    if c <= 0.04045:
        return c / 12.92
    return ((c + 0.055) / 1.055) ** 2.4


def hex_rgba(hex_str: str, alpha: float = 1.0):
    h = hex_str.lstrip("#")
    r = srgb_to_linear(int(h[0:2], 16) / 255.0)
    g = srgb_to_linear(int(h[2:4], 16) / 255.0)
    b = srgb_to_linear(int(h[4:6], 16) / 255.0)
    return (r, g, b, alpha)


def ensure_gltf_occlusion_group():
    """Oficiálna uzlová skupina pre glTF 2.0 exporter v Blenderi 5.x na prenos R kanála z ORM ako Occlusion."""
    ng_name = "glTF Material Output"
    if ng_name in bpy.data.node_groups:
        return bpy.data.node_groups[ng_name]
    ng = bpy.data.node_groups.new(ng_name, "ShaderNodeTree")
    ng.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    return ng


def load_image_cached(filename: str, is_data: bool = False):
    path = os.path.join(TEX_DIR, filename)
    key = f"{filename}::{'DATA' if is_data else 'SRGB'}"
    for img in bpy.data.images:
        if img.get("bliansk_key") == key:
            return img
    img = bpy.data.images.load(path, check_existing=False)
    img["bliansk_key"] = key
    img.colorspace_settings.name = "Non-Color" if is_data else "sRGB"
    return img


def make_textured_pbr(mat_name: str, tex_prefix: str, uv_scale: float = 1.0, alpha_cutout: bool = False):
    if mat_name in bpy.data.materials:
        return bpy.data.materials[mat_name]

    mat = bpy.data.materials.new(name=mat_name)
    nt = mat.node_tree
    nodes = nt.nodes
    links = nt.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    out.location = (650, 0)

    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (320, 0)
    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    tex_coord = nodes.new("ShaderNodeTexCoord")
    tex_coord.location = (-860, 0)
    mapping = nodes.new("ShaderNodeMapping")
    mapping.location = (-660, 0)
    mapping.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
    links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])

    # 1. Base Color (sRGB)
    n_bc = nodes.new("ShaderNodeTexImage")
    n_bc.location = (-360, 260)
    n_bc.image = load_image_cached(f"T_{tex_prefix}_BC.png", is_data=False)
    links.new(mapping.outputs["Vector"], n_bc.inputs["Vector"])
    links.new(n_bc.outputs["Color"], bsdf.inputs["Base Color"])

    if alpha_cutout:
        links.new(n_bc.outputs["Alpha"], bsdf.inputs["Alpha"])
        mat.surface_render_method = "DITHERED"
        mat.use_backface_culling = False

    # 2. ORM (Non-Color: R=AO, G=Roughness, B=Metallic)
    n_orm = nodes.new("ShaderNodeTexImage")
    n_orm.location = (-360, -10)
    n_orm.image = load_image_cached(f"T_{tex_prefix}_ORM.png", is_data=True)
    links.new(mapping.outputs["Vector"], n_orm.inputs["Vector"])

    sep = nodes.new("ShaderNodeSeparateColor")
    sep.location = (-60, -10)
    links.new(n_orm.outputs["Color"], sep.inputs["Color"])
    links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])

    gltf_ng = ensure_gltf_occlusion_group()
    n_gltf = nodes.new("ShaderNodeGroup")
    n_gltf.node_tree = gltf_ng
    n_gltf.location = (320, -320)
    links.new(sep.outputs["Red"], n_gltf.inputs["Occlusion"])

    # 3. Normal Map (+Y OpenGL, Non-Color)
    n_nrm_img = nodes.new("ShaderNodeTexImage")
    n_nrm_img.location = (-360, -300)
    n_nrm_img.image = load_image_cached(f"T_{tex_prefix}_N.png", is_data=True)
    links.new(mapping.outputs["Vector"], n_nrm_img.inputs["Vector"])

    n_nrm = nodes.new("ShaderNodeNormalMap")
    n_nrm.location = (-40, -300)
    n_nrm.inputs["Strength"].default_value = 1.0
    links.new(n_nrm_img.outputs["Color"], n_nrm.inputs["Color"])
    links.new(n_nrm.outputs["Normal"], bsdf.inputs["Normal"])

    return mat


def make_solid_pbr(
    mat_name: str,
    hex_color: str,
    roughness: float = 0.5,
    metallic: float = 0.0,
    transmission: float = 0.0,
    ior: float = 1.45,
    emission_hex: str = None,
    emission_strength: float = 0.0,
    coat: float = 0.0
):
    if mat_name in bpy.data.materials:
        return bpy.data.materials[mat_name]
    mat = bpy.data.materials.new(name=mat_name)
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = hex_rgba(hex_color)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if transmission > 0.0:
        bsdf.inputs["Transmission Weight"].default_value = transmission
        bsdf.inputs["IOR"].default_value = ior
    if coat > 0.0:
        bsdf.inputs["Coat Weight"].default_value = coat
        bsdf.inputs["Coat Roughness"].default_value = 0.08
    if emission_hex and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = hex_rgba(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def build_all_materials():
    """Vytvorí kompletnú knižnicu materiálov Błiańska so zamknutou paletou."""
    lib = {
        "brick":        make_textured_pbr("MAT_BrickOld", "BrickOld", uv_scale=1.0),
        "brick_dark":   make_textured_pbr("MAT_BrickDark", "BrickDark", uv_scale=1.0),
        "plaster":      make_textured_pbr("MAT_PlasterWarm", "PlasterWarm", uv_scale=0.5),
        "plaster_g":    make_textured_pbr("MAT_PlasterGreen", "PlasterGreen", uv_scale=0.5),
        "roof":         make_textured_pbr("MAT_RoofSlate", "RoofSlate", uv_scale=0.6),
        "steel":        make_textured_pbr("MAT_PortSteel", "PortSteel", uv_scale=0.8),
        "wood":         make_textured_pbr("MAT_BalticWood", "BalticWood", uv_scale=1.2),
        "red_old":      make_textured_pbr("MAT_OldTownRed", "OldTownRed", uv_scale=1.0),
        "panelak":      make_textured_pbr("MAT_PanelakConcrete", "PanelakConcrete", uv_scale=0.25),
        "asphalt":      make_textured_pbr("MAT_AsphaltWet", "AsphaltWet", uv_scale=0.25),
        "sidewalk":     make_textured_pbr("MAT_SidewalkPavers", "SidewalkPavers", uv_scale=0.5),
        "pine_needles": make_textured_pbr("MAT_PineNeedles", "PineNeedles", uv_scale=1.0, alpha_cutout=True),

        # Doplnkové fyzikálne PBR materiály (sklo, žula, svetlá, vozidlá, postavy)
        "granite":      make_solid_pbr("MAT_GraniteCurb", "#6E6D68", roughness=0.58, metallic=0.0),
        "glass_clear":  make_solid_pbr("MAT_GlassClear", "#DCE7EB", roughness=0.04, transmission=0.88, ior=1.50),
        "glass_dark":   make_solid_pbr("MAT_GlassUpperDark", "#151B22", roughness=0.07, metallic=0.1, coat=0.6),
        "glass_warm":   make_solid_pbr("MAT_WindowWarmLit", "#E6A95C", roughness=0.22, emission_hex="#E6A14F", emission_strength=3.2),
        "sodium_emit":  make_solid_pbr("MAT_SodiumOptic", "#FFD089", roughness=0.15, emission_hex="#D48942", emission_strength=26.0),
        "sconce_emit":  make_solid_pbr("MAT_SconceShade2700K", "#FFE8BF", roughness=0.35, emission_hex="#F2B463", emission_strength=14.0),
        "brass":        make_solid_pbr("MAT_AgedBrass", "#B6914B", roughness=0.32, metallic=0.92),
        "dark_iron":    make_solid_pbr("MAT_CastIronDark", "#282C30", roughness=0.48, metallic=0.82),
        "rail_steel":   make_solid_pbr("MAT_TramRailPolished", "#9DA7B0", roughness=0.20, metallic=0.96),
        "panel_blue":   make_solid_pbr("MAT_PanelakBlueRail", "#57748B", roughness=0.64, metallic=0.25),
        "police_navy":  make_solid_pbr("MAT_PoliceNavy", "#1D2C3F", roughness=0.22, metallic=0.45, coat=0.85),
        "police_white": make_solid_pbr("MAT_PoliceSilver", "#D6DEE5", roughness=0.28, metallic=0.30, coat=0.7),
        "sedan_body":   make_solid_pbr("MAT_CivilSedanOlive", "#4D554F", roughness=0.26, metallic=0.50, coat=0.8),
        "tire":         make_solid_pbr("MAT_TireRubber", "#1A1C1E", roughness=0.82, metallic=0.0),
        "rim":          make_solid_pbr("MAT_AlloyWheel", "#ABB3BC", roughness=0.26, metallic=0.90),
        "siren_red":    make_solid_pbr("MAT_SirenRed", "#D92B3A", roughness=0.12, emission_hex="#FF2A44", emission_strength=6.0),
        "siren_blue":   make_solid_pbr("MAT_SirenBlue", "#1D6FE8", roughness=0.12, emission_hex="#2484FF", emission_strength=6.0),
        "headlight":    make_solid_pbr("MAT_HeadlightLED", "#FFF6E5", roughness=0.10, emission_hex="#FFF1D6", emission_strength=11.0),
        "taillight":    make_solid_pbr("MAT_TaillightRed", "#B51E23", roughness=0.15, emission_hex="#E02424", emission_strength=5.5),
        "zebra_paint":  make_solid_pbr("MAT_RoadMarking", "#D8D6CE", roughness=0.68, metallic=0.0),
        "enamel_sign":  make_solid_pbr("MAT_EnamelBlue24", "#1E3A52", roughness=0.25, metallic=0.1),
        "bark":         make_solid_pbr("MAT_PineBark", "#543B2E", roughness=0.88, metallic=0.0),
        "human_coat":   make_solid_pbr("MAT_HumanCoat", "#2E3640", roughness=0.78, metallic=0.0),
        "police_unif":  make_solid_pbr("MAT_PoliceUniform", "#1A2533", roughness=0.70, metallic=0.05),
        "human_skin":   make_solid_pbr("MAT_HumanSkin", "#C99F86", roughness=0.52, metallic=0.0),
    }
    return lib


def box_project_uvs(mesh: bpy.types.Mesh, texel_meters: float = 1.0):
    """Svetové metrické kubické UV mapovanie (1 UV jednotka = texel_meters v reálnom svete!).
    Zachová existujúce [0..1] UV na plochách s alpha-cutout ihličím (kde je mat_index s MAT_PineNeedles)."""
    bm = bmesh.new()
    bm.from_mesh(mesh)
    uv_layer = bm.loops.layers.uv.verify()

    pine_slots = set()
    for idx, m in enumerate(mesh.materials):
        if m and m.name == "MAT_PineNeedles":
            pine_slots.add(idx)

    inv = 1.0 / max(0.01, texel_meters)
    for f in bm.faces:
        if f.material_index in pine_slots:
            continue
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * inv, co.y * inv
            elif ax >= ay and ax >= az:
                u, v = co.y * inv, co.z * inv
            else:
                u, v = co.x * inv, co.z * inv
            loop[uv_layer].uv = (u, v)

    bm.to_mesh(mesh)
    bm.free()


def finalize_game_mesh(obj: bpy.types.Object, pivot_mode: str = "BOTTOM_CENTER", texel_meters: float = 1.0):
    """Aplikuje mierku (1,1,1), vyčistí normály bez zlievania T-spojov kvádrov, nastaví presný pivot Z=0 a metrické UV."""
    mesh = obj.data
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    if bm.verts:
        xs = [v.co.x for v in bm.verts]
        ys = [v.co.y for v in bm.verts]
        zs = [v.co.z for v in bm.verts]
        min_z = min(zs)
        if pivot_mode == "BOTTOM_CENTER":
            cx = 0.5 * (min(xs) + max(xs))
            cy = 0.5 * (min(ys) + max(ys))
            offset = Vector((-cx, -cy, -min_z))
        elif pivot_mode == "HINGE_LEFT_BOTTOM":
            offset = Vector((-min(xs), -0.5 * (min(ys) + max(ys)), -min_z))
        else:
            offset = Vector((0.0, 0.0, -min_z))
        bmesh.ops.translate(bm, verts=bm.verts, vec=offset)

    bm.to_mesh(mesh)
    bm.free()

    box_project_uvs(mesh, texel_meters=texel_meters)
    mesh.update()
    obj.scale = (1.0, 1.0, 1.0)
    obj.rotation_euler = (0.0, 0.0, 0.0)
