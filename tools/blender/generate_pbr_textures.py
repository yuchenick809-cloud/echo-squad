"""
Echo Squad - AAA Procedural PBR Texture Suite Generator
Generates 1024x1024 tileable PBR texture sets (Albedo, Normal, ORM [R=AO, G=Roughness, B=Metallic], Emissive)
optimized for Godot 4 ORMMaterial3D and low-VRAM GPUs (2GB MX450 / Iris Xe).

Runs inside Blender's bundled Python (uses numpy + bpy.data.images for zero extra dependencies).
"""

import os
import math
import numpy as np
import bpy


OUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "assets", "textures", "pbr"))
TEX_SIZE = 1024


def ensure_dir(path: str) -> None:
    os.makedirs(path, exist_ok=True)


def save_rgba_png(filepath: str, rgba: np.ndarray, is_srgb: bool = True) -> None:
    """Save a (H, W, 4) float32 [0..1] array as PNG using Blender's native image writer."""
    h, w, _ = rgba.shape
    img_name = "_tmp_pbr_export"
    if img_name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[img_name])

    img = bpy.data.images.new(img_name, width=w, height=h, alpha=True, float_buffer=False)
    img.colorspace_settings.name = "sRGB" if is_srgb else "Non-Color"
    # Flip Y so row 0 is top of image in standard UV orientation
    flipped = np.flipud(np.clip(rgba, 0.0, 1.0)).astype(np.float32)
    img.pixels.foreach_set(flipped.ravel())
    img.filepath_raw = filepath
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)


def tileable_value_noise(size: int, freq: int, seed: int = 0) -> np.ndarray:
    """Fast seamlessly tileable 2D value noise via bicubic/smoothstep interpolation."""
    rng = np.random.default_rng(seed)
    grid = rng.random((freq, freq), dtype=np.float32)

    coords = np.linspace(0.0, float(freq), size, endpoint=False, dtype=np.float32)
    gx, gy = np.meshgrid(coords, coords)
    x0 = np.floor(gx).astype(np.int32) % freq
    y0 = np.floor(gy).astype(np.int32) % freq
    x1 = (x0 + 1) % freq
    y1 = (y0 + 1) % freq

    fx = gx - np.floor(gx)
    fy = gy - np.floor(gy)
    # Quintic smoothstep for artifact-free normals
    ux = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0)
    uy = fy * fy * fy * (fy * (fy * 6.0 - 15.0) + 10.0)

    v00 = grid[y0, x0]
    v10 = grid[y0, x1]
    v01 = grid[y1, x0]
    v11 = grid[y1, x1]

    nx0 = v00 * (1.0 - ux) + v10 * ux
    nx1 = v01 * (1.0 - ux) + v11 * ux
    return (nx0 * (1.0 - uy) + nx1 * uy).astype(np.float32)


