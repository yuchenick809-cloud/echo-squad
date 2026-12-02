class_name TacticalHUD
extends CanvasLayer

## Sleek Modern AAA Tactical HUD & Premiere-Style 3-Track Time-Loop Editor
## Features: Dynamic crosshair + hitmarker, Mission Objectives, 12.00s Chronal Clock,
## 3-Track Multi-Timeline Visualizer, F3 Performance Telemetry, and Pause / Quality Menu.

signal track_selected(track_idx: int)
signal rewind_requested()
signal clear_track_requested(track_idx: int)
signal mission_selected(mission_idx: int)
signal quality_selected(preset_idx: int)
signal resume_requested()
signal next_mission_requested()

var _post_rect: ColorRect
var _post_mat: ShaderMaterial

var _lbl_mission: Label
var _lbl_objectives: Label
var _lbl_clock: Label
var _lbl_mode: Label
var _lbl_perf: Label
var _lbl_callout: Label
var _lbl_operator_status: Label
var _lbl_controls_hint: Label

var _crosshair_root: Control
var _hitmarker: Control
var _timeline_canvas: Control
var _track_buttons: Array[Button] = []

var _pause_overlay: PanelContainer
var _victory_overlay: PanelContainer
var _lbl_victory_stats: Label
var _start_banner: PanelContainer

var _callout_timer: float = 0.0
var _hitmarker_timer: float = 0.0
var _hitmarker_color: Color = Color.WHITE
var _timeline_engine: TimeLoopEngine = null
var _active_track_idx: int = 0
var _is_aiming: bool = false
var _perf_visible: bool = true


func _ready() -> void:
	layer = 10
	_build_post_fx_layer()
	_build_crosshair()
	_build_top_hud()
	_build_callout_banner()
	_build_bottom_timeline()
	_build_start_banner()
	_build_pause_menu()
	_build_victory_menu()


func bind_engine(engine: TimeLoopEngine) -> void:
	_timeline_engine = engine


func _build_post_fx_layer() -> void:
	_post_rect = ColorRect.new()
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = load("res://shaders/time_rewind_post.gdshader")
	_post_rect.material = _post_mat
	add_child(_post_rect)


func set_post_fx(rewind: float, bullet_time: float, damage: float, paradox: float) -> void:
	if _post_mat and _post_rect:
		# Skip full-screen texture blit completely during idle combat -> huge bandwidth savings on 64-bit MX450!
		var active := (rewind > 0.005 or bullet_time > 0.005 or damage > 0.005 or paradox > 0.005)
		_post_rect.visible = active
		if active:
			_post_mat.set_shader_parameter("rewind_amount", rewind)
			_post_mat.set_shader_parameter("bullet_time_amount", bullet_time)
			_post_mat.set_shader_parameter("damage_amount", damage)
			_post_mat.set_shader_parameter("paradox_flash", paradox)


func _make_panel_style(bg: Color, border: Color, radius: int = 6) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(1)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	return st


func _build_crosshair() -> void:
	_crosshair_root = Control.new()
	_crosshair_root.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair_root)

	# 4 crisp tactical crosshair ticks + center dot
	var tick_specs := [
		Vector4(-18, -1, 10, 2),
		Vector4(8, -1, 10, 2),
		Vector4(-1, -18, 2, 10),
		Vector4(-1, 8, 2, 10),
		Vector4(-1.5, -1.5, 3, 3),
	]
	for s in tick_specs:
		var r := ColorRect.new()
		r.position = Vector2(s.x, s.y)
		r.size = Vector2(s.z, s.w)
		r.color = Color(0.88, 0.96, 1.0, 0.88)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crosshair_root.add_child(r)

	_hitmarker = Control.new()
	_hitmarker.set_anchors_preset(Control.PRESET_CENTER)
	_hitmarker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hitmarker.visible = false
	_hitmarker.draw.connect(_draw_hitmarker)
	add_child(_hitmarker)


func _draw_hitmarker() -> void:
	var d1 := 6.0
	var d2 := 15.0
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			_hitmarker.draw_line(Vector2(sx * d1, sy * d1), Vector2(sx * d2, sy * d2), _hitmarker_color, 2.4, true)


func trigger_hitmarker(col: Color) -> void:
	_hitmarker_color = col
	_hitmarker_timer = 0.22
	_hitmarker.visible = true
	_hitmarker.queue_redraw()


