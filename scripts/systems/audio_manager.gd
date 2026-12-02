class_name AudioManager
extends Node

## Lightweight Pooled Tactical SFX & Atmospheric Drone Player (zero runtime stutter)

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _ambient_player: AudioStreamPlayer = null

const SFX_FILES := {
	"rifle": "res://assets/audio/sfx/rifle_shot.wav",
	"sniper": "res://assets/audio/sfx/sniper_shot.wav",
	"smg": "res://assets/audio/sfx/smg_shot.wav",
	"heavy": "res://assets/audio/sfx/heavy_shot.wav",
	"shield_clang": "res://assets/audio/sfx/shield_clang.wav",
	"breach": "res://assets/audio/sfx/breach_blast.wav",
	"emp": "res://assets/audio/sfx/emp_pulse.wav",
	"rewind": "res://assets/audio/sfx/time_rewind.wav",
	"paradox": "res://assets/audio/sfx/paradox_save.wav",
	"hack": "res://assets/audio/sfx/hack_tick.wav",
	"step": "res://assets/audio/sfx/footsteps.wav",
	"ambient": "res://assets/audio/sfx/ambient_hum.wav",
}


func _ready() -> void:
	for i in range(14):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)

	for key in SFX_FILES.keys():
		var path: String = SFX_FILES[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)

	# Looping atmospheric black-site ambient drone
	if _streams.has("ambient"):
		var st: AudioStreamWAV = _streams["ambient"]
		if st is AudioStreamWAV:
			st.loop_mode = AudioStreamWAV.LOOP_FORWARD
			st.loop_begin = 0
			st.loop_end = int(st.get_length() * st.mix_rate)
		_ambient_player = AudioStreamPlayer.new()
		_ambient_player.stream = st
		_ambient_player.volume_db = -18.0
		add_child(_ambient_player)
		_ambient_player.play()


func play_sfx(key: String, volume_db: float = -4.0, pitch_jitter: float = 0.06) -> void:
	if not _streams.has(key):
		return
	var p := _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[key]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	p.play()
