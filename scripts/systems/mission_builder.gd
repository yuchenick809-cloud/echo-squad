class_name MissionBuilder
extends Node3D

## Builds Atmospheric AAA Black-Site CQB Environments & 3 Handcrafted Tactical Missions
## Uses shared Blender GLB modular architectural props + 1024px wet PBR concrete floor
## + cinematic Wukong/Modern-Warfare dual-tone lighting (cold moonlight vs warm amber).

const MISSIONS := [
	{
		"code": "M01",
		"title": "M01 // 破门协议",
		"subtitle": "盾兵破门吸火 → 狙击绕侧穿杀重装 → 黑客夺取数据核心",
		"arena_size": Vector2(28.0, 26.0),
		"spawns": [
			{"pos": Vector3(-3.2, 0.0, 9.2), "yaw": 0.0},   # Vanguard
			{"pos": Vector3(0.0, 0.0, 10.2), "yaw": 0.0},   # Spectre
			{"pos": Vector3(3.2, 0.0, 9.2), "yaw": 0.0},    # Phantom
		],
		"walls": [
			# Interior central divider wing with blast door & ballistic glass flank
			{"pos": Vector3(-8.0, 0, 1.5), "yaw": 0.0},
			{"pos": Vector3(-4.0, 0, 1.5), "yaw": 0.0},
			{"pos": Vector3(8.0, 0, 1.5), "yaw": 0.0},
			# Right side flank room wall
			{"pos": Vector3(6.2, 0, -4.5), "yaw": 90.0},
		],
		"doors": [
			{"pos": Vector3(0.0, 0, 1.5), "yaw": 0.0},
		],
		"glass": [
			{"pos": Vector3(4.2, 0, 1.5), "yaw": 0.0},
		],
		"pillars": [
			Vector3(-6.5, 0, 6.2), Vector3(6.5, 0, 6.2),
			Vector3(-6.5, 0, -4.8), Vector3(6.5, 0, -8.5),
		],
		"crates": [
			{"pos": Vector3(-3.2, 0, 5.4), "yaw": 12.0},
			{"pos": Vector3(3.4, 0, 5.2), "yaw": -18.0},
			{"pos": Vector3(-3.5, 0, -2.6), "yaw": 0.0},
			{"pos": Vector3(2.8, 0, -3.2), "yaw": 90.0},
		],
		"barriers": [
			{"pos": Vector3(0.0, 0, 6.0), "yaw": 0.0},
			{"pos": Vector3(-1.5, 0, -6.2), "yaw": 15.0},
		],
		"servers": [
			{"pos": Vector3(-10.5, 0, -3.0), "yaw": 90.0},
			{"pos": Vector3(-10.5, 0, -5.0), "yaw": 90.0},
			{"pos": Vector3(10.5, 0, -2.5), "yaw": -90.0},
			{"pos": Vector3(10.5, 0, -4.5), "yaw": -90.0},
		],
		"enemies": [
			{"type": "rifleman", "pos": Vector3(4.5, 0, 3.8), "yaw": 3.14, "patrol": Vector3(-3.0, 0, 0)},
			{"type": "heavy", "pos": Vector3(0.0, 0, -3.5), "yaw": 3.14, "patrol": Vector3.ZERO},
			{"type": "rifleman", "pos": Vector3(-4.8, 0, -7.2), "yaw": 2.6, "patrol": Vector3(3.0, 0, 0)},
		],
		"cores": [
			{"pos": Vector3(0.0, 0, -8.8), "label": "量子核心 A"},
		],
	},
	{
		"code": "M02",
		"title": "M02 // 交叉火力",
		"subtitle": "黑客 EMP 瘫痪双联哨戒炮 → 盾兵掩护推线 → 同步骇入机房金库",
		"arena_size": Vector2(30.0, 28.0),
		"spawns": [
			{"pos": Vector3(-3.0, 0.0, 10.6), "yaw": 0.0},
			{"pos": Vector3(0.0, 0.0, 11.4), "yaw": 0.0},
			{"pos": Vector3(3.0, 0.0, 10.6), "yaw": 0.0},
		],
		"walls": [
			{"pos": Vector3(-9.5, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(9.5, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(-4.5, 0, -5.0), "yaw": 0.0},
			{"pos": Vector3(4.5, 0, -5.0), "yaw": 0.0},
		],
		"doors": [
			{"pos": Vector3(0.0, 0, -5.0), "yaw": 0.0},
		],
		"glass": [
			{"pos": Vector3(-4.8, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(4.8, 0, 2.0), "yaw": 0.0},
		],
		"pillars": [
			Vector3(-7.0, 0, 6.5), Vector3(7.0, 0, 6.5),
			Vector3(-7.5, 0, -1.5), Vector3(7.5, 0, -1.5),
		],
		"crates": [
			{"pos": Vector3(-2.4, 0, 6.8), "yaw": 8.0},
			{"pos": Vector3(2.4, 0, 6.8), "yaw": -8.0},
			{"pos": Vector3(0.0, 0, -1.0), "yaw": 0.0},
		],
		"barriers": [
			{"pos": Vector3(-5.2, 0, 5.2), "yaw": 25.0},
			{"pos": Vector3(5.2, 0, 5.2), "yaw": -25.0},
		],
		"servers": [
			{"pos": Vector3(-3.0, 0, -1.5), "yaw": 0.0},
			{"pos": Vector3(3.0, 0, -1.5), "yaw": 0.0},
			{"pos": Vector3(-11.2, 0, -8.0), "yaw": 90.0},
			{"pos": Vector3(11.2, 0, -8.0), "yaw": -90.0},
		],
		"enemies": [
			{"type": "turret", "pos": Vector3(-4.8, 0, -1.2), "yaw": 3.14, "patrol": Vector3.ZERO},
			{"type": "turret", "pos": Vector3(4.8, 0, -1.2), "yaw": 3.14, "patrol": Vector3.ZERO},
			{"type": "rifleman", "pos": Vector3(-2.5, 0, -8.5), "yaw": 3.14, "patrol": Vector3(5.0, 0, 0)},
			{"type": "heavy", "pos": Vector3(0.0, 0, -10.2), "yaw": 3.14, "patrol": Vector3.ZERO},
		],
		"cores": [
			{"pos": Vector3(0.0, 0, -8.8), "label": "金库主控核心"},
		],
	},
	{
		"code": "M03",
		"title": "M03 // 零时黑站",
		"subtitle": "终极三轨协同：双路突破黑站机房，12 秒内同时夺取 A / B 双量子核心",
		"arena_size": Vector2(32.0, 30.0),
		"spawns": [
			{"pos": Vector3(-4.0, 0.0, 11.5), "yaw": 0.0},
			{"pos": Vector3(0.0, 0.0, 12.2), "yaw": 0.0},
			{"pos": Vector3(4.0, 0.0, 11.5), "yaw": 0.0},
		],
		"walls": [
			{"pos": Vector3(0.0, 0, -3.5), "yaw": 90.0},
			{"pos": Vector3(0.0, 0, -8.0), "yaw": 90.0},
			{"pos": Vector3(-11.0, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(11.0, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(-2.2, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(2.2, 0, 2.0), "yaw": 0.0},
		],
		"doors": [
			{"pos": Vector3(-6.6, 0, 2.0), "yaw": 0.0},
			{"pos": Vector3(6.6, 0, 2.0), "yaw": 0.0},
		],
		"glass": [
			{"pos": Vector3(0.0, 0, 4.5), "yaw": 90.0},
		],
		"pillars": [
			Vector3(-8.5, 0, 7.5), Vector3(8.5, 0, 7.5),
			Vector3(-8.5, 0, -4.5), Vector3(8.5, 0, -4.5),
		],
		"crates": [
			{"pos": Vector3(-5.2, 0, 7.0), "yaw": 0.0},
			{"pos": Vector3(5.2, 0, 7.0), "yaw": 0.0},
			{"pos": Vector3(-5.0, 0, -2.0), "yaw": 30.0},
			{"pos": Vector3(5.0, 0, -2.0), "yaw": -30.0},
		],
		"barriers": [
			{"pos": Vector3(0.0, 0, 8.0), "yaw": 0.0},
		],
		"servers": [
			{"pos": Vector3(-12.5, 0, -5.0), "yaw": 90.0},
			{"pos": Vector3(-12.5, 0, -7.2), "yaw": 90.0},
			{"pos": Vector3(12.5, 0, -5.0), "yaw": -90.0},
			{"pos": Vector3(12.5, 0, -7.2), "yaw": -90.0},
		],
		"enemies": [
			{"type": "heavy", "pos": Vector3(-6.5, 0, -3.0), "yaw": 3.14, "patrol": Vector3.ZERO},
			{"type": "heavy", "pos": Vector3(6.5, 0, -3.0), "yaw": 3.14, "patrol": Vector3.ZERO},
			{"type": "turret", "pos": Vector3(-3.5, 0, -8.5), "yaw": 2.9, "patrol": Vector3.ZERO},
			{"type": "turret", "pos": Vector3(3.5, 0, -8.5), "yaw": 3.38, "patrol": Vector3.ZERO},
			{"type": "rifleman", "pos": Vector3(0.0, 0, 5.5), "yaw": 3.14, "patrol": Vector3(4.5, 0, 0)},
		],
		"cores": [
			{"pos": Vector3(-7.5, 0, -9.5), "label": "左翼核心 A"},
			{"pos": Vector3(7.5, 0, -9.5), "label": "右翼核心 B"},
		],
	},
]

var _scene_cache: Dictionary = {}
var _level_root: Node3D = null
var _inst_batches: Dictionary = {}
var _static_collider_body: StaticBody3D = null


func _load_cached(path: String) -> PackedScene:
	if not _scene_cache.has(path) and ResourceLoader.exists(path):
		_scene_cache[path] = load(path)
	return _scene_cache.get(path, null)


func setup_environment_and_lighting(parent: Node3D) -> Dictionary:
	"""Creates moody cinematic night black-site lighting (Wukong rim light + Modern Warfare grit)."""
	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	var env := Environment.new()

	# Moody night-rain tactical sky gradient
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.025, 0.045, 0.085)
	sky_mat.sky_horizon_color = Color(0.07, 0.11, 0.17)
	sky_mat.ground_bottom_color = Color(0.02, 0.025, 0.035)
	sky_mat.ground_horizon_color = Color(0.05, 0.075, 0.11)
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.18, 0.25, 0.36)
	env.ambient_light_energy = 0.72
	env.ambient_light_sky_contribution = 0.65
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# ACES Filmic cinema tonemap + subtle color contrast
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.06

	# Selective HDR Glow / Bloom (NVG goggles, lasers, muzzle flashes, server LEDs, echo holograms!)
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.78
	env.glow_strength = 0.92
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 1.12
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Contact Shadow depth (SSAO)
	env.ssao_enabled = true
	env.ssao_radius = 1.5
	env.ssao_intensity = 1.9
	env.ssao_power = 1.4

	# Subtle tactical dust/haze fog
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.11, 0.17)
	env.fog_density = 0.012
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.016
	env.volumetric_fog_albedo = Color(0.32, 0.45, 0.62)
	env.volumetric_fog_anisotropy = 0.58

	world_env.environment = env
	parent.add_child(world_env)

	# Primary Moonlit / Skylight DirectionalLight3D (single orthogonal cascade = 2x faster + sharper inside CQB hall!)
	var sun := DirectionalLight3D.new()
	sun.name = "SkylightMoon"
	sun.light_color = Color(0.68, 0.82, 1.0)
	sun.light_energy = 1.55
	sun.shadow_enabled = true
	sun.shadow_bias = 0.04
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	parent.add_child(sun)

	# Warm rim fill light from opposite angle (separates operator silhouettes like Black Myth: Wukong!)
	var rim := DirectionalLight3D.new()
	rim.name = "WarmRimFill"
	rim.light_color = Color(1.0, 0.68, 0.36)
	rim.light_energy = 0.48
	rim.shadow_enabled = false
	rim.rotation_degrees = Vector3(-28.0, -142.0, 0.0)
	parent.add_child(rim)

	return {"env": world_env, "sun": sun}


func build_mission(mission_idx: int, parent: Node3D) -> Dictionary:
	"""Constructs full mission geometry, props, lights, enemies, doors, glass, and objectives."""
	if is_instance_valid(_level_root):
		_level_root.queue_free()

	var idx := clampi(mission_idx, 0, MISSIONS.size() - 1)
	var cfg: Dictionary = MISSIONS[idx]
	_level_root = Node3D.new()
	_level_root.name = "MissionRoot_%s" % cfg["code"]
	parent.add_child(_level_root)

	_inst_batches.clear()
	_static_collider_body = StaticBody3D.new()
	_static_collider_body.name = "StaticArchitectureColliders"
	_static_collider_body.collision_layer = 1
	_static_collider_body.collision_mask = 0
	_level_root.add_child(_static_collider_body)

	var arena: Vector2 = cfg["arena_size"]
	_build_wet_concrete_floor(_level_root, arena)
	_build_perimeter_walls(_level_root, arena)
	_build_overhead_lights(_level_root, arena)
	_build_reflection_probe(_level_root, arena)

	# Interior architectural walls (GPU Instanced via MultiMeshInstance3D!)
	for w in cfg["walls"]:
		_queue_instanced_prop("res://assets/models/environment/env_wall_segment.glb", w["pos"], w["yaw"], Vector3(4.0, 3.8, 0.46))

	# Structural columns
	for p_pos in cfg["pillars"]:
		_queue_instanced_prop("res://assets/models/environment/env_pillar.glb", p_pos, 0.0, Vector3(0.86, 3.85, 0.86))

	# Waist-high military cover crates
	for c in cfg["crates"]:
		_queue_instanced_prop("res://assets/models/environment/env_cover_crate.glb", c["pos"], c["yaw"], Vector3(1.48, 1.15, 1.04))

	# Concrete Jersey barriers
	for b in cfg["barriers"]:
		_queue_instanced_prop("res://assets/models/environment/env_jersey_barrier.glb", b["pos"], b["yaw"], Vector3(2.40, 1.12, 0.74))

	# Cyber-Ops Server Racks
	for sv in cfg["servers"]:
		_queue_instanced_prop("res://assets/models/environment/env_server_rack.glb", sv["pos"], sv["yaw"], Vector3(1.08, 2.42, 1.00))

	# Flush all repeated environment props into GPU-instanced MultiMeshInstance3D batches!
	_flush_multimesh_batches(_level_root)

	# Articulated Blast Doors
	var doors: Array[BlastDoor] = []
	for d in cfg["doors"]:
		var door := BlastDoor.new()
		_level_root.add_child(door)
		door.setup(d["pos"], d["yaw"])
		doors.append(door)

	# Shatterable Ballistic Glass Walls
	var glass_walls: Array[BallisticGlassWall] = []
	for g in cfg["glass"]:
		var gw := BallisticGlassWall.new()
		_level_root.add_child(gw)
		gw.setup(g["pos"], g["yaw"])
		glass_walls.append(gw)

	# Hostile Units
	var enemies: Array[EnemyUnit] = []
	for e in cfg["enemies"]:
		var eu := EnemyUnit.new()
		_level_root.add_child(eu)
		eu.setup(e["type"], e["pos"], e["yaw"], e["patrol"])
		enemies.append(eu)

	# Mission Objective Quantum Data Cores
	var cores: Array[DataCoreObjective] = []
	for co in cfg["cores"]:
		var dc := DataCoreObjective.new()
		_level_root.add_child(dc)
		dc.setup(co["pos"], co["label"])
		cores.append(dc)

	return {
		"config": cfg,
		"doors": doors,
		"glass": glass_walls,
		"enemies": enemies,
		"cores": cores,
		"spawns": cfg["spawns"],
	}


func _build_wet_concrete_floor(root: Node3D, arena: Vector2) -> void:
	var body := StaticBody3D.new()
	body.name = "WetConcreteFloor"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)

	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(arena.x + 2.0, 0.5, arena.y + 2.0)
	col.shape = box
	col.position = Vector3(0, -0.25, 0)
	body.add_child(col)

	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(arena.x + 1.0, arena.y + 1.0)
	mi.mesh = plane

	# Native Godot 4 ORMMaterial3D using our Blender-baked 1024px Wet Concrete Albedo/Normal/ORM!
	var mat := ORMMaterial3D.new()
	if ResourceLoader.exists("res://assets/textures/pbr/concrete_wet_albedo.png"):
		mat.albedo_texture = load("res://assets/textures/pbr/concrete_wet_albedo.png")
		mat.normal_enabled = true
		mat.normal_texture = load("res://assets/textures/pbr/concrete_wet_normal.png")
		mat.normal_scale = 1.15
		mat.orm_texture = load("res://assets/textures/pbr/concrete_wet_orm.png")
	else:
		mat.albedo_color = Color(0.18, 0.20, 0.24)
	mat.uv1_scale = Vector3(arena.x * 0.16, arena.y * 0.16, 1.0)
	mat.albedo_color = Color(0.86, 0.90, 0.96)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)


func _build_perimeter_walls(_root: Node3D, arena: Vector2) -> void:
	var hx := arena.x * 0.5
	var hz := arena.y * 0.5
	var seg := 4.0

	var nx := int(ceil(arena.x / seg))
	for i in range(nx):
		var x := -hx + seg * 0.5 + i * seg
		_queue_instanced_prop("res://assets/models/environment/env_wall_segment.glb", Vector3(x, 0, -hz), 0.0, Vector3(seg, 3.8, 0.46))
		_queue_instanced_prop("res://assets/models/environment/env_wall_segment.glb", Vector3(x, 0, hz), 180.0, Vector3(seg, 3.8, 0.46))

	var nz := int(ceil(arena.y / seg))
	for j in range(nz):
		var z := -hz + seg * 0.5 + j * seg
		_queue_instanced_prop("res://assets/models/environment/env_wall_segment.glb", Vector3(-hx, 0, z), 90.0, Vector3(seg, 3.8, 0.46))
		_queue_instanced_prop("res://assets/models/environment/env_wall_segment.glb", Vector3(hx, 0, z), -90.0, Vector3(seg, 3.8, 0.46))


func _build_overhead_lights(root: Node3D, arena: Vector2) -> void:
	"""Strategic dual-tone tactical lights (cool blue lobby + warm amber combat zone + cyan vault)."""
	var light_specs := [
		{"pos": Vector3(-5.5, 3.9, 7.2), "col": Color(0.68, 0.85, 1.0), "energy": 3.4},
		{"pos": Vector3(5.5, 3.9, 7.2), "col": Color(0.68, 0.85, 1.0), "energy": 3.4},
		{"pos": Vector3(0.0, 3.9, 0.0), "col": Color(1.0, 0.72, 0.36), "energy": 4.2},
		{"pos": Vector3(-6.5, 3.9, -6.5), "col": Color(1.0, 0.65, 0.32), "energy": 3.6},
		{"pos": Vector3(6.5, 3.9, -6.5), "col": Color(0.35, 0.82, 1.0), "energy": 3.8},
	]
	for spec in light_specs:
		var pos: Vector3 = spec["pos"]
		if absf(pos.x) > arena.x * 0.45 or absf(pos.z) > arena.y * 0.45:
			continue
		_queue_instanced_prop("res://assets/models/environment/env_ceiling_light.glb", pos + Vector3(0, 0.25, 0), 0.0, Vector3.ZERO, false)
		var spot := SpotLight3D.new()
		spot.position = pos
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		spot.light_color = spec["col"]
		spot.light_energy = spec["energy"]
		spot.spot_range = 15.0
		spot.spot_angle = 62.0
		spot.spot_attenuation = 1.3
		spot.shadow_enabled = false
		root.add_child(spot)


func _build_reflection_probe(root: Node3D, arena: Vector2) -> void:
	var rp := ReflectionProbe.new()
	rp.name = "HallReflectionProbe"
	rp.position = Vector3(0, 2.2, 0)
	rp.size = Vector3(arena.x + 2.0, 7.0, arena.y + 2.0)
	rp.intensity = 0.80
	rp.update_mode = ReflectionProbe.UPDATE_ONCE
	rp.box_projection = true
	root.add_child(rp)


func _queue_instanced_prop(glb_path: String, pos: Vector3, yaw_deg: float, box_size: Vector3, cast_shadows: bool = true) -> void:
	var xform := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos)
	if not _inst_batches.has(glb_path):
		_inst_batches[glb_path] = {"xforms": [], "shadows": cast_shadows}
	_inst_batches[glb_path]["xforms"].append(xform)

	if box_size != Vector3.ZERO and is_instance_valid(_static_collider_body):
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = box_size
		col.shape = box
		col.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw_deg)), pos + Vector3(0.0, box_size.y * 0.5, 0.0))
		_static_collider_body.add_child(col)


func _flush_multimesh_batches(root: Node3D) -> void:
	"""Converts all repeated static environment props into GPU-instanced MultiMeshInstance3D batches!"""
	for glb_path in _inst_batches.keys():
		var batch: Dictionary = _inst_batches[glb_path]
		var xforms: Array = batch["xforms"]
		if xforms.is_empty():
			continue
		var packed := _load_cached(glb_path)
		if packed == null:
			continue
		var tmp := packed.instantiate()
		var meshes := _find_all_mesh_instances(tmp)
		for mi in meshes:
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "Batch_%s" % mi.name
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if batch["shadows"] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mi.mesh.duplicate(false)
			mm.instance_count = xforms.size()
			var local_xform := _get_relative_transform(tmp, mi)
			for i in range(xforms.size()):
				mm.set_instance_transform(i, (xforms[i] as Transform3D) * local_xform)
			mmi.multimesh = mm
			root.add_child(mmi)
		tmp.queue_free()


func _find_all_mesh_instances(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		out.append(node as MeshInstance3D)
	for c in node.get_children():
		out.append_array(_find_all_mesh_instances(c))
	return out


func _get_relative_transform(root: Node, target: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var cur: Node = target
	while cur != null and cur != root:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf
