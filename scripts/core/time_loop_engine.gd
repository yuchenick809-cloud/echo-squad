class_name TimeLoopEngine
extends Node

## Deterministic 60Hz Multi-Track Time-Loop Recording & Causality Engine
## 12.0 seconds per tactical loop (720 deterministic physics ticks).

const TICK_RATE: int = 60
const LOOP_DURATION: float = 12.0
const LOOP_TICKS: int = 720
const TRACK_COUNT: int = 3

const TRACK_META := [
	{
		"id": "vanguard",
		"name": "先锋 · VANGUARD",
		"role": "重装防爆盾 / 破门闪光",
		"color": Color(0.14, 0.88, 1.0),
		"model": "res://assets/models/operators/operator_vanguard.glb",
		"skill_name": "破门震撼弹 (Q)",
		"alt_name": "举起防爆盾 (右键)",
	},
	{
		"id": "spectre",
		"name": "幽灵 · SPECTRE",
		"role": "穿甲狙击 / 弱点狙杀",
		"color": Color(0.22, 1.0, 0.48),
		"model": "res://assets/models/operators/operator_spectre.glb",
		"skill_name": "穿甲脉冲弹 (Q)",
		"alt_name": "过肩狙击镜 (右键)",
	},
	{
		"id": "phantom",
		"name": "幻影 · PHANTOM",
		"role": "黑客渗透 / EMP 瘫痪",
		"color": Color(1.0, 0.68, 0.14),
		"model": "res://assets/models/operators/operator_phantom.glb",
		"skill_name": "EMP 电磁脉冲 (Q)",
		"alt_name": "精准点射 (右键) | E 骇入核心",
	},
]

var tracks: Array[Dictionary] = []
var current_tick: int = 0
var active_track: int = 0
var paradox_saves_total: int = 0


func _init() -> void:
	reset_all()


func reset_all() -> void:
	tracks.clear()
	paradox_saves_total = 0
	for i in range(TRACK_COUNT):
		tracks.append({
			"frames": [],
			"has_recording": false,
			"recorded_length": 0,
			"prev_death_tick": -1,
			"events": [],
		})
	current_tick = 0


func prepare_track_for_recording(track_idx: int) -> void:
	var tr: Dictionary = tracks[track_idx]
	tr["frames"] = []
	tr["frames"].resize(LOOP_TICKS)
	tr["has_recording"] = true
	tr["recorded_length"] = 0
	tr["prev_death_tick"] = -1
	tr["events"] = []


func clear_track(track_idx: int) -> void:
	tracks[track_idx] = {
		"frames": [],
		"has_recording": false,
		"recorded_length": 0,
		"prev_death_tick": -1,
		"events": [],
	}


func record_frame(track_idx: int, tick: int, inp: Dictionary) -> void:
	if tick < 0 or tick >= LOOP_TICKS:
		return
	var tr: Dictionary = tracks[track_idx]
	if tr["frames"].size() != LOOP_TICKS:
		tr["frames"].resize(LOOP_TICKS)
	tr["frames"][tick] = inp.duplicate()
	tr["has_recording"] = true
	if tick + 1 > tr["recorded_length"]:
		tr["recorded_length"] = tick + 1


func get_frame(track_idx: int, tick: int) -> Dictionary:
	var tr: Dictionary = tracks[track_idx]
	if not tr["has_recording"] or tick < 0 or tick >= tr["recorded_length"]:
		return {}
	var data = tr["frames"][tick]
	if data is Dictionary:
		return data
	return {}


func add_event(track_idx: int, tick: int, ev_type: String) -> void:
	var tr: Dictionary = tracks[track_idx]
	var evs: Array = tr["events"]
	# Avoid cluttering adjacent ticks with duplicate event icons
	if evs.size() > 0:
		var last: Dictionary = evs[evs.size() - 1]
		if last["type"] == ev_type and abs(int(last["tick"]) - tick) < 10:
			return
	evs.append({"tick": clampi(tick, 0, LOOP_TICKS - 1), "type": ev_type})


func set_death_tick(track_idx: int, tick: int) -> void:
	var tr: Dictionary = tracks[track_idx]
	if tr["prev_death_tick"] == -1:
		tr["prev_death_tick"] = tick
	add_event(track_idx, tick, "kia")


func get_time_seconds() -> float:
	return float(current_tick) / float(TICK_RATE)


func get_progress() -> float:
	return clampf(float(current_tick) / float(LOOP_TICKS), 0.0, 1.0)
