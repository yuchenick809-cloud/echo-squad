"""
Echo Squad - AAA CQB Industrial Black-Site Environment Kit (Blender 5.x Python)
Generates high-detail beveled architectural & tactical cover modular GLBs with
shared PBR textures (concrete, brushed gunmetal, hazard steel, server emissive, ballistic glass):
  - env_wall_segment.glb   (4.0m x 3.8m architectural brutalist wall with conduits & kickplate)
  - env_pillar.glb         (0.8m x 3.8m heavy reinforced concrete column + armor collar)
  - env_blast_door.glb     (2.6m x 3.2m articulated twin-leaf hydraulic armored blast door)
  - env_ballistic_glass.glb(3.6m x 3.2m steel mullion frame + translucent shatterable glass)
  - env_cover_crate.glb    (1.45m x 1.05m x 1.15m military hard-case waist-high cover)
  - env_server_rack.glb    (1.1m x 1.0m x 2.4m cyber-ops server tower with emissive LEDs)
  - env_jersey_barrier.glb (2.4m x 0.75m x 1.12m sloped concrete military barricade)
  - env_data_core.glb      (Objective mainframe console + floating rotating CoreCrystal)
  - env_ceiling_light.glb  (Industrial truss fixture + HDR emissive bar)
"""

import os
import sys
import math
import bmesh
import bpy

sys.path.insert(0, os.path.dirname(__file__))
from mesh_utils import (
    reset_scene,
    create_material_palette,
    add_beveled_box,
    add_cylinder,
    add_sphere,
    finalize_bmesh_object,
    create_empty,
    export_glb,
)


OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "environment"))


def build_wall_segment() -> None:
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["concrete_wall"],   # 0 concrete
        pal["armor_dark"],      # 1 dark steel
        pal["gunmetal"],        # 2 brushed steel
        pal["hazard_steel"],    # 3 hazard
        pal["emissive_cyan"],   # 4 accent strip
    ]
    root = create_empty("Env_WallSegment")
    bm = bmesh.new()

    # Main reinforced brutalist concrete slab (4.0m wide X, 0.44m thick Y, 3.8m tall Z)
    add_beveled_box(bm, (4.0, 0.44, 3.8), center=(0, 0, 1.9), bevel=0.025, segments=2, mat_idx=0)
    # Heavy steel kickplate baseboard along both faces
    add_beveled_box(bm, (4.02, 0.48, 0.34), center=(0, 0, 0.17), bevel=0.015, mat_idx=1)
    # Top concrete cornice beam
    add_beveled_box(bm, (4.02, 0.54, 0.32), center=(0, 0, 3.64), bevel=0.020, mat_idx=1)
    # Recessed structural steel vertical ribs (left, center, right)
    for x in (-1.85, 0.0, 1.85):
        add_beveled_box(bm, (0.22, 0.50, 3.45), center=(x, 0, 1.85), bevel=0.015, mat_idx=2)
    # Horizontal conduit pipes along upper section on both sides
    for y_s in (-1, 1):
        for z_p in (2.85, 3.02):
            add_cylinder(bm, 0.032, 0.032, 3.96, segments=12, center=(0, y_s * 0.255, z_p), rot=(0, math.pi * 0.5, 0), bevel=0.002, mat_idx=2)
        # Subtle recessed tactical floor-level guide strip
        add_beveled_box(bm, (3.4, 0.02, 0.032), center=(0, y_s * 0.242, 0.42), bevel=0.003, mat_idx=4)

    finalize_bmesh_object("WallMesh", bm, mats, parent=root, uv_scale=0.35)
    export_glb(os.path.join(OUT_DIR, "env_wall_segment.glb"))


