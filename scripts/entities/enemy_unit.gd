class_name EnemyUnit
extends CharacterBody3D

## Hostile PMC & Automated Sentry Units with Deterministic Time-Loop Reset
## Archetypes:
##   - "rifleman": Agile PMC Trooper, bursts with crimson laser sight
##   - "heavy":    Juggernaut Suppression Gunner (80% frontal armor -> flank glowing rear weakpoint!)
##   - "turret":   Dual-Barrel Automated Sentry (sweeping laser scanner, disabled by EMP or AP Rail!)

signal enemy_fired(enemy: EnemyUnit, muzzle: Vector3, target: Vector3, damage: float)
signal enemy_killed(enemy: EnemyUnit)

var enemy_type: String = "rifleman"
var spawn_pos: Vector3 = Vector3.ZERO
var spawn_yaw: float = 0.0
var patrol_offset: Vector3 = Vector3.ZERO

var max_hp: float = 90.0
var hp: float = 90.0
var is_alive: bool = true
var stun_timer: float = 0.0
var emp_timer: float = 0.0
var alert_level: float = 0.0

var _fire_cd: float = 0.0
var _sweep_phase: float = 0.0
var _patrol_phase: float = 0.0
var _anim_phase: float = 0.0

var _visual_root: Node3D
var _turret_yaw_node: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _muzzle_point: Node3D
var _laser_mesh: MeshInstance3D
var _laser_mat: ShaderMaterial
var _hp_bar_bg: MeshInstance3D
var _hp_bar_fill: MeshInstance3D
var _status_light: OmniLight3D


func setup(e_type: String, start_pos: Vector3, start_yaw: float, p_offset: Vector3 = Vector3.ZERO) -> void:
	enemy_type = e_type
	spawn_pos = start_pos
	spawn_yaw = start_yaw
	patrol_offset = p_offset

	match enemy_type:
		"rifleman":
			max_hp = 85.0
		"heavy":
			max_hp = 190.0
		"turret":
			max_hp = 140.0
	hp = max_hp

	# Layer 2 = Enemies, collide with Layer 1 (Environment)
	collision_layer = 2
	collision_mask = 1

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.44 if enemy_type != "rifleman" else 0.36
	cap.height = 1.6 if enemy_type == "turret" else (2.05 if enemy_type == "heavy" else 1.80)
	col.shape = cap
	col.position = Vector3(0, cap.height * 0.5, 0)
	add_child(col)

	_visual_root = Node3D.new()
	add_child(_visual_root)

	var model_path := "res://assets/models/enemies/enemy_%s.glb" % enemy_type
	if ResourceLoader.exists(model_path):
		var packed: PackedScene = load(model_path)
		if packed:
			var inst := packed.instantiate()
			_visual_root.add_child(inst)
			_turret_yaw_node = inst.find_child("TurretYaw", true, false) as Node3D
			_leg_l = inst.find_child("Leg_L", true, false) as Node3D
			_leg_r = inst.find_child("Leg_R", true, false) as Node3D
			_muzzle_point = inst.find_child("MuzzlePoint", true, false) as Node3D

	_setup_laser()
	_setup_hp_bar()
	reset_to_spawn()


func _setup_laser() -> void:
	_laser_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.014 if enemy_type == "turret" else 0.010
	cyl.bottom_radius = 0.014 if enemy_type == "turret" else 0.010
	cyl.height = 1.0
	cyl.radial_segments = 6
	_laser_mesh.mesh = cyl
	_laser_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_laser_mat = ShaderMaterial.new()
	_laser_mat.shader = load("res://shaders/tactical_laser.gdshader")
	_laser_mat.set_shader_parameter("beam_color", Color(1.0, 0.12, 0.12))
	_laser_mat.set_shader_parameter("intensity", 4.6)
	_laser_mat.set_shader_parameter("beam_alpha", 0.62)
	_laser_mesh.material_override = _laser_mat
	add_child(_laser_mesh)

	_status_light = OmniLight3D.new()
	_status_light.light_color = Color(1.0, 0.15, 0.12)
	_status_light.light_energy = 0.85
	_status_light.omni_range = 3.2
	_status_light.shadow_enabled = false
	_status_light.position = Vector3(0, 1.85, 0)
	add_child(_status_light)


func _setup_hp_bar() -> void:
	var bg_m := QuadMesh.new()
	bg_m.size = Vector2(0.85, 0.09)
	_hp_bar_bg = MeshInstance3D.new()
	_hp_bar_bg.mesh = bg_m
	_hp_bar_bg.position = Vector3(0, 2.38 if enemy_type == "heavy" else 2.15, 0)
	_hp_bar_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bg_mat := StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	bg_mat.albedo_color = Color(0.05, 0.06, 0.08, 0.85)
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hp_bar_bg.material_override = bg_mat
	add_child(_hp_bar_bg)

	var fill_m := QuadMesh.new()
	fill_m.size = Vector2(0.81, 0.055)
	_hp_bar_fill = MeshInstance3D.new()
	_hp_bar_fill.mesh = fill_m
	_hp_bar_fill.position = Vector3(0, 2.38 if enemy_type == "heavy" else 2.15, 0)
	_hp_bar_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_mat := StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	f_mat.albedo_color = Color(1.0, 0.18, 0.18)
	f_mat.emission_enabled = true
	f_mat.emission = Color(1.0, 0.15, 0.15)
	f_mat.emission_energy_multiplier = 2.0
	f_mat.no_depth_test = true
	_hp_bar_fill.material_override = f_mat
	add_child(_hp_bar_fill)


func reset_to_spawn() -> void:
	global_position = spawn_pos
	rotation = Vector3(0.0, spawn_yaw, 0.0)
	velocity = Vector3.ZERO
	hp = max_hp
	is_alive = true
	stun_timer = 0.0
	emp_timer = 0.0
	alert_level = 0.0
	_fire_cd = 0.35
	_sweep_phase = 0.0
	_patrol_phase = 0.0
	_anim_phase = 0.0
	_visual_root.rotation = Vector3.ZERO
	_visual_root.position = Vector3.ZERO
	if _turret_yaw_node:
		_turret_yaw_node.rotation = Vector3.ZERO
	_laser_mesh.visible = true
	_status_light.visible = true
	_status_light.light_color = Color(1.0, 0.15, 0.12)
	_update_hp_bar()


func get_muzzle_global_pos() -> Vector3:
	if is_instance_valid(_muzzle_point):
		return _muzzle_point.global_position
	return global_position + Vector3(0, 1.35, 0)


func apply_stun(duration: float) -> void:
	if not is_alive:
		return
	stun_timer = maxf(stun_timer, duration)


func apply_emp(duration: float) -> void:
	if not is_alive:
		return
	if enemy_type == "turret":
		emp_timer = maxf(emp_timer, duration)
	else:
		stun_timer = maxf(stun_timer, duration * 0.45)


func take_damage(amount: float, hit_from: Vector3, armor_piercing: bool, audio: AudioManager) -> Dictionary:
	"""Returns {killed: bool, crit: bool, deflected: bool}."""
	if not is_alive:
		return {"killed": false, "crit": false, "deflected": false}

	var dmg := amount
	var is_crit := false
	var deflected := false

	# Heavy Gunner Directional Armor & Rear Weakpoint mechanic (encourages Echo flanking!)
	if enemy_type == "heavy" and not armor_piercing:
		var to_shooter := (hit_from - global_position)
		to_shooter.y = 0.0
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		var dot_val := to_shooter.normalized().dot(fwd.normalized())
		if dot_val > 0.22:
			# Hit heavy frontal juggernaut armor!
			dmg *= 0.22
			deflected = true
			if audio:
				audio.play_sfx("shield_clang", -5.0, 0.12)
		elif dot_val < -0.25:
			# Flanked rear glowing crimson core! MASSIVE 2.6x CRIT!
			dmg *= 2.6
			is_crit = true
	elif enemy_type == "turret" and not armor_piercing and emp_timer <= 0.0:
		dmg *= 0.35
		deflected = true
	elif enemy_type == "turret" and emp_timer > 0.0:
		dmg *= 2.0
		is_crit = true

	hp -= dmg
	if hp <= 0.0:
		hp = 0.0
		is_alive = false
		_laser_mesh.visible = false
		_status_light.visible = false
		if enemy_type == "turret":
			_visual_root.rotation = Vector3(0.42, 0.0, 0.35)
		else:
			_visual_root.rotation = Vector3(-1.45, 0.0, -0.18)
			_visual_root.position = Vector3(0.0, 0.24, 0.0)
		_update_hp_bar()
		enemy_killed.emit(self)
		return {"killed": true, "crit": is_crit, "deflected": deflected}

	_update_hp_bar()
	return {"killed": false, "crit": is_crit, "deflected": deflected}


func _update_hp_bar() -> void:
	var show_bar := is_alive and hp < max_hp
	_hp_bar_bg.visible = show_bar
	_hp_bar_fill.visible = show_bar
	if show_bar:
		var ratio := clampf(hp / max_hp, 0.0, 1.0)
		_hp_bar_fill.scale.x = maxf(ratio, 0.02)