func _build_top_hud() -> void:
	# Top-Left: Mission Objectives Panel
	var tl := PanelContainer.new()
	tl.position = Vector2(20, 18)
	tl.custom_minimum_size = Vector2(335, 0)
	tl.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.09, 0.78), Color(0.18, 0.65, 0.88, 0.45)))
	add_child(tl)

	var vtl := VBoxContainer.new()
	vtl.add_theme_constant_override("separation", 5)
	tl.add_child(vtl)

	_lbl_mission = Label.new()
	_lbl_mission.text = "ECHO SQUAD // M01"
	_lbl_mission.add_theme_font_size_override("font_size", 16)
	_lbl_mission.add_theme_color_override("font_color", Color(0.24, 0.88, 1.0))
	vtl.add_child(_lbl_mission)

	_lbl_objectives = Label.new()
	_lbl_objectives.text = "等待任务数据..."
	_lbl_objectives.add_theme_font_size_override("font_size", 13)
	_lbl_objectives.add_theme_color_override("font_color", Color(0.88, 0.92, 0.96))
	vtl.add_child(_lbl_objectives)

	# Top-Center: Chronal 12.00s Clock + Mode Status
	var tc := PanelContainer.new()
	tc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tc.offset_left = -155
	tc.offset_right = 155
	tc.offset_top = 14
	tc.offset_bottom = 86
	tc.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.05, 0.08, 0.84), Color(0.20, 0.85, 1.0, 0.65)))
	add_child(tc)

	var vtc := VBoxContainer.new()
	vtc.alignment = BoxContainer.ALIGNMENT_CENTER
	tc.add_child(vtc)

	_lbl_clock = Label.new()
	_lbl_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_clock.text = "T+ 00.00 / 12.00s"
	_lbl_clock.add_theme_font_size_override("font_size", 22)
	_lbl_clock.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	vtc.add_child(_lbl_clock)

	_lbl_mode = Label.new()
	_lbl_mode.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_mode.text = "● 正在录制 轨道 1 · 先锋盾兵"
	_lbl_mode.add_theme_font_size_override("font_size", 12)
	_lbl_mode.add_theme_color_override("font_color", Color(0.20, 0.88, 1.0))
	vtc.add_child(_lbl_mode)

	# Top-Right: Real-time Performance Telemetry (F3 toggleable)
	var tr := PanelContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -355
	tr.offset_right = -18
	tr.offset_top = 18
	tr.offset_bottom = 96
	tr.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.06, 0.08, 0.72), Color(0.35, 0.45, 0.55, 0.40)))
	add_child(tr)

	_lbl_perf = Label.new()
	_lbl_perf.add_theme_font_size_override("font_size", 11)
	_lbl_perf.add_theme_color_override("font_color", Color(0.65, 0.95, 0.72))
	_lbl_perf.text = "FPS: 60 | Initializing..."
	tr.add_child(_lbl_perf)
	_lbl_perf.set_meta("panel", tr)


func _build_callout_banner() -> void:
	_lbl_callout = Label.new()
	_lbl_callout.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lbl_callout.offset_left = -360
	_lbl_callout.offset_right = 360
	_lbl_callout.offset_top = 104
	_lbl_callout.offset_bottom = 148
	_lbl_callout.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_callout.add_theme_font_size_override("font_size", 22)
	_lbl_callout.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_lbl_callout.add_theme_constant_override("outline_size", 5)
	_lbl_callout.visible = false
	add_child(_lbl_callout)


func show_callout(text: String, col: Color = Color(0.22, 0.96, 1.0), dur: float = 2.6) -> void:
	_lbl_callout.text = text
	_lbl_callout.add_theme_color_override("font_color", col)
	_lbl_callout.visible = true
	_callout_timer = dur


func _build_bottom_timeline() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 20
	panel.offset_right = -20
	panel.offset_top = -152
	panel.offset_bottom = -14
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.045, 0.07, 0.84), Color(0.18, 0.58, 0.80, 0.45)))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	panel.add_child(vbox)

	# Upper row: Operator status + keybind strip
	var top_row := HBoxContainer.new()
	vbox.add_child(top_row)

	_lbl_operator_status = Label.new()
	_lbl_operator_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_operator_status.add_theme_font_size_override("font_size", 13)
	_lbl_operator_status.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	top_row.add_child(_lbl_operator_status)

	_lbl_controls_hint = Label.new()
	_lbl_controls_hint.add_theme_font_size_override("font_size", 11)
	_lbl_controls_hint.add_theme_color_override("font_color", Color(0.62, 0.72, 0.82))
	_lbl_controls_hint.text = "[WASD]移动  [左键]射击  [右键]过肩瞄准/举盾  [Q]技能  [E]骇入  [Shift]闪避  [Space]子弹时间  [Tab]俯瞰  [1/2/3]切轨  [R]倒带  [F4]画质  [ESC]菜单"
	top_row.add_child(_lbl_controls_hint)

	# Lower row: 3 Track Buttons + Premiere Timeline Canvas
	var body_row := HBoxContainer.new()
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_row.add_theme_constant_override("separation", 10)
	vbox.add_child(body_row)

	var btn_col := VBoxContainer.new()
	btn_col.custom_minimum_size = Vector2(205, 0)
	btn_col.add_theme_constant_override("separation", 4)
	body_row.add_child(btn_col)

	for i in range(TimeLoopEngine.TRACK_COUNT):
		var meta: Dictionary = TimeLoopEngine.TRACK_META[i]
		var b := Button.new()
		b.text = "[%d] %s" % [i + 1, meta["name"]]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func(): track_selected.emit(i))
		btn_col.add_child(b)
		_track_buttons.append(b)

	_timeline_canvas = Control.new()
	_timeline_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_timeline_canvas.draw.connect(_draw_timeline)
	body_row.add_child(_timeline_canvas)


