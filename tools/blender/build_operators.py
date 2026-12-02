"""
Echo Squad - AAA v2 Sculpted Third-Person Tactical Operator Modeler (Blender 5.x)
Upgraded anatomical proportions & micro-detail inspired by Call of Duty: Modern Warfare
and Black Myth: Wukong third-person hero silhouettes:
  - Organic sculpted tapered limbs (bloused combat trousers, sculpted thighs/calves, no toy ball joints)
  - Broad muscular V-tapered torso + draped tactical shemagh / armored neck gorget (zero skinny neck!)
  - Multi-layer Crye JPC 2.0 plate carrier with SAPI plates, MOLLE strips, angled mag pouches, PRC-152 radio
  - Heroic third-person back silhouettes: breacher pack + breach charges (Vanguard),
    layered asymmetric tactical recon mantle/cloak + rangefinder (Spectre),
    cyber-ops EW telemetry pack + dual folding antennas (Phantom)
  - Properly front-facing curved Ballistic Riot Shield (Vanguard) + detailed modular weapons
"""

import os
import sys
import math
import bmesh
import bpy
from mathutils import Vector, Matrix, Euler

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


OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "operators"))


def add_sculpted_tube(
    bm: bmesh.types.BMesh,
    rings: list,
    segs: int = 16,
    mat_idx: int = 0,
    cap_start: bool = True,
    cap_end: bool = True,
) -> None:
    """
    Build an organic anatomical lofted mesh through a list of cross-section rings:
    Each ring is (center_xyz, rx, ry, rot_x_rad).
    Eliminates robotic sphere joints and creates authentic muscular / bloused fabric silhouettes!
    """
    ring_verts = []
    for (cx, cy, cz), rx, ry, rot_x in rings:
        verts = []
        rot_m = Euler((rot_x, 0.0, 0.0), "XYZ").to_matrix()
        c = Vector((cx, cy, cz))
        for i in range(segs):
            ang = (2.0 * math.pi * i) / segs
            local = Vector((math.cos(ang) * rx, math.sin(ang) * ry, 0.0))
            v = bm.verts.new(c + rot_m @ local)
            verts.append(v)
        ring_verts.append(verts)

    new_faces = []
    for r_i in range(len(ring_verts) - 1):
        a = ring_verts[r_i]
        b = ring_verts[r_i + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            f = bm.faces.new((a[i], a[ni], b[ni], b[i]))
            new_faces.append(f)

    if cap_start and len(ring_verts) > 0:
        f = bm.faces.new(list(reversed(ring_verts[0])))
        new_faces.append(f)
    if cap_end and len(ring_verts) > 0:
        f = bm.faces.new(ring_verts[-1])
        new_faces.append(f)

    for f in new_faces:
        f.material_index = mat_idx
        f.smooth = True


def _build_leg(side: int, mats: list, idx: dict, parent) -> bpy.types.Object:
    """Organic bloused tactical combat trousers + articulated Crye G3 knee pad + rugged combat boot."""
    bm = bmesh.new()
    s = float(side)

    # Organic lofted leg from hip (0,0,0) down to ankle (Z=-0.79) with slight athletic knee bend!
    leg_rings = [
        ((0.0, 0.00, 0.02), 0.102, 0.108, 0.0),    # Hip root
        ((s * 0.005, 0.005, -0.10), 0.104, 0.112, 0.0),  # Upper muscular thigh
        ((s * 0.008, 0.012, -0.24), 0.094, 0.100, 0.0),  # Mid thigh
        ((s * 0.008, 0.020, -0.37), 0.080, 0.084, 0.0),  # Above knee
        ((s * 0.008, 0.024, -0.44), 0.075, 0.078, 0.0),  # Knee
        ((s * 0.008, 0.010, -0.54), 0.078, 0.085, 0.0),  # Calf muscle bulge
        ((s * 0.008, -0.004, -0.68), 0.074, 0.078, 0.0), # Bloused trouser cuff
        ((s * 0.008, -0.006, -0.78), 0.062, 0.066, 0.0), # Boot top tuck
    ]
    add_sculpted_tube(bm, leg_rings, segs=18, mat_idx=idx["fabric"])

    # Sculpted tactical thigh cargo pocket + flap
    add_beveled_box(bm, (0.044, 0.135, 0.175), center=(s * 0.092, 0.008, -0.21), rot=(0, -s * 0.05, 0), bevel=0.014, segments=2, mat_idx=idx["gear"])
    add_beveled_box(bm, (0.048, 0.138, 0.036), center=(s * 0.094, 0.008, -0.135), bevel=0.008, mat_idx=idx["accent"])

    # Right thigh Safariland drop-leg holster + twin rubber leg straps
    if side > 0:
        add_cylinder(bm, 0.104, 0.100, 0.026, segments=18, center=(0.006, 0.01, -0.16), bevel=0.003, mat_idx=idx["rubber"])
        add_cylinder(bm, 0.097, 0.094, 0.026, segments=18, center=(0.008, 0.012, -0.27), bevel=0.003, mat_idx=idx["rubber"])
        add_beveled_box(bm, (0.054, 0.098, 0.165), center=(0.114, 0.018, -0.21), rot=(0.08, 0, 0), bevel=0.012, mat_idx=idx["armor"])

    # Crye G3 integrated polymer knee pad + contour shell
    add_beveled_box(bm, (0.108, 0.048, 0.132), center=(s * 0.008, 0.082, -0.44), rot=(0.05, 0, 0), bevel=0.018, segments=3, mat_idx=idx["armor"])
    add_cylinder(bm, 0.082, 0.080, 0.022, segments=18, center=(s * 0.008, 0.018, -0.40), bevel=0.003, mat_idx=idx["rubber"])
    add_cylinder(bm, 0.080, 0.078, 0.022, segments=18, center=(s * 0.008, 0.015, -0.48), bevel=0.003, mat_idx=idx["rubber"])

    # Tactical shin guard plate (subtle bevel, matte gunmetal)
    add_beveled_box(bm, (0.082, 0.036, 0.185), center=(s * 0.008, 0.070, -0.63), rot=(-0.06, 0, 0), bevel=0.012, mat_idx=idx["armor"])

    # Salomon / Lowa-style Rugged Tactical Combat Boot (sculpted ankle, vamp, armored toe, Vibram lug sole)
    add_cylinder(bm, 0.068, 0.074, 0.145, segments=16, center=(s * 0.008, -0.006, -0.79), bevel=0.008, mat_idx=idx["rubber"])
    add_beveled_box(bm, (0.116, 0.268, 0.095), center=(s * 0.008, 0.058, -0.860), rot=(0, 0, -s * 0.08), bevel=0.024, segments=3, mat_idx=idx["rubber"], taper_top=(0.82, 0.85))
    add_beveled_box(bm, (0.106, 0.092, 0.060), center=(s * 0.014, 0.152, -0.876), rot=(0, 0, -s * 0.08), bevel=0.022, segments=2, mat_idx=idx["armor"])
    add_beveled_box(bm, (0.124, 0.285, 0.034), center=(s * 0.008, 0.058, -0.903), rot=(0, 0, -s * 0.08), bevel=0.008, mat_idx=idx["gun_polymer"])

    name = "Leg_R" if side > 0 else "Leg_L"
    return finalize_bmesh_object(name, bm, mats, parent=parent, location=(s * 0.122, 0.0, 0.92), uv_scale=2.4)


def _build_pelvis_and_belt(mats: list, idx: dict, parent) -> bpy.types.Object:
    """Anatomical tactical pelvis + battle belt + rear IFAK trauma kit + dump pouch + flashbangs."""
    bm = bmesh.new()
    # Organic tapered pelvis blending smoothly into hips and waist
    pelvis_rings = [
        ((0.0, 0.0, -0.10), 0.182, 0.120, 0.0),
        ((0.0, 0.0, 0.00), 0.190, 0.128, 0.0),
        ((0.0, 0.0, 0.11), 0.175, 0.120, 0.0),
    ]
    add_sculpted_tube(bm, pelvis_rings, segs=20, mat_idx=idx["fabric"])

    # Heavy Cobra Tactical War-Belt
    add_beveled_box(bm, (0.388, 0.275, 0.074), center=(0.0, 0.0, 0.055), bevel=0.018, segments=2, mat_idx=idx["rubber"])
    add_beveled_box(bm, (0.078, 0.030, 0.054), center=(0.0, 0.142, 0.055), bevel=0.006, mat_idx=idx["metal"])

    # Rear IFAK Trauma Kit (prominently visible in third-person follow camera!)
    add_beveled_box(bm, (0.155, 0.078, 0.112), center=(0.0, -0.156, 0.048), bevel=0.016, segments=2, mat_idx=idx["gear"])
    # Subtle red medical pull-tab bar
    add_beveled_box(bm, (0.068, 0.018, 0.022), center=(0.0, -0.196, 0.052), bevel=0.004, mat_idx=idx["accent"])

    # Rear-left rolled dump pouch + Rear-right flashbangs + side mag carriers
    add_beveled_box(bm, (0.105, 0.072, 0.138), center=(-0.132, -0.132, 0.012), rot=(0, 0, -0.35), bevel=0.016, mat_idx=idx["accent"])
    for k in range(2):
        add_beveled_box(bm, (0.040, 0.044, 0.102), center=(-0.202, 0.035 - k * 0.056, 0.055), bevel=0.007, mat_idx=idx["gear"])
    add_cylinder(bm, 0.025, 0.025, 0.118, segments=14, center=(0.148, -0.120, 0.045), rot=(0.12, -0.1, 0), bevel=0.004, mat_idx=idx["metal"])
    add_cylinder(bm, 0.027, 0.027, 0.018, segments=14, center=(0.148, -0.120, 0.082), rot=(0.12, -0.1, 0), bevel=0.002, mat_idx=idx["emissive"])

    # Ballistic groin protector flap
    add_beveled_box(bm, (0.155, 0.038, 0.135), center=(0.0, 0.132, -0.042), rot=(0.15, 0, 0), bevel=0.014, mat_idx=idx["armor"])

    return finalize_bmesh_object("Pelvis", bm, mats, parent=parent, location=(0.0, 0.0, 0.94), uv_scale=2.5)


def _build_torso(op_type: str, mats: list, idx: dict, parent) -> bpy.types.Object:
    """Broad V-tapered athletic upper torso, muscular trapezius + draped tactical shemagh, Crye JPC plate carrier & heroic back gear."""
    bm = bmesh.new()

    # Organic V-tapered athletic chest/waist/trapezius silhouette (no boxy rectangle!)
    torso_rings = [
        ((0.0, 0.0, 0.00), 0.172, 0.118, 0.0),   # Waist
        ((0.0, 0.0, 0.12), 0.185, 0.128, 0.0),   # Mid-abdomen
        ((0.0, 0.0, 0.28), 0.218, 0.146, 0.0),   # Broad athletic chest / lats
        ((0.0, 0.0, 0.43), 0.232, 0.142, 0.0),   # Wide shoulders
        ((0.0, 0.0, 0.50), 0.155, 0.118, 0.0),   # Muscular trapezius slope!
        ((0.0, 0.0, 0.56), 0.095, 0.095, 0.0),   # Seamless neck collar transition!
    ]
    add_sculpted_tube(bm, torso_rings, segs=22, mat_idx=idx["fabric"])

    # Draped Tactical Shemagh / Armored Gorget Scarf around collar (Call of Duty + Wukong heroic neck silhouette!)
    shemagh_rings = [
        ((0.0, 0.005, 0.46), 0.172, 0.142, 0.05),
        ((0.0, 0.008, 0.515), 0.132, 0.124, 0.04),
        ((0.0, 0.005, 0.565), 0.105, 0.104, 0.0),
    ]
    add_sculpted_tube(bm, shemagh_rings, segs=20, mat_idx=idx["accent"] if op_type != "vanguard" else idx["armor"])

    # Front & Back SAPI Ballistic Ceramic Armor Plates (tapered hexagonal tactical silhouette)
    pw = 0.315 if op_type == "vanguard" else 0.280
    add_beveled_box(bm, (pw, 0.072, 0.345), center=(0.0, 0.128, 0.305), rot=(-0.06, 0, 0), bevel=0.022, segments=3, mat_idx=idx["armor"], taper_top=(0.82, 1.0))
    add_beveled_box(bm, (pw, 0.072, 0.355), center=(0.0, -0.128, 0.305), rot=(0.06, 0, 0), bevel=0.022, segments=3, mat_idx=idx["armor"], taper_top=(0.82, 1.0))

    # Side Cummerbund + Padded Shoulder Harness Straps
    for s in (-1, 1):
        add_beveled_box(bm, (0.052, 0.25, 0.155), center=(s * 0.205, 0.0, 0.22), bevel=0.014, mat_idx=idx["gear"])
        add_beveled_box(bm, (0.076, 0.235, 0.048), center=(s * 0.135, 0.0, 0.478), rot=(0, s * 0.22, 0), bevel=0.012, mat_idx=idx["gear"])
        add_beveled_box(bm, (0.052, 0.042, 0.055), center=(s * 0.132, 0.118, 0.448), bevel=0.006, mat_idx=idx["rubber"])

    # 3D MOLLE Webbing + 3x Front Rifle Mag Pouches
    for row in range(3):
        add_beveled_box(bm, (pw - 0.04, 0.014, 0.020), center=(0.0, 0.166, 0.21 + row * 0.042), bevel=0.003, mat_idx=idx["rubber"])
    for m_i in (-1, 0, 1):
        add_beveled_box(bm, (0.072, 0.054, 0.142), center=(m_i * 0.082, 0.180, 0.215), bevel=0.012, mat_idx=idx["gear"])
        add_beveled_box(bm, (0.054, 0.032, 0.044), center=(m_i * 0.082, 0.182, 0.292), bevel=0.005, mat_idx=idx["gun_polymer"])

    # Subtle Realistic Chest ATAK Flip Case (sleek & tactical, not oversized!)
    add_beveled_box(bm, (0.118, 0.030, 0.068), center=(0.0, 0.168, 0.375), rot=(-0.10, 0, 0), bevel=0.008, mat_idx=idx["gun_polymer"])
    add_beveled_box(bm, (0.086, 0.008, 0.042), center=(0.0, 0.182, 0.375), rot=(-0.10, 0, 0), bevel=0.002, mat_idx=idx["visor"])
    add_beveled_box(bm, (0.054, 0.009, 0.010), center=(0.0, 0.184, 0.388), rot=(-0.10, 0, 0), bevel=0.001, mat_idx=idx["emissive"])

    # PRC-152 Tactical Radio + Flexible Long Whip Antenna + Shoulder PTT Mic
    add_beveled_box(bm, (0.060, 0.050, 0.160), center=(-0.212, -0.072, 0.335), bevel=0.008, mat_idx=idx["gun_polymer"])
    add_cylinder(bm, 0.0055, 0.0025, 0.48, segments=8, center=(-0.220, -0.090, 0.61), rot=(-0.18, -0.14, 0), bevel=0.0, mat_idx=idx["rubber"])

    # === HEROIC THIRD-PERSON BACK SILHOUETTE (Wukong / Modern Warfare Focal Point!) ===
    if op_type == "vanguard":
        # Armored Breacher Zip-On Pack + Twin Hydraulic Breach Charge Canisters + Cyan IFF Telemetry Bar
        add_beveled_box(bm, (0.295, 0.150, 0.375), center=(0.0, -0.215, 0.305), bevel=0.026, segments=3, mat_idx=idx["armor"], taper_top=(0.88, 0.86))
        for s in (-1, 1):
            add_cylinder(bm, 0.036, 0.036, 0.27, segments=14, center=(s * 0.108, -0.285, 0.295), bevel=0.006, mat_idx=idx["metal"])
            add_cylinder(bm, 0.040, 0.040, 0.024, segments=14, center=(s * 0.108, -0.285, 0.385), bevel=0.003, mat_idx=idx["emissive"])
        add_beveled_box(bm, (0.17, 0.024, 0.024), center=(0.0, -0.282, 0.452), bevel=0.006, mat_idx=idx["metal"])
        add_beveled_box(bm, (0.14, 0.016, 0.018), center=(0.0, -0.290, 0.392), bevel=0.003, mat_idx=idx["emissive"])
        # Heavy angled armored shoulder guards
        for s in (-1, 1):
            add_beveled_box(bm, (0.115, 0.215, 0.082), center=(s * 0.232, 0.0, 0.458), rot=(0, s * 0.46, 0), bevel=0.020, segments=2, mat_idx=idx["armor"])

    elif op_type == "spectre":
        # Low-Profile Recon Pack + Dramatic Layered Asymmetric Tactical Cloak / Shoulder Mantle (Wukong flow!)
        add_beveled_box(bm, (0.215, 0.110, 0.345), center=(0.0, -0.192, 0.31), bevel=0.022, segments=2, mat_idx=idx["gear"], taper_top=(0.84, 0.82))
        # Multi-layered overlapping draped tactical sniper cloak strips
        add_beveled_box(bm, (0.48, 0.032, 0.38), center=(-0.03, -0.252, 0.295), rot=(0.16, 0.06, 0.05), bevel=0.014, segments=2, mat_idx=idx["accent"], taper_top=(0.74, 1.0))
        add_beveled_box(bm, (0.38, 0.028, 0.42), center=(0.06, -0.268, 0.175), rot=(0.20, -0.07, -0.06), bevel=0.012, segments=2, mat_idx=idx["fabric"], taper_top=(0.82, 1.0))
        add_beveled_box(bm, (0.24, 0.026, 0.36), center=(-0.13, -0.264, 0.165), rot=(0.22, 0.09, 0.08), bevel=0.012, segments=2, mat_idx=idx["gear"], taper_top=(0.84, 1.0))
        # Emerald recon IFF collar beacon + diagonal strapped spare barrel tube
        add_beveled_box(bm, (0.078, 0.018, 0.016), center=(0.0, -0.252, 0.460), bevel=0.003, mat_idx=idx["emissive"])
        add_cylinder(bm, 0.022, 0.022, 0.40, segments=14, center=(0.07, -0.268, 0.31), rot=(0.06, 0.56, 0), bevel=0.004, mat_idx=idx["metal"])

    else:  # phantom (Hacker / EW Specialist)
        # Sleek Cyber-Ops EW Signal Spine Pack + Glowing Amber Neural Core + Dual Blade Antennas
        add_beveled_box(bm, (0.265, 0.135, 0.365), center=(0.0, -0.205, 0.31), bevel=0.022, segments=3, mat_idx=idx["armor"], taper_top=(0.86, 0.84))
        add_beveled_box(bm, (0.034, 0.024, 0.255), center=(0.0, -0.275, 0.315), bevel=0.005, mat_idx=idx["emissive"])
        for fin in range(4):
            add_beveled_box(bm, (0.175, 0.030, 0.018), center=(0.0, -0.270, 0.21 + fin * 0.062), bevel=0.004, mat_idx=idx["metal"])
        for s in (-1, 1):
            add_beveled_box(bm, (0.012, 0.038, 0.28), center=(s * 0.102, -0.235, 0.57), rot=(-0.22, s * 0.18, 0), bevel=0.003, mat_idx=idx["gun_polymer"])
        add_cylinder(bm, 0.054, 0.054, 0.034, segments=16, center=(0.0, -0.286, 0.165), rot=(math.pi * 0.5, 0, 0), bevel=0.005, mat_idx=idx["metal"])
        add_cylinder(bm, 0.026, 0.026, 0.038, segments=14, center=(0.0, -0.288, 0.165), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=idx["emissive"])

    return finalize_bmesh_object("Torso", bm, mats, parent=parent, location=(0.0, 0.0, 0.96), uv_scale=2.5)


def _build_head(op_type: str, mats: list, idx: dict, parent) -> bpy.types.Object:
    """Thick seated tactical neck + balaclava + FAST Ballistic Helmet + ComTac headset + NVG optics."""
    bm = bmesh.new()

    # Thick seated neck tucked into shemagh/gorget (head sits lower & stronger: Z=0.51!)
    add_cylinder(bm, 0.082, 0.074, 0.095, segments=16, center=(0.0, 0.0, 0.035), bevel=0.006, mat_idx=idx["balaclava"])
    add_sphere(bm, 0.112, scale=(0.96, 1.06, 1.12), center=(0.0, 0.008, 0.145), u_segs=22, v_segs=14, mat_idx=idx["balaclava"])

    # Ops-Core FAST High-Cut Ballistic Helmet shell
    add_sphere(bm, 0.130, scale=(1.03, 1.13, 0.98), center=(0.0, -0.004, 0.184), u_segs=24, v_segs=14, mat_idx=idx["armor"])
    add_beveled_box(bm, (0.205, 0.110, 0.098), center=(0.0, -0.092, 0.134), bevel=0.026, segments=2, mat_idx=idx["armor"])

    # Side ARC Rails + Peltor ComTac Earcups + Boom Mic
    for s in (-1, 1):
        add_beveled_box(bm, (0.018, 0.140, 0.036), center=(s * 0.130, 0.005, 0.174), bevel=0.004, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm, (0.044, 0.074, 0.088), center=(s * 0.128, -0.005, 0.118), bevel=0.015, segments=2, mat_idx=idx["rubber"])
        add_beveled_box(bm, (0.014, 0.052, 0.064), center=(s * 0.148, -0.005, 0.118), bevel=0.004, mat_idx=idx["metal"])
    add_cylinder(bm, 0.005, 0.004, 0.105, segments=8, center=(-0.098, 0.065, 0.095), rot=(1.35, 0.35, 0.5), bevel=0.0, mat_idx=idx["rubber"])

    # Rear NVG battery counterweight pack + top IFF IR strobe + Wilcox front NVG shroud
    add_beveled_box(bm, (0.104, 0.046, 0.058), center=(0.0, -0.148, 0.166), bevel=0.009, mat_idx=idx["gear"])
    add_beveled_box(bm, (0.048, 0.066, 0.022), center=(0.0, -0.025, 0.308), bevel=0.005, mat_idx=idx["gun_polymer"])
    add_beveled_box(bm, (0.032, 0.018, 0.012), center=(0.0, -0.050, 0.316), bevel=0.002, mat_idx=idx["emissive"])
    add_beveled_box(bm, (0.054, 0.028, 0.054), center=(0.0, 0.136, 0.208), bevel=0.005, mat_idx=idx["metal"])

    if op_type == "vanguard":
        # GPNVG-18 Quad-Tube Panoramic NVG + Armored Ballistic Mandible
        add_beveled_box(bm, (0.150, 0.038, 0.026), center=(0.0, 0.160, 0.210), bevel=0.005, mat_idx=idx["gun_polymer"])
        for x_off, yaw_ang in ((-0.066, 0.22), (-0.022, 0.05), (0.022, -0.05), (0.066, -0.22)):
            add_cylinder(bm, 0.019, 0.017, 0.072, segments=12, center=(x_off, 0.190, 0.196), rot=(math.pi * 0.5, 0, yaw_ang), bevel=0.002, mat_idx=idx["gun_polymer"])
            add_cylinder(bm, 0.013, 0.013, 0.008, segments=12, center=(x_off, 0.226, 0.196), rot=(math.pi * 0.5, 0, yaw_ang), bevel=0.001, mat_idx=idx["emissive"])
        add_beveled_box(bm, (0.160, 0.098, 0.082), center=(0.0, 0.078, 0.096), bevel=0.022, segments=2, mat_idx=idx["armor"])
        add_beveled_box(bm, (0.156, 0.046, 0.056), center=(0.0, 0.112, 0.155), bevel=0.012, mat_idx=idx["visor"])

    elif op_type == "spectre":
        # Dual-Tube PVS-31 NVG + Ballistic Goggles + Lower Skull-Print Combat Mask
        add_beveled_box(bm, (0.090, 0.032, 0.024), center=(0.0, 0.156, 0.210), bevel=0.005, mat_idx=idx["gun_polymer"])
        for x_off in (-0.032, 0.032):
            add_cylinder(bm, 0.020, 0.018, 0.078, segments=12, center=(x_off, 0.190, 0.194), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=idx["gun_polymer"])
            add_cylinder(bm, 0.014, 0.014, 0.008, segments=12, center=(x_off, 0.230, 0.194), rot=(math.pi * 0.5, 0, 0), bevel=0.001, mat_idx=idx["emissive"])
        add_beveled_box(bm, (0.164, 0.052, 0.056), center=(0.0, 0.106, 0.155), bevel=0.016, mat_idx=idx["visor"])

    else:  # phantom
        # Sleek Carbon Cyber-Ops Curved Full Visor Helmet + Amber Tactical HUD Strip
        add_beveled_box(bm, (0.178, 0.118, 0.118), center=(0.0, 0.075, 0.144), bevel=0.030, segments=3, mat_idx=idx["visor"])
        add_beveled_box(bm, (0.152, 0.020, 0.015), center=(0.0, 0.132, 0.160), bevel=0.003, mat_idx=idx["emissive"])
        add_beveled_box(bm, (0.150, 0.080, 0.060), center=(0.0, 0.082, 0.088), bevel=0.018, mat_idx=idx["armor"])

    return finalize_bmesh_object("Head", bm, mats, parent=parent, location=(0.0, 0.0, 0.51), uv_scale=3.0)


def _build_arms_and_weapons(op_type: str, mats: list, idx: dict, torso_obj) -> None:
    """Continuous sculpted tactical combat arms (zero ball joints!) + tightly shouldered weapons + front-facing Ballistic Shield."""
    # RIGHT ARM (organic lofted sleeve from deltoid -> bent elbow -> gloved hand gripping trigger!)
    bm_r = bmesh.new()
    arm_r_rings = [
        ((-0.02, 0.00, 0.02), 0.076, 0.082, 0.0),    # Deltoid root
        ((0.02, 0.01, -0.06), 0.070, 0.074, 0.2),    # Bicep
        ((0.03, 0.06, -0.17), 0.062, 0.065, 0.55),   # Lower bicep
        ((0.02, 0.14, -0.24), 0.058, 0.060, 1.05),   # Bent elbow
        ((-0.02, 0.25, -0.22), 0.054, 0.056, 1.48),  # Forearm
        ((-0.06, 0.35, -0.19), 0.044, 0.044, 1.52),  # Wrist cuff
    ]
    add_sculpted_tube(bm_r, arm_r_rings, segs=16, mat_idx=idx["fabric"])
    # Armored shoulder deltoid pad + forearm tactical guard + gloved hand
    add_beveled_box(bm_r, (0.048, 0.135, 0.148), center=(0.062, 0.0, -0.045), rot=(0, -0.18, 0), bevel=0.016, segments=2, mat_idx=idx["armor"])
    add_beveled_box(bm_r, (0.068, 0.095, 0.064), center=(-0.075, 0.39, -0.185), bevel=0.016, mat_idx=idx["rubber"])
    arm_r = finalize_bmesh_object("Arm_R", bm_r, mats, parent=torso_obj, location=(0.242, 0.01, 0.42), uv_scale=3.0)

    # LEFT ARM (continuous sculpted sleeve reaching forward for shield or rifle forend!)
    bm_l = bmesh.new()
    if op_type == "vanguard":
        arm_l_rings = [
            ((0.02, 0.00, 0.02), 0.076, 0.082, 0.0),
            ((-0.02, 0.03, -0.07), 0.070, 0.074, 0.45),
            ((-0.03, 0.12, -0.16), 0.062, 0.064, 0.85),
            ((-0.01, 0.23, -0.17), 0.058, 0.060, 1.32),
            ((0.02, 0.35, -0.14), 0.052, 0.054, 1.50),
            ((0.04, 0.43, -0.12), 0.044, 0.044, 1.55),
        ]
        add_sculpted_tube(bm_l, arm_l_rings, segs=16, mat_idx=idx["fabric"])
        add_beveled_box(bm_l, (0.048, 0.135, 0.148), center=(-0.062, 0.0, -0.045), rot=(0, 0.18, 0), bevel=0.016, segments=2, mat_idx=idx["armor"])
        add_beveled_box(bm_l, (0.068, 0.095, 0.064), center=(0.05, 0.46, -0.115), bevel=0.016, mat_idx=idx["rubber"])
    else:
        # Support arm reaching across cleanly to grip rifle/SMG handguard!
        arm_l_rings = [
            ((0.02, 0.00, 0.02), 0.076, 0.082, 0.0),
            ((-0.01, 0.03, -0.07), 0.070, 0.074, 0.42),
            ((0.01, 0.11, -0.18), 0.062, 0.064, 0.85),
            ((0.07, 0.22, -0.23), 0.056, 0.058, 1.25),
            ((0.18, 0.34, -0.20), 0.052, 0.052, 1.48),
            ((0.28, 0.45, -0.175), 0.044, 0.044, 1.54),
        ]
        add_sculpted_tube(bm_l, arm_l_rings, segs=16, mat_idx=idx["fabric"])
        add_beveled_box(bm_l, (0.048, 0.135, 0.148), center=(-0.062, 0.0, -0.045), rot=(0, 0.18, 0), bevel=0.016, segments=2, mat_idx=idx["armor"])
        # Wrist GPS Foretrex tactical screen on left forearm
        add_beveled_box(bm_l, (0.044, 0.056, 0.018), center=(0.18, 0.34, -0.155), rot=(0.15, 0.25, -0.45), bevel=0.004, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_l, (0.032, 0.038, 0.006), center=(0.18, 0.34, -0.146), rot=(0.15, 0.25, -0.45), bevel=0.001, mat_idx=idx["emissive"])
        add_beveled_box(bm_l, (0.068, 0.095, 0.064), center=(0.31, 0.49, -0.172), bevel=0.016, mat_idx=idx["rubber"])
    arm_l = finalize_bmesh_object("Arm_L", bm_l, mats, parent=torso_obj, location=(-0.242, 0.01, 0.42), uv_scale=3.0)

    # === HIGH-DETAIL MODULAR WEAPONS ===
    bm_w = bmesh.new()
    muzzle_local = (0.0, 0.65, 0.0)

    if op_type == "vanguard":
        # 1) Compact Suppressed Tactical PDW (MP9 style) in right hand
        add_beveled_box(bm_w, (0.044, 0.26, 0.072), center=(0.0, 0.08, 0.035), bevel=0.006, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.048, 0.20, 0.032), center=(0.0, 0.08, 0.062), bevel=0.004, mat_idx=idx["metal"])
        add_beveled_box(bm_w, (0.024, 0.16, 0.012), center=(0.0, 0.07, 0.082), bevel=0.002, mat_idx=idx["metal"])
        add_beveled_box(bm_w, (0.034, 0.048, 0.038), center=(0.0, 0.05, 0.104), bevel=0.004, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.014, 0.008, 0.014), center=(0.0, 0.05, 0.106), bevel=0.001, mat_idx=idx["emissive"])
        add_beveled_box(bm_w, (0.036, 0.052, 0.125), center=(0.0, -0.01, -0.045), rot=(0.24, 0, 0), bevel=0.006, mat_idx=idx["rubber"])
        add_beveled_box(bm_w, (0.028, 0.038, 0.175), center=(0.0, 0.085, -0.085), rot=(-0.12, 0, 0), bevel=0.004, mat_idx=idx["gun_polymer"])
        add_cylinder(bm_w, 0.019, 0.019, 0.165, segments=14, center=(0.0, 0.285, 0.042), rot=(math.pi * 0.5, 0, 0), bevel=0.003, mat_idx=idx["metal"])
        muzzle_local = (0.0, 0.38, 0.042)

        # 2) FRONT-FACING CURVED HEAVY BALLISTIC RIOT SHIELD (protects +Y forward face!)
        bm_s = bmesh.new()
        add_beveled_box(bm_s, (0.58, 0.044, 1.12), center=(0.0, 0.0, 0.0), bevel=0.014, segments=2, mat_idx=idx["armor"])
        for s in (-1, 1):
            add_beveled_box(bm_s, (0.145, 0.038, 1.06), center=(s * 0.32, -0.034, 0.0), rot=(0, 0, -s * 0.42), bevel=0.010, mat_idx=idx["armor"])
        for z_rib in (-0.42, 0.08, 0.44):
            add_beveled_box(bm_s, (0.60, 0.024, 0.042), center=(0.0, 0.024, z_rib), bevel=0.005, mat_idx=idx["metal"])
        # Viewport frame + tinted ballistic polycarbonate window
        add_beveled_box(bm_s, (0.36, 0.058, 0.180), center=(0.0, 0.008, 0.285), bevel=0.008, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_s, (0.30, 0.064, 0.128), center=(0.0, 0.008, 0.285), bevel=0.004, mat_idx=idx["glass"])
        # Blinding LED strobe floodlight bar on front top
        add_beveled_box(bm_s, (0.32, 0.036, 0.042), center=(0.0, 0.028, 0.51), bevel=0.006, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_s, (0.26, 0.016, 0.022), center=(0.0, 0.046, 0.51), bevel=0.002, mat_idx=idx["emissive"])
        add_beveled_box(bm_s, (0.48, 0.018, 0.145), center=(0.0, 0.026, -0.26), bevel=0.004, mat_idx=idx["hazard"])
        add_beveled_box(bm_s, (0.034, 0.092, 0.20), center=(0.0, -0.058, 0.04), bevel=0.006, mat_idx=idx["rubber"])
        # Positioned squarely in front of left arm facing forward (+Y)!
        finalize_bmesh_object("BallisticShield", bm_s, mats, parent=arm_l, location=(0.06, 0.54, -0.08), uv_scale=1.6)

    elif op_type == "spectre":
        # Long-Range Suppressed Precision Sniper Rifle (MSR / M200 style)
        add_beveled_box(bm_w, (0.042, 0.26, 0.095), center=(0.0, -0.25, 0.015), bevel=0.008, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.048, 0.13, 0.038), center=(0.0, -0.23, 0.072), bevel=0.008, mat_idx=idx["rubber"])
        add_beveled_box(bm_w, (0.052, 0.30, 0.086), center=(0.0, 0.03, 0.032), bevel=0.007, mat_idx=idx["metal"])
        add_cylinder(bm_w, 0.009, 0.009, 0.058, segments=10, center=(0.045, -0.03, 0.045), rot=(0, math.pi * 0.42, 0), bevel=0.002, mat_idx=idx["metal"])
        add_beveled_box(bm_w, (0.036, 0.052, 0.125), center=(0.0, -0.065, -0.055), rot=(0.24, 0, 0), bevel=0.006, mat_idx=idx["rubber"])
        add_beveled_box(bm_w, (0.036, 0.095, 0.135), center=(0.0, 0.085, -0.068), bevel=0.005, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.050, 0.38, 0.062), center=(0.0, 0.35, 0.038), bevel=0.008, mat_idx=idx["armor"])
        for t in range(12):
            add_beveled_box(bm_w, (0.024, 0.018, 0.012), center=(0.0, 0.02 + t * 0.045, 0.078), bevel=0.001, mat_idx=idx["metal"])
        add_cylinder(bm_w, 0.014, 0.013, 0.42, segments=14, center=(0.0, 0.62, 0.042), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=idx["metal"])
        add_cylinder(bm_w, 0.024, 0.024, 0.25, segments=16, center=(0.0, 0.88, 0.042), rot=(math.pi * 0.5, 0, 0), bevel=0.004, mat_idx=idx["gun_polymer"])
        for s in (-1, 1):
            add_cylinder(bm_w, 0.009, 0.008, 0.20, segments=10, center=(s * 0.032, 0.44, -0.008), rot=(1.42, 0, s * 0.12), bevel=0.002, mat_idx=idx["metal"])
        add_cylinder(bm_w, 0.021, 0.021, 0.28, segments=16, center=(0.0, 0.09, 0.126), rot=(math.pi * 0.5, 0, 0), bevel=0.003, mat_idx=idx["gun_polymer"])
        add_cylinder(bm_w, 0.031, 0.024, 0.085, segments=16, center=(0.0, 0.25, 0.126), rot=(math.pi * 0.5, 0, 0), bevel=0.003, mat_idx=idx["gun_polymer"])
        add_cylinder(bm_w, 0.024, 0.024, 0.008, segments=16, center=(0.0, 0.294, 0.126), rot=(math.pi * 0.5, 0, 0), bevel=0.001, mat_idx=idx["emissive"])
        for y_r in (0.02, 0.15):
            add_beveled_box(bm_w, (0.042, 0.022, 0.056), center=(0.0, y_r, 0.104), bevel=0.004, mat_idx=idx["metal"])
        add_beveled_box(bm_w, (0.038, 0.082, 0.030), center=(0.038, 0.46, 0.042), bevel=0.005, mat_idx=idx["gear"])
        add_cylinder(bm_w, 0.006, 0.006, 0.010, segments=10, center=(0.044, 0.504, 0.042), rot=(math.pi * 0.5, 0, 0), bevel=0.0, mat_idx=idx["emissive"])
        muzzle_local = (0.0, 1.02, 0.042)

    else:  # phantom - Futuristic Kriss Vector / MP7 Hybrid SMG
        add_beveled_box(bm_w, (0.034, 0.20, 0.072), center=(0.0, -0.19, 0.025), bevel=0.006, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.052, 0.30, 0.082), center=(0.0, 0.05, 0.045), bevel=0.008, mat_idx=idx["armor"])
        add_beveled_box(bm_w, (0.050, 0.115, 0.155), center=(0.0, 0.15, -0.028), rot=(-0.18, 0, 0), bevel=0.008, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.032, 0.045, 0.165), center=(0.0, 0.165, -0.125), rot=(-0.18, 0, 0), bevel=0.004, mat_idx=idx["metal"])
        add_beveled_box(bm_w, (0.036, 0.052, 0.125), center=(0.0, -0.04, -0.045), rot=(0.24, 0, 0), bevel=0.006, mat_idx=idx["rubber"])
        add_beveled_box(bm_w, (0.038, 0.21, 0.054), center=(0.0, 0.30, 0.038), bevel=0.008, mat_idx=idx["metal"])
        add_beveled_box(bm_w, (0.048, 0.088, 0.058), center=(0.0, 0.06, 0.112), bevel=0.006, mat_idx=idx["gun_polymer"])
        add_beveled_box(bm_w, (0.030, 0.010, 0.028), center=(0.0, 0.085, 0.116), bevel=0.001, mat_idx=idx["emissive"])
        add_cylinder(bm_w, 0.015, 0.014, 0.095, segments=12, center=(0.038, 0.17, 0.035), rot=(math.pi * 0.5, 0, 0), bevel=0.002, mat_idx=idx["metal"])
        muzzle_local = (0.0, 0.42, 0.038)

    weapon_obj = finalize_bmesh_object("Weapon", bm_w, mats, parent=arm_r, location=(-0.085, 0.40, -0.175), uv_scale=4.0)
    create_empty("MuzzlePoint", location=muzzle_local, parent=weapon_obj)


