class_name OperatorUnit
extends CharacterBody3D

## Playable & Time-Echo Specialist Operator (Third-Person Articulated Character)
## Supports:
##   - VANGUARD (Ballistic Shield + PDW + Concussion Breach Charge)
##   - SPECTRE  (Suppressed Armor-Piercing Sniper + Piercing Pulse Shot)
##   - PHANTOM  (Suppressed SMG + EMP Turret/Door Disable + Data Core Hacker)
##   - Seamless Past-Self Hologram Overlay + Causality Paradox Saved Overwatch AI!

signal fired_shot(op: OperatorUnit, muzzle: Vector3, target: Vector3, damage: float, armor_piercing: bool, color: Color)
signal used_ability(op: OperatorUnit, ability_type: String, pos: Vector3)
signal died(op: OperatorUnit)
signal paradox_saved(op: OperatorUnit)

var track_index: int = 0
var op_type: String = "vanguard"
var track_color: Color = Color(0.14, 0.88, 1.0)
var spawn_pos: Vector3 = Vector3.ZERO
var spawn_yaw: float = 0.0

var is_echo: bool = false
var is_alive: bool = true
var is_overwatch_ai: bool = false
var shield_raised: bool = false
var is_aiming: bool = false
var is_hacking: bool = false

var max_hp: float = 100.0
var hp: float = 100.0

var _fire_cd: float = 0.0
var _ability_cd: float = 0.0
var _dodge_cd: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_dir: Vector3 = Vector3.ZERO
var _step_timer: float = 0.0
var _anim_phase: float = 0.0
var _recoil_kick: float = 0.0
var _paradox_triggered: bool = false

# Model rig references
var _visual_root: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _torso: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _weapon: Node3D
var _shield_node: Node3D
var _muzzle_point: Node3D

var _laser_mesh: MeshInstance3D
var _echo_shader_mat: ShaderMaterial
var _shield_base_pos: Vector3 = Vector3.ZERO
var _weapon_base_pos: Vector3 = Vector3.ZERO


func setup(t_idx: int, meta: Dictionary, start_pos: Vector3, start_yaw: float) -> void:
	track_index = t_idx
	op_type = meta["id"]
	track_color = meta["color"]
	spawn_pos = start_pos
	spawn_yaw = start_yaw

	match op_type:
		"vanguard":
			max_hp = 145.0
		"spectre":
			max_hp = 95.0
		"phantom":
			max_hp = 100.0
	hp = max_hp

	# Collision setup: Layer 8 = Operators, Collide with Layer 1 (Walls/Doors) + 2 (Enemies)
	collision_layer = 8
	collision_mask = 1 | 2

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.78
	col.shape = cap
	col.position = Vector3(0, 0.89, 0)
	add_child(col)

	# Load high-detail Blender GLB
	_visual_root = Node3D.new()
	_visual_root.name = "VisualRoot"
	add_child(_visual_root)

	var model_path: String = meta["model"]
	if ResourceLoader.exists(model_path):
		var packed: PackedScene = load(model_path)
		if packed:
			var inst := packed.instantiate()
			_visual_root.add_child(inst)
			_bind_rig_nodes(inst)
	else:
		_build_fallback_mesh()

	_setup_tactical_laser()
	_setup_echo_shader()
	reset_to_spawn(false)


func _bind_rig_nodes(root: Node) -> void:
	_leg_l = root.find_child("Leg_L", true, false) as Node3D
	_leg_r = root.find_child("Leg_R", true, false) as Node3D
	_torso = root.find_child("Torso", true, false) as Node3D
	_arm_l = root.find_child("Arm_L", true, false) as Node3D
	_arm_r = root.find_child("Arm_R", true, false) as Node3D
	_weapon = root.find_child("Weapon", true, false) as Node3D
	_shield_node = root.find_child("BallisticShield", true, false) as Node3D
	_muzzle_point = root.find_child("MuzzlePoint", true, false) as Node3D

	if _shield_node:
		_shield_base_pos = _shield_node.position
	if _weapon:
		_weapon_base_pos = _weapon.position


func _build_fallback_mesh() -> void:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.3
	cap.height = 1.75
	mi.mesh = cap
	mi.position = Vector3(0, 0.88, 0)
	_visual_root.add_child(mi)