def build_pillar() -> None:
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["concrete_wall"],   # 0 concrete
        pal["armor_dark"],      # 1 steel
        pal["hazard_steel"],    # 2 hazard
        pal["gunmetal"],        # 3 metal
        pal["emissive_amber"],  # 4 amber sconce
    ]
    root = create_empty("Env_Pillar")
    bm = bmesh.new()

    # Core structural column (0.82m x 0.82m x 3.85m)
    add_beveled_box(bm, (0.82, 0.82, 3.85), center=(0, 0, 1.925), bevel=0.045, segments=3, mat_idx=0)
    # Heavy bolted steel plinth base & top capital
    add_beveled_box(bm, (0.94, 0.94, 0.42), center=(0, 0, 0.21), bevel=0.025, mat_idx=1)
    add_beveled_box(bm, (0.96, 0.96, 0.36), center=(0, 0, 3.67), bevel=0.025, mat_idx=1)
    # Hazard band collar at chest height
    add_beveled_box(bm, (0.86, 0.86, 0.24), center=(0, 0, 1.15), bevel=0.012, mat_idx=2)
    # Steel corner armor guards
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_beveled_box(bm, (0.14, 0.14, 2.9), center=(sx * 0.37, sy * 0.37, 1.90), bevel=0.012, mat_idx=3)
    # Tactical wall light bar on pillar face
    for sy in (-1, 1):
        add_beveled_box(bm, (0.34, 0.06, 0.08), center=(0, sy * 0.43, 2.55), bevel=0.008, mat_idx=1)
        add_beveled_box(bm, (0.26, 0.03, 0.04), center=(0, sy * 0.455, 2.55), bevel=0.003, mat_idx=4)

    finalize_bmesh_object("PillarMesh", bm, mats, parent=root, uv_scale=0.5)
    export_glb(os.path.join(OUT_DIR, "env_pillar.glb"))


def build_blast_door() -> None:
    """Articulated Twin-Leaf Armored Blast Door (DoorFrame + DoorLeaf_L + DoorLeaf_R)."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["armor_dark"],       # 0 frame steel
        pal["hazard_steel"],     # 1 blast leaf
        pal["gunmetal"],         # 2 pistons / trim
        pal["emissive_crimson"], # 3 locked LED
        pal["emissive_cyan"],    # 4 keypad screen
    ]
    root = create_empty("Env_BlastDoor")

    # Heavy Armored Bulkhead Frame (opening 2.4m wide x 2.9m high)
    bm_f = bmesh.new()
    for s in (-1, 1):
        add_beveled_box(bm_f, (0.38, 0.56, 3.6), center=(s * 1.38, 0, 1.8), bevel=0.022, mat_idx=0)
        # Electronic security keypad on right jamb (both sides)
        for ys in (-1, 1):
            add_beveled_box(bm_f, (0.16, 0.08, 0.28), center=(1.38, ys * 0.30, 1.35), bevel=0.010, mat_idx=2)
            add_beveled_box(bm_f, (0.10, 0.02, 0.14), center=(1.38, ys * 0.342, 1.38), bevel=0.003, mat_idx=4)
    # Header bulkhead beam + overhead hydraulic cylinders + status light
    add_beveled_box(bm_f, (3.15, 0.60, 0.72), center=(0, 0, 3.24), bevel=0.025, mat_idx=0)
    for ys in (-1, 1):
        add_beveled_box(bm_f, (0.75, 0.05, 0.08), center=(0, ys * 0.31, 3.05), bevel=0.008, mat_idx=3)
    finalize_bmesh_object("DoorFrame", bm_f, mats, parent=root, uv_scale=0.6)

    # Left & Right Sliding Armored Leaves
    for side, name in ((-1, "DoorLeaf_L"), (1, "DoorLeaf_R")):
        bm_d = bmesh.new()
        add_beveled_box(bm_d, (1.20, 0.24, 2.88), center=(0, 0, 1.44), bevel=0.020, segments=2, mat_idx=1)
        # Reinforced interlocking horizontal steel ribs
        for rz in (0.65, 1.45, 2.25):
            add_beveled_box(bm_d, (1.14, 0.30, 0.14), center=(0, 0, rz), bevel=0.012, mat_idx=2)
        # Heavy locking bolts along center seam
        for bz in (0.95, 1.90):
            add_cylinder(bm_d, 0.045, 0.045, 0.22, segments=12, center=(-side * 0.56, 0, bz), rot=(0, math.pi * 0.5, 0), bevel=0.004, mat_idx=2)
        finalize_bmesh_object(name, bm_d, mats, parent=root, location=(side * 0.60, 0, 0), uv_scale=0.55)

    export_glb(os.path.join(OUT_DIR, "env_blast_door.glb"))


def build_ballistic_glass() -> None:
    """Steel-framed CQB interior ballistic glass wall (visibility + shatterable)."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["armor_dark"],       # 0 frame
        pal["concrete_wall"],    # 1 knee wall
        pal["ballistic_glass"],  # 2 glass pane
        pal["gunmetal"],         # 3 clamps
    ]
    root = create_empty("Env_BallisticGlass")

    bm_frame = bmesh.new()
    # Low armored concrete/steel knee wall (0.95m tall)
    add_beveled_box(bm_frame, (3.6, 0.32, 0.92), center=(0, 0, 0.46), bevel=0.018, mat_idx=1)
    add_beveled_box(bm_frame, (3.64, 0.36, 0.08), center=(0, 0, 0.94), bevel=0.010, mat_idx=0)
    # Top steel transom + 4 vertical mullions
    add_beveled_box(bm_frame, (3.64, 0.30, 0.24), center=(0, 0, 3.12), bevel=0.014, mat_idx=0)
    for mx in (-1.75, -0.58, 0.58, 1.75):
        add_beveled_box(bm_frame, (0.12, 0.22, 2.24), center=(mx, 0, 2.02), bevel=0.010, mat_idx=0)
    finalize_bmesh_object("GlassFrame", bm_frame, mats, parent=root, uv_scale=0.6)

    bm_pane = bmesh.new()
    add_beveled_box(bm_pane, (3.44, 0.04, 2.04), center=(0, 0, 2.00), bevel=0.004, mat_idx=2)
    finalize_bmesh_object("GlassPane", bm_pane, mats, parent=root, uv_scale=1.0)

    export_glb(os.path.join(OUT_DIR, "env_ballistic_glass.glb"))


