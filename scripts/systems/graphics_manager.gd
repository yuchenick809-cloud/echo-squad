class_name GraphicsManager
extends Node

## Adaptive AAA Graphics & Performance Optimization Controller
## Specifically engineered to deliver cinematic Forward+ PBR quality while staying
## buttery-smooth on ordinary laptops (e.g., NVIDIA MX450 2GB VRAM / Intel Iris Xe).

signal preset_changed(preset_name: String, details: String)

enum QualityPreset { LOW = 0, MEDIUM = 1, HIGH = 2, ULTRA = 3 }

const PRESET_LABELS := {
	QualityPreset.LOW: "低画质 (核显极速 60FPS)",
	QualityPreset.MEDIUM: "中画质 (轻薄本流畅)",
	QualityPreset.HIGH: "高画质 (3A 均衡推荐)",
	QualityPreset.ULTRA: "极致 3A (全特效)",
}

var current_preset: QualityPreset = QualityPreset.HIGH
var world_env: WorldEnvironment = null
var sun_light: DirectionalLight3D = null
var gpu_name: String = ""


func _ready() -> void:
	gpu_name = RenderingServer.get_video_adapter_name()


func bind_scene(env_node: WorldEnvironment, dir_light: DirectionalLight3D) -> void:
	world_env = env_node
	sun_light = dir_light
	var auto_preset := detect_recommended_preset()
	apply_preset(auto_preset)


func detect_recommended_preset() -> QualityPreset:
	var lower := gpu_name.to_lower()
	if "rtx 40" in lower or "rtx 30" in lower or "rtx 50" in lower or "rx 7" in lower or "rx 68" in lower:
		return QualityPreset.ULTRA
	if "mx450" in lower or "mx550" in lower or "gtx 16" in lower or "gtx 10" in lower or "rtx 20" in lower:
		return QualityPreset.HIGH
	if "iris" in lower or "uhd" in lower or "vega" in lower or "radeon graphics" in lower:
		return QualityPreset.MEDIUM
	return QualityPreset.HIGH


func cycle_preset() -> void:
	var next_idx: int = (int(current_preset) + 1) % 4
	apply_preset(next_idx as QualityPreset)


func apply_preset(preset: QualityPreset) -> void:
	current_preset = preset
	var vp := get_viewport()
	var env: Environment = world_env.environment if world_env else null

	match preset:
		QualityPreset.LOW:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 0.72
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.use_taa = false
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
			if env:
				env.ssao_enabled = false
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = false
				env.fog_enabled = true
				env.glow_enabled = true
				env.glow_intensity = 0.45

		QualityPreset.MEDIUM:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.80
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.use_taa = false
			RenderingServer.directional_shadow_atlas_set_size(1024, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			if env:
				env.ssao_enabled = false
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = false
				env.fog_enabled = true
				env.glow_enabled = true
				env.glow_intensity = 0.65

		QualityPreset.HIGH:
			# Tuned for 60 FPS on MX450 (2GB VRAM) / GTX 1050 / Iris Xe with crisp AAA look!
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			vp.scaling_3d_scale = 0.88
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.use_taa = false
			RenderingServer.directional_shadow_atlas_set_size(1536, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
			if env:
				env.ssao_enabled = true
				env.ssao_radius = 1.4
				env.ssao_intensity = 1.8
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = false
				env.fog_enabled = true
				env.glow_enabled = true
				env.glow_intensity = 0.78

		QualityPreset.ULTRA:
			vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_2X
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			vp.use_taa = true
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
			if env:
				env.ssao_enabled = true
				env.ssao_radius = 1.8
				env.ssao_intensity = 2.1
				env.ssil_enabled = false
				env.ssr_enabled = false
				env.volumetric_fog_enabled = true
				env.volumetric_fog_density = 0.016
				env.fog_enabled = true
				env.glow_enabled = true
				env.glow_intensity = 0.85

	if sun_light:
		sun_light.shadow_enabled = true
		sun_light.shadow_blur = 1.2 if preset >= QualityPreset.HIGH else 0.8

	var scale_pct := int(round(vp.scaling_3d_scale * 100.0))
	var details := "%s | 渲染缩放 %d%%" % [PRESET_LABELS[preset], scale_pct]
	preset_changed.emit(PRESET_LABELS[preset], details)


func get_telemetry_text() -> String:
	var fps := Engine.get_frames_per_second()
	var frame_ms: float = 1000.0 / maxf(float(fps), 1.0)
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / (1024.0 * 1024.0)
	var scale_pct := int(round(get_viewport().scaling_3d_scale * 100.0))
	return (
		"FPS: %d (%.1f ms) | DrawCalls: %d | Tris: %dK\n" % [fps, frame_ms, draw_calls, prims / 1000]
		+ "VRAM: %.0f MB | 缩放: %d%% | 画质: %s\n" % [vram_mb, scale_pct, PRESET_LABELS[current_preset]]
		+ "GPU: %s" % gpu_name
	)
