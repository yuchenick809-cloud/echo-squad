class_name BallisticGlassWall
extends StaticBody3D

## Transparent Tactical CQB Ballistic Glass Wall
## Lets players & enemies see silhouettes through glass; shatters dramatically on gunfire or breach!

var is_shattered: bool = false
var _pane_node: Node3D
var _upper_col: CollisionShape3D


func setup(pos: Vector3, yaw_deg: float) -> void:
	global_position = pos
	rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	# Layer 4 = Shatterable Glass (does not block Layer 1 LOS vision, blocks player movement & bullets until shattered)
	collision_layer = 4
	collision_mask = 0

	# Lower concrete knee wall stays solid (Layer 1)
	var knee := StaticBody3D.new()
	knee.collision_layer = 1
	knee.collision_mask = 0
	var k_col := CollisionShape3D.new()
	var k_box := BoxShape3D.new()
	k_box.size = Vector3(3.6, 0.95, 0.35)
	k_col.shape = k_box
	k_col.position = Vector3(0, 0.475, 0)
	knee.add_child(k_col)
	add_child(knee)

	_upper_col = CollisionShape3D.new()
	var g_box := BoxShape3D.new()
	g_box.size = Vector3(3.5, 2.1, 0.14)
	_upper_col.shape = g_box
	_upper_col.position = Vector3(0, 2.0, 0)
	add_child(_upper_col)

	var path := "res://assets/models/environment/env_ballistic_glass.glb"
	if ResourceLoader.exists(path):
		var packed: PackedScene = load(path)
		if packed:
			var inst := packed.instantiate()
			add_child(inst)
			_pane_node = inst.find_child("GlassPane", true, false) as Node3D


func shatter(vfx: VfxPool, audio: AudioManager) -> void:
	if is_shattered:
		return
	is_shattered = true
	_upper_col.disabled = true
	if _pane_node:
		_pane_node.visible = false
	if vfx:
		vfx.spawn_sparks(global_position + Vector3(0, 1.9, 0), Vector3.UP, Color(0.65, 0.92, 1.0), 14)
	if audio:
		audio.play_sfx("shield_clang", -6.0, 0.25)


func reset_glass() -> void:
	is_shattered = false
	_upper_col.disabled = false
	if _pane_node:
		_pane_node.visible = true