def build_cover_crate() -> None:
    """Military hard-case tactical waist-high cover crate (1.45m x 1.05m x 1.15m)."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["kevlar_olive"],     # 0 tactical olive polymer body
        pal["armor_dark"],       # 1 reinforced corner frames
        pal["gunmetal"],         # 2 steel latches & handles
        pal["hazard_steel"],     # 3 stencil accent
        pal["emissive_amber"],   # 4 cargo status beacon
    ]
    root = create_empty("Env_CoverCrate")
    bm = bmesh.new()

    # Main armored case body
    add_beveled_box(bm, (1.42, 0.98, 0.92), center=(0, 0, 0.52), bevel=0.032, segments=3, mat_idx=0)
    # Ribbed heavy lid
    add_beveled_box(bm, (1.48, 1.04, 0.18), center=(0, 0, 1.06), bevel=0.025, segments=2, mat_idx=1)
    for rx in (-0.48, -0.16, 0.16, 0.48):
        add_beveled_box(bm, (0.12, 0.96, 0.05), center=(rx, 0, 1.15), bevel=0.008, mat_idx=0)
    # Skid feet underneath
    for sx in (-0.52, 0.52):
        add_beveled_box(bm, (0.24, 0.98, 0.10), center=(sx, 0, 0.05), bevel=0.012, mat_idx=1)
    # Heavy steel corner bumpers
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_beveled_box(bm, (0.16, 0.16, 0.98), center=(sx * 0.68, sy * 0.46, 0.56), bevel=0.016, mat_idx=1)
    # Front/back steel compression latches
    for sy in (-1, 1):
        for lx in (-0.36, 0.36):
            add_beveled_box(bm, (0.09, 0.06, 0.20), center=(lx, sy * 0.51, 0.92), bevel=0.008, mat_idx=2)
        add_beveled_box(bm, (0.52, 0.02, 0.18), center=(0, sy * 0.50, 0.52), bevel=0.004, mat_idx=3)
    # Side glowing asset tracker beacon
    add_beveled_box(bm, (0.04, 0.14, 0.06), center=(0.73, 0, 0.86), bevel=0.005, mat_idx=4)

    finalize_bmesh_object("CrateMesh", bm, mats, parent=root, uv_scale=1.1)
    export_glb(os.path.join(OUT_DIR, "env_cover_crate.glb"))


def build_server_rack() -> None:
    """Cyber-ops high-cover industrial server rack with emissive LED matrix & cooling fans."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["armor_dark"],       # 0 cabinet chassis
        pal["server_panel"],     # 1 front LED server blade panel
        pal["gunmetal"],         # 2 steel rails / fans
        pal["emissive_cyan"],    # 3 top status bar
    ]
    root = create_empty("Env_ServerRack")
    bm = bmesh.new()

    # Main heavy steel cabinet shell (1.06m x 0.98m x 2.38m)
    add_beveled_box(bm, (1.06, 0.98, 2.38), center=(0, 0, 1.19), bevel=0.025, segments=2, mat_idx=0)
    # Front & Back recessed server blade matrix face (with glowing LEDs!)
    for ys in (-1, 1):
        add_beveled_box(bm, (0.90, 0.04, 2.12), center=(0, ys * 0.49, 1.18), bevel=0.008, mat_idx=1)
    # Top exhaust fan cowls
    for fx in (-0.25, 0.25):
        add_cylinder(bm, 0.18, 0.19, 0.09, segments=16, center=(fx, 0, 2.42), bevel=0.008, mat_idx=2)
    # Corner frame protective rails + top cyan rack status strip
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_beveled_box(bm, (0.08, 0.08, 2.40), center=(sx * 0.51, sy * 0.47, 1.20), bevel=0.008, mat_idx=2)
    add_beveled_box(bm, (0.82, 0.04, 0.04), center=(0, 0.50, 2.30), bevel=0.004, mat_idx=3)

    finalize_bmesh_object("ServerRackMesh", bm, mats, parent=root, uv_scale=0.55)
    export_glb(os.path.join(OUT_DIR, "env_server_rack.glb"))


