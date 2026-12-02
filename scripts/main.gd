extends Node3D

## Echo Squad (回声小队) - Main Game Controller
## Integrates:
##   - Godot 4.7 Forward+ AAA Third-Person Follow Camera (Wukong / Modern Warfare feel)
##   - Blender 5.x High-Detail Articulated Operator/Enemy/CQB GLB Pipeline
##   - Deterministic 60Hz 12-Second 3-Track Time-Loop Engine + Causality Paradox Saves
##   - Adaptive GraphicsManager (Low / Medium / High / Ultra + FSR2) for MX450 / Iris Xe
##   - Built-in CLI Benchmark & Screenshot Verification Mode (--verify-shot <path>)

var graphics_mgr: GraphicsManager
var audio_mgr: AudioManager
var vfx_pool: VfxPool
var loop_engine: TimeLoopEngine
var mission_builder: MissionBuilder
var mat_optimizer: MaterialOptimizer
var tps_cam: ThirdPersonCamera
var hud: TacticalHUD

var operators: Array[OperatorUnit] = []
var enemies: Array[EnemyUnit] = []
var doors: Array[BlastDoor] = []
var glass_walls: Array[BallisticGlassWall] = []
var cores: Array[DataCoreObjective] = []
var current_mission_idx: int = 0
var current_mission_cfg: Dictionary = {}

var is_started: bool = false
var is_paused: bool = true
var is_bullet_time: bool = false
var is_victory_replay: bool = false

var _rewind_fx: float = 0.0
var _damage_fx: float = 0.0
var _paradox_fx: float = 0.0
var _bullet_time_fx: float = 0.0

# Automated headless/live visual verification args
var _verify_shot_path: String = ""
var _gallery_dir: String = ""
var _verify_frames: int = 0
var _verify_phase: int = 0


func _ready() -> void:
	_parse_cli_args()

	graphics_mgr = GraphicsManager.new()
	add_child(graphics_mgr)

	audio_mgr = AudioManager.new()
	add_child(audio_mgr)

	vfx_pool = VfxPool.new()
	add_child(vfx_pool)

	loop_engine = TimeLoopEngine.new()
	add_child(loop_engine)

	mission_builder = MissionBuilder.new()
	add_child(mission_builder)

	mat_optimizer = MaterialOptimizer.new()
	add_child(mat_optimizer)

	var env_info := mission_builder.setup_environment_and_lighting(self)
	graphics_mgr.bind_scene(env_info["env"], env_info["sun"])
	graphics_mgr.preset_changed.connect(func(_n, details):
		if hud:
			hud.show_callout("画质已切换：%s" % details, Color(0.45, 0.92, 1.0), 2.0)
	)

	tps_cam = ThirdPersonCamera.new()
	add_child(tps_cam)

	hud = TacticalHUD.new()
	add_child(hud)
	hud.bind_engine(loop_engine)
	hud.track_selected.connect(_on_select_track)
	hud.rewind_requested.connect(_on_rewind_current_track)
	hud.clear_track_requested.connect(_on_clear_track)
	hud.mission_selected.connect(_load_mission)
	hud.quality_selected.connect(func(idx): graphics_mgr.apply_preset(idx as GraphicsManager.QualityPreset))
	hud.resume_requested.connect(_resume_game)
	hud.next_mission_requested.connect(_next_mission)

	_load_mission(0)

	# If running automated visual verification or gallery capture, jump straight into live gameplay!
	if _verify_shot_path != "" or _gallery_dir != "":
		hud.set_start_banner_visible(false)
		is_started = true
		is_paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _parse_cli_args() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--verify-shot" and i + 1 < args.size():
			_verify_shot_path = args[i + 1]
		elif args[i] == "--gallery-dir" and i + 1 < args.size():
			_gallery_dir = args[i + 1]


