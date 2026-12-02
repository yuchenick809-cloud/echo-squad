"""
Echo Squad - High-Detail Enemy Archetypes 3D Modeler (Blender 5.x Python)
Builds 3 unmistakable hostile archetypes with menacing crimson-obsidian silhouettes:
  1. enemy_rifleman.glb  - PMC Black-Ops Assault Trooper (carbine + red laser)
  2. enemy_heavy.glb     - Juggernaut Heavy Suppression Gunner (armored blast collar + LMG + ammo pack)
  3. enemy_turret.glb    - Automated Dual-Barrel Sentry Turret (articulated Yaw/Pitch rig)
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
    add_capsule,
    finalize_bmesh_object,
    create_empty,
    export_glb,
)


OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "enemies"))


def _build_pmc_humanoid(is_heavy: bool, out_filename: str) -> None:
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["kevlar_charcoal"],  # 0 fabric
        pal["armor_dark"],       # 1 armor
        pal["armor_crimson"],    # 2 crimson_armor
        pal["kevlar_crimson"],   # 3 crimson_fabric
        pal["gunmetal"],         # 4 metal
        pal["gun_polymer"],      # 5 gun_polymer
        pal["rubber"],           # 6 rubber
        pal["visor_glass"],      # 7 visor
        pal["emissive_crimson"], # 8 emissive
        pal["hazard_steel"],     # 9 hazard
    ]
    sc = 1.16 if is_heavy else 1.0
    bulk = 1.32 if is_heavy else 1.0

    root = create_empty("Enemy_Heavy" if is_heavy else "Enemy_Rifleman")

    # Articulated Legs
    for side in (-1, 1):
        bm = bmesh.new()
        s = float(side)
        add_capsule(bm, 0.088 * bulk, 0.34 * sc, center=(0, 0, -0.20 * sc), segs=14, mat_idx=0)
        add_beveled_box(bm, (0.12 * bulk, 0.062 * bulk, 0.15 * sc), center=(0, 0.072 * bulk, -0.44 * sc), bevel=0.016, mat_idx=2 if is_heavy else 1)
        add_capsule(bm, 0.074 * bulk, 0.30 * sc, center=(0, -0.01, -0.64 * sc), segs=14, mat_idx=0)
        add_beveled_box(bm, (0.105 * bulk, 0.055 * bulk, 0.22 * sc), center=(0, 0.062 * bulk, -0.63 * sc), bevel=0.012, mat_idx=1)
        add_beveled_box(bm, (0.125 * bulk, 0.275 * sc, 0.105 * sc), center=(0, 0.058 * sc, -0.865 * sc), bevel=0.022, mat_idx=6)
        finalize_bmesh_object("Leg_R" if side > 0 else "Leg_L", bm, mats, parent=root, location=(s * 0.125 * bulk, 0, 0.92 * sc), uv_scale=2.2)

    # Pelvis & Belt
    bm_p = bmesh.new()
    add_beveled_box(bm_p, (0.35 * bulk, 0.24 * bulk, 0.19 * sc), center=(0, 0, 0), bevel=0.04, mat_idx=0)
    add_beveled_box(bm_p, (0.38 * bulk, 0.27 * bulk, 0.08), center=(0, 0, 0.055 * sc), bevel=0.014, mat_idx=6)
    add_beveled_box(bm_p, (0.19 * bulk, 0.05, 0.16 * sc), center=(0, 0.13 * bulk, -0.05 * sc), bevel=0.012, mat_idx=2)
    finalize_bmesh_object("Pelvis", bm_p, mats, parent=root, location=(0, 0, 0.94 * sc), uv_scale=2.5)

    # Torso & Heavy Armor
    bm_t = bmesh.new()
    add_beveled_box(bm_t, (0.38 * bulk, 0.24 * bulk, 0.47 * sc), center=(0, 0, 0.27 * sc), bevel=0.055, mat_idx=0, taper_top=(1.15, 1.08))
    # Front/Rear Armor Plates
    add_beveled_box(bm_t, (0.32 * bulk, 0.08 * bulk, 0.36 * sc), center=(0, 0.125 * bulk, 0.31 * sc), bevel=0.020, segments=3, mat_idx=2 if is_heavy else 1)
    add_beveled_box(bm_t, (0.31 * bulk, 0.075 * bulk, 0.35 * sc), center=(0, -0.125 * bulk, 0.31 * sc), bevel=0.018, segments=2, mat_idx=1)
    if is_heavy:
        # Massive Juggernaut Blast Collar + Huge Rear Ammo Drum Pack + Crimson Weakpoint Core on Back!
        add_cylinder(bm_t, 0.185, 0.165, 0.155, segments=18, center=(0, 0.01, 0.54 * sc), bevel=0.012, mat_idx=2)
        for s in (-1, 1):
            add_beveled_box(bm_t, (0.145, 0.25, 0.13), center=(s * 0.285, 0.0, 0.46 * sc), rot=(0, s * 0.45, 0), bevel=0.022, mat_idx=2)
        # Rear armored ammo pack with glowing crimson power/coolant weakpoint (teaches flank shooting!)
        add_beveled_box(bm_t, (0.34, 0.20, 0.40), center=(0, -0.25, 0.33 * sc), bevel=0.024, mat_idx=9)
        add_cylinder(bm_t, 0.068, 0.068, 0.26, segments=14, center=(0, -0.355, 0.34 * sc), bevel=0.008, mat_idx=8)
    else:
        # PMC tactical chest mag pouches + crimson shoulder stripe + small rear pack
        for m in (-1, 0, 1):
            add_beveled_box(bm_t, (0.070, 0.052, 0.13), center=(m * 0.082, 0.165, 0.22), bevel=0.008, mat_idx=3)
        add_beveled_box(bm_t, (0.24, 0.11, 0.30), center=(0, -0.185, 0.30), bevel=0.018, mat_idx=1)
        add_beveled_box(bm_t, (0.11, 0.018, 0.024), center=(0, -0.245, 0.38), bevel=0.003, mat_idx=8)

    torso = finalize_bmesh_object("Torso", bm_t, mats, parent=root, location=(0, 0, 0.96 * sc), uv_scale=2.4)

    # Head & Menacing Crimson Visor Helmet
    bm_h = bmesh.new()
    add_cylinder(bm_h, 0.06 * bulk, 0.058 * bulk, 0.09 * sc, segments=12, center=(0, 0, 0.04 * sc), mat_idx=6)
    if is_heavy:
        # Juggernaut EOD Altyn/Bomb-suit dome helmet with slit glowing visor
        add_sphere(bm_h, 0.155, scale=(1.04, 1.12, 1.05), center=(0, 0, 0.195), u_segs=22, v_segs=14, mat_idx=1)
        add_beveled_box(bm_h, (0.21, 0.12, 0.14), center=(0, 0.095, 0.165), bevel=0.025, mat_idx=2)
        add_beveled_box(bm_h, (0.145, 0.025, 0.026), center=(0, 0.158, 0.185), bevel=0.004, mat_idx=8)
    else:
        # Menacing angular black-ops helmet with glowing red twin optic strip
        add_sphere(bm_h, 0.124, scale=(1.02, 1.12, 0.98), center=(0, -0.005, 0.192), u_segs=20, v_segs=14, mat_idx=1)
        add_beveled_box(bm_h, (0.165, 0.105, 0.115), center=(0, 0.070, 0.148), bevel=0.024, mat_idx=7)
        add_beveled_box(bm_h, (0.135, 0.020, 0.020), center=(0, 0.125, 0.168), bevel=0.003, mat_idx=8)
        for s in (-1, 1):
            add_beveled_box(bm_h, (0.036, 0.068, 0.080), center=(s * 0.124, -0.005, 0.13), bevel=0.012, mat_idx=6)
    finalize_bmesh_object("Head", bm_h, mats, parent=torso, location=(0, 0, 0.52 * sc), uv_scale=3.0)

    # Arms + Weapon
    bm_r = bmesh.new()
    add_sphere(bm_r, 0.075 * bulk, center=(0, 0, 0), u_segs=12, v_segs=8, mat_idx=2)
    add_capsule(bm_r, 0.060 * bulk, 0.25 * sc, center=(0.02, 0.07, -0.14 * sc), rot=(0.45, 0.08, 0), segs=12, mat_idx=0)
    add_capsule(bm_r, 0.052 * bulk, 0.24 * sc, center=(-0.03, 0.26, -0.22 * sc), rot=(1.38, -0.22, 0), segs=12, mat_idx=1)
    arm_r = finalize_bmesh_object("Arm_R", bm_r, mats, parent=torso, location=(0.255 * bulk, 0.01, 0.43 * sc), uv_scale=3.0)

    bm_l = bmesh.new()
    add_sphere(bm_l, 0.075 * bulk, center=(0, 0, 0), u_segs=12, v_segs=8, mat_idx=2)
    add_capsule(bm_l, 0.060 * bulk, 0.25 * sc, center=(0.01, 0.09, -0.13 * sc), rot=(0.65, -0.18, 0), segs=12, mat_idx=0)
    add_capsule(bm_l, 0.052 * bulk, 0.26 * sc, center=(0.14, 0.34, -0.21 * sc), rot=(1.42, 0.58, 0), segs=12, mat_idx=1)
    finalize_bmesh_object("Arm_L", bm_l, mats, parent=torso, location=(-0.255 * bulk, 0.01, 0.43 * sc), uv_scale=3.0)

    bm_w = bmesh.new()
    if is_heavy:
        # Heavy Suppression LMG / Twin-Drum Minigun Cannon
        add_beveled_box(bm_w, (0.105, 0.46, 0.145), center=(0, 0.14, 0.02), bevel=0.012, mat_idx=4)
        # Dual drum magazines underneath
        for s in (-1, 1):
            add_cylinder(bm_w, 0.075, 0.075, 0.095, segments=16, center=(s * 0.075, 0.16, -0.075), rot=(math.pi * 0.5, 0, 0), bevel=0.008, mat_idx=5)
        # Heavy vented barrel shroud + 3 rotary barrels
        add_cylinder(bm_w, 0.048, 0.045, 0.28, segments=16, center=(0, 0.48, 0.035), rot=(math.pi * 0.5, 0, 0), bevel=0.006, mat_idx=1)
        for ang in (0.0, 2.094, 4.188):
            bx = math.cos(ang) * 0.022
            bz = math.sin(ang) * 0.022 + 0.035
            add_cylinder(bm_w, 0.012, 0.012, 0.48, segments=10, center=(bx, 0.62, bz), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=4)
        # Muzzle clamp + red laser sight
        add_cylinder(bm_w, 0.040, 0.040, 0.042, segments=16, center=(0, 0.80, 0.035), rot=(math.pi * 0.5, 0, 0), bevel=0.004, mat_idx=2)
        add_beveled_box(bm_w, (0.042, 0.095, 0.036), center=(0.068, 0.42, 0.055), bevel=0.005, mat_idx=8)
        muzzle_pos = (0.0, 0.89, 0.035)
    else:
        # Tactical PMC Assault Carbine (HK416 / M4)
        add_beveled_box(bm_w, (0.044, 0.22, 0.088), center=(0, -0.20, 0.02), bevel=0.008, mat_idx=5)
        add_beveled_box(bm_w, (0.050, 0.28, 0.082), center=(0, 0.03, 0.038), bevel=0.007, mat_idx=4)
        add_beveled_box(bm_w, (0.046, 0.26, 0.058), center=(0, 0.29, 0.042), bevel=0.007, mat_idx=1)
        add_cylinder(bm_w, 0.014, 0.014, 0.22, segments=12, center=(0, 0.50, 0.044), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=4)
        add_beveled_box(bm_w, (0.034, 0.062, 0.155), center=(0, 0.095, -0.072), rot=(-0.18, 0, 0), bevel=0.005, mat_idx=5)
        add_beveled_box(bm_w, (0.040, 0.082, 0.054), center=(0, 0.05, 0.105), bevel=0.005, mat_idx=5)
        add_beveled_box(bm_w, (0.034, 0.065, 0.028), center=(0.036, 0.35, 0.045), bevel=0.004, mat_idx=8)
        muzzle_pos = (0.0, 0.63, 0.044)

    w_obj = finalize_bmesh_object("Weapon", bm_w, mats, parent=arm_r, location=(-0.08 * bulk, 0.42, -0.19 * sc), uv_scale=4.0)
    create_empty("MuzzlePoint", location=muzzle_pos, parent=w_obj)
    export_glb(os.path.join(OUT_DIR, out_filename))


def build_turret(out_filename: str) -> None:
    """Automated Dual-Barrel Armored Security Turret with separate Base -> TurretYaw -> TurretPitch nodes."""
    reset_scene()
    pal = create_material_palette()
    mats = [
        pal["armor_dark"],       # 0 armor
        pal["gunmetal"],         # 1 metal
        pal["hazard_steel"],     # 2 hazard
        pal["gun_polymer"],      # 3 polymer
        pal["emissive_crimson"], # 4 emissive
        pal["visor_glass"],      # 5 lens
    ]

    root = create_empty("Enemy_Turret")

    # Heavy Anchored Tripod Pedestal Base
    bm_base = bmesh.new()
    add_cylinder(bm_base, 0.36, 0.28, 0.16, segments=12, center=(0, 0, 0.08), bevel=0.015, mat_idx=2)
    add_cylinder(bm_base, 0.22, 0.18, 0.68, segments=16, center=(0, 0, 0.48), bevel=0.012, mat_idx=0)
    # 3 heavy armored stabilizer legs
    for i in range(3):
        ang = i * (2.0 * math.pi / 3.0) + math.pi / 6.0
        lx = math.cos(ang) * 0.38
        ly = math.sin(ang) * 0.38
        add_beveled_box(bm_base, (0.14, 0.48, 0.11), center=(lx * 0.72, ly * 0.72, 0.22), rot=(0.48, 0, ang - math.pi * 0.5), bevel=0.014, mat_idx=1)
        add_beveled_box(bm_base, (0.20, 0.20, 0.07), center=(lx * 1.15, ly * 1.15, 0.035), rot=(0, 0, ang), bevel=0.010, mat_idx=2)
    # Motorized yaw turret bearing ring
    add_cylinder(bm_base, 0.24, 0.24, 0.10, segments=20, center=(0, 0, 0.85), bevel=0.008, mat_idx=1)
    finalize_bmesh_object("TurretBase", bm_base, mats, parent=root, location=(0, 0, 0), uv_scale=1.8)

    # Yaw Yoke Pivot
    bm_yaw = bmesh.new()
    add_cylinder(bm_yaw, 0.20, 0.22, 0.16, segments=18, center=(0, 0, 0.08), bevel=0.010, mat_idx=0)
    for s in (-1, 1):
        add_beveled_box(bm_yaw, (0.075, 0.22, 0.34), center=(s * 0.22, -0.02, 0.26), bevel=0.012, mat_idx=0)
    yaw_obj = finalize_bmesh_object("TurretYaw", bm_yaw, mats, parent=root, location=(0, 0, 0.90), uv_scale=2.0)

    # Pitch Gun Pod + Twin Autocannons + Glowing Crimson Sensor Eye
    bm_pitch = bmesh.new()
    add_beveled_box(bm_pitch, (0.34, 0.52, 0.26), center=(0, 0.05, 0.0), bevel=0.024, segments=3, mat_idx=0)
    # Side armored ammo drum pods
    for s in (-1, 1):
        add_beveled_box(bm_pitch, (0.11, 0.32, 0.20), center=(s * 0.23, -0.02, -0.02), bevel=0.014, mat_idx=2)
    # Twin Autocannon Barrels with perforated cooling jackets
    for s in (-1, 1):
        add_cylinder(bm_pitch, 0.036, 0.034, 0.32, segments=14, center=(s * 0.095, 0.44, -0.02), rot=(math.pi * 0.5, 0, 0), bevel=0.005, mat_idx=3)
        add_cylinder(bm_pitch, 0.020, 0.020, 0.54, segments=14, center=(s * 0.095, 0.62, -0.02), rot=(math.pi * 0.5, 0, 0), bevel=0.003, mat_idx=1)
        add_cylinder(bm_pitch, 0.028, 0.028, 0.06, segments=14, center=(s * 0.095, 0.87, -0.02), rot=(math.pi * 0.5, 0, 0), bevel=0.003, mat_idx=3)
    # Top armored optical sensor turret + glowing crimson eye
    add_beveled_box(bm_pitch, (0.16, 0.22, 0.13), center=(0, 0.14, 0.17), bevel=0.018, mat_idx=3)
    add_cylinder(bm_pitch, 0.048, 0.048, 0.04, segments=18, center=(0, 0.25, 0.17), rot=(math.pi * 0.5, 0, 0), bevel=0.004, mat_idx=5)
    add_cylinder(bm_pitch, 0.032, 0.032, 0.044, segments=18, center=(0, 0.255, 0.17), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=4)
    # Rear cooling heat-sink vent (visual cue for hacking/flanking)
    add_beveled_box(bm_pitch, (0.24, 0.04, 0.14), center=(0, -0.22, 0.02), bevel=0.006, mat_idx=4)

    pitch_obj = finalize_bmesh_object("TurretPitch", bm_pitch, mats, parent=yaw_obj, location=(0, 0, 0.34), uv_scale=2.0)
    create_empty("MuzzlePoint", location=(0.0, 0.92, -0.02), parent=pitch_obj)

    export_glb(os.path.join(OUT_DIR, out_filename))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    _build_pmc_humanoid(False, "enemy_rifleman.glb")
    _build_pmc_humanoid(True, "enemy_heavy.glb")
    build_turret("enemy_turret.glb")
    print("[ENEMIES] All 3 high-detail enemy models exported successfully!")


if __name__ == "__main__":
    main()
