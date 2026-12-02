class_name DataCoreObjective
extends Node3D

## Mission Objective Quantum Data Core Console
## Hold [E] nearby to extract data (PHANTOM hacks 2x faster: 1.8s vs 3.5s).
## Resets cleanly on every time-loop rewind!

signal core_secured(core: DataCoreObjective)

var core_label: String = "核心终端 A"
var progress: float = 0.0
var is_secured: bool = false

var _crystal: Node3D
var _light: OmniLight3D
var _ring_mesh: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _tick_accum: float = 0.0


func setup(pos: Vector3, label_text: String) -> void:
	global_position = pos
	core_label = label_text

	var path := "res://assets/models/environment/env_data_core.glb"
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		if packed:
			var inst := packed.instantiate()
			add_child(inst)
			_crystal = inst.find_child("CoreCrystal", true, false) as Node3D

	# Ground glowing holographic interaction radius ring
	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.18
	torus.outer_radius = 2.32
	torus.rings = 32
	torus.ring_segments = 8
	_ring_mesh.mesh = torus
	_ring_mesh.position = Vector3(0, 0.04, 0)
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.albedo_color = Color(0.12, 0.88, 1.0, 0.72)
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color(0.12, 0.88, 1.0)
	_ring_mat.emission_energy_multiplier = 3.2
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mesh.material_override = _ring_mat
	add_child(_ring_mesh)

	_light = OmniLight3D.new()
	_light.light_color = Color(0.14, 0.88, 1.0)
	_light.light_energy = 2.2
	_light.omni_range = 6.0
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.85, 0)
	add_child(_light)


func reset_core() -> void:
	progress = 0.0
	is_secured = false
	_tick_accum = 0.0
	_light.light_color = Color(0.14, 0.88, 1.0)
	_ring_mat.albedo_color = Color(0.12, 0.88, 1.0, 0.72)
	_ring_mat.emission = Color(0.12, 0.88, 1.0)


func step_hacking(dt: float, operators: Array, audio: AudioManager) -> bool:
	"""Returns true if any operator is actively hacking this core right now."""
	if is_secured:
		return false

	var active_rate := 0.0
	for op in operators:
		if not is_instance_valid(op) or not op.is_alive:
			continue
		if global_position.distance_to(op.global_position) <= 2.45:
			# PHANTOM hacks automatically upon reaching radius or holding E! Other operators require holding E.
			if op.op_type == "phantom" or op.is_hacking:
				active_rate += (0.58 if op.op_type == "phantom" else 0.30)

	if active_rate > 0.0:
		progress = minf(progress + active_rate * dt, 1.0)
		_tick_accum += dt
		if _tick_accum >= 0.25:
			_tick_accum = 0.0
			if audio:
				audio.play_sfx("hack", -8.0, 0.04)
		if progress >= 1.0:
			is_secured = true
			_light.light_color = Color(0.20, 1.0, 0.45)
			_ring_mat.albedo_color = Color(0.20, 1.0, 0.45, 0.85)
			_ring_mat.emission = Color(0.20, 1.0, 0.45)
			if audio:
				audio.play_sfx("paradox", -3.0, 0.0)
			core_secured.emit(self)
		return true
	return false


func _process(delta: float) -> void:
	if is_instance_valid(_crystal):
		_crystal.rotate_y(delta * (3.2 if is_secured else 1.4))
		_crystal.position.y = 1.69 + sin(Time.get_ticks_msec() * 0.003) * 0.08