func _draw_timeline() -> void:
	if _timeline_engine == null:
		return
	var sz := _timeline_canvas.size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# Background grid + 1-second ruler ticks
	_timeline_canvas.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.05, 0.07, 0.10, 0.92), true)
	for sec in range(13):
		var x := (float(sec) / 12.0) * sz.x
		_timeline_canvas.draw_line(Vector2(x, 0), Vector2(x, sz.y), Color(0.22, 0.30, 0.40, 0.35), 1.0)

	var row_h := sz.y / 3.0
	for i in range(TimeLoopEngine.TRACK_COUNT):
		var y0 := i * row_h + 3.0
		var h := row_h - 6.0
		var tr: Dictionary = _timeline_engine.tracks[i]
		var col: Color = TimeLoopEngine.TRACK_META[i]["color"]

		var bg_col := Color(col.r, col.g, col.b, 0.14 if i == _active_track_idx else 0.05)
		_timeline_canvas.draw_rect(Rect2(0.0, y0, sz.x, h), bg_col, true)

		if tr["has_recording"] and tr["recorded_length"] > 0:
			var frac := float(tr["recorded_length"]) / float(TimeLoopEngine.LOOP_TICKS)
			var bar_col := Color(col.r, col.g, col.b, 0.72 if i == _active_track_idx else 0.42)
			_timeline_canvas.draw_rect(Rect2(0.0, y0 + 2.0, sz.x * frac, h - 4.0), bar_col, true)

		# Event keyframe diamonds
		for ev in tr["events"]:
			var ex := (float(ev["tick"]) / float(TimeLoopEngine.LOOP_TICKS)) * sz.x
			var ey := y0 + h * 0.5
			var etype: String = ev["type"]
			var ec := Color.WHITE
			var rad := 4.0
			match etype:
				"shot":
					ec = Color(1.0, 0.95, 0.7, 0.7)
					rad = 2.5
				"ability", "breach":
					ec = Color(1.0, 0.82, 0.18)
					rad = 5.0
				"kia":
					ec = Color(1.0, 0.16, 0.18)
					rad = 5.5
				"paradox":
					ec = Color(0.25, 1.0, 0.95)
					rad = 6.0
			_timeline_canvas.draw_circle(Vector2(ex, ey), rad, ec)

	# Playhead needle
	var px := _timeline_engine.get_progress() * sz.x
	_timeline_canvas.draw_line(Vector2(px, 0), Vector2(px, sz.y), Color(1.0, 1.0, 1.0, 0.95), 2.2)
	_timeline_canvas.draw_circle(Vector2(px, 5.0), 4.5, Color(0.22, 0.92, 1.0))


func _build_start_banner() -> void:
	_start_banner = PanelContainer.new()
	_start_banner.set_anchors_preset(Control.PRESET_CENTER)
	_start_banner.offset_left = -290
	_start_banner.offset_right = 290
	_start_banner.offset_top = -135
	_start_banner.offset_bottom = 135
	_start_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.05, 0.08, 0.90), Color(0.18, 0.86, 1.0, 0.85), 10))
	add_child(_start_banner)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	_start_banner.add_child(vb)

	var title := Label.new()
	title.text = "回 声 小 队  //  ECHO SQUAD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(0.22, 0.90, 1.0))
	vb.add_child(title)

	var desc := Label.new()
	desc.text = (
		"第三人称时间循环战术动作 · 12 秒三轨同步协同\n\n"
		+ "• 第 1 轨【先锋盾兵】：右键举盾抗伤吸引火力，Q 破门震撼\n"
		+ "• 第 2 轨【幽灵狙击】：切换轨道倒流时间，与过去自己配合绕后狙杀\n"
		+ "• 第 3 轨【幻影黑客】：Q 释放 EMP 瘫痪炮台，冲入核心区 E 骇入夺取"
	)
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.add_theme_font_size_override("font_size", 13)
	desc.add_theme_color_override("font_color", Color(0.86, 0.92, 0.97))
	vb.add_child(desc)

	var btn := Button.new()
	btn.text = "▶ 开始潜入行动 (锁定第三人称视角)"
	btn.custom_minimum_size = Vector2(280, 44)
	btn.add_theme_font_size_override("font_size", 16)
	btn.pressed.connect(func():
		_start_banner.visible = false
		resume_requested.emit()
	)
	vb.add_child(btn)


func _build_pause_menu() -> void:
	_pause_overlay = PanelContainer.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_pause_overlay.offset_left = -260
	_pause_overlay.offset_right = 260
	_pause_overlay.offset_top = -200
	_pause_overlay.offset_bottom = 200
	_pause_overlay.visible = false
	_pause_overlay.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.045, 0.075, 0.94), Color(0.20, 0.85, 1.0, 0.8), 10))
	add_child(_pause_overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	_pause_overlay.add_child(vb)

	var title := Label.new()
	title.text = "战术指挥中心 // PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.24, 0.88, 1.0))
	vb.add_child(title)

	var btn_resume := Button.new()
	btn_resume.text = "▶ 继续战斗 (ESC)"
	btn_resume.custom_minimum_size = Vector2(0, 38)
	btn_resume.pressed.connect(func(): resume_requested.emit())
	vb.add_child(btn_resume)

	var lbl_m := Label.new()
	lbl_m.text = "选择行动关卡："
	lbl_m.add_theme_font_size_override("font_size", 13)
	vb.add_child(lbl_m)

	var m_row := HBoxContainer.new()
	for i in range(MissionBuilder.MISSIONS.size()):
		var mb := Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.text = MissionBuilder.MISSIONS[i]["code"]
		mb.pressed.connect(func():
			_pause_overlay.visible = false
			mission_selected.emit(i)
		)
		m_row.add_child(mb)
	vb.add_child(m_row)

	var lbl_q := Label.new()
	lbl_q.text = "画质与性能优化档位 (F4 实时切换)："
	lbl_q.add_theme_font_size_override("font_size", 13)
	vb.add_child(lbl_q)

	var q_row := HBoxContainer.new()
	var q_names := ["低 (核显60帧)", "中 (轻薄本)", "高 (3A均衡)", "极致 3A"]
	for i in range(4):
		var qb := Button.new()
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.text = q_names[i]
		qb.pressed.connect(func(): quality_selected.emit(i))
		q_row.add_child(qb)
	vb.add_child(q_row)

	var row_actions := HBoxContainer.new()
	var btn_rewind := Button.new()
	btn_rewind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_rewind.text = "↺ 倒带重录当前轨 (R)"
	btn_rewind.pressed.connect(func():
		_pause_overlay.visible = false
		rewind_requested.emit()
	)
	row_actions.add_child(btn_rewind)

	var btn_clear := Button.new()
	btn_clear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_clear.text = "✕ 清空当前轨录像"
	btn_clear.pressed.connect(func():
		clear_track_requested.emit(_active_track_idx)
	)
	row_actions.add_child(btn_clear)
	vb.add_child(row_actions)


func _build_victory_menu() -> void:
	_victory_overlay = PanelContainer.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_victory_overlay.offset_left = -280
	_victory_overlay.offset_right = 280
	_victory_overlay.offset_top = 155
	_victory_overlay.offset_bottom = 355
	_victory_overlay.visible = false
	_victory_overlay.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.07, 0.06, 0.90), Color(0.22, 1.0, 0.55, 0.85), 10))
	add_child(_victory_overlay)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	_victory_overlay.add_child(vb)

	var t := Label.new()
	t.text = "★ 行动完成 // 正在播放全小队 12s 同步动作回放 ★"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(0.28, 1.0, 0.56))
	vb.add_child(t)

	_lbl_victory_stats = Label.new()
	_lbl_victory_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_victory_stats.add_theme_font_size_override("font_size", 14)
	vb.add_child(_lbl_victory_stats)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var btn_next := Button.new()
	btn_next.text = "▶ 下一行动关卡"
	btn_next.custom_minimum_size = Vector2(180, 40)
	btn_next.pressed.connect(func():
		_victory_overlay.visible = false
		next_mission_requested.emit()
	)
	row.add_child(btn_next)

	var btn_retry := Button.new()
	btn_retry.text = "↺ 重新挑战"
	btn_retry.custom_minimum_size = Vector2(150, 40)
	btn_retry.pressed.connect(func():
		_victory_overlay.visible = false
		rewind_requested.emit()
	)
	row.add_child(btn_retry)
	vb.add_child(row)


func set_start_banner_visible(vis: bool) -> void:
	_start_banner.visible = vis


func set_pause_visible(vis: bool) -> void:
	_pause_overlay.visible = vis


func show_victory(stats_text: String) -> void:
	_lbl_victory_stats.text = stats_text
	_victory_overlay.visible = true


func hide_victory() -> void:
	_victory_overlay.visible = false


func toggle_perf_panel() -> void:
	_perf_visible = not _perf_visible
	var p: Control = _lbl_perf.get_meta("panel")
	p.visible = _perf_visible


func update_hud(
	mission_cfg: Dictionary,
	cores: Array,
	enemies: Array,
	active_op: OperatorUnit,
	active_track: int,
	is_bullet_time: bool,
	is_tactical_view: bool,
	is_replay: bool,
	perf_text: String
) -> void:
	_active_track_idx = active_track
	_is_aiming = active_op != null and active_op.is_aiming

	_lbl_mission.text = "%s" % mission_cfg["title"]

	var alive_enemies := 0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive:
			alive_enemies += 1

	var obj_lines := PackedStringArray()
	obj_lines.append(mission_cfg["subtitle"])
	for c in cores:
		if is_instance_valid(c):
			var state := "✅ 已夺取" if c.is_secured else ("骇入中 %d%%" % int(c.progress * 100.0))
			obj_lines.append("• %s: %s" % [c.core_label, state])
	obj_lines.append("• 剩余敌方单位: %d" % alive_enemies)
	_lbl_objectives.text = "\n".join(obj_lines)

	if _timeline_engine:
		_lbl_clock.text = "T+ %05.2f / %.2fs" % [_timeline_engine.get_time_seconds(), TimeLoopEngine.LOOP_DURATION]

	var meta: Dictionary = TimeLoopEngine.TRACK_META[active_track]
	if is_replay:
		_lbl_mode.text = "★ 全速 12s 三轨同步回放 ★"
		_lbl_mode.add_theme_color_override("font_color", Color(0.28, 1.0, 0.56))
	elif is_tactical_view:
		_lbl_mode.text = "◎ 战术无人机俯瞰规划 (按 Tab 返回第三人称)"
		_lbl_mode.add_theme_color_override("font_color", Color(1.0, 0.82, 0.25))
	elif is_bullet_time:
		_lbl_mode.text = "⏱ 子弹时间 0.35x · 录制 %s" % meta["name"]
		_lbl_mode.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	else:
		_lbl_mode.text = "● 正在录制 轨道 %d · %s" % [active_track + 1, meta["name"]]
		_lbl_mode.add_theme_color_override("font_color", meta["color"])

	if is_instance_valid(active_op):
		var cd := active_op.get_ability_cooldown_ratio()
		var skill_str := "就绪 [Q]" if cd <= 0.01 else ("冷却 %d%%" % int((1.0 - cd) * 100.0))
		_lbl_operator_status.text = (
			"%s | 生命: %d/%d | %s (%s) | %s" % [
				meta["name"], int(active_op.hp), int(active_op.max_hp),
				meta["skill_name"], skill_str, meta["alt_name"]
			]
		)

	for i in range(_track_buttons.size()):
		var b := _track_buttons[i]
		var tr_col: Color = TimeLoopEngine.TRACK_META[i]["color"]
		var has_rec: bool = _timeline_engine != null and _timeline_engine.tracks[i]["has_recording"]
		var tag := " ●录制" if i == active_track else (" ◈回放" if has_rec else " ○待命")
		b.text = "[%d] %s%s" % [i + 1, TimeLoopEngine.TRACK_META[i]["name"].split(" · ")[0], tag]
		b.modulate = tr_col.lightened(0.35) if i == active_track else Color(0.75, 0.80, 0.86)

	_lbl_perf.text = perf_text
	_crosshair_root.visible = not is_tactical_view and not is_replay and not _pause_overlay.visible and not _start_banner.visible
	_crosshair_root.scale = Vector2(0.65, 0.65) if _is_aiming else Vector2(1.0, 1.0)
	_timeline_canvas.queue_redraw()


func _process(delta: float) -> void:
	var dt := minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	if _callout_timer > 0.0:
		_callout_timer -= dt
		if _callout_timer <= 0.0:
			_lbl_callout.visible = false
	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= dt
		if _hitmarker_timer <= 0.0:
			_hitmarker.visible = false