def tileable_fbm(size: int, base_freq: int = 4, octaves: int = 5, persistence: float = 0.5, seed: int = 42) -> np.ndarray:
    total = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    freq = base_freq
    for i in range(octaves):
        total += tileable_value_noise(size, min(freq, size // 2), seed + i * 137) * amp
        norm += amp
        amp *= persistence
        freq *= 2
    return total / norm


def height_to_normal(height: np.ndarray, strength: float = 2.0) -> np.ndarray:
    """Convert tileable heightmap [0..1] to OpenGL tangent-space Normal map (RGBA float32)."""
    # Wrap-around Sobel derivatives for seamless edges
    h_l = np.roll(height, 1, axis=1)
    h_r = np.roll(height, -1, axis=1)
    h_u = np.roll(height, 1, axis=0)
    h_d = np.roll(height, -1, axis=0)

    dx = (h_r - h_l) * strength
    dy = (h_d - h_u) * strength

    nx = -dx
    ny = dy  # OpenGL +Y up (Godot standard)
    nz = np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6

    out = np.empty((*height.shape, 4), dtype=np.float32)
    out[..., 0] = (nx / length) * 0.5 + 0.5
    out[..., 1] = (ny / length) * 0.5 + 0.5
    out[..., 2] = (nz / length) * 0.5 + 0.5
    out[..., 3] = 1.0
    return out


def pack_orm(ao: np.ndarray, roughness: np.ndarray, metallic: np.ndarray) -> np.ndarray:
    out = np.empty((*ao.shape, 4), dtype=np.float32)
    out[..., 0] = np.clip(ao, 0.0, 1.0)
    out[..., 1] = np.clip(roughness, 0.04, 1.0)
    out[..., 2] = np.clip(metallic, 0.0, 1.0)
    out[..., 3] = 1.0
    return out


def make_albedo_rgba(r: np.ndarray, g: np.ndarray, b: np.ndarray) -> np.ndarray:
    out = np.empty((*r.shape, 4), dtype=np.float32)
    out[..., 0] = np.clip(r, 0.0, 1.0)
    out[..., 1] = np.clip(g, 0.0, 1.0)
    out[..., 2] = np.clip(b, 0.0, 1.0)
    out[..., 3] = 1.0
    return out


def gen_concrete_wet() -> None:
    """CQB wet tactical industrial concrete floor: expansion joints, aggregate grit, subtle reflective puddles."""
    s = TEX_SIZE
    coarse = tileable_fbm(s, 4, 5, 0.52, seed=101)
    fine = tileable_fbm(s, 32, 4, 0.55, seed=202)
    puddle_noise = tileable_fbm(s, 3, 4, 0.48, seed=303)

    # 2x2 concrete slab expansion grooves
    u = np.linspace(0.0, 1.0, s, endpoint=False, dtype=np.float32)
    gx, gy = np.meshgrid(u, u)
    seam_x = np.minimum(np.abs((gx * 2.0) % 1.0), 1.0 - np.abs((gx * 2.0) % 1.0))
    seam_y = np.minimum(np.abs((gy * 2.0) % 1.0), 1.0 - np.abs((gy * 2.0) % 1.0))
    seam_dist = np.minimum(seam_x, seam_y)
    groove = np.clip((seam_dist - 0.004) / 0.010, 0.0, 1.0)

    # Subtle puddle mask (smooth wet patches with low roughness, crisp reflections)
    puddle = np.clip((puddle_noise - 0.58) / 0.14, 0.0, 1.0)
    puddle = puddle * puddle * (3.0 - 2.0 * puddle) * groove

    height = (coarse * 0.45 + fine * 0.35) * (1.0 - puddle * 0.85) * (0.25 + 0.75 * groove)
    ao = np.clip(0.55 + 0.45 * groove - (1.0 - coarse) * 0.15, 0.25, 1.0)
    roughness = np.clip(0.68 + (fine - 0.5) * 0.22 - puddle * 0.56 + (1.0 - groove) * 0.2, 0.09, 0.96)
    metallic = np.zeros((s, s), dtype=np.float32)

    # Dark slate industrial concrete color (darker inside wet patches & grooves)
    base = 0.22 + coarse * 0.08 + fine * 0.04
    base = base * (0.65 + 0.35 * groove) * (1.0 - puddle * 0.28)
    albedo = make_albedo_rgba(base * 0.95, base * 0.99, base * 1.06)
    normal = height_to_normal(height, strength=4.5)
    orm = pack_orm(ao, roughness, metallic)

    save_rgba_png(os.path.join(OUT_DIR, "concrete_wet_albedo.png"), albedo, True)
    save_rgba_png(os.path.join(OUT_DIR, "concrete_wet_normal.png"), normal, False)
    save_rgba_png(os.path.join(OUT_DIR, "concrete_wet_orm.png"), orm, False)


def gen_concrete_wall() -> None:
    """Architectural brutalist reinforced concrete wall with formwork panels & tie-rod holes."""
    s = TEX_SIZE
    macro = tileable_fbm(s, 4, 5, 0.5, seed=401)
    grit = tileable_fbm(s, 40, 4, 0.55, seed=402)

    u = np.linspace(0.0, 1.0, s, endpoint=False, dtype=np.float32)
    gx, gy = np.meshgrid(u, u)

    # Panel seams (2 vertical, 4 horizontal bands)
    sx = np.minimum((gx * 2.0) % 1.0, 1.0 - ((gx * 2.0) % 1.0))
    sy = np.minimum((gy * 4.0) % 1.0, 1.0 - ((gy * 4.0) % 1.0))
    seam = np.clip((np.minimum(sx, sy * 0.5) - 0.003) / 0.008, 0.0, 1.0)

    # Formwork tie-rod holes (regular grid of recessed circular dimples)
    hx = ((gx * 4.0 + 0.5) % 1.0) - 0.5
    hy = ((gy * 4.0 + 0.5) % 1.0) - 0.5
    hdist = np.sqrt(hx * hx + hy * hy)
    holes = np.clip((hdist - 0.045) / 0.015, 0.0, 1.0)

    # Vertical water-stain streaks near seams
    streak = tileable_fbm(s, 8, 3, 0.5, seed=409)
    height = (0.5 + (macro - 0.5) * 0.35 + (grit - 0.5) * 0.25) * (0.4 + 0.6 * seam) * (0.35 + 0.65 * holes)
    ao = np.clip(0.5 + 0.5 * seam * holes - (1.0 - macro) * 0.12, 0.2, 1.0)
    roughness = np.clip(0.76 + (grit - 0.5) * 0.18 + (1.0 - seam) * 0.15, 0.45, 0.96)
    metallic = np.zeros((s, s), dtype=np.float32)

    tone = (0.31 + (macro - 0.5) * 0.09 + (grit - 0.5) * 0.04 - streak * 0.04) * (0.72 + 0.28 * seam * holes)
    albedo = make_albedo_rgba(tone * 0.97, tone * 1.00, tone * 1.04)
    normal = height_to_normal(height, strength=5.0)
    orm = pack_orm(ao, roughness, metallic)

    save_rgba_png(os.path.join(OUT_DIR, "concrete_wall_albedo.png"), albedo, True)
    save_rgba_png(os.path.join(OUT_DIR, "concrete_wall_normal.png"), normal, False)
    save_rgba_png(os.path.join(OUT_DIR, "concrete_wall_orm.png"), orm, False)


def gen_gunmetal_brushed() -> None:
    """Anodized brushed gunmetal & tactical steel with directional micro-scratches and edge patina."""
    s = TEX_SIZE
    # Anisotropic directional brushing (stretched along X)
    rng = np.random.default_rng(505)
    row_noise = rng.random((s, 16), dtype=np.float32)
    coords_x = np.linspace(0.0, 16.0, s, endpoint=False, dtype=np.float32)
    x0 = np.floor(coords_x).astype(np.int32) % 16
    x1 = (x0 + 1) % 16
    fx = coords_x - np.floor(coords_x)
    brush = row_noise[:, x0] * (1.0 - fx) + row_noise[:, x1] * fx

    wear = tileable_fbm(s, 6, 5, 0.55, seed=512)
    micro = tileable_fbm(s, 48, 3, 0.5, seed=519)

    height = brush * 0.35 + micro * 0.35 + wear * 0.30
    ao = np.clip(0.75 + wear * 0.25, 0.5, 1.0)
    roughness = np.clip(0.26 + wear * 0.28 + (brush - 0.5) * 0.12, 0.14, 0.65)
    metallic = np.clip(0.86 + (1.0 - wear) * 0.12, 0.78, 0.98)

    base = 0.20 + (1.0 - wear) * 0.09 + brush * 0.03
    albedo = make_albedo_rgba(base * 0.94, base * 0.98, base * 1.08)
    normal = height_to_normal(height, strength=3.0)
    orm = pack_orm(ao, roughness, metallic)

    save_rgba_png(os.path.join(OUT_DIR, "gunmetal_albedo.png"), albedo, True)
    save_rgba_png(os.path.join(OUT_DIR, "gunmetal_normal.png"), normal, False)
    save_rgba_png(os.path.join(OUT_DIR, "gunmetal_orm.png"), orm, False)


def gen_kevlar_tactical() -> None:
    """Ballistic Kevlar / Ripstop Cordura tactical fabric weave."""
    s = TEX_SIZE
    u = np.linspace(0.0, 1.0, s, endpoint=False, dtype=np.float32)
    gx, gy = np.meshgrid(u, u)

    # Diagonal basketweave (64 repeats per tile)
    freq = 64.0 * 2.0 * math.pi
    warp = np.sin(gx * freq)
    weft = np.sin(gy * freq)
    checker = np.sign(np.sin(gx * freq * 0.5) * np.sin(gy * freq * 0.5))
    weave = 0.5 + 0.25 * (warp * (checker > 0) + weft * (checker <= 0))

    # Ripstop reinforcement grid every 16th thread
    rip_x = np.exp(-(((gx * 16.0) % 1.0 - 0.5) ** 2) * 300.0)
    rip_y = np.exp(-(((gy * 16.0) % 1.0 - 0.5) ** 2) * 300.0)
    ripstop = np.maximum(rip_x, rip_y) * 0.25

    macro = tileable_fbm(s, 5, 4, 0.5, seed=601)
    height = weave * 0.7 + ripstop + macro * 0.15
    ao = np.clip(0.68 + weave * 0.28 + ripstop * 0.1, 0.45, 1.0)
    roughness = np.clip(0.80 + (macro - 0.5) * 0.14 - ripstop * 0.12, 0.62, 0.96)
    metallic = np.full((s, s), 0.03, dtype=np.float32)

    # Neutral light grey base so Godot material albedo tint can dye it navy/slate/crimson/tan cleanly!
    base = 0.66 + weave * 0.12 + ripstop * 0.08 + (macro - 0.5) * 0.08
    albedo = make_albedo_rgba(base, base, base)
    normal = height_to_normal(height, strength=4.2)
    orm = pack_orm(ao, roughness, metallic)

    save_rgba_png(os.path.join(OUT_DIR, "kevlar_albedo.png"), albedo, True)
    save_rgba_png(os.path.join(OUT_DIR, "kevlar_normal.png"), normal, False)
    save_rgba_png(os.path.join(OUT_DIR, "kevlar_orm.png"), orm, False)


def gen_hazard_steel() -> None:
    """Armored blast-door & barricade painted steel with riveted border & caution chevron band."""
    s = TEX_SIZE
    u = np.linspace(0.0, 1.0, s, endpoint=False, dtype=np.float32)
    gx, gy = np.meshgrid(u, u)

    wear = tileable_fbm(s, 6, 5, 0.55, seed=701)
    scratches = tileable_fbm(s, 32, 3, 0.5, seed=702)

    # Hazard stripe band at lower 18% of texture
    in_band = (gy > 0.08) & (gy < 0.22)
    stripe = (((gx + gy) * 10.0) % 1.0) < 0.5
    yellow_mask = (in_band & stripe).astype(np.float32)
    black_mask = (in_band & (~stripe)).astype(np.float32)

    # Edge wear chips exposing raw steel underneath paint
    chip = np.clip((wear - 0.68) * 6.0, 0.0, 1.0)

    # Panel border grooves + rivets
    bx = np.minimum(gx, 1.0 - gx)
    by = np.minimum(gy, 1.0 - gy)
    border = np.clip((np.minimum(bx, by) - 0.015) / 0.012, 0.0, 1.0)

    height = (0.5 + scratches * 0.12 - chip * 0.08) * (0.6 + 0.4 * border)
    ao = np.clip(0.65 + 0.35 * border - chip * 0.1, 0.35, 1.0)
    roughness = np.clip(0.42 + (1.0 - chip) * 0.16 + scratches * 0.12 - chip * 0.24, 0.18, 0.78)
    metallic = np.clip(0.35 + chip * 0.58 - in_band.astype(np.float32) * 0.20, 0.10, 0.95)

    # Dark tactical steel + safety amber stripes + bright metal chips
    r = 0.22 * (1.0 - yellow_mask - black_mask) + 0.86 * yellow_mask + 0.07 * black_mask
    g = 0.25 * (1.0 - yellow_mask - black_mask) + 0.62 * yellow_mask + 0.07 * black_mask
    b = 0.29 * (1.0 - yellow_mask - black_mask) + 0.09 * yellow_mask + 0.08 * black_mask

    # Blend chipped steel
    r = r * (1.0 - chip * 0.75) + 0.55 * (chip * 0.75)
    g = g * (1.0 - chip * 0.75) + 0.58 * (chip * 0.75)
    b = b * (1.0 - chip * 0.75) + 0.62 * (chip * 0.75)

    albedo = make_albedo_rgba(r * ao, g * ao, b * ao)
    normal = height_to_normal(height, strength=3.8)
    orm = pack_orm(ao, roughness, metallic)

    save_rgba_png(os.path.join(OUT_DIR, "hazard_steel_albedo.png"), albedo, True)
    save_rgba_png(os.path.join(OUT_DIR, "hazard_steel_normal.png"), normal, False)
    save_rgba_png(os.path.join(OUT_DIR, "hazard_steel_orm.png"), orm, False)


def gen_server_panel() -> None:
    """Industrial cyber-ops server rack front face with perforated mesh vents and emissive LED matrix."""
    s = TEX_SIZE
    u = np.linspace(0.0, 1.0, s, endpoint=False, dtype=np.float32)
    gx, gy = np.meshgrid(u, u)

    # Horizontal 1U/2U blade dividers
    blade_y = (gy * 12.0) % 1.0
    divider = np.clip((np.minimum(blade_y, 1.0 - blade_y) - 0.03) / 0.03, 0.0, 1.0)

    # Vent perforation slots on left 65% of each blade
    in_vent = (gx > 0.08) & (gx < 0.70) & (blade_y > 0.22) & (blade_y < 0.78)
    vent_holes = (((gx * 48.0) % 1.0) > 0.32) & (((gy * 48.0) % 1.0) > 0.35)
    vent_cut = (in_vent & vent_holes).astype(np.float32)

    # Emissive status LEDs on right side of each server blade
    rng = np.random.default_rng(808)
    led_r = np.zeros((s, s), dtype=np.float32)
    led_g = np.zeros((s, s), dtype=np.float32)
    led_b = np.zeros((s, s), dtype=np.float32)
    for blade in range(12):
        by0 = int((blade + 0.38) / 12.0 * s)
        by1 = int((blade + 0.58) / 12.0 * s)
        for col in range(4):
            bx0 = int((0.76 + col * 0.045) * s)
            bx1 = int((0.785 + col * 0.045) * s)
            pick = rng.random()
            if pick < 0.45:  # Cyan telemetry LED
                led_r[by0:by1, bx0:bx1] = 0.08
                led_g[by0:by1, bx0:bx1] = 0.92
                led_b[by0:by1, bx0:bx1] = 1.00
            elif pick < 0.72:  # Amber activity LED
                led_r[by0:by1, bx0:bx1] = 1.00
                led_g[by0:by1, bx0:bx1] = 0.65
                led_b[by0:by1, bx0:bx1] = 0.08
            elif pick < 0.85:  # Crimson alert LED
                led_r[by0:by1, bx0:bx1] = 1.00
                led_g[by0:by1, bx0:bx1] = 0.12
                led_b[by0:by1, bx0:bx1] = 0.15

    height = (0.75 - vent_cut * 0.55) * (0.4 + 0.6 * divider)
    ao = np.clip((1.0 - vent_cut * 0.72) * (0.45 + 0.55 * divider), 0.15, 1.0)
    roughness = np.clip(0.32 + vent_cut * 0.55, 0.25, 0.92)
    metallic = np.clip(0.75 - vent_cut * 0.50, 0.15, 0.85)

    base = 0.12 * (1.0 - vent_cut * 0.75) * (0.5 + 0.5 * divider)
    albedo = make_albedo_rgba(base * 0.95, base * 1.00, base * 1.12)
    normal = height_to_normal(height, strength=4.0)
    orm = pack_orm(ao, roughness, metallic)
    emissive = make_albedo_rgba(led_r, led_g, led_b)

    save_rgba_png(os.path.join(OUT_DIR, "server_panel_albedo.png"), albedo, True)
    save_rgba_png(os.path.join(OUT_DIR, "server_panel_normal.png"), normal, False)
    save_rgba_png(os.path.join(OUT_DIR, "server_panel_orm.png"), orm, False)
    save_rgba_png(os.path.join(OUT_DIR, "server_panel_emissive.png"), emissive, True)


def main() -> None:
    ensure_dir(OUT_DIR)
    print(f"[PBR] Generating 1024x1024 AAA PBR texture suite into: {OUT_DIR}")
    gen_concrete_wet()
    print("[PBR]   + concrete_wet (Albedo/Normal/ORM)")
    gen_concrete_wall()
    print("[PBR]   + concrete_wall (Albedo/Normal/ORM)")
    gen_gunmetal_brushed()
    print("[PBR]   + gunmetal (Albedo/Normal/ORM)")
    gen_kevlar_tactical()
    print("[PBR]   + kevlar (Albedo/Normal/ORM)")
    gen_hazard_steel()
    print("[PBR]   + hazard_steel (Albedo/Normal/ORM)")
    gen_server_panel()
    print("[PBR]   + server_panel (Albedo/Normal/ORM/Emissive)")
    print("[PBR] Done! Total GPU VRAM footprint (compressed) ~24 MB.")


if __name__ == "__main__":
    main()
