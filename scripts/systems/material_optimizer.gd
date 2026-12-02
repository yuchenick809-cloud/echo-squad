class_name MaterialOptimizer
extends Node

## Central AAA Shared PBR Material Library & GPU VRAM Optimizer
## Loads the 6 shared 1024x1024 VRAM-compressed PBR texture sets ONCE (~24 MB VRAM total!)
## and binds standardized ORMMaterial3D / StandardMaterial3D instances across every GLB
## and MultiMeshInstance3D in the scene by material name (Mat_ConcreteWall, Mat_KevlarNavy, etc.).

var _materials: Dictionary = {}
var _tex_cache: Dictionary = {}
var _bound_count: int = 0


func _ready() -> void:
	_build_shared_palette()


func _load_tex(filename: String) -> Texture2D:
	if not _tex_cache.has(filename):
		var path := "res://assets/textures/pbr/%s" % filename
		if ResourceLoader.exists(path):
			_tex_cache[filename] = load(path)
	return _tex_cache.get(filename, null)


func _make_orm_mat(
	mat_name: String,
	tint: Color,
	prefix: String,
	uv_scale: float = 1.0,
	normal_scale: float = 1.0,
	emissive_tex: String = "",
	emissive_energy: float = 0.0,
	clearcoat: float = 0.0
) -> ORMMaterial3D:
	var m := ORMMaterial3D.new()
	m.resource_name = mat_name
	m.albedo_color = tint
	m.albedo_texture = _load_tex("%s_albedo.png" % prefix)
	m.orm_texture = _load_tex("%s_orm.png" % prefix)
	var nrm := _load_tex("%s_normal.png" % prefix)
	if nrm:
		m.normal_enabled = true
		m.normal_texture = nrm
		m.normal_scale = normal_scale
	m.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if clearcoat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.14
	if emissive_tex != "":
		m.emission_enabled = true
		m.emission_texture = _load_tex(emissive_tex)
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_energy_multiplier = emissive_energy
	return m