def build_operator(op_type: str, out_filename: str) -> None:
    reset_scene()
    pal = create_material_palette()

    if op_type == "vanguard":
        fabric = pal["kevlar_navy"]
        armor = pal["armor_dark"]
        gear = pal["kevlar_charcoal"]
        accent = pal["kevlar_slate"]
        emissive = pal["emissive_cyan"]
    elif op_type == "spectre":
        fabric = pal["kevlar_olive"]
        armor = pal["kevlar_charcoal"]
        gear = pal["tan_gear"]
        accent = pal["kevlar_slate"]
        emissive = pal["emissive_green"]
    else:
        fabric = pal["kevlar_charcoal"]
        armor = pal["armor_titanium"]
        gear = pal["kevlar_slate"]
        accent = pal["kevlar_navy"]
        emissive = pal["emissive_amber"]

    mats = [
        fabric,               # 0 fabric
        armor,                # 1 armor
        gear,                 # 2 gear
        accent,               # 3 accent
        pal["gunmetal"],      # 4 metal
        pal["gun_polymer"],   # 5 gun_polymer
        pal["rubber"],        # 6 rubber
        pal["skin_masked"],   # 7 balaclava
        pal["visor_glass"],   # 8 visor
        pal["ballistic_glass"],  # 9 glass
        emissive,             # 10 emissive
        pal["hazard_steel"],  # 11 hazard
    ]
    idx = {
        "fabric": 0, "armor": 1, "gear": 2, "accent": 3, "metal": 4,
        "gun_polymer": 5, "rubber": 6, "balaclava": 7, "visor": 8,
        "glass": 9, "emissive": 10, "hazard": 11,
    }

    root = create_empty(f"Operator_{op_type.capitalize()}")
    _build_leg(-1, mats, idx, root)
    _build_leg(1, mats, idx, root)
    _build_pelvis_and_belt(mats, idx, root)
    torso = _build_torso(op_type, mats, idx, root)
    _build_head(op_type, mats, idx, torso)
    _build_arms_and_weapons(op_type, mats, idx, torso)

    export_glb(os.path.join(OUT_DIR, out_filename))


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    build_operator("vanguard", "operator_vanguard.glb")
    build_operator("spectre", "operator_spectre.glb")
    build_operator("phantom", "operator_phantom.glb")
    print("[OPERATORS v2] All 3 AAA sculpted operators exported successfully!")


if __name__ == "__main__":
    main()