def build_jersey_barrier() -> None:
    """Sloped concrete tactical Jersey barricade (2.4m wide x 1.12m high)."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["concrete_wall"],   # 0 concrete
        pal["hazard_steel"],    # 1 hazard band
        pal["gunmetal"],        # 2 steel rebar rings
    ]
    root = create_empty("Env_JerseyBarrier")
    bm = bmesh.new()

    # Lower flared base + tapered upper concrete barrier wall
    add_beveled_box(bm, (2.40, 0.74, 0.34), center=(0, 0, 0.17), bevel=0.028, mat_idx=0, taper_top=(0.98, 0.68))
    add_beveled_box(bm, (2.36, 0.46, 0.78), center=(0, 0, 0.71), bevel=0.028, mat_idx=0, taper_top=(0.98, 0.54))
    # Hazard caution strip along upper face
    add_beveled_box(bm, (2.26, 0.34, 0.16), center=(0, 0, 0.88), bevel=0.008, mat_idx=1)
    # Steel lifting eye bars on top
    for lx in (-0.75, 0.75):
        add_beveled_box(bm, (0.16, 0.06, 0.08), center=(lx, 0, 1.12), bevel=0.008, mat_idx=2)

    finalize_bmesh_object("BarrierMesh", bm, mats, parent=root, uv_scale=0.65)
    export_glb(os.path.join(OUT_DIR, "env_jersey_barrier.glb"))


def build_data_core() -> None:
    """Mission Objective: Armored Quantum Data Core Console with floating rotating CoreCrystal."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["armor_dark"],       # 0 chassis
        pal["gunmetal"],         # 1 trim
        pal["hazard_steel"],     # 2 base trim
        pal["ballistic_glass"],  # 3 containment tube
        pal["emissive_cyan"],    # 4 quantum core / screen
        pal["emissive_amber"],   # 5 warning lights
    ]
    root = create_empty("Env_DataCore")

    # Armored Octagonal Pedestal + Protective Arch Cages + Angled Hack Terminal
    bm_base = bmesh.new()
    add_cylinder(bm_base, 0.92, 0.82, 0.24, segments=8, center=(0, 0, 0.12), bevel=0.020, mat_idx=2)
    add_cylinder(bm_base, 0.64, 0.56, 0.88, segments=8, center=(0, 0, 0.66), bevel=0.022, mat_idx=0)
    # Containment ring collar + top cap
    add_cylinder(bm_base, 0.60, 0.60, 0.12, segments=16, center=(0, 0, 1.12), bevel=0.010, mat_idx=1)
    add_cylinder(bm_base, 0.52, 0.42, 0.18, segments=8, center=(0, 0, 2.28), bevel=0.016, mat_idx=0)
    # 4 armored containment struts
    for i in range(4):
        ang = i * math.pi * 0.5 + math.pi * 0.25
        sx = math.cos(ang) * 0.48
        sy = math.sin(ang) * 0.48
        add_beveled_box(bm_base, (0.09, 0.09, 1.18), center=(sx, sy, 1.70), rot=(0, 0, ang), bevel=0.010, mat_idx=1)
    # Translucent glass containment cylinder
    add_cylinder(bm_base, 0.38, 0.38, 1.06, segments=20, center=(0, 0, 1.69), bevel=0.006, mat_idx=3)
    # Front angled hacking console desk + glowing screen
    add_beveled_box(bm_base, (0.68, 0.42, 0.16), center=(0, 0.72, 0.98), rot=(0.45, 0, 0), bevel=0.016, mat_idx=0)
    add_beveled_box(bm_base, (0.54, 0.28, 0.03), center=(0, 0.76, 1.06), rot=(0.45, 0, 0), bevel=0.004, mat_idx=4)
    # Base ring lights
    for i in range(4):
        ang = i * math.pi * 0.5
        add_beveled_box(bm_base, (0.28, 0.05, 0.05), center=(math.cos(ang) * 0.60, math.sin(ang) * 0.60, 0.34), rot=(0, 0, ang + math.pi * 0.5), bevel=0.004, mat_idx=5)
    finalize_bmesh_object("CorePedestal", bm_base, mats, parent=root, uv_scale=0.8)

    # Floating Quantum Data Prism (animated rotation in Godot!)
    bm_c = bmesh.new()
    add_beveled_box(bm_c, (0.26, 0.26, 0.46), center=(0, 0, 0), rot=(0.35, 0.35, 0.45), bevel=0.025, mat_idx=4)
    add_cylinder(bm_c, 0.24, 0.24, 0.04, segments=16, center=(0, 0, 0), rot=(0.6, 0.2, 0), bevel=0.004, mat_idx=1)
    finalize_bmesh_object("CoreCrystal", bm_c, mats, parent=root, location=(0, 0, 1.69), uv_scale=1.5)

    export_glb(os.path.join(OUT_DIR, "env_data_core.glb"))


