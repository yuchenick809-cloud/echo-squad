class_name VfxPool
extends Node3D

## Zero-GC Pooled Tactical VFX System (Tracers, Dynamic Muzzle Flashes, Sparks, Shockwaves)
## Keeps Draw Calls & allocations minimal for smooth 60 FPS on MX450 / Iris Xe laptops.

const TRACER_COUNT := 36
const FLASH_COUNT := 6
const SPARK_COUNT := 48
const RING_COUNT := 8

var _tracers: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _rings: Array[Dictionary] = []

var _tracer_idx := 0
var _flash_idx := 0
var _spark_idx := 0
var _ring_idx := 0


func _ready() -> void:
	_init_tracers()
	_init_flashes()
	_init_sparks()
	_init_rings()


func _init_tracers() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.032, 0.032, 1.0)
	for i in range(TRACER_COUNT):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.9, 0.5)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.85, 0.35)
		mat.emission_energy_multiplier = 6.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_tracers.append({"node": mi, "mat": mat, "ttl": 0.0, "max_ttl": 0.12})


func _init_flashes() -> void:
	for i in range(FLASH_COUNT):
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.42)
		l.light_energy = 0.0
		l.omni_range = 6.5
		l.shadow_enabled = false  # No extra shadow pass -> zero FPS spike!
		l.visible = false
		add_child(l)
		_flashes.append({"node": l, "ttl": 0.0, "max_ttl": 0.06, "peak": 4.2})


func _init_sparks() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, 0.16)
	for i in range(SPARK_COUNT):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.85, 0.35)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.72, 0.25)
		mat.emission_energy_multiplier = 7.0
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_sparks.append({"node": mi, "mat": mat, "vel": Vector3.ZERO, "ttl": 0.0, "max_ttl": 0.28})


func _init_rings() -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.84
	mesh.outer_radius = 1.0
	mesh.rings = 24
	mesh.ring_segments = 10
	for i in range(RING_COUNT):
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.2, 0.85, 1.0, 0.9)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		add_child(mi)
		_rings.append({"node": mi, "mat": mat, "ttl": 0.0, "max_ttl": 0.45, "max_radius": 6.0})


func spawn_tracer(from_pos: Vector3, to_pos: Vector3, color: Color, width: float = 1.0, dur: float = 0.11) -> void:
	var slot: Dictionary = _tracers[_tracer_idx]
	_tracer_idx = (_tracer_idx + 1) % TRACER_COUNT
	var mi: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	var delta := to_pos - from_pos
	var dist := maxf(delta.length(), 0.05)
	mi.global_position = from_pos + delta * 0.5
	var up_ref := Vector3.UP if absf(delta.normalized().dot(Vector3.UP)) < 0.96 else Vector3.RIGHT
	mi.look_at(to_pos, up_ref)
	mi.scale = Vector3(width, width, dist)
	mat.albedo_color = color
	mat.emission = color
	mi.visible = true
	slot["ttl"] = dur
	slot["max_ttl"] = dur


func spawn_muzzle_flash(pos: Vector3, color: Color = Color(1.0, 0.76, 0.35), peak_energy: float = 4.6) -> void:
	var slot: Dictionary = _flashes[_flash_idx]
	_flash_idx = (_flash_idx + 1) % FLASH_COUNT
	var l: OmniLight3D = slot["node"]
	l.global_position = pos
	l.light_color = color
	l.light_energy = peak_energy
	l.visible = true
	slot["ttl"] = 0.065
	slot["max_ttl"] = 0.065
	slot["peak"] = peak_energy


func spawn_sparks(pos: Vector3, normal: Vector3, color: Color = Color(1.0, 0.78, 0.25), count: int = 7) -> void:
	var n := normal.normalized() if normal.length_squared() > 0.01 else Vector3.UP
	for _k in range(count):
		var slot: Dictionary = _sparks[_spark_idx]
		_spark_idx = (_spark_idx + 1) % SPARK_COUNT
		var mi: MeshInstance3D = slot["node"]
		var mat: StandardMaterial3D = slot["mat"]
		mi.global_position = pos + n * 0.05
		var jitter := Vector3(randf_range(-0.9, 0.9), randf_range(0.15, 1.25), randf_range(-0.9, 0.9))
		var vel := (n * 1.4 + jitter).normalized() * randf_range(4.0, 10.5)
		slot["vel"] = vel
		slot["ttl"] = randf_range(0.18, 0.34)
		slot["max_ttl"] = slot["ttl"]
		mat.albedo_color = color
		mat.emission = color
		mi.visible = true


func spawn_shockwave(pos: Vector3, color: Color, max_radius: float = 7.0, dur: float = 0.45) -> void:
	var slot: Dictionary = _rings[_ring_idx]
	_ring_idx = (_ring_idx + 1) % RING_COUNT
	var mi: MeshInstance3D = slot["node"]
	var mat: StandardMaterial3D = slot["mat"]
	mi.global_position = pos + Vector3(0, 0.18, 0)
	mi.scale = Vector3(0.2, 0.2, 0.2)
	mat.albedo_color = color
	mi.visible = true
	slot["ttl"] = dur
	slot["max_ttl"] = dur
	slot["max_radius"] = max_radius


func clear_all() -> void:
	for s in _tracers:
		s["ttl"] = 0.0
		s["node"].visible = false
	for s in _flashes:
		s["ttl"] = 0.0
		s["node"].visible = false
	for s in _sparks:
		s["ttl"] = 0.0
		s["node"].visible = false
	for s in _rings:
		s["ttl"] = 0.0
		s["node"].visible = false


func _process(delta: float) -> void:
	for slot in _tracers:
		if slot["ttl"] > 0.0:
			slot["ttl"] -= delta
			if slot["ttl"] <= 0.0:
				slot["node"].visible = false
			else:
				var a: float = slot["ttl"] / slot["max_ttl"]
				var mat: StandardMaterial3D = slot["mat"]
				mat.albedo_color.a = a

	for slot in _flashes:
		if slot["ttl"] > 0.0:
			slot["ttl"] -= delta
			if slot["ttl"] <= 0.0:
				slot["node"].visible = false
			else:
				var l: OmniLight3D = slot["node"]
				l.light_energy = slot["peak"] * (slot["ttl"] / slot["max_ttl"])

	for slot in _sparks:
		if slot["ttl"] > 0.0:
			slot["ttl"] -= delta
			if slot["ttl"] <= 0.0:
				slot["node"].visible = false
			else:
				var mi: MeshInstance3D = slot["node"]
				var vel: Vector3 = slot["vel"]
				vel.y -= 18.0 * delta
				slot["vel"] = vel
				mi.global_position += vel * delta
				if vel.length_squared() > 0.05:
					mi.look_at(mi.global_position + vel, Vector3.UP)

	for slot in _rings:
		if slot["ttl"] > 0.0:
			slot["ttl"] -= delta
			if slot["ttl"] <= 0.0:
				slot["node"].visible = false
			else:
				var p: float = 1.0 - (slot["ttl"] / slot["max_ttl"])
				var r: float = lerpf(0.35, slot["max_radius"], 1.0 - pow(1.0 - p, 2.5))
				slot["node"].scale = Vector3(r, 1.0, r)
				var mat: StandardMaterial3D = slot["mat"]
				mat.albedo_color.a = (1.0 - p) * 0.92