func _load_mission(m_idx: int) -> void:
	current_mission_idx = clampi(m_idx, 0, MissionBuilder.MISSIONS.size() - 1)
	is_victory_replay = false
	tps_cam.is_cinematic_replay = false
	tps_cam.is_tactical_overview = false
	hud.hide_victory()
	loop_engine.reset_all()
	vfx_pool.clear_all()

	for op in operators:
		if is_instance_valid(op):
			op.queue_free()
	operators.clear()

	var built := mission_builder.build_mission(current_mission_idx, self)
	current_mission_cfg = built["config"]
	doors = built["doors"]
	glass_walls = built["glass"]
	enemies = built["enemies"]
	cores = built["cores"]
	var spawns: Array = built["spawns"]

	for e in enemies:
		e.enemy_fired.connect(_on_enemy_fired)
		e.enemy_killed.connect(_on_enemy_killed)
	for c in cores:
		c.core_secured.connect(_on_core_secured)

	for i in range(TimeLoopEngine.TRACK_COUNT):
		var op := OperatorUnit.new()
		add_child(op)
		var sp: Dictionary = spawns[i]
		op.setup(i, TimeLoopEngine.TRACK_META[i], sp["pos"], sp["yaw"])
		op.fired_shot.connect(_on_operator_fired)
		op.used_ability.connect(_on_operator_ability)
		op.died.connect(_on_operator_died)
		op.paradox_saved.connect(_on_paradox_saved)
		operators.append(op)

	tps_cam.arena_center = Vector3(0.0, 0.0, 0.0)
	mat_optimizer.clear_cache()
	var deduped := mat_optimizer.optimize_tree(self)
	if deduped > 0:
		print("[OPT] Deduplicated %d shared PBR material surfaces across scene." % deduped)
	_start_loop_for_track(0, false)


func _start_loop_for_track(track_idx: int, play_rewind_fx: bool = true) -> void:
	loop_engine.active_track = clampi(track_idx, 0, TimeLoopEngine.TRACK_COUNT - 1)
	loop_engine.current_tick = 0
	is_victory_replay = false
	tps_cam.is_cinematic_replay = false
	hud.hide_victory()

	if not is_victory_replay:
		loop_engine.prepare_track_for_recording(loop_engine.active_track)

	_reset_world_state_for_loop()

	var active_op := operators[loop_engine.active_track]
	tps_cam.set_target(active_op, true, active_op.spawn_yaw)

	if play_rewind_fx:
		_rewind_fx = 1.0
		audio_mgr.play_sfx("rewind", -4.0, 0.04)
		var meta: Dictionary = TimeLoopEngine.TRACK_META[loop_engine.active_track]
		hud.show_callout("↺ 时间倒流 · 接管轨道 %d 【%s】" % [loop_engine.active_track + 1, meta["name"]], meta["color"], 2.0)


func _reset_world_state_for_loop() -> void:
	vfx_pool.clear_all()
	for d in doors:
		d.reset_door()
	for g in glass_walls:
		g.reset_glass()
	for c in cores:
		c.reset_core()
	for e in enemies:
		e.reset_to_spawn()

	for i in range(operators.size()):
		var op := operators[i]
		var is_active := (i == loop_engine.active_track) and not is_victory_replay
		var has_rec: bool = loop_engine.tracks[i]["has_recording"]
		op.reset_to_spawn(not is_active)
		# Show active operator + any operator with an existing recorded track!
		op.visible = is_active or has_rec or is_victory_replay
		if not op.visible:
			op.is_alive = false


func _resume_game() -> void:
	is_started = true
	is_paused = false
	hud.set_start_banner_visible(false)
	hud.set_pause_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _toggle_pause() -> void:
	if not is_started:
		return
	is_paused = not is_paused
	hud.set_pause_visible(is_paused)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if is_paused else Input.MOUSE_MODE_CAPTURED
	if is_paused:
		Engine.time_scale = 1.0


func _on_select_track(idx: int) -> void:
	_start_loop_for_track(idx, true)
	if is_started and not is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_rewind_current_track() -> void:
	_start_loop_for_track(loop_engine.active_track, true)
	if is_started:
		is_paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_clear_track(idx: int) -> void:
	loop_engine.clear_track(idx)
	hud.show_callout("已清空轨道 %d 录像" % [idx + 1], Color(1.0, 0.72, 0.25), 1.8)
	_start_loop_for_track(idx, true)


func _next_mission() -> void:
	var nxt := (current_mission_idx + 1) % MissionBuilder.MISSIONS.size()
	_load_mission(nxt)
	_resume_game()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not is_paused and is_started and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		tps_cam.apply_mouse_delta((event as InputEventMouseMotion).relative)

	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()
	elif event.is_action_pressed("toggle_perf"):
		hud.toggle_perf_panel()
	elif event.is_action_pressed("cycle_quality"):
		graphics_mgr.cycle_preset()
	elif not is_paused and is_started:
		if event.is_action_pressed("tactical_view"):
			tps_cam.is_tactical_overview = not tps_cam.is_tactical_overview
		elif event.is_action_pressed("rewind_loop"):
			_start_loop_for_track(loop_engine.active_track, true)
		elif event.is_action_pressed("track_1"):
			_start_loop_for_track(0, true)
		elif event.is_action_pressed("track_2"):
			_start_loop_for_track(1, true)
		elif event.is_action_pressed("track_3"):
			_start_loop_for_track(2, true)