func _setup_tactical_laser() -> void:
	_laser_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.008
	cyl.bottom_radius = 0.008
	cyl.height = 1.0
	cyl.radial_segments = 6
	_laser_mesh.mesh = cyl
	_laser_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/tactical_laser.gdshader")
	mat.set_shader_parameter("beam_color", track_color)
	mat.set_shader_parameter("intensity", 3.6)
	mat.set_shader_parameter("beam_alpha", 0.45)
	_laser_mesh.material_override = mat
	add_child(_laser_mesh)


func _setup_echo_shader() -> void:
	_echo_shader_mat = ShaderMaterial.new()
	_echo_shader_mat.shader = load("res://shaders/echo_hologram.gdshader")
	_echo_shader_mat.set_shader_parameter("echo_color", track_color)
	_echo_shader_mat.set_shader_parameter("rim_strength", 2.4)
	_echo_shader_mat.set_shader_parameter("glitch_pulse", 0.0)


func set_echo_mode(echo_enabled: bool) -> void:
	is_echo = echo_enabled
	_apply_overlay_recursive(_visual_root, _echo_shader_mat if echo_enabled else null)


func _apply_overlay_recursive(node: Node, overlay: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_overlay = overlay
	for c in node.get_children():
		_apply_overlay_recursive(c, overlay)


func reset_to_spawn(as_echo: bool) -> void:
	global_position = spawn_pos
	rotation = Vector3(0.0, spawn_yaw, 0.0)
	velocity = Vector3.ZERO
	hp = max_hp
	is_alive = true
	is_overwatch_ai = false
	shield_raised = false
	is_aiming = false
	is_hacking = false
	_fire_cd = 0.0
	_ability_cd = 0.0
	_dodge_cd = 0.0
	_dodge_timer = 0.0
	_recoil_kick = 0.0
	_paradox_triggered = false
	_visual_root.rotation = Vector3.ZERO
	_visual_root.position = Vector3.ZERO
	visible = true
	set_echo_mode(as_echo)
	if _echo_shader_mat:
		_echo_shader_mat.set_shader_parameter("glitch_pulse", 0.0)


func get_muzzle_global_pos() -> Vector3:
	if is_instance_valid(_muzzle_point):
		return _muzzle_point.global_position
	return global_position + Vector3(0, 1.38, 0) + (-global_transform.basis.z * 0.75)


func get_ability_cooldown_ratio() -> float:
	var max_cd := _get_max_ability_cd()
	return clampf(_ability_cd / max_cd, 0.0, 1.0)


func _get_max_ability_cd() -> float:
	match op_type:
		"vanguard":
			return 4.5
		"spectre":
			return 4.0
		_:
			return 4.5


func step_simulation(dt: float, inp: Dictionary, enemies: Array, prev_death_tick: int, current_tick: int, audio: AudioManager) -> void:
	if not is_alive:
		_laser_mesh.visible = false
		return

	_fire_cd = maxf(_fire_cd - dt, 0.0)
	_ability_cd = maxf(_ability_cd - dt, 0.0)
	_dodge_cd = maxf(_dodge_cd - dt, 0.0)
	_recoil_kick = lerpf(_recoil_kick, 0.0, minf(dt * 14.0, 1.0))

	# Check CAUSALITY PARADOX SAVED!
	# If this past-self died at prev_death_tick in an earlier run, and is STILL ALIVE now -> PARADOX SAVED!
	if is_echo and prev_death_tick > 0 and not _paradox_triggered and current_tick >= prev_death_tick:
		_paradox_triggered = true
		is_overwatch_ai = true
		if _echo_shader_mat:
			_echo_shader_mat.set_shader_parameter("glitch_pulse", 1.0)
		paradox_saved.emit(self)

	# Fade glitch pulse back smoothly
	if _echo_shader_mat:
		var gp: float = _echo_shader_mat.get_shader_parameter("glitch_pulse")
		if gp > 0.005:
			_echo_shader_mat.set_shader_parameter("glitch_pulse", maxf(gp - dt * 1.6, 0.0))

	# If past-self ran out of recorded input frames after surviving a paradox, run Smart Overwatch AI!
	var effective_inp := inp
	if is_echo and (inp.is_empty() or is_overwatch_ai):
		effective_inp = _compute_overwatch_input(enemies)

	var mx: float = effective_inp.get("mx", 0.0)
	var mz: float = effective_inp.get("mz", 0.0)
	var aim_yaw: float = effective_inp.get("yaw", rotation.y)
	var fire: bool = effective_inp.get("fire", false)
	var alt: bool = effective_inp.get("alt", false)
	var ability_req: bool = effective_inp.get("ability", false)
	var dodge_req: bool = effective_inp.get("dodge", false)
	is_hacking = effective_inp.get("interact", false)

	is_aiming = alt
	shield_raised = (op_type == "vanguard" and alt)

	# Smooth yaw facing toward aim direction
	rotation.y = lerp_angle(rotation.y, aim_yaw, minf(dt * 18.0, 1.0))

	# Tactical Dodge / Dash (Wukong-inspired crisp burst!)
	if dodge_req and _dodge_cd <= 0.0 and _dodge_timer <= 0.0:
		var move_v := Vector3(mx, 0.0, mz)
		if move_v.length_squared() < 0.05:
			move_v = -global_transform.basis.z
		_dodge_dir = move_v.normalized()
		_dodge_timer = 0.22
		_dodge_cd = 1.65

	var base_speed := 5.6
	match op_type:
		"vanguard":
			base_speed = 4.5 if not shield_raised else 3.2
		"spectre":
			base_speed = 5.4 if not is_aiming else 3.4
		"phantom":
			base_speed = 6.3 if not is_aiming else 4.2

	var desired_vel := Vector3.ZERO
	if _dodge_timer > 0.0:
		_dodge_timer -= dt
		desired_vel = _dodge_dir * 12.2
	else:
		var move_v := Vector3(mx, 0.0, mz)
		if move_v.length_squared() > 1.0:
			move_v = move_v.normalized()
		desired_vel = move_v * base_speed

	velocity.x = lerpf(velocity.x, desired_vel.x, minf(dt * 16.0, 1.0))
	velocity.z = lerpf(velocity.z, desired_vel.z, minf(dt * 16.0, 1.0))
	if not is_on_floor():
		velocity.y -= 24.0 * dt
	else:
		velocity.y = 0.0
	move_and_slide()

	# Weapon fire
	if fire and _fire_cd <= 0.0 and _dodge_timer <= 0.0:
		_perform_fire(effective_inp, audio)

	# Tactical Signature Ability (Q)
	if ability_req and _ability_cd <= 0.0:
		_ability_cd = _get_max_ability_cd()
		match op_type:
			"vanguard":
				used_ability.emit(self, "breach_flash", global_position + (-global_transform.basis.z * 2.4))
			"spectre":
				# Instant hyper-velocity armor-piercing rail shot!
				var aim_pt: Vector3 = effective_inp.get("aim_pt", get_muzzle_global_pos() + (-global_transform.basis.z * 35.0))
				_recoil_kick = 0.16
				fired_shot.emit(self, get_muzzle_global_pos(), aim_pt, 165.0, true, Color(0.25, 1.0, 0.55))
				used_ability.emit(self, "rail_shot", get_muzzle_global_pos())
			"phantom":
				used_ability.emit(self, "emp_pulse", global_position)

	# Procedural AAA Articulated Animation (legs stride, torso lean, shield brace, weapon recoil)
	_update_procedural_animation(dt, audio)
	_update_laser_sight(effective_inp)


func _perform_fire(inp: Dictionary, audio: AudioManager) -> void:
	var muzzle := get_muzzle_global_pos()
	var aim_pt: Vector3 = inp.get("aim_pt", muzzle + (-global_transform.basis.z * 35.0))
	var dmg := 34.0
	var ap := false
	var tracer_col := track_color

	match op_type:
		"vanguard":
			_fire_cd = 0.22
			dmg = 28.0
			_recoil_kick = 0.06
			if audio:
				audio.play_sfx("smg", -5.0)
		"spectre":
			_fire_cd = 0.85
			dmg = 115.0
			ap = true  # Sniper penetrates glass & light cover!
			_recoil_kick = 0.14
			tracer_col = Color(0.35, 1.0, 0.62)
			if audio:
				audio.play_sfx("sniper", -2.5)
		"phantom":
			_fire_cd = 0.13
			dmg = 24.0
			_recoil_kick = 0.045
			tracer_col = Color(1.0, 0.78, 0.28)
			if audio:
				audio.play_sfx("smg", -6.5)

	fired_shot.emit(self, muzzle, aim_pt, dmg, ap, tracer_col)


func _compute_overwatch_input(enemies: Array) -> Dictionary:
	var nearest: Node3D = null
	var best_d := 22.0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive:
			var d := global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				nearest = e
	if nearest:
		var to_e := nearest.global_position - global_position
		var yaw := atan2(-to_e.x, -to_e.z)
		return {
			"mx": 0.0, "mz": 0.0, "yaw": yaw,
			"fire": true, "alt": (op_type == "vanguard"),
			"ability": false, "interact": false, "dodge": false,
			"aim_pt": nearest.global_position + Vector3(0, 1.25, 0),
		}
	return {"mx": 0.0, "mz": 0.0, "yaw": rotation.y, "fire": false, "alt": (op_type == "vanguard")}


func take_damage(amount: float, from_pos: Vector3, audio: AudioManager) -> bool:
	"""Returns true if blocked by Ballistic Shield."""
	if not is_alive:
		return false
	if _dodge_timer > 0.04:
		return true  # Crisp dodge i-frames!

	# Vanguard Directional Ballistic Shield check!
	if op_type == "vanguard":
		var to_attacker := (from_pos - global_position)
		to_attacker.y = 0.0
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		var cone := 0.34 if shield_raised else 0.70  # Raised shield blocks huge 140° frontal arc!
		if to_attacker.normalized().dot(fwd.normalized()) > cone:
			if audio:
				audio.play_sfx("shield_clang", -4.0, 0.14)
			return true

	hp -= amount
	if hp <= 0.0:
		hp = 0.0
		is_alive = false
		_visual_root.rotation = Vector3(-1.42, 0.0, 0.25)
		_visual_root.position = Vector3(0.0, 0.22, 0.0)
		_laser_mesh.visible = false
		died.emit(self)
	return false


func _update_procedural_animation(dt: float, audio: AudioManager) -> void:
	var spd := Vector2(velocity.x, velocity.z).length()
	if spd > 0.35:
		_anim_phase += dt * spd * 2.15
		_step_timer -= dt
		if _step_timer <= 0.0 and not is_echo and audio:
			_step_timer = clampf(1.8 / maxf(spd, 2.0), 0.26, 0.48)
			audio.play_sfx("step", -14.0, 0.15)
	else:
		_anim_phase = lerpf(_anim_phase, 0.0, minf(dt * 8.0, 1.0))

	var stride := sin(_anim_phase) * minf(spd / 5.5, 1.0) * 0.58
	if _leg_l:
		_leg_l.rotation.x = stride
	if _leg_r:
		_leg_r.rotation.x = -stride

	if _torso:
		var dodge_lean := -0.38 if _dodge_timer > 0.0 else (-0.08 if spd > 1.0 else 0.0)
		var breathe := sin(Time.get_ticks_msec() * 0.003 + track_index) * 0.018
		_torso.rotation.x = lerpf(_torso.rotation.x, dodge_lean + breathe, minf(dt * 14.0, 1.0))

	if _weapon:
		_weapon.position = _weapon_base_pos + Vector3(0.0, 0.0, _recoil_kick)

	if _shield_node:
		var target_s := _shield_base_pos + (Vector3(0.24, 0.08, -0.06) if shield_raised else Vector3.ZERO)
		_shield_node.position = _shield_node.position.lerp(target_s, minf(dt * 14.0, 1.0))


func _update_laser_sight(inp: Dictionary) -> void:
	if not is_alive:
		_laser_mesh.visible = false
		return
	var show_laser := is_aiming or op_type == "spectre" or is_echo
	_laser_mesh.visible = show_laser
	if not show_laser:
		return

	var start := get_muzzle_global_pos()
	var aim_pt: Vector3 = inp.get("aim_pt", start + (-global_transform.basis.z * 26.0))
	var dir := (aim_pt - start).normalized()
	var end := start + dir * 26.0

	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.collision_mask = 1 | 2
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.size() > 0:
		end = hit["position"]

	var dist := maxf(start.distance_to(end), 0.1)
	_laser_mesh.global_position = start + (end - start) * 0.5
	var up_ref := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	_laser_mesh.look_at(end, up_ref)
	_laser_mesh.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	_laser_mesh.scale = Vector3(1.0, dist, 1.0)