func _make_std_mat(
	mat_name: String,
	albedo: Color,
	roughness: float,
	metallic: float,
	emissive: Color = Color.BLACK,
	emissive_energy: float = 0.0,
	alpha: float = 1.0,
	clearcoat: float = 0.0
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = mat_name
	m.albedo_color = Color(albedo.r, albedo.g, albedo.b, alpha)
	m.roughness = roughness
	m.metallic = metallic
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if clearcoat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.08
	if emissive_energy > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = emissive_energy
	return m


func _build_shared_palette() -> void:
	if not _materials.is_empty():
		return
	_materials["Mat_KevlarNavy"] = _make_orm_mat("Mat_KevlarNavy", Color(0.24, 0.32, 0.44), "kevlar", 2.6, 0.95)
	_materials["Mat_KevlarSlate"] = _make_orm_mat("Mat_KevlarSlate", Color(0.28, 0.31, 0.35), "kevlar", 2.6, 0.95)
	_materials["Mat_KevlarOlive"] = _make_orm_mat("Mat_KevlarOlive", Color(0.29, 0.35, 0.25), "kevlar", 2.6, 0.95)
	_materials["Mat_KevlarCrimson"] = _make_orm_mat("Mat_KevlarCrimson", Color(0.46, 0.14, 0.15), "kevlar", 2.6, 0.95)
	_materials["Mat_KevlarCharcoal"] = _make_orm_mat("Mat_KevlarCharcoal", Color(0.18, 0.20, 0.23), "kevlar", 3.0, 1.0)
	_materials["Mat_TanGear"] = _make_orm_mat("Mat_TanGear", Color(0.62, 0.52, 0.37), "kevlar", 3.4, 0.9)
	_materials["Mat_Balaclava"] = _make_orm_mat("Mat_Balaclava", Color(0.14, 0.15, 0.17), "kevlar", 4.5, 0.7)

	_materials["Mat_ArmorDark"] = _make_orm_mat("Mat_ArmorDark", Color(0.54, 0.60, 0.68), "gunmetal", 2.0, 0.85, "", 0.0, 0.18)
	_materials["Mat_ArmorTitanium"] = _make_orm_mat("Mat_ArmorTitanium", Color(0.76, 0.82, 0.88), "gunmetal", 2.0, 0.8)
	_materials["Mat_ArmorCrimson"] = _make_orm_mat("Mat_ArmorCrimson", Color(0.78, 0.20, 0.20), "gunmetal", 2.0, 0.85)
	_materials["Mat_Gunmetal"] = _make_orm_mat("Mat_Gunmetal", Color(0.66, 0.70, 0.76), "gunmetal", 2.8, 0.9)

	_materials["Mat_GunPolymer"] = _make_std_mat("Mat_GunPolymer", Color(0.11, 0.12, 0.14), 0.52, 0.12)
	_materials["Mat_Rubber"] = _make_std_mat("Mat_Rubber", Color(0.08, 0.09, 0.10), 0.82, 0.02)
	_materials["Mat_VisorGlass"] = _make_std_mat("Mat_VisorGlass", Color(0.04, 0.10, 0.16), 0.08, 0.35, Color.BLACK, 0.0, 1.0, 0.9)
	_materials["Mat_BallisticGlass"] = _make_std_mat("Mat_BallisticGlass", Color(0.42, 0.72, 0.86), 0.10, 0.15, Color(0.08, 0.24, 0.32), 0.35, 0.34, 0.8)

	_materials["Mat_EmissiveCyan"] = _make_std_mat("Mat_EmissiveCyan", Color(0.20, 0.92, 1.0), 0.15, 0.1, Color(0.16, 0.92, 1.0), 4.2)
	_materials["Mat_EmissiveGreen"] = _make_std_mat("Mat_EmissiveGreen", Color(0.22, 1.0, 0.48), 0.15, 0.1, Color(0.20, 1.0, 0.45), 4.0)
	_materials["Mat_EmissiveAmber"] = _make_std_mat("Mat_EmissiveAmber", Color(1.0, 0.70, 0.14), 0.15, 0.1, Color(1.0, 0.65, 0.10), 4.2)
	_materials["Mat_EmissiveCrimson"] = _make_std_mat("Mat_EmissiveCrimson", Color(1.0, 0.14, 0.14), 0.15, 0.1, Color(1.0, 0.10, 0.12), 4.8)
	_materials["Mat_EmissiveWhite"] = _make_std_mat("Mat_EmissiveWhite", Color(0.95, 0.98, 1.0), 0.10, 0.0, Color(0.94, 0.97, 1.0), 5.0)

	_materials["Mat_ConcreteWet"] = _make_orm_mat("Mat_ConcreteWet", Color(0.90, 0.93, 0.98), "concrete_wet", 1.0, 1.05)
	_materials["Mat_ConcreteWall"] = _make_orm_mat("Mat_ConcreteWall", Color(0.88, 0.91, 0.96), "concrete_wall", 0.55, 1.2)
	_materials["Mat_HazardSteel"] = _make_orm_mat("Mat_HazardSteel", Color(0.95, 0.95, 0.95), "hazard_steel", 1.0, 1.0)
	_materials["Mat_ServerPanel"] = _make_orm_mat("Mat_ServerPanel", Color(0.92, 0.96, 1.0), "server_panel", 1.0, 1.0, "server_panel_emissive.png", 3.6)


func get_material(mat_name: String) -> Material:
	_build_shared_palette()
	# Blender sometimes appends .001 when multiple objects exist; strip numeric suffix
	var base := mat_name.split(".")[0]
	return _materials.get(base, null)


func optimize_tree(root: Node) -> int:
	_build_shared_palette()
	_bound_count = 0
	_walk(root)
	return _bound_count


func _resolve_surface_name(mat: Material, mesh: Mesh, surf_idx: int) -> String:
	if mat != null and mat.resource_name != "":
		return mat.resource_name
	if mesh is ArrayMesh:
		return (mesh as ArrayMesh).surface_get_name(surf_idx)
	return ""


func _walk(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh is ArrayMesh:
			var am := mi.mesh as ArrayMesh
			var surf_cnt := am.get_surface_count()
			for s in range(surf_cnt):
				var existing := mi.get_active_material(s)
				var rname := _resolve_surface_name(existing, am, s)
				var shared := get_material(rname)
				if shared:
					mi.set_surface_override_material(s, shared)
					_bound_count += 1
				elif _bound_count == 0 and s == 0:
					print("[OPT_DEBUG] Unmatched ArrayMesh surf='%s' mat='%s'" % [am.surface_get_name(s), existing.resource_name if existing else "null"])
	elif node is MultiMeshInstance3D:
		var mmi := node as MultiMeshInstance3D
		if mmi.multimesh != null and mmi.multimesh.mesh is ArrayMesh:
			var am := mmi.multimesh.mesh as ArrayMesh
			for s in range(am.get_surface_count()):
				var existing := am.surface_get_material(s)
				var rname := _resolve_surface_name(existing, am, s)
				var shared := get_material(rname)
				if shared:
					am.surface_set_material(s, shared)
					_bound_count += 1
				elif _bound_count == 0 and s == 0:
					print("[OPT_DEBUG] Unmatched MM surf='%s' mat='%s'" % [am.surface_get_name(s), existing.resource_name if existing else "null"])
	for c in node.get_children():
		_walk(c)


func clear_cache() -> void:
	# Keep shared PBR materials resident across mission switches (zero reload hitch!)
	pass