func _physics_process(delta: float) -> void:
	if is_paused or not is_started:
		return

	# Tactical Bullet-Time (Space) for surgical time-loop choreography!
	is_bullet_time = Input.is_action_pressed("bullet_time") and not is_victory_replay and not tps_cam.is_tactical_overview
	Engine.time_scale = 0.35 if is_bullet_time else 1.0

	var tick := loop_engine.current_tick
	if tick >= TimeLoopEngine.LOOP_TICKS:
		if is_victory_replay:
			# Loop cinematic full-speed replay seamlessly!
			loop_engine.current_tick = 0
			_reset_world_state_for_loop()
			return
		else:
			# Reached 12.00s end of recording -> auto-advance to next unrecorded track or rewind!
			var next_t := (loop_engine.active_track + 1) % TimeLoopEngine.TRACK_COUNT
			hud.show_callout("⏱ 12 秒时间循环结束 · 自动切换至轨道 %d 协同作战！" % [next_t + 1], Color(0.22, 0.92, 1.0), 2.5)
			_start_loop_for_track(next_t, true)
			return

	# Collect live player input for active operator
	var active_idx := loop_engine.active_track
	var active_op := operators[active_idx]
	if not is_victory_replay and active_op.is_alive:
		var live_inp := _sample_player_input(active_op)
		loop_engine.record_frame(active_idx, tick, live_inp)
		tps_cam.is_aiming = live_inp["alt"]
		tps_cam.is_sprinting = live_inp["dodge"]

	# Step all operators (live + past-self deterministic time-echoes!)
	for i in range(operators.size()):
		var op := operators[i]
		if not op.visible:
			continue
		var tr: Dictionary = loop_engine.tracks[i]
		var frame_inp: Dictionary = loop_engine.get_frame(i, tick)
		op.step_simulation(delta, frame_inp, enemies, int(tr["prev_death_tick"]), tick, audio_mgr)

	# Step all hostile PMC units & sentry turrets
	for e in enemies:
		e.step_ai(delta, operators, audio_mgr)

	# Step objective Quantum Data Core hacking
	for c in cores:
		c.step_hacking(delta, operators, audio_mgr)

	loop_engine.current_tick += 1


func _sample_player_input(op: OperatorUnit) -> Dictionary:
	var raw_x := Input.get_axis("move_left", "move_right")
	var raw_z := Input.get_axis("move_forward", "move_back")
	# Move relative to third-person camera yaw (classic Wukong / TPS feel!)
	var cam_yaw := tps_cam.yaw
	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	var move_world := right * raw_x - fwd * raw_z
	if move_world.length_squared() > 1.0:
		move_world = move_world.normalized()

	var aim_pt := tps_cam.get_aim_world_point([op.get_rid()])
	var aim_yaw := cam_yaw
	if not tps_cam.is_tactical_overview:
		var to_aim := aim_pt - op.global_position
		if Vector2(to_aim.x, to_aim.z).length_squared() > 0.3:
			aim_yaw = atan2(-to_aim.x, -to_aim.z)

	return {
		"mx": move_world.x,
		"mz": move_world.z,
		"yaw": aim_yaw,
		"fire": Input.is_action_pressed("fire") and not tps_cam.is_tactical_overview,
		"alt": Input.is_action_pressed("aim_action"),
		"ability": Input.is_action_just_pressed("ability"),
		"interact": Input.is_action_pressed("interact"),
		"dodge": Input.is_action_just_pressed("dodge_sprint"),
		"aim_pt": aim_pt,
	}


