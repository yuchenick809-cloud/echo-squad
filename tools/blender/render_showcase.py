"""
Echo Squad - Blender 5.x Studio Hero Lineup Preview Renderer
Imports the 3 exported Operator GLBs side-by-side in a dramatic dark rim-lit studio
(front view + third-person over-the-shoulder back view) to verify modeling detail!
"""

import os
import math
import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OP_DIR = os.path.join(ROOT, "assets", "models", "operators")
OUT_DIR = os.path.join(ROOT, "tools", "blender", "output_preview")


def render_lineup(back_view: bool, out_png: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 720
    scene.render.filepath = out_png
    scene.view_settings.view_transform = "AgX"

    # Moody dark studio world
    world = bpy.data.worlds.new("StudioWorld")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs[0].default_value = (0.015, 0.022, 0.036, 1.0)
        bg.inputs[1].default_value = 0.7

    # Wet dark studio pedestal floor
    bpy.ops.mesh.primitive_plane_add(size=16.0, location=(0, 0, 0))
    floor = bpy.context.active_object
    fmat = bpy.data.materials.new("StudioFloor")
    fmat.use_nodes = True
    bsdf = fmat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (0.04, 0.05, 0.07, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.22
    bsdf.inputs["Metallic"].default_value = 0.15
    floor.data.materials.append(fmat)

    # Import all 3 operators
    specs = [
        ("operator_vanguard.glb", -1.25, 0.22),
        ("operator_spectre.glb", 0.0, 0.0),
        ("operator_phantom.glb", 1.25, -0.22),
    ]
    for fname, x_pos, yaw in specs:
        path = os.path.join(OP_DIR, fname)
        before = set(bpy.context.scene.objects)
        bpy.ops.import_scene.gltf(filepath=path)
        imported = [o for o in bpy.context.scene.objects if o not in before and o.parent is None]
        for root in imported:
            root.rotation_mode = "XYZ"
            root.location = Vector((x_pos, 0.0, 0.0))
            root.rotation_euler = (0.0, 0.0, yaw + (math.pi if back_view else 0.0))

    # Dramatic Wukong / Modern Warfare 3-point + rim lighting
    def add_light(name, ltype, loc, rot, energy, color, size=2.0):
        ldata = bpy.data.lights.new(name=name, type=ltype)
        ldata.energy = energy
        ldata.color = color
        if ltype == "AREA":
            ldata.size = size
        lobj = bpy.data.objects.new(name, ldata)
        scene.collection.objects.link(lobj)
        lobj.location = Vector(loc)
        lobj.rotation_euler = rot

    add_light("KeyLight", "AREA", (2.6, 3.2, 3.0), (1.05, 0.0, 2.45), 260.0, (0.78, 0.88, 1.0), 2.2)
    add_light("WarmRim", "AREA", (-2.8, -2.6, 2.5), (1.18, 0.0, -0.82), 280.0, (1.0, 0.65, 0.28), 2.4)
    add_light("CyanRim", "AREA", (2.5, -2.8, 2.2), (1.20, 0.0, 0.72), 180.0, (0.18, 0.86, 1.0), 1.8)

    # Hero Camera
    cam_data = bpy.data.cameras.new("StudioCam")
    cam_data.lens = 45.0
    cam_obj = bpy.data.objects.new("StudioCam", cam_data)
    scene.collection.objects.link(cam_obj)
    cam_obj.location = Vector((0.0, 5.1, 1.22))
    direction = Vector((0.0, 0.0, 0.96)) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam_obj

    bpy.ops.render.render(write_still=True)
    print(f"[STUDIO] Rendered {out_png}")


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    render_lineup(False, os.path.join(OUT_DIR, "operators_front.png"))
    render_lineup(True, os.path.join(OUT_DIR, "operators_back_tps.png"))


if __name__ == "__main__":
    main()
