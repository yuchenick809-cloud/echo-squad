class_name BlastDoor
extends StaticBody3D

## Articulated Hydraulic Armored Blast Door
## Starts locked (blocks bullets & movement); opens smoothly when Breached (VANGUARD Q)
## or EMP-Unlocked (PHANTOM Q), and resets deterministically on every time-loop rewind!

var is_open: bool = false
var _open_amount: float = 0.0
var _leaf_l: Node3D
var _leaf_r: Node3D
var _leaf_l_base: Vector3 = Vector3(-0.60, 0.0, 0.0)
var _leaf_r_base: Vector3 = Vector3(0.60, 0.0, 0.0)
var _col_shape: CollisionShape3D
var _status_light: OmniLight3D


func setup(pos: Vector3, yaw_deg: float) -> void:
	global_position = pos
	rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	collision_layer = 1
	collision_mask = 0

	_col_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.55, 3.0, 0.45)
	_col_shape.shape = box
	_col_shape.position = Vector3(0, 1.5, 0)
	add_child(_col_shape)

	var path := "res://assets/models/environment/env_blast_door.glb"
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		if packed:
			var inst := packed.instantiate()
			add_child(inst)
			_leaf_l = inst.find_child("DoorLeaf_L", true, false) as Node3D
			_leaf_r = inst.find_child("DoorLeaf_R", true, false) as Node3D
			if _leaf_l:
				_leaf_l_base = _leaf_l.position
			if _leaf_r:
				_leaf_r_base = _leaf_r.position

	_status_light = OmniLight3D.new()
	_status_light.light_color = Color(1.0, 0.14, 0.12)
	_status_light.light_energy = 1.4
	_status_light.omni_range = 4.2
	_status_light.shadow_enabled = false
	_status_light.position = Vector3(0, 3.0, 0.55)
	add_child(_status_light)


func open_door() -> void:
	if is_open:
		return
	is_open = true
	_col_shape.disabled = true
	_status_light.light_color = Color(0.14, 1.0, 0.45)


func reset_door() -> void:
	is_open = false
	_open_amount = 0.0
	_col_shape.disabled = false
	_status_light.light_color = Color(1.0, 0.14, 0.12)
	if _leaf_l:
		_leaf_l.position = _leaf_l_base
	if _leaf_r:
		_leaf_r.position = _leaf_r_base


func _process(delta: float) -> void:
	var target := 1.0 if is_open else 0.0
	if absf(_open_amount - target) > 0.002:
		_open_amount = lerpf(_open_amount, target, minf(delta * 8.5, 1.0))
		if _leaf_l:
			_leaf_l.position = _leaf_l_base + Vector3(-1.12 * _open_amount, 0.0, 0.0)
		if _leaf_r:
			_leaf_r.position = _leaf_r_base + Vector3(1.12 * _open_amount, 0.0, 0.0)