func _on_operator_fired(op: OperatorUnit, muzzle: Vector3, target: Vector3, dmg: float, armor_piercing: bool, col: Color) -> void:
	var dir := (target - muzzle).normalized()
	var end_pt := muzzle + dir * 48.0
	var query := PhysicsRayQueryParameters3D.create(muzzle, end_pt)
	query.collision_mask = 1 | 2 | 4  # Walls + Enemies + Ballistic Glass
	query.exclude = [op.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	if hit.size() > 0:
		end_pt = hit["position"]
		var collider = hit["collider"]
		var normal: Vector3 = hit["normal"]

		if collider is BallisticGlassWall:
			(collider as BallisticGlassWall).shatter(vfx_pool, audio_mgr)
			# Armor-piercing sniper punches straight through glass to hit enemy behind!
			if armor_piercing:
				var q2 := PhysicsRayQueryParameters3D.create(end_pt + dir * 0.25, muzzle + dir * 48.0)
				q2.collision_mask = 1 | 2
				var hit2 := get_world_3d().direct_space_state.intersect_ray(q2)
				if hit2.size() > 0:
					end_pt = hit2["position"]
					collider = hit2["collider"]
					normal = hit2["normal"]

		if collider is EnemyUnit:
			var res := (collider as EnemyUnit).take_damage(dmg, muzzle, armor_piercing, audio_mgr)
			vfx_pool.spawn_sparks(end_pt, normal, Color(1.0, 0.28, 0.16) if not res["deflected"] else Color(0.55, 0.85, 1.0), 9)
			if not op.is_echo:
				if res["deflected"]:
					hud.trigger_hitmarker(Color(0.5, 0.82, 1.0))
					hud.show_callout("⚠ 重装正面装甲弹开！用盾兵吸引转身或狙击绕后打击红核！", Color(1.0, 0.72, 0.25), 2.0)
				elif res["crit"]:
					hud.trigger_hitmarker(Color(1.0, 0.82, 0.15))
					hud.show_callout("💥 绕后弱点暴击!", Color(1.0, 0.86, 0.2), 1.4)
				else:
					hud.trigger_hitmarker(Color(1.0, 0.22, 0.22) if res["killed"] else Color.WHITE)
		else:
			vfx_pool.spawn_sparks(end_pt, normal, Color(1.0, 0.82, 0.35), 6)

	vfx_pool.spawn_tracer(muzzle, end_pt, col, 1.8 if armor_piercing else 1.0, 0.18 if armor_piercing else 0.09)
	vfx_pool.spawn_muzzle_flash(muzzle, col, 5.2 if armor_piercing else 3.8)
	if not op.is_echo:
		tps_cam.add_recoil(0.055 if armor_piercing else 0.018)
		loop_engine.add_event(op.track_index, loop_engine.current_tick, "shot")


func _on_operator_ability(op: OperatorUnit, ability_type: String, pos: Vector3) -> void:
	loop_engine.add_event(op.track_index, loop_engine.current_tick, "ability")

	match ability_type:
		"breach_flash":
			audio_mgr.play_sfx("breach", -2.5)
			vfx_pool.spawn_shockwave(pos, Color(0.25, 0.92, 1.0, 0.95), 7.8, 0.48)
			vfx_pool.spawn_muzzle_flash(pos + Vector3(0, 1.2, 0), Color(0.55, 0.92, 1.0), 8.0)
			if not op.is_echo:
				tps_cam.add_shake(0.65)
			# Blast open nearby armored doors & shatter glass & stun enemies!
			for d in doors:
				if d.global_position.distance_to(pos) <= 5.5:
					d.open_door()
					hud.show_callout("💥 装甲防爆门已爆破开启！", Color(0.24, 0.92, 1.0), 2.0)
			for g in glass_walls:
				if g.global_position.distance_to(pos) <= 6.5:
					g.shatter(vfx_pool, audio_mgr)
			for e in enemies:
				if e.is_alive and e.global_position.distance_to(pos) <= 7.8:
					e.apply_stun(3.2)

		"rail_shot":
			audio_mgr.play_sfx("sniper", -1.5)
			vfx_pool.spawn_shockwave(pos, Color(0.28, 1.0, 0.55, 0.85), 3.2, 0.30)
			if not op.is_echo:
				tps_cam.add_shake(0.45)

		"emp_pulse":
			audio_mgr.play_sfx("emp", -2.0)
			vfx_pool.spawn_shockwave(pos, Color(1.0, 0.72, 0.16, 0.95), 11.0, 0.55)
			vfx_pool.spawn_muzzle_flash(pos + Vector3(0, 1.2, 0), Color(1.0, 0.75, 0.2), 7.0)
			if not op.is_echo:
				tps_cam.add_shake(0.48)
			for d in doors:
				if d.global_position.distance_to(pos) <= 9.5:
					d.open_door()
					hud.show_callout("⚡ EMP 电磁脉冲解锁防爆门！", Color(1.0, 0.76, 0.22), 2.0)
			var disabled_cnt := 0
			for e in enemies:
				if e.is_alive and e.global_position.distance_to(pos) <= 11.0:
					e.apply_emp(5.5)
					disabled_cnt += 1
			if disabled_cnt > 0:
				hud.show_callout("⚡ EMP 瘫痪了 %d 个敌方目标/炮台！" % disabled_cnt, Color(1.0, 0.78, 0.22), 2.0)


func _on_enemy_fired(enemy: EnemyUnit, muzzle: Vector3, target: Vector3, dmg: float) -> void:
	var dir := (target - muzzle).normalized()
	var end_pt := muzzle + dir * 36.0
	var query := PhysicsRayQueryParameters3D.create(muzzle, end_pt)
	query.collision_mask = 1 | 4 | 8  # Walls + Glass + Operators
	query.exclude = [enemy.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	if hit.size() > 0:
		end_pt = hit["position"]
		var col = hit["collider"]
		var n: Vector3 = hit["normal"]
		if col is BallisticGlassWall:
			(col as BallisticGlassWall).shatter(vfx_pool, audio_mgr)
		elif col is OperatorUnit:
			var op := col as OperatorUnit
			var blocked := op.take_damage(dmg, muzzle, audio_mgr)
			if blocked:
				vfx_pool.spawn_sparks(end_pt, n, Color(0.32, 0.92, 1.0), 10)
				if not op.is_echo:
					tps_cam.add_shake(0.18)
			else:
				vfx_pool.spawn_sparks(end_pt, n, Color(1.0, 0.18, 0.18), 7)
				if not op.is_echo:
					_damage_fx = 0.85
					tps_cam.add_shake(0.35)
		else:
			vfx_pool.spawn_sparks(end_pt, n, Color(1.0, 0.68, 0.22), 5)

	vfx_pool.spawn_tracer(muzzle, end_pt, Color(1.0, 0.22, 0.16), 1.15, 0.10)
	vfx_pool.spawn_muzzle_flash(muzzle, Color(1.0, 0.45, 0.18), 3.4)


func _on_enemy_killed(_enemy: EnemyUnit) -> void:
	pass


func _on_operator_died(op: OperatorUnit) -> void:
	loop_engine.set_death_tick(op.track_index, loop_engine.current_tick)
	if not op.is_echo and not is_victory_replay:
		_damage_fx = 1.0
		var meta: Dictionary = TimeLoopEngine.TRACK_META[op.track_index]
		hud.show_callout("✖ 【%s】阵亡！按 [1/2/3] 切换其他干员倒流时间救下自己！" % meta["name"], Color(1.0, 0.28, 0.24), 3.4)


func _on_paradox_saved(op: OperatorUnit) -> void:
	loop_engine.paradox_saves_total += 1
	loop_engine.add_event(op.track_index, loop_engine.current_tick, "paradox")
	_paradox_fx = 1.0
	audio_mgr.play_sfx("paradox", -2.0, 0.0)
	var meta: Dictionary = TimeLoopEngine.TRACK_META[op.track_index]
	hud.show_callout("⚡ 因果改写成功 · PARADOX SAVED! 【%s】存活并转入自动火力警戒！" % meta["name"], Color(0.22, 1.0, 0.92), 3.5)


func _on_core_secured(_core: DataCoreObjective) -> void:
	if is_victory_replay:
		return
	for c in cores:
		if not c.is_secured:
			hud.show_callout("✅ %s 已夺取！继续夺取剩余量子核心！" % _core.core_label, Color(0.28, 1.0, 0.56), 2.2)
			return

	# ALL OBJECTIVES SECURED WITHIN 12 SECONDS -> CINEMATIC FULL-SQUAD ACTION REPLAY!
	is_victory_replay = true
	Engine.time_scale = 1.0
	tps_cam.is_tactical_overview = false
	tps_cam.is_cinematic_replay = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	var used_tracks := 0
	for tr in loop_engine.tracks:
		if tr["has_recording"]:
			used_tracks += 1
	var clear_time := loop_engine.get_time_seconds()
	var grade := "S+" if (clear_time < 8.5 and loop_engine.paradox_saves_total > 0) else ("S" if clear_time < 10.0 else "A")
	var stats := (
		"行动用时: %.2f / 12.00 秒   |   协同干员轨: %d/3   |   因果改写救人: %d 次\n综合战术评级: 【 %s 】"
		% [clear_time, used_tracks, loop_engine.paradox_saves_total, grade]
	)
	hud.show_victory(stats)
	# Restart timeline from 0 for seamless full-speed cinematic replay!
	loop_engine.current_tick = 0
	_reset_world_state_for_loop()


func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.05), 0.05)

	_rewind_fx = maxf(_rewind_fx - dt * 1.9, 0.0)
	_damage_fx = maxf(_damage_fx - dt * 2.4, 0.0)
	_paradox_fx = maxf(_paradox_fx - dt * 1.4, 0.0)
	_bullet_time_fx = lerpf(_bullet_time_fx, 1.0 if is_bullet_time else 0.0, minf(dt * 10.0, 1.0))
	hud.set_post_fx(_rewind_fx, _bullet_time_fx, _damage_fx, _paradox_fx)

	var active_op: OperatorUnit = operators[loop_engine.active_track] if operators.size() > loop_engine.active_track else null
	hud.update_hud(
		current_mission_cfg,
		cores,
		enemies,
		active_op,
		loop_engine.active_track,
		is_bullet_time,
		tps_cam.is_tactical_overview,
		is_victory_replay,
		graphics_mgr.get_telemetry_text()
	)

	# Automated visual verification + gallery showcase capture!
	if _gallery_dir != "":
		_run_gallery_capture()
	elif _verify_shot_path != "":
		_run_verification_capture()