func step_ai(dt: float, operators: Array, audio: AudioManager) -> void:
	if not is_alive:
		return

	_fire_cd = maxf(_fire_cd - dt, 0.0)

	# EMP / Flashbang Disabled State
	if emp_timer > 0.0 or stun_timer > 0.0:
		emp_timer = maxf(emp_timer - dt, 0.0)
		stun_timer = maxf(stun_timer - dt, 0.0)
		_laser_mesh.visible = false
		_status_light.light_color = Color(0.2, 0.85, 1.0) if emp_timer > 0.0 else Color(1.0, 0.85, 0.2)
		_status_light.light_energy = 2.0 * absf(sin(Time.get_ticks_msec() * 0.02))
		return

	_status_light.light_color = Color(1.0, 0.14, 0.12)
	_status_light.light_energy = 0.9

	# Acquire best visible operator (VANGUARD with raised shield draws extra aggro!)
	var best_op: OperatorUnit = null
	var best_score := 9999.0
	var max_sight := 24.0 if enemy_type == "turret" else 20.0

	for op in operators:
		if not is_instance_valid(op) or not op.is_alive:
			continue
		var dist := global_position.distance_to(op.global_position)
		if dist > max_sight:
			continue
		if not _has_line_of_sight(op):
			continue
		# Vanguard Shield acts as tactical aggro magnet!
		var aggro_bias := -5.5 if (op.op_type == "vanguard" and op.shield_raised) else 0.0
		var score := dist + aggro_bias
		if score < best_score:
			best_score = score
			best_op = op

	if best_op:
		alert_level = minf(alert_level + dt * 3.5, 1.0)
		var to_t := best_op.global_position - global_position
		var desired_yaw := atan2(-to_t.x, -to_t.z)
		var turn_spd := 2.4 if enemy_type == "heavy" else (3.6 if enemy_type == "turret" else 6.8)
		rotation.y = lerp_angle(rotation.y, desired_yaw, minf(dt * turn_spd, 1.0))

		# Check facing alignment before firing
		var aim_err := absf(angle_difference(rotation.y, desired_yaw))
		if aim_err < 0.24 and _fire_cd <= 0.0:
			_fire_at(best_op, audio)
		velocity = Vector3.ZERO
	else:
		alert_level = maxf(alert_level - dt * 0.8, 0.0)
		if enemy_type == "turret":
			_sweep_phase += dt * 1.15
			rotation.y = spawn_yaw + sin(_sweep_phase) * 0.82
		elif patrol_offset.length_squared() > 0.25:
			_patrol_phase += dt * 0.55
			var target_pt := spawn_pos + patrol_offset * (0.5 + 0.5 * sin(_patrol_phase))
			var delta_p := target_pt - global_position
			delta_p.y = 0.0
			if delta_p.length() > 0.2:
				var dir := delta_p.normalized()
				rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(dt * 5.0, 1.0))
				velocity.x = dir.x * 2.2
				velocity.z = dir.z * 2.2
				move_and_slide()
			else:
				velocity = Vector3.ZERO

	# Animate walking legs for patrolling PMC troopers
	var spd := Vector2(velocity.x, velocity.z).length()
	if _leg_l and _leg_r:
		if spd > 0.2:
			_anim_phase += dt * spd * 2.2
			var st := sin(_anim_phase) * 0.45
			_leg_l.rotation.x = st
			_leg_r.rotation.x = -st
		else:
			_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, minf(dt * 8.0, 1.0))
			_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, minf(dt * 8.0, 1.0))

	_update_laser_beam(best_op != null)


func _has_line_of_sight(op: OperatorUnit) -> bool:
	var origin := global_position + Vector3(0, 1.4, 0)
	var target := op.global_position + Vector3(0, 1.25, 0)
	var query := PhysicsRayQueryParameters3D.create(origin, target)
	query.collision_mask = 1  # Blocked by solid walls & closed blast doors (not transparent glass!)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty()


func _fire_at(target_op: OperatorUnit, audio: AudioManager) -> void:
	var muzzle := get_muzzle_global_pos()
	var aim_pos := target_op.global_position + Vector3(0, 1.15, 0)
	var dmg := 20.0
	match enemy_type:
		"rifleman":
			_fire_cd = 0.46
			dmg = 22.0
			if audio:
				audio.play_sfx("rifle", -7.0)
		"heavy":
			_fire_cd = 0.22
			dmg = 19.0
			if audio:
				audio.play_sfx("heavy", -5.5)
		"turret":
			_fire_cd = 0.24
			dmg = 24.0
			if audio:
				audio.play_sfx("heavy", -6.0, 0.10)
	enemy_fired.emit(self, muzzle, aim_pos, dmg)


func _update_laser_beam(locked: bool) -> void:
	_laser_mesh.visible = true
	var start := get_muzzle_global_pos()
	var fwd := -global_transform.basis.z
	var end := start + fwd * 18.0
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.collision_mask = 1 | 8  # Hits walls or operators
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.size() > 0:
		end = hit["position"]

	var dist := maxf(start.distance_to(end), 0.1)
	_laser_mesh.global_position = start + (end - start) * 0.5
	var up_ref := Vector3.UP if absf(fwd.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	_laser_mesh.look_at(end, up_ref)
	_laser_mesh.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_laser_mesh.scale = Vector3(1.0, dist, 1.0)
	_laser_mat.set_shader_parameter("intensity", 7.2 if locked else 3.8)
