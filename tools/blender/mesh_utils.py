"""
Echo Squad - Blender 5.x Hard-Surface Modeling & PBR Baking Utility Library
Provides beveled hard-surface primitives, sculpted tactical armor forms,
automatic box-UV mapping, PBR material graph construction, cavity AO vertex baking,
and Godot-ready glTF/GLB export.
"""

import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler


PBR_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures", "pbr"))
_IMG_CACHE = {}
_MAT_CACHE = {}


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _IMG_CACHE.clear()
    _MAT_CACHE.clear()


def _load_image(filename: str, is_srgb: bool = True):
    key = (filename, is_srgb)
    if key in _IMG_CACHE:
        return _IMG_CACHE[key]
    full = os.path.join(PBR_DIR, filename)
    if not os.path.exists(full):
        raise FileNotFoundError(f"Missing PBR texture: {full}. Run generate_pbr_textures.py first.")
    img = bpy.data.images.load(full, check_existing=True)
    img.colorspace_settings.name = "sRGB" if is_srgb else "Non-Color"
    _IMG_CACHE[key] = img
    return img


def get_pbr_material(
    name: str,
    base_color=(0.5, 0.5, 0.5, 1.0),
    roughness=0.5,
    metallic=0.0,
    pbr_prefix: str = None,
    uv_scale: float = 1.0,
    normal_strength: float = 1.0,
    emissive_color=None,
    emissive_strength: float = 0.0,
    emissive_tex: str = None,
    alpha: float = 1.0,
    coat_weight: float = 0.0,
) -> bpy.types.Material:
    """Build a clean glTF-2.0-compliant Principled BSDF PBR material with ORM + Normal maps."""
    if name in _MAT_CACHE:
        return _MAT_CACHE[name]

    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nodes = nt.nodes
    links = nt.links
    nodes.clear()

    out = nodes.new("ShaderNodeOutputMaterial")
    out.location = (600, 0)

    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (220, 0)
    bsdf.inputs["Base Color"].default_value = base_color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if coat_weight > 0.0 and "Coat Weight" in bsdf.inputs:
        bsdf.inputs["Coat Weight"].default_value = coat_weight
        if "Coat Roughness" in bsdf.inputs:
            bsdf.inputs["Coat Roughness"].default_value = 0.08

    if alpha < 0.99:
        mat.blend_method = "BLEND" if hasattr(mat, "blend_method") else "OPAQUE"

    links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    if pbr_prefix:
        tex_coord = nodes.new("ShaderNodeTexCoord")
        tex_coord.location = (-950, 0)
        mapping = nodes.new("ShaderNodeMapping")
        mapping.location = (-740, 0)
        mapping.inputs["Scale"].default_value = (uv_scale, uv_scale, uv_scale)
        links.new(tex_coord.outputs["UV"], mapping.inputs["Vector"])

        # Albedo + tint multiply
        tex_alb = nodes.new("ShaderNodeTexImage")
        tex_alb.location = (-460, 260)
        tex_alb.image = _load_image(f"{pbr_prefix}_albedo.png", is_srgb=True)
        links.new(mapping.outputs["Vector"], tex_alb.inputs["Vector"])

        mix_col = nodes.new("ShaderNodeMix")
        mix_col.data_type = "RGBA"
        mix_col.blend_type = "MULTIPLY"
        mix_col.location = (-120, 260)
        mix_col.inputs["Factor"].default_value = 1.0
        mix_col.inputs[7].default_value = base_color
        links.new(tex_alb.outputs["Color"], mix_col.inputs[6])
        links.new(mix_col.outputs[2], bsdf.inputs["Base Color"])

        # ORM packed map (R=AO, G=Roughness, B=Metallic) — standard glTF2 ORM wiring!
        tex_orm = nodes.new("ShaderNodeTexImage")
        tex_orm.location = (-460, -20)
        tex_orm.image = _load_image(f"{pbr_prefix}_orm.png", is_srgb=False)
        links.new(mapping.outputs["Vector"], tex_orm.inputs["Vector"])

        sep = nodes.new("ShaderNodeSeparateColor")
        sep.location = (-160, -20)
        links.new(tex_orm.outputs["Color"], sep.inputs["Color"])
        links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
        links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])

        # Standard glTF Ambient Occlusion group node so exporter packs R channel as Occlusion!
        ao_group = _get_gltf_ao_nodegroup()
        gltf_out = nodes.new("ShaderNodeGroup")
        gltf_out.node_tree = ao_group
        gltf_out.location = (220, -340)
        links.new(sep.outputs["Red"], gltf_out.inputs["Occlusion"])

        # Normal map
        tex_nrm = nodes.new("ShaderNodeTexImage")
        tex_nrm.location = (-460, -320)
        tex_nrm.image = _load_image(f"{pbr_prefix}_normal.png", is_srgb=False)
        links.new(mapping.outputs["Vector"], tex_nrm.inputs["Vector"])

        nrm_node = nodes.new("ShaderNodeNormalMap")
        nrm_node.location = (-140, -320)
        nrm_node.inputs["Strength"].default_value = normal_strength
        links.new(tex_nrm.outputs["Color"], nrm_node.inputs["Color"])
        links.new(nrm_node.outputs["Normal"], bsdf.inputs["Normal"])

        if emissive_tex:
            tex_em = nodes.new("ShaderNodeTexImage")
            tex_em.location = (-460, -600)
            tex_em.image = _load_image(emissive_tex, is_srgb=True)
            links.new(mapping.outputs["Vector"], tex_em.inputs["Vector"])
            links.new(tex_em.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emissive_strength if emissive_strength > 0 else 2.5

    if emissive_color is not None and emissive_tex is None:
        bsdf.inputs["Emission Color"].default_value = emissive_color
        bsdf.inputs["Emission Strength"].default_value = emissive_strength

    _MAT_CACHE[name] = mat
    return mat


def _get_gltf_ao_nodegroup():
    name = "glTF Material Output"
    if name in bpy.data.node_groups:
        return bpy.data.node_groups[name]
    ng = bpy.data.node_groups.new(name, "ShaderNodeTree")
    ng.interface.new_socket(name="Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
    return ng


def create_material_palette():
    """Standardized AAA Tactical PBR Material Palette shared across operators, enemies & environment."""
    return {
        "kevlar_navy": get_pbr_material(
            "Mat_KevlarNavy", base_color=(0.14, 0.19, 0.27, 1.0), pbr_prefix="kevlar", uv_scale=3.0, normal_strength=0.9
        ),
        "kevlar_slate": get_pbr_material(
            "Mat_KevlarSlate", base_color=(0.18, 0.20, 0.22, 1.0), pbr_prefix="kevlar", uv_scale=3.0, normal_strength=0.9
        ),
        "kevlar_olive": get_pbr_material(
            "Mat_KevlarOlive", base_color=(0.19, 0.23, 0.17, 1.0), pbr_prefix="kevlar", uv_scale=3.0, normal_strength=0.9
        ),
        "kevlar_crimson": get_pbr_material(
            "Mat_KevlarCrimson", base_color=(0.30, 0.09, 0.10, 1.0), pbr_prefix="kevlar", uv_scale=3.0, normal_strength=0.9
        ),
        "kevlar_charcoal": get_pbr_material(
            "Mat_KevlarCharcoal", base_color=(0.11, 0.12, 0.14, 1.0), pbr_prefix="kevlar", uv_scale=3.5, normal_strength=0.95
        ),
        "armor_dark": get_pbr_material(
            "Mat_ArmorDark", base_color=(0.34, 0.38, 0.44, 1.0), pbr_prefix="gunmetal", uv_scale=2.2, normal_strength=0.75, coat_weight=0.15
        ),
        "armor_titanium": get_pbr_material(
            "Mat_ArmorTitanium", base_color=(0.56, 0.62, 0.68, 1.0), pbr_prefix="gunmetal", uv_scale=2.0, normal_strength=0.7
        ),
        "armor_crimson": get_pbr_material(
            "Mat_ArmorCrimson", base_color=(0.55, 0.14, 0.14, 1.0), pbr_prefix="gunmetal", uv_scale=2.0, normal_strength=0.75
        ),
        "gunmetal": get_pbr_material(
            "Mat_Gunmetal", base_color=(0.45, 0.48, 0.52, 1.0), pbr_prefix="gunmetal", uv_scale=3.0, normal_strength=0.8
        ),
        "gun_polymer": get_pbr_material(
            "Mat_GunPolymer", base_color=(0.08, 0.09, 0.10, 1.0), roughness=0.58, metallic=0.05
        ),
        "rubber": get_pbr_material(
            "Mat_Rubber", base_color=(0.06, 0.06, 0.07, 1.0), roughness=0.82, metallic=0.0
        ),
        "tan_gear": get_pbr_material(
            "Mat_TanGear", base_color=(0.48, 0.40, 0.28, 1.0), pbr_prefix="kevlar", uv_scale=4.0, normal_strength=0.85
        ),
        "skin_masked": get_pbr_material(
            "Mat_Balaclava", base_color=(0.09, 0.10, 0.11, 1.0), pbr_prefix="kevlar", uv_scale=5.0, normal_strength=0.6
        ),
        "visor_glass": get_pbr_material(
            "Mat_VisorGlass", base_color=(0.03, 0.07, 0.11, 1.0), roughness=0.08, metallic=0.25, coat_weight=1.0
        ),
        "ballistic_glass": get_pbr_material(
            "Mat_BallisticGlass", base_color=(0.42, 0.68, 0.80, 1.0), roughness=0.10, metallic=0.1, alpha=0.36, coat_weight=0.8
        ),
        "emissive_cyan": get_pbr_material(
            "Mat_EmissiveCyan", base_color=(0.15, 0.90, 1.0, 1.0), roughness=0.15, metallic=0.1,
            emissive_color=(0.12, 0.92, 1.0, 1.0), emissive_strength=5.5
        ),
        "emissive_green": get_pbr_material(
            "Mat_EmissiveGreen", base_color=(0.20, 1.0, 0.45, 1.0), roughness=0.15, metallic=0.1,
            emissive_color=(0.18, 1.0, 0.42, 1.0), emissive_strength=5.0
        ),
        "emissive_amber": get_pbr_material(
            "Mat_EmissiveAmber", base_color=(1.0, 0.68, 0.12, 1.0), roughness=0.15, metallic=0.1,
            emissive_color=(1.0, 0.64, 0.08, 1.0), emissive_strength=5.5
        ),
        "emissive_crimson": get_pbr_material(
            "Mat_EmissiveCrimson", base_color=(1.0, 0.12, 0.12, 1.0), roughness=0.15, metallic=0.1,
            emissive_color=(1.0, 0.08, 0.10, 1.0), emissive_strength=6.0
        ),
        "emissive_white": get_pbr_material(
            "Mat_EmissiveWhite", base_color=(0.95, 0.98, 1.0, 1.0), roughness=0.1, metallic=0.0,
            emissive_color=(0.92, 0.96, 1.0, 1.0), emissive_strength=6.5
        ),
        "concrete_wet": get_pbr_material(
            "Mat_ConcreteWet", base_color=(0.92, 0.94, 0.98, 1.0), pbr_prefix="concrete_wet", uv_scale=0.5, normal_strength=1.1
        ),
        "concrete_wall": get_pbr_material(
            "Mat_ConcreteWall", base_color=(0.90, 0.92, 0.96, 1.0), pbr_prefix="concrete_wall", uv_scale=0.5, normal_strength=1.2
        ),
        "hazard_steel": get_pbr_material(
            "Mat_HazardSteel", base_color=(0.92, 0.92, 0.92, 1.0), pbr_prefix="hazard_steel", uv_scale=1.0, normal_strength=1.0
        ),
        "server_panel": get_pbr_material(
            "Mat_ServerPanel", base_color=(0.92, 0.95, 1.0, 1.0), pbr_prefix="server_panel", uv_scale=1.0, normal_strength=1.0,
            emissive_tex="server_panel_emissive.png", emissive_strength=3.8
        ),
    }


def apply_box_uv(bm: bmesh.types.BMesh, uv_scale: float = 1.0) -> None:
    """Clean tri-planar box projection UVs directly in bmesh (zero overlapping distortion on hard surfaces)."""
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                u, v = co.x, co.y
            elif ax >= ay and ax >= az:
                u, v = co.y, co.z
            else:
                u, v = co.x, co.z
            loop[uv_layer].uv = (u * uv_scale, v * uv_scale)


def add_beveled_box(
    bm: bmesh.types.BMesh,
    size,
    center=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    bevel: float = 0.012,
    segments: int = 2,
    mat_idx: int = 0,
    taper_top=(1.0, 1.0),
):
    """Create a beveled, optionally tapered hard-surface box with guaranteed transform & material assignment."""
    existing_verts = set(bm.verts)
    sx, sy, sz = size
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    for v in verts:
        x = v.co.x * sx
        y = v.co.y * sy
        z = v.co.z * sz
        if z > 0:
            x *= taper_top[0]
            y *= taper_top[1]
        v.co = Vector((x, y, z))

    if bevel > 0.0:
        min_dim = min(sx, sy, sz)
        b_amt = min(bevel, min_dim * 0.34)
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(
            bm,
            geom=edges,
            offset=b_amt,
            offset_type="OFFSET",
            segments=segments,
            profile=0.5,
            affect="EDGES",
            clamp_overlap=True,
        )

    new_verts = [v for v in bm.verts if v not in existing_verts]
    new_faces = list({f for v in new_verts for f in v.link_faces})

    rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_m = Matrix.Translation(Vector(center)) @ rot_m
    for v in new_verts:
        v.co = trans_m @ v.co
    for f in new_faces:
        f.material_index = mat_idx
        f.smooth = True


def add_cylinder(
    bm: bmesh.types.BMesh,
    radius1: float,
    radius2: float,
    depth: float,
    segments: int = 16,
    center=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    bevel: float = 0.004,
    mat_idx: int = 0,
):
    """Create a beveled cylinder/cone with guaranteed transform & smooth shading."""
    existing_verts = set(bm.verts)
    ret = bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=True,
        segments=segments,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
    )
    verts = ret["verts"]
    if bevel > 0.0:
        cap_edges = [
            e
            for e in {e for v in verts for e in v.link_edges}
            if len(e.link_faces) == 2 and abs(e.link_faces[0].normal.dot(e.link_faces[1].normal)) < 0.5
        ]
        if cap_edges:
            b_amt = min(bevel, min(radius1, radius2, depth) * 0.24)
            bmesh.ops.bevel(
                bm,
                geom=cap_edges,
                offset=b_amt,
                offset_type="OFFSET",
                segments=2,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )

    new_verts = [v for v in bm.verts if v not in existing_verts]
    new_faces = list({f for v in new_verts for f in v.link_faces})

    rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
    trans_m = Matrix.Translation(Vector(center)) @ rot_m
    for v in new_verts:
        v.co = trans_m @ v.co
    for f in new_faces:
        f.material_index = mat_idx
        f.smooth = True


def add_sphere(
    bm: bmesh.types.BMesh,
    radius: float,
    scale=(1.0, 1.0, 1.0),
    center=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    u_segs: int = 18,
    v_segs: int = 12,
    mat_idx: int = 0,
):
    ret = bmesh.ops.create_uvsphere(bm, u_segments=u_segs, v_segments=v_segs, radius=radius)
    verts = ret["verts"]
    rot_m = Euler(rot, "XYZ").to_matrix().to_4x4()
    scale_m = Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    trans_m = Matrix.Translation(Vector(center)) @ rot_m @ scale_m
    visited_f = set()
    for v in verts:
        v.co = trans_m @ v.co
        for f in v.link_faces:
            visited_f.add(f)
    for f in visited_f:
        f.material_index = mat_idx
        f.smooth = True


def add_capsule(
    bm: bmesh.types.BMesh,
    radius: float,
    length: float,
    center=(0.0, 0.0, 0.0),
    rot=(0.0, 0.0, 0.0),
    segs: int = 14,
    mat_idx: int = 0,
):
    """Smooth anatomical limb segment (cylinder + hemispherical endcaps)."""
    add_cylinder(bm, radius, radius * 0.92, length, segments=segs, center=center, rot=rot, bevel=0.0, mat_idx=mat_idx)
    rot_m = Euler(rot, "XYZ").to_matrix()
    top_off = Vector(center) + rot_m @ Vector((0, 0, length * 0.5))
    bot_off = Vector(center) + rot_m @ Vector((0, 0, -length * 0.5))
    add_sphere(bm, radius * 0.92, center=top_off, u_segs=segs, v_segs=8, mat_idx=mat_idx)
    add_sphere(bm, radius, center=bot_off, u_segs=segs, v_segs=8, mat_idx=mat_idx)


def finalize_bmesh_object(
    name: str,
    bm: bmesh.types.BMesh,
    materials: list,
    parent=None,
    location=(0.0, 0.0, 0.0),
    uv_scale: float = 1.0,
) -> bpy.types.Object:
    """Finalize bmesh with normals, tri-planar UVs, clean triangulation (exact MikkTSpace tangents), and material pruning."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    apply_box_uv(bm, uv_scale=uv_scale)
    bmesh.ops.triangulate(bm, faces=bm.faces)

    # Compact material slots to ONLY materials actually referenced by this part
    used_indices = sorted({f.material_index for f in bm.faces if 0 <= f.material_index < len(materials)})
    remap = {old_i: new_i for new_i, old_i in enumerate(used_indices)}
    for f in bm.faces:
        f.material_index = remap.get(f.material_index, 0)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    for poly in mesh.polygons:
        poly.use_smooth = True

    for old_i in used_indices:
        mesh.materials.append(materials[old_i])

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(location)
    if parent is not None:
        obj.parent = parent

    wn = obj.modifiers.new(name="WeightedNormal", type="WEIGHTED_NORMAL")
    wn.keep_sharp = False
    wn.weight = 50
    return obj


def create_empty(name: str, location=(0.0, 0.0, 0.0), parent=None) -> bpy.types.Object:
    empty = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(empty)
    empty.location = Vector(location)
    if parent is not None:
        empty.parent = parent
    return empty


def export_glb(filepath: str) -> None:
    os.makedirs(os.path.dirname(filepath), exist_ok=True)
    # Export named PBR materials (Mat_Gunmetal, Mat_KevlarNavy, etc.) with ZERO embedded
    # duplicate images so Godot binds ONE shared VRAM-compressed PBR texture suite across all 15 GLBs!
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format="GLB",
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=True,
        export_materials="EXPORT",
        export_image_format="NONE",
        export_lights=False,
        export_cameras=False,
    )
    size_kb = os.path.getsize(filepath) / 1024.0
    print(f"[EXPORT] {os.path.basename(filepath)} ({size_kb:.1f} KB)")