func _save_shot(filename: String) -> void:
	var img := get_viewport().get_texture().get_image()
	if img:
		var path := _gallery_dir.path_join(filename)
		img.save_png(path)
		print("[GALLERY] Saved %s | %s" % [filename, graphics_mgr.get_telemetry_text().replace("\n", " | ")])


func _place_cam_custom(cam_pos: Vector3, look_target: Vector3, fov: float = 52.0) -> void:
	tps_cam.target_node = null
	tps_cam.is_tactical_overview = false
	tps_cam.is_cinematic_replay = false
	tps_cam.global_position = cam_pos
	var pivot := tps_cam.get_node("CameraPivot") as Node3D
	var arm := pivot.get_node("SpringArm") as SpringArm3D
	var cam := tps_cam.get_camera()
	arm.spring_length = 0.01
	pivot.position = Vector3.ZERO
	pivot.look_at(look_target, Vector3.UP)
	cam.fov = fov


func _run_gallery_capture() -> void:
	_verify_frames += 1
	is_paused = true  # Freeze simulation during staged cinematography poses

	# SHOT 1: M01 Vanguard Third-Person Breach Action + Echo Teammates + Open Blast Door
	if _verify_frames == 2:
		_load_mission(0)
		is_paused = true
		for i in range(3):
			operators[i].visible = true
			operators[i].is_alive = true
		operators[0].set_echo_mode(false)
		operators[0].shield_raised = true
		operators[0].global_position = Vector3(-0.35, 0.0, 5.2)
		operators[0].rotation.y = 0.04
		operators[1].set_echo_mode(true)
		operators[1].global_position = Vector3(-2.3, 0.0, 3.8)
		operators[1].rotation.y = -0.25
		operators[2].set_echo_mode(true)
		operators[2].global_position = Vector3(2.4, 0.0, 3.6)
		operators[2].rotation.y = 0.25
		doors[0].open_door()
		doors[0]._open_amount = 1.0
		doors[0]._leaf_l.position = doors[0]._leaf_l_base + Vector3(-1.12, 0, 0)
		doors[0]._leaf_r.position = doors[0]._leaf_r_base + Vector3(1.12, 0, 0)
		tps_cam.is_aiming = false
		tps_cam.set_target(operators[0], true, 0.06)
		vfx_pool.spawn_shockwave(Vector3(0.0, 0.0, 1.5), Color(0.18, 0.92, 1.0, 0.95), 5.2, 2.0)
		vfx_pool.spawn_tracer(operators[1].get_muzzle_global_pos(), Vector3(0.0, 1.35, -3.5), Color(0.25, 1.0, 0.55), 1.6, 2.0)
		vfx_pool.spawn_sparks(Vector3(0.0, 1.4, -3.3), Vector3(0, 0, 1), Color(1.0, 0.80, 0.25), 12)
		hud.show_callout("💥 装甲防爆门已爆破开启！全小队突入！", Color(0.24, 0.92, 1.0), 4.0)
	elif _verify_frames == 25:
		_save_shot("01_vanguard_tps_breach.png")

	# SHOT 2: M01 Spectre Tight Over-the-Shoulder ADS Sniper Shot
	elif _verify_frames == 28:
		loop_engine.active_track = 1
		operators[0].set_echo_mode(true)
		operators[1].set_echo_mode(false)
		operators[1].is_aiming = true
		operators[1].global_position = Vector3(3.4, 0.0, 3.5)
		operators[1].rotation.y = 0.42
		glass_walls[0].shatter(vfx_pool, null)
		tps_cam.is_aiming = true
		tps_cam.set_target(operators[1], true, 0.42)
		tps_cam.pitch = -0.06
		vfx_pool.clear_all()
		vfx_pool.spawn_tracer(operators[1].get_muzzle_global_pos(), Vector3(0.0, 1.45, -3.5), Color(0.25, 1.0, 0.52), 2.1, 2.0)
		vfx_pool.spawn_muzzle_flash(operators[1].get_muzzle_global_pos(), Color(0.35, 1.0, 0.60), 6.0)
		hud.trigger_hitmarker(Color(1.0, 0.82, 0.15))
		hud.show_callout("💥 穿甲狙击命中重装红核弱点！", Color(1.0, 0.86, 0.20), 4.0)
	elif _verify_frames == 50:
		_save_shot("02_spectre_ads_sniper.png")

	# SHOT 3: 3-Operator Hero Front Close-Up Lineup in Moonlit CQB Hall (Armor/Helmet/Weapon Detail!)
	elif _verify_frames == 53:
		vfx_pool.clear_all()
		hud.show_callout("", Color.WHITE, 0.01)
		for i in range(3):
			operators[i].set_echo_mode(false)
			operators[i].is_aiming = false
		operators[0].global_position = Vector3(-1.35, 0.0, 6.4)
		operators[0].rotation.y = PI - 0.18
		operators[1].global_position = Vector3(0.0, 0.0, 6.7)
		operators[1].rotation.y = PI
		operators[2].global_position = Vector3(1.35, 0.0, 6.4)
		operators[2].rotation.y = PI + 0.18
		_place_cam_custom(Vector3(0.0, 1.42, 10.1), Vector3(0.0, 1.15, 6.5), 44.0)
	elif _verify_frames == 72:
		_save_shot("03_squad_front_closeup.png")

	# SHOT 4: Mission 02 - Phantom Third-Person EMP Pulse Disabling Twin Sentry Turrets
	elif _verify_frames == 75:
		_load_mission(1)
		is_paused = true
		loop_engine.active_track = 2
		for i in range(3):
			operators[i].visible = true
			operators[i].is_alive = true
		operators[0].set_echo_mode(true)
		operators[0].global_position = Vector3(-2.6, 0.0, 4.4)
		operators[0].rotation.y = 0.22
		operators[1].set_echo_mode(true)
		operators[1].global_position = Vector3(3.2, 0.0, 5.2)
		operators[1].rotation.y = -0.18
		operators[2].set_echo_mode(false)
		operators[2].global_position = Vector3(0.2, 0.0, 3.0)
		operators[2].rotation.y = 0.0
		enemies[0].apply_emp(5.0)
		enemies[1].apply_emp(5.0)
		tps_cam.is_aiming = false
		tps_cam.set_target(operators[2], true, 0.05)
		vfx_pool.spawn_shockwave(operators[2].global_position, Color(1.0, 0.72, 0.14, 0.95), 8.5, 2.0)
		vfx_pool.spawn_muzzle_flash(operators[2].global_position + Vector3(0, 1.2, 0), Color(1.0, 0.75, 0.2), 6.5)
		hud.show_callout("⚡ EMP 电磁脉冲瘫痪 2 座自动哨戒炮台！", Color(1.0, 0.78, 0.22), 4.0)
	elif _verify_frames == 98:
		_save_shot("04_phantom_emp_m02.png")

	# SHOT 5: Enemy Heavy Juggernaut & Dual-Barrel Sentry Turret Close-Up (M02)
	elif _verify_frames == 101:
		vfx_pool.clear_all()
		enemies[0].emp_timer = 0.0
		enemies[1].emp_timer = 0.0
		enemies[0].global_position = Vector3(-1.35, 0.0, -1.5)
		enemies[0].rotation.y = PI - 0.25
		enemies[3].global_position = Vector3(0.85, 0.0, -1.6)
		enemies[3].rotation.y = PI + 0.22
		enemies[2].global_position = Vector3(2.2, 0.0, -2.2)
		enemies[2].rotation.y = PI + 0.35
		hud.show_callout("敌方单位特写：双联哨戒炮台 / 重装机枪手 / PMC 突击兵", Color(1.0, 0.32, 0.28), 4.0)
		_place_cam_custom(Vector3(0.2, 1.55, 2.4), Vector3(0.2, 1.15, -1.6), 45.0)
	elif _verify_frames == 120:
		_save_shot("05_enemies_closeup.png")

	# SHOT 6: Mission 02 Tactical Drone Overview
	elif _verify_frames == 123:
		_load_mission(1)
		is_paused = true
		for i in range(3):
			operators[i].visible = true
			operators[i].is_alive = true
		operators[0].set_echo_mode(false)
		operators[0].global_position = Vector3(-1.5, 0.0, 6.0)
		operators[1].set_echo_mode(true)
		operators[1].global_position = Vector3(2.8, 0.0, 5.0)
		operators[2].set_echo_mode(true)
		operators[2].global_position = Vector3(0.0, 0.0, 2.2)
		tps_cam.is_tactical_overview = true
		tps_cam.set_target(operators[0], false, 0.0)
		hud.show_callout("", Color.WHITE, 0.01)
	elif _verify_frames == 148:
		_save_shot("06_m02_tactical_overview.png")

	# SHOT 7: Mission 03 Dual Quantum Data Core Vault + Paradox Saved Effect!
	elif _verify_frames == 151:
		_load_mission(2)
		is_paused = true
		loop_engine.active_track = 2
		for i in range(3):
			operators[i].visible = true
			operators[i].is_alive = true
		operators[2].set_echo_mode(false)
		operators[2].global_position = Vector3(-6.2, 0.0, -7.8)
		operators[2].rotation.y = 0.55
		operators[0].set_echo_mode(true)
		operators[0].global_position = Vector3(-4.2, 0.0, -5.8)
		operators[0].rotation.y = -0.3
		cores[0].progress = 0.72
		_paradox_fx = 0.55
		hud.show_callout("⚡ 因果改写成功 · PARADOX SAVED! 正在夺取左翼核心 A (72%)", Color(0.22, 1.0, 0.92), 4.0)
		_place_cam_custom(Vector3(-4.2, 2.35, -4.6), Vector3(-7.4, 1.35, -9.4), 56.0)
	elif _verify_frames == 172:
		_save_shot("07_m03_datacore_paradox.png")
		get_tree().quit(0)