def build_ceiling_light() -> None:
    """Industrial overhead black-site light fixture."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["armor_dark"],       # 0 housing
        pal["emissive_white"],   # 1 emissive lamp tube
        pal["gunmetal"],         # 2 cage
    ]
    root = create_empty("Env_CeilingLight")
    bm = bmesh.new()
    add_beveled_box(bm, (1.80, 0.42, 0.14), center=(0, 0, 0), bevel=0.015, mat_idx=0)
    add_beveled_box(bm, (1.58, 0.26, 0.05), center=(0, 0, -0.075), bevel=0.006, mat_idx=1)
    for rx in (-0.6, -0.2, 0.2, 0.6):
        add_beveled_box(bm, (0.04, 0.34, 0.04), center=(rx, 0, -0.10), bevel=0.004, mat_idx=2)
    finalize_bmesh_object("LightFixture", bm, mats, parent=root, uv_scale=1.0)
    export_glb(os.path.join(OUT_DIR, "env_ceiling_light.glb"))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    build_wall_segment()
    build_pillar()
    build_blast_door()
    build_ballistic_glass()
    build_cover_crate()
    build_server_rack()
    build_jersey_barrier()
    build_data_core()
    build_ceiling_light()
    print("[ENVIRONMENT] All 9 high-detail CQB architectural & cover GLBs exported!")


if __name__ == "__main__":
    main()
