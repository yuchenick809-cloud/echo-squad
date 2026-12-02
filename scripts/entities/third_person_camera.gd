class_name ThirdPersonCamera
extends Node3D

## Cinematic Third-Person Over-the-Shoulder Follow Camera
## Combines Black Myth: Wukong's weighty dynamic hero framing & smooth SpringArm follow
## with Call of Duty / Division tactical ADS zoom, recoil kick, and Tab drone overview.

@export var mouse_sensitivity: float = 0.0022

var yaw: float = 0.0
var pitch: float = -0.22
var target_node: Node3D = null

var is_aiming: bool = false
var is_sprinting: bool = false
var is_tactical_overview: bool = false
var is_cinematic_replay: bool = false
var arena_center: Vector3 = Vector3.ZERO

var _pivot: Node3D
var _spring_arm: SpringArm3D
var _camera: Camera3D

var _cur_shoulder_x: float = 0.62
var _cur_arm_len: float = 3.15
var _cur_fov: float = 62.0
var _shake_trauma: float = 0.0
var _recoil_pitch: float = 0.0
var _bob_phase: float = 0.0
var _cinematic_angle: float = 0.0


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.name = "CameraPivot"
	add_child(_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "SpringArm"
	_spring_arm.spring_length = 3.15
	_spring_arm.margin = 0.25
	_spring_arm.collision_mask = 1  # Collide with environment walls only
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	_spring_arm.shape = sphere
	_pivot.add_child(_spring_arm)

	_camera = Camera3D.new()
	_camera.name = "MainCamera"
	_camera.fov = 62.0
	_camera.near = 0.08
	_camera.far = 160.0
	_camera.current = true
	_spring_arm.add_child(_camera)


func get_camera() -> Camera3D:
	return _camera


func set_target(node: Node3D, snap: bool = false, initial_yaw: float = 0.0) -> void:
	target_node = node
	if snap and is_instance_valid(node):
		yaw = initial_yaw
		pitch = -0.20
		global_position = node.global_position + Vector3(0, 1.56, 0)
		_pivot.rotation = Vector3(pitch, yaw, 0.0)


func apply_mouse_delta(rel: Vector2) -> void:
	if is_tactical_overview or is_cinematic_replay:
		return
	var sens := mouse_sensitivity * (0.62 if is_aiming else 1.0)
	yaw -= rel.x * sens
	pitch = clampf(pitch - rel.y * sens, -0.92, 0.68)


func add_recoil(amount: float) -> void:
	_recoil_pitch = minf(_recoil_pitch + amount, 0.14)
	add_shake(amount * 2.5)


func add_shake(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


func get_aim_world_point(exclude_rids: Array[RID] = []) -> Vector3:
	"""Raycast straight through screen crosshair center so bullets hit EXACTLY on reticle."""
	var vp := get_viewport()
	var center := vp.get_visible_rect().size * 0.5
	var origin := _camera.project_ray_origin(center)
	var dir := _camera.project_ray_normal(center)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * 90.0)
	query.collision_mask = 1 | 2 | 4  # Walls + Enemies + Interactive Props
	query.exclude = exclude_rids
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.size() > 0:
		return hit["position"]
	return origin + dir * 60.0


func _process(delta: float) -> void:
	# Always smooth camera in real unscaled time so Bullet-Time feels hyper-responsive!
	var dt := minf(delta / maxf(Engine.time_scale, 0.05), 0.05)

	_shake_trauma = maxf(_shake_trauma - dt * 2.4, 0.0)
	_recoil_pitch = lerpf(_recoil_pitch, 0.0, minf(dt * 12.0, 1.0))

	if is_cinematic_replay:
		_cinematic_angle += dt * 0.42
		var focus := target_node.global_position if is_instance_valid(target_node) else arena_center
		var desired_pos := focus + Vector3(cos(_cinematic_angle) * 7.8, 5.2, sin(_cinematic_angle) * 7.8)
		global_position = global_position.lerp(desired_pos, minf(dt * 3.5, 1.0))
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, 0.1, minf(dt * 6.0, 1.0))
		_pivot.position = _pivot.position.lerp(Vector3.ZERO, minf(dt * 6.0, 1.0))
		_pivot.look_at(focus + Vector3(0, 1.25, 0), Vector3.UP)
		_camera.fov = lerpf(_camera.fov, 54.0, minf(dt * 4.0, 1.0))
		return

	if is_tactical_overview:
		var focus := arena_center
		if is_instance_valid(target_node):
			focus = arena_center.lerp(target_node.global_position, 0.35)
		var over_pos := focus + Vector3(0.0, 18.5, 9.5)
		global_position = global_position.lerp(over_pos, minf(dt * 7.5, 1.0))
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, 0.1, minf(dt * 8.0, 1.0))
		_pivot.position = _pivot.position.lerp(Vector3.ZERO, minf(dt * 8.0, 1.0))
		_pivot.look_at(focus, Vector3.UP)
		_camera.fov = lerpf(_camera.fov, 52.0, minf(dt * 6.0, 1.0))
		return

	if not is_instance_valid(target_node):
		return

	# Weighty Black Myth: Wukong-style damped follow + right-shoulder tactical framing
	var anchor := target_node.global_position + Vector3(0.0, 1.56, 0.0)
	global_position = global_position.lerp(anchor, minf(dt * 18.0, 1.0))

	var target_shoulder := 0.72 if is_aiming else 0.58
	var target_len := 1.72 if is_aiming else (3.42 if is_sprinting else 3.05)
	var target_fov := 45.0 if is_aiming else (68.0 if is_sprinting else 62.0)

	_cur_shoulder_x = lerpf(_cur_shoulder_x, target_shoulder, minf(dt * 12.0, 1.0))
	_cur_arm_len = lerpf(_cur_arm_len, target_len, minf(dt * 11.0, 1.0))
	_cur_fov = lerpf(_cur_fov, target_fov, minf(dt * 11.0, 1.0))

	# Subtle tactical walk bob when moving
	var speed := 0.0
	if target_node is CharacterBody3D:
		var v := (target_node as CharacterBody3D).velocity
		speed = Vector2(v.x, v.z).length()
	var bob_y := 0.0
	var bob_x := 0.0
	if speed > 0.6:
		_bob_phase += dt * (11.5 if is_sprinting else 8.2)
		var amp := 0.022 if is_aiming else (0.048 if is_sprinting else 0.032)
		bob_y = sin(_bob_phase * 2.0) * amp
		bob_x = cos(_bob_phase) * amp * 0.6

	var shake := _shake_trauma * _shake_trauma * 0.14
	var shake_off := Vector3(
		randf_range(-shake, shake),
		randf_range(-shake, shake),
		0.0
	)

	var right_vec := Vector3(cos(yaw), 0.0, -sin(yaw))
	_pivot.position = right_vec * (_cur_shoulder_x + bob_x) + Vector3(0.0, bob_y, 0.0) + shake_off
	_pivot.rotation = Vector3(pitch + _recoil_pitch, yaw, 0.0)
	_spring_arm.spring_length = _cur_arm_len
	_camera.fov = _cur_fov