func _run_verification_capture() -> void:
	_verify_frames += 1
	# Show all 3 operators cleanly in frame (Vanguard live + Spectre & Phantom as glowing Time-Echoes!)
	if _verify_frames == 2:
		operators[1].visible = true
		operators[1].is_alive = true
		operators[1].set_echo_mode(true)
		operators[1].global_position = Vector3(-1.4, 0.0, 6.2)
		operators[1].rotation.y = 0.2
		operators[2].visible = true
		operators[2].is_alive = true
		operators[2].set_echo_mode(true)
		operators[2].global_position = Vector3(2.2, 0.0, 5.4)
		operators[2].rotation.y = -0.35
		operators[0].global_position = Vector3(-0.3, 0.0, 8.6)
		operators[0].rotation.y = 0.05
		tps_cam.set_target(operators[0], true, 0.08)
		# Trigger dramatic tracer + shockwave for action shot!
		vfx_pool.spawn_tracer(operators[1].get_muzzle_global_pos(), Vector3(0.0, 1.4, -3.5), Color(0.28, 1.0, 0.55), 1.6, 2.0)
		vfx_pool.spawn_shockwave(Vector3(0.0, 0.0, 1.5), Color(0.20, 0.90, 1.0, 0.9), 5.5, 2.0)

	if _verify_frames == 100:
		var img := get_viewport().get_texture().get_image()
		if img:
			img.save_png(_verify_shot_path)
			print("[VERIFY_SHOT_SAVED] %s" % _verify_shot_path)
			print("[BENCHMARK_TPS] %s" % graphics_mgr.get_telemetry_text().replace("\n", " | "))
		# Also capture Tactical Overview shot!
		tps_cam.is_tactical_overview = true
	elif _verify_frames == 155:
		var img2 := get_viewport().get_texture().get_image()
		if img2:
			var ov_path := _verify_shot_path.replace(".png", "_overview.png")
			img2.save_png(ov_path)
			print("[VERIFY_OVERVIEW_SAVED] %s" % ov_path)
			print("[BENCHMARK_OVERVIEW] %s" % graphics_mgr.get_telemetry_text().replace("\n", " | "))
		get_tree().quit(0)
