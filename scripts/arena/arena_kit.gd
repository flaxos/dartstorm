class_name ArenaKit
extends RefCounted
## Helpers for building arenas and props out of primitive shapes.
## Everything collidable goes on the WORLD layer so darts, actors and the
## navigation bake all see the same geometry.

enum SurfaceType {
	DEFAULT,
	PLASTIC,
	WOOD,
	METAL,
	CARDBOARD,
	SANDSTONE,
	COBBLE,
	BRICK,
	SAND,
	SANDSTONE_SMOOTH,
}

const WOOD_SHADER := preload("res://assets/materials/toy_wood.gdshader")
const TOON_SHADER := preload("res://assets/materials/dartstorm_toon.gdshader")
const OUTLINE_SHADER := preload("res://assets/materials/toon_outline.gdshader")
const CLOTH_FLAG_SHADER := preload("res://assets/materials/cloth_flag.gdshader")

const TRUNK := Color(0.48, 0.30, 0.16)
const LEAF := Color(0.24, 0.70, 0.24)
const LEAF_LIGHT := Color(0.42, 0.84, 0.28)
const INK_NAVY := Color(0.039, 0.094, 0.239, 1.0)

static var _materials: Dictionary = {}
static var _toon_materials: Dictionary = {}
static var _outline_materials: Dictionary = {}
static var _uhd_materials: Dictionary = {}

static var _sandstone_albedo: Texture2D = preload("res://assets/textures/arenas/sandstone_albedo.png")
static var _sandstone_normal: Texture2D = preload("res://assets/textures/arenas/sandstone_normal.png")
static var _sandstone_orm: Texture2D = preload("res://assets/textures/arenas/sandstone_orm.png")

static var _sandstone_smooth_albedo: Texture2D = preload("res://assets/textures/arenas/sandstone_smooth_albedo.png")
static var _sandstone_smooth_normal: Texture2D = preload("res://assets/textures/arenas/sandstone_smooth_normal.png")
static var _sandstone_smooth_orm: Texture2D = preload("res://assets/textures/arenas/sandstone_smooth_orm.png")

static var _cobble_albedo: Texture2D = preload("res://assets/textures/arenas/cobble_albedo.png")
static var _cobble_normal: Texture2D = preload("res://assets/textures/arenas/cobble_normal.png")
static var _cobble_orm: Texture2D = preload("res://assets/textures/arenas/cobble_orm.png")

static var _sand_albedo: Texture2D = preload("res://assets/textures/arenas/sand_albedo.png")
static var _sand_normal: Texture2D = preload("res://assets/textures/arenas/sand_normal.png")
static var _sand_orm: Texture2D = preload("res://assets/textures/arenas/sand_orm.png")

static var _wood_normal: Texture2D = preload("res://assets/textures/arenas/wood_normal.png")
static var _wood_orm: Texture2D = preload("res://assets/textures/arenas/wood_orm.png")

static var _brick_albedo: Texture2D = preload("res://assets/textures/arenas/brick_albedo.png")
static var _brick_normal: Texture2D = preload("res://assets/textures/arenas/brick_normal.png")
static var _brick_orm: Texture2D = preload("res://assets/textures/arenas/brick_orm.png")

static var _plastic_normal: Texture2D = preload("res://assets/textures/pbr/blaster_body_normal.png")
static var _plastic_orm: Texture2D = preload("res://assets/textures/pbr/blaster_body_orm.png")
static var _metal_normal: Texture2D = preload("res://assets/textures/pbr/brushed_metal_normal.png")
static var _metal_orm: Texture2D = preload("res://assets/textures/pbr/brushed_metal_orm.png")

static var _foliage_albedo: Texture2D = preload("res://assets/textures/stylized/foliage_leaf_albedo.png")
static var _foliage_normal: Texture2D = preload("res://assets/textures/stylized/foliage_leaf_normal.png")
static var _bark_albedo: Texture2D = preload("res://assets/textures/stylized/bark_oak_albedo.png")
static var _bark_normal: Texture2D = preload("res://assets/textures/stylized/bark_oak_normal.png")
static var _shingle_albedo: Texture2D = preload("res://assets/textures/stylized/shingle_roof_albedo.png")
static var _shingle_normal: Texture2D = preload("res://assets/textures/stylized/shingle_roof_normal.png")
const GRASS_ALBEDO: Texture2D = preload("res://assets/textures/stylized/grass_tuft_albedo.png")
const GRASS_NORMAL: Texture2D = preload("res://assets/textures/stylized/grass_tuft_normal.png")


static func clear_materials() -> void:
	_materials.clear()
	_toon_materials.clear()
	_outline_materials.clear()
	_uhd_materials.clear()


## Optional ORM surface for explicit UHD slots. Moving props use mesh UVs.
static func uhd_material(id: String, tint: Color, fallback: Material, scale: float,
		world_space: bool = true, normal_strength: float = 0.65,
		triplanar_sharpness: float = 1.0, vertex_color: bool = false) -> Material:
	if not UhdPack.active():
		return fallback
	var key := [id, tint, scale, world_space, normal_strength, triplanar_sharpness, vertex_color]
	if _uhd_materials.has(key):
		return _uhd_materials[key]
	var albedo := UhdPack.texture(id + "_albedo")
	var normal := UhdPack.texture(id + "_normal")
	var orm := UhdPack.texture(id + "_orm")
	if albedo == null or normal == null or orm == null:
		return fallback
	var surface := ORMMaterial3D.new()
	surface.resource_name = "UHD " + id
	surface.albedo_color = tint
	surface.albedo_texture = albedo
	surface.orm_texture = orm
	surface.normal_enabled = true
	surface.normal_texture = normal
	surface.normal_scale = normal_strength
	if id == "foliage":
		surface.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if vertex_color:
		surface.vertex_color_use_as_albedo = true
	surface.ao_enabled = true
	surface.ao_light_affect = 0.4
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	surface.uv1_scale = Vector3.ONE * scale
	surface.uv1_triplanar = world_space
	surface.uv1_world_triplanar = world_space
	surface.uv1_triplanar_sharpness = triplanar_sharpness
	_uhd_materials[key] = surface
	return surface


## Applies an explicit UHD material to either a MeshInstance3D or a body owning "Mesh".
static func paint_uhd(target: Node, id: String, tint: Color, scale: float,
		world_space: bool = true, normal_strength: float = 0.65,
		triplanar_sharpness: float = 4.0) -> void:
	if target == null or not UhdPack.active():
		return
	var mesh := target as MeshInstance3D
	if mesh == null:
		mesh = target.get_node_or_null("Mesh") as MeshInstance3D
	if mesh != null:
		mesh.material_override = uhd_material(id, tint, mesh.material_override, scale,
				world_space, normal_strength, triplanar_sharpness)


## Replaces a toon ShaderMaterial surface slot while preserving albedo tint and vertex AO.
static func paint_shader_surface(mesh: MeshInstance3D, surface_idx: int, id: String,
		scale: float, tint_mul: Color = Color.WHITE, world_space: bool = true,
		normal_strength: float = 0.65) -> void:
	if mesh == null or not UhdPack.active() or mesh.mesh == null:
		return
	var shader_mat := mesh.get_active_material(surface_idx) as ShaderMaterial
	if shader_mat == null:
		return
	var base_tint := Color.WHITE
	var raw_tint: Variant = shader_mat.get_shader_parameter(&"albedo_color")
	if raw_tint is Color:
		base_tint = raw_tint
	var vcol := bool(shader_mat.get_shader_parameter(&"use_vertex_color"))
	var tint := Color(
		minf(1.0, base_tint.r * tint_mul.r),
		minf(1.0, base_tint.g * tint_mul.g),
		minf(1.0, base_tint.b * tint_mul.b),
		base_tint.a
	)
	mesh.set_surface_override_material(surface_idx, uhd_material(id, tint, shader_mat, scale,
			world_space, normal_strength, 2.0, vcol))


## True when inverted-hull warm-navy comic outlines should be attached for the active
## GraphicsQuality tier and rendering backend (disabled on Low & Web/Mobile Compatibility).
static func should_use_outlines(is_hero_or_fp: bool = false) -> bool:
	if RenderingServer.get_rendering_device() == null:
		return false
	if is_instance_valid(GameSettings):
		var q: int = GameSettings.graphics_quality
		if q <= GameSettings.GraphicsQuality.LOW:
			return false
		if q == GameSettings.GraphicsQuality.MEDIUM:
			return is_hero_or_fp
	return true


## Cached warm-navy comic silhouette outline ShaderMaterial (for Material.next_pass).
static func outline_mat(scale_mult: float = 1.0, is_hero_or_fp: bool = false) -> ShaderMaterial:
	if scale_mult <= 0.0 or not should_use_outlines(is_hero_or_fp):
		return null
	var key := "%.3f|%s" % [scale_mult, "H" if is_hero_or_fp else "W"]
	if _outline_materials.has(key):
		return _outline_materials[key] as ShaderMaterial
	var out_mat := ShaderMaterial.new()
	out_mat.shader = OUTLINE_SHADER
	out_mat.set_shader_parameter(&"outline_color", INK_NAVY)
	out_mat.set_shader_parameter(&"outline_width", 0.009 * scale_mult)
	out_mat.set_shader_parameter(&"distance_scale", (0.0005 if is_hero_or_fp and scale_mult < 0.4 else 0.0020) * scale_mult)
	out_mat.set_shader_parameter(&"fade_start", 30.0)
	out_mat.set_shader_parameter(&"fade_end", 54.0)
	_outline_materials[key] = out_mat
	return out_mat


## Cached v2.0.0 Pixar / Fortnite Stylized PBR ShaderMaterial (smooth Burley/GGX + SSAO/SSIL,
## zero jagged dark inverted-hull outlines). Preserves signature for full API compatibility.
static func toon_mat(color: Color, roughness: float = 0.42, specular_strength: float = 0.52,
		_outline_scale: float = 0.0, _is_hero_or_fp: bool = false,
		shadow_tint: Color = Color(0.24, 0.28, 0.56), use_vertex_color: bool = false,
		clearcoat: float = 0.0, subsurface: float = 0.0, metallic: float = 0.0) -> ShaderMaterial:
	var key := "%s|%.2f|%.2f|%s|%s|%.2f|%.2f|%.2f" % [
		color.to_html(false), roughness, specular_strength,
		shadow_tint.to_html(false), "V" if use_vertex_color else "N",
		clearcoat, subsurface, metallic,
	]
	if _toon_materials.has(key):
		return _toon_materials[key] as ShaderMaterial
	var sm := ShaderMaterial.new()
	sm.shader = TOON_SHADER
	sm.set_shader_parameter(&"albedo_color", Color(color.r, color.g, color.b, 1.0))
	sm.set_shader_parameter(&"roughness", roughness)
	sm.set_shader_parameter(&"metallic", metallic)
	sm.set_shader_parameter(&"specular_strength", specular_strength)
	sm.set_shader_parameter(&"shadow_tint", shadow_tint)
	sm.set_shader_parameter(&"use_vertex_color", use_vertex_color)
	sm.set_shader_parameter(&"clearcoat_strength", clearcoat)
	sm.set_shader_parameter(&"subsurface_strength", subsurface)
	_toon_materials[key] = sm
	return sm


## Cached textured Pixar / Fortnite Stylized PBR material (foliage, bark, shingles, vinyl, etc.).
static func textured_pbr_mat(color: Color, albedo_tex: Texture2D, normal_tex: Texture2D,
		roughness: float = 0.65, triplanar_scale: float = 0.45, normal_scale: float = 0.70,
		subsurface: float = 0.0, clearcoat: float = 0.0, use_vertex_color: bool = false) -> ShaderMaterial:
	var a_id := albedo_tex.resource_path if albedo_tex != null else "none"
	var n_id := normal_tex.resource_path if normal_tex != null else "none"
	var key := "TX|%s|%s|%s|%.2f|%.2f|%.2f|%.2f|%.2f|%s" % [
		color.to_html(false), a_id, n_id, roughness, triplanar_scale, normal_scale,
		subsurface, clearcoat, "V" if use_vertex_color else "N",
	]
	if _toon_materials.has(key):
		return _toon_materials[key] as ShaderMaterial
	var sm := ShaderMaterial.new()
	sm.shader = TOON_SHADER
	sm.set_shader_parameter(&"albedo_color", Color(color.r, color.g, color.b, 1.0))
	sm.set_shader_parameter(&"roughness", roughness)
	sm.set_shader_parameter(&"use_triplanar", true)
	sm.set_shader_parameter(&"triplanar_scale", triplanar_scale)
	sm.set_shader_parameter(&"use_vertex_color", use_vertex_color)
	sm.set_shader_parameter(&"subsurface_strength", subsurface)
	sm.set_shader_parameter(&"clearcoat_strength", clearcoat)
	if albedo_tex != null:
		sm.set_shader_parameter(&"use_albedo_texture", true)
		sm.set_shader_parameter(&"albedo_texture", albedo_tex)
	if normal_tex != null:
		sm.set_shader_parameter(&"use_normal_map", true)
		sm.set_shader_parameter(&"texture_normal", normal_tex)
		sm.set_shader_parameter(&"normal_scale", normal_scale)
	_toon_materials[key] = sm
	return sm


## Lush painterly foliage PBR material with sunlit translucent leaf-edge subsurface bounce.
static func foliage_mat(tint: Color = Color(0.95, 1.0, 0.92), triplanar_scale: float = 0.28, use_vertex_color: bool = false) -> ShaderMaterial:
	return textured_pbr_mat(tint, _foliage_albedo, _foliage_normal, 0.82, triplanar_scale, 0.85, 0.55, 0.0, use_vertex_color)


## Stylized oak bark PBR material.
static func bark_mat(tint: Color = Color(0.98, 0.94, 0.90), triplanar_scale: float = 0.35, use_vertex_color: bool = false) -> ShaderMaterial:
	return textured_pbr_mat(tint, _bark_albedo, _bark_normal, 0.86, triplanar_scale, 0.92, 0.0, 0.0, use_vertex_color)


## Stylized scalloped cedar roof shingle PBR material.
static func shingle_mat(tint: Color, triplanar_scale: float = 0.42) -> ShaderMaterial:
	return textured_pbr_mat(tint, _shingle_albedo, _shingle_normal, 0.76, triplanar_scale, 0.85, 0.0, 0.0, false)


## Cached tactile material. Supports molded toy plastic, procedural timber, and brushed metal.
static func mat_styled(color: Color, surface: int = SurfaceType.DEFAULT,
		roughness: float = -1.0, metallic: float = -1.0, emission: float = 0.0,
		force_standard: bool = false) -> Material:
	if surface == SurfaceType.DEFAULT and not force_standard:
		# Detect desert sand / earth tones
		if (color.is_equal_approx(Color(0.88, 0.76, 0.56))
				or color.is_equal_approx(Color(0.87, 0.75, 0.55))):
			surface = SurfaceType.SAND
		# Detect sandstone / desert adobe tones
		elif (color.is_equal_approx(Color(0.86, 0.76, 0.58))
				or color.is_equal_approx(Color(0.85, 0.74, 0.55))
				or color.is_equal_approx(Color(0.74, 0.64, 0.46))
				or color.is_equal_approx(Color(0.72, 0.62, 0.44))):
			surface = SurfaceType.SANDSTONE
		# Detect desert paver / cobblestone pavement tones
		elif (color.is_equal_approx(Color(0.82, 0.72, 0.54))
				or color.is_equal_approx(Color(0.78, 0.68, 0.50))
				or color.is_equal_approx(Color(0.66, 0.60, 0.50))
				or color.is_equal_approx(Color(0.65, 0.58, 0.48))):
			surface = SurfaceType.COBBLE
		# Detect stone masonry / brick tones
		elif (color.is_equal_approx(Color(0.68, 0.70, 0.74))
				or color.is_equal_approx(Color(0.55, 0.58, 0.62))):
			surface = SurfaceType.BRICK
		# Detect timber / crate / wood tones
		elif (color.is_equal_approx(Color(0.70, 0.48, 0.30))
				or color.is_equal_approx(Color(0.68, 0.46, 0.28))
				or color.is_equal_approx(Color(0.72, 0.54, 0.36))
				or color.is_equal_approx(Color(0.55, 0.38, 0.22))
				or color.is_equal_approx(Color(0.55, 0.37, 0.22))
				or color.is_equal_approx(Color(0.76, 0.55, 0.33))
				or color.is_equal_approx(Color(0.82, 0.28, 0.20))
				or color.is_equal_approx(Color(0.45, 0.3, 0.18))
				or color.is_equal_approx(Color(0.72, 0.50, 0.30))):
			surface = SurfaceType.WOOD

	var key := "%s|%d|%.2f|%.2f|%.2f|%s" % [color.to_html(), surface, roughness, metallic, emission, "S" if force_standard else "A"]
	if _materials.has(key):
		return _materials[key]

	if surface == SurfaceType.WOOD and not force_standard:
		var sm := ShaderMaterial.new()
		sm.shader = WOOD_SHADER
		sm.set_shader_parameter(&"wood_tint", color)
		sm.set_shader_parameter(&"roughness", 0.72 if roughness < 0.0 else roughness)
		sm.set_shader_parameter(&"rim_strength", 0.18)
		sm.set_shader_parameter(&"texture_normal", _wood_normal)
		sm.set_shader_parameter(&"texture_orm", _wood_orm)
		_materials[key] = sm
		return sm

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	material.rim_enabled = false

	match surface:
		SurfaceType.SAND:
			material.albedo_texture = _sand_albedo
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_triplanar_sharpness = 24.0
			material.uv1_scale = Vector3(0.12, 0.12, 0.12)
			material.albedo_color = Color.WHITE if (color.is_equal_approx(Color(0.88, 0.76, 0.56)) or color.is_equal_approx(Color(0.87, 0.75, 0.55))) else color
			material.roughness = 0.94 if roughness < 0.0 else roughness
			material.metallic = 0.0 if metallic < 0.0 else metallic
			material.metallic_specular = 0.05
			material.normal_enabled = true
			material.normal_texture = _sand_normal
			material.normal_scale = 0.45
			material.ao_enabled = true
			material.ao_texture = _sand_orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.roughness_texture = _sand_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		SurfaceType.SANDSTONE:
			material.albedo_texture = _sandstone_albedo
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_triplanar_sharpness = 24.0
			material.uv1_scale = Vector3(0.2, 0.2, 0.2)
			if color.is_equal_approx(Color(0.86, 0.76, 0.58)) or color.is_equal_approx(Color(0.85, 0.74, 0.55)):
				material.albedo_color = Color.WHITE
			elif color.is_equal_approx(Color(0.74, 0.64, 0.46)) or color.is_equal_approx(Color(0.72, 0.62, 0.44)):
				material.albedo_color = Color(0.82, 0.78, 0.72)
			else:
				material.albedo_color = color
			material.roughness = 0.86 if roughness < 0.0 else roughness
			material.metallic = 0.0 if metallic < 0.0 else metallic
			material.metallic_specular = 0.12
			material.normal_enabled = true
			material.normal_texture = _sandstone_normal
			material.normal_scale = 0.75
			material.ao_enabled = true
			material.ao_texture = _sandstone_orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.roughness_texture = _sandstone_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		SurfaceType.SANDSTONE_SMOOTH:
			material.albedo_texture = _sandstone_smooth_albedo
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_triplanar_sharpness = 24.0
			material.uv1_scale = Vector3(0.2, 0.2, 0.2)
			if color.is_equal_approx(Color(0.86, 0.76, 0.58)) or color.is_equal_approx(Color(0.85, 0.74, 0.55)):
				material.albedo_color = Color.WHITE
			elif color.is_equal_approx(Color(0.74, 0.64, 0.46)) or color.is_equal_approx(Color(0.72, 0.62, 0.44)):
				material.albedo_color = Color(0.84, 0.79, 0.72)
			else:
				material.albedo_color = color
			material.roughness = 0.78 if roughness < 0.0 else roughness
			material.metallic = 0.0 if metallic < 0.0 else metallic
			material.metallic_specular = 0.10
			material.normal_enabled = true
			material.normal_texture = _sandstone_smooth_normal
			material.normal_scale = 0.45
			material.ao_enabled = true
			material.ao_texture = _sandstone_smooth_orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.roughness_texture = _sandstone_smooth_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		SurfaceType.COBBLE:
			material.albedo_texture = _cobble_albedo
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_triplanar_sharpness = 24.0
			material.uv1_scale = Vector3(0.18, 0.18, 0.18)
			if color.is_equal_approx(Color(0.82, 0.72, 0.54)) or color.is_equal_approx(Color(0.78, 0.68, 0.50)):
				material.albedo_color = Color.WHITE
			elif color.is_equal_approx(Color(0.66, 0.60, 0.50)) or color.is_equal_approx(Color(0.65, 0.58, 0.48)):
				material.albedo_color = Color(0.82, 0.80, 0.76)
			else:
				material.albedo_color = color
			material.roughness = 0.84 if roughness < 0.0 else roughness
			material.metallic = 0.0 if metallic < 0.0 else metallic
			material.metallic_specular = 0.10
			material.normal_enabled = true
			material.normal_texture = _cobble_normal
			material.normal_scale = 0.75
			material.ao_enabled = true
			material.ao_texture = _cobble_orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.roughness_texture = _cobble_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		SurfaceType.BRICK:
			material.albedo_texture = _brick_albedo
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_triplanar_sharpness = 24.0
			material.uv1_scale = Vector3(0.22, 0.22, 0.22)
			material.albedo_color = Color.WHITE if (color.is_equal_approx(Color(0.68, 0.70, 0.74)) or color.is_equal_approx(Color(0.55, 0.58, 0.62))) else color
			material.roughness = 0.88 if roughness < 0.0 else roughness
			material.metallic = 0.0 if metallic < 0.0 else metallic
			material.metallic_specular = 0.10
			material.normal_enabled = true
			material.normal_texture = _brick_normal
			material.normal_scale = 0.85
			material.ao_enabled = true
			material.ao_texture = _brick_orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.roughness_texture = _brick_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		SurfaceType.PLASTIC:
			material.roughness = 0.32 if roughness < 0.0 else roughness
			material.metallic = 0.04 if metallic < 0.0 else metallic
			material.metallic_specular = 0.35
			material.rim_enabled = true
			material.rim = 0.22
			material.rim_tint = 0.30
			material.normal_enabled = true
			material.normal_texture = _plastic_normal
			material.normal_scale = 0.4
			material.ao_enabled = true
			material.ao_texture = _plastic_orm
			material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			material.roughness_texture = _plastic_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		SurfaceType.METAL:
			material.roughness = 0.24 if roughness < 0.0 else roughness
			material.metallic = 0.85 if metallic < 0.0 else metallic
			material.metallic_specular = 0.50
			material.rim_enabled = false
			material.normal_enabled = true
			material.normal_texture = _metal_normal
			material.normal_scale = 0.45
			material.roughness_texture = _metal_orm
			material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			material.metallic_texture = _metal_orm
			material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		SurfaceType.CARDBOARD:
			material.roughness = 0.88 if roughness < 0.0 else roughness
			material.metallic = 0.0 if metallic < 0.0 else metallic
			material.metallic_specular = 0.10
		_:
			# DEFAULT: Clean stylized toy-cartoon satin surface (no UV-pinching plastic normal seams!)
			material.roughness = 0.68 if roughness < 0.0 else roughness
			material.metallic = 0.02 if metallic < 0.0 else metallic
			material.metallic_specular = 0.26
			material.rim_enabled = true
			material.rim = 0.24
			material.rim_tint = 0.35

	if color.a < 0.999:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = Color(color.r, color.g, color.b)
		material.emission_energy_multiplier = emission

	_materials[key] = material
	return material


## Cached flat-colour StandardMaterial3D. Always returns a valid StandardMaterial3D.
static func mat(color: Color, roughness: float = 0.75, metallic: float = 0.0,
		emission: float = 0.0) -> StandardMaterial3D:
	return mat_styled(color, SurfaceType.DEFAULT, roughness, metallic, emission, true) as StandardMaterial3D


## Solid coloured box. `pos` is the box centre.
static func box(parent: Node, size: Vector3, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, surface: int = SurfaceType.DEFAULT) -> StaticBody3D:
	var body := _body(pos, rot_deg)
	var mesh := BoxMesh.new()
	mesh.size = size
	_add_mesh(body, mesh, color, surface)
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(body, shape)
	parent.add_child(body)
	return body


## Solid upright cylinder. `pos` is its centre.
static func cylinder(parent: Node, radius: float, height: float, pos: Vector3,
		color: Color, surface: int = SurfaceType.DEFAULT) -> StaticBody3D:
	var body := _body(pos, Vector3.ZERO)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	_add_mesh(body, mesh, color, surface)
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	_add_shape(body, shape)
	parent.add_child(body)
	return body


## Solid conical / pyramid roof with matching convex hull collider on Layers.WORLD.
static func cone(parent: Node, radius: float, height: float, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, surface: int = SurfaceType.DEFAULT) -> StaticBody3D:
	var body := _body(pos, rot_deg)
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = 0.001
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	_add_mesh(body, mesh, color, surface)
	var pts := PackedVector3Array()
	var segs := 12
	var half_h := height * 0.5
	for i in segs:
		var ang := float(i) * TAU / float(segs)
		pts.append(Vector3(cos(ang) * radius, -half_h, sin(ang) * radius))
	pts.append(Vector3(0.0, half_h, 0.0))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	_add_shape(body, shape)
	parent.add_child(body)
	return body


## Solid triangular gable prism roof with matching 6-vertex convex collider on Layers.WORLD.
static func prism(parent: Node, size: Vector3, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, surface: int = SurfaceType.DEFAULT) -> StaticBody3D:
	var body := _body(pos, rot_deg)
	var mesh := PrismMesh.new()
	mesh.size = size
	_add_mesh(body, mesh, color, surface)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array([
		Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(0.0, hy, -hz),
		Vector3(-hx, -hy,  hz), Vector3(hx, -hy,  hz), Vector3(0.0, hy,  hz),
	])
	_add_shape(body, shape)
	parent.add_child(body)
	return body


## A walkable slab whose top surface runs from `low` to `high` (centre line).
## Used for ramps, slides and sloped walkways.
static func ramp(parent: Node, low: Vector3, high: Vector3, width: float, color: Color,
		thickness: float = 0.3, surface: int = SurfaceType.DEFAULT) -> StaticBody3D:
	var along := (high - low).normalized()
	var side := Vector3.UP.cross(along).normalized()
	var up := along.cross(side).normalized()
	var length := low.distance_to(high)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.transform = Transform3D(Basis(side, up, along), (low + high) * 0.5 - up * thickness * 0.5)
	var size := Vector3(width, thickness, length)
	var mesh := BoxMesh.new()
	mesh.size = size
	_add_mesh(body, mesh, color, surface)
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(body, shape)
	parent.add_child(body)
	return body


## Invisible wall (keeps players and darts inside the yard).
static func blocker(parent: Node, size: Vector3, pos: Vector3) -> StaticBody3D:
	var body := _body(pos, Vector3.ZERO)
	var shape := BoxShape3D.new()
	shape.size = size
	_add_shape(body, shape)
	parent.add_child(body)
	return body


## Decoration with no collision.
static func deco(parent: Node, mesh: Mesh, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, emission: float = 0.0, surface: int = SurfaceType.DEFAULT) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = mat_styled(color, surface, -1.0, -1.0, emission)
	instance.position = pos
	instance.rotation_degrees = rot_deg
	parent.add_child(instance)
	return instance


static func deco_box(parent: Node, size: Vector3, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, emission: float = 0.0, surface: int = SurfaceType.DEFAULT) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return deco(parent, mesh, pos, color, rot_deg, emission, surface)


static func deco_sphere(parent: Node, radius: float, pos: Vector3, color: Color,
		squash: float = 1.0, emission: float = 0.0, surface: int = SurfaceType.DEFAULT) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0 * squash
	mesh.radial_segments = 16
	mesh.rings = 8
	return deco(parent, mesh, pos, color, Vector3.ZERO, emission, surface)


static func deco_cylinder(parent: Node, radius: float, height: float, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, top_radius: float = -1.0, surface: int = SurfaceType.DEFAULT) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	return deco(parent, mesh, pos, color, rot_deg, 0.0, surface)


static func deco_cone(parent: Node, radius: float, height: float, pos: Vector3, color: Color,
		rot_deg: Vector3 = Vector3.ZERO, surface: int = SurfaceType.DEFAULT) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = 0.001
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	return deco(parent, mesh, pos, color, rot_deg, 0.0, surface)


## Text painted in the world (signs, labels).
static func sign_text(parent: Node, text: String, pos: Vector3, rot_deg: Vector3, color: Color,
		font_size: int = 96, pixel_size: float = 0.01) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = UiKit.font()
	label.font_size = font_size
	label.pixel_size = pixel_size
	label.modulate = color
	label.outline_size = int(font_size * 0.18)
	label.outline_modulate = Color(0.03, 0.07, 0.19)
	label.position = pos
	label.rotation_degrees = rot_deg
	# Signs read from the front only; from behind they'd show mirrored text.
	label.double_sided = false
	parent.add_child(label)
	return label


## A Pixar/Fortnite stylized suburban neighbour house for the skyline (looks only):
## warm stucco walls, scalloped shingle pitched roof, cornice trim, chimney & multi-pane windows.
static func house(parent: Node, at: Vector3, size: Vector3, wall: Color, roof: Color) -> void:
	var wall_m := deco_box(parent, size, at + Vector3(0.0, size.y * 0.5, 0.0), wall)
	wall_m.material_override = toon_mat(wall, 0.84, 0.16, 0.0, false, Color(0.32, 0.34, 0.56))
	paint_uhd(wall_m, "plaster", wall.lightened(0.08), 0.50, true, 0.60)
	# Stone foundation plinth + white roof fascia trim
	var found := deco_box(parent, Vector3(size.x + 0.35, 0.75, size.z + 0.35), at + Vector3(0.0, 0.375, 0.0), Color(0.64, 0.62, 0.58))
	found.material_override = toon_mat(Color(0.64, 0.62, 0.58), 0.90, 0.12)
	paint_uhd(found, "concrete", Color(0.76, 0.74, 0.70), 0.65, true, 0.75)
	var fascia := deco_box(parent, Vector3(size.x + 0.65, 0.42, size.z + 0.65), at + Vector3(0.0, size.y - 0.12, 0.0), Color(0.98, 0.96, 0.90))
	fascia.material_override = toon_mat(Color(0.98, 0.96, 0.90), 0.65, 0.22)
	paint_uhd(fascia, "timber", Color(0.96, 0.94, 0.88), 0.80, true, 0.50)
	var roof_prism := PrismMesh.new()
	roof_prism.size = Vector3(size.x + 2.0, size.y * 0.58, size.z + 2.0)
	var roof_m := deco(parent, roof_prism, at + Vector3(0.0, size.y + size.y * 0.29, 0.0), roof)
	roof_m.material_override = shingle_mat(roof, 0.28)
	paint_uhd(roof_m, "shingles", roof.lerp(Color.WHITE, 0.68), 0.75, true, 0.80)
	# Brick chimney with crown cap
	var chim := deco_box(parent, Vector3(1.5, 2.8, 1.5), at + Vector3(size.x * 0.28, size.y + size.y * 0.38, 0.0), Color(0.72, 0.34, 0.26))
	chim.material_override = mat_styled(Color(0.72, 0.34, 0.26), SurfaceType.BRICK)
	paint_uhd(chim, "brick", Color(0.88, 0.46, 0.36), 0.85, true, 0.75)
	var chim_cap := deco_box(parent, Vector3(1.85, 0.32, 1.85), at + Vector3(size.x * 0.28, size.y + size.y * 0.38 + 1.48, 0.0), Color(0.60, 0.58, 0.56))
	chim_cap.material_override = toon_mat(Color(0.60, 0.58, 0.56), 0.85, 0.15)
	paint_uhd(chim_cap, "concrete", Color(0.74, 0.72, 0.70), 0.70, true, 0.75)
	# Glossy sky-reflecting windows with white trim frames & cross mullions
	var win_mat := toon_mat(Color(0.46, 0.74, 0.96), 0.10, 0.95, 0.0, false, Color(0.24, 0.32, 0.52), false, 0.92, 0.0, 0.25)
	var frame_mat := toon_mat(Color(0.98, 0.96, 0.91), 0.62, 0.24)
	for z_face: float in [-1.0, 1.0]:
		var wz := at.z + z_face * (size.z * 0.5 + 0.06)
		for wx_off: float in [-size.x * 0.26, size.x * 0.26]:
			var frame := deco_box(parent, Vector3(2.4, 2.4, 0.14), Vector3(at.x + wx_off, at.y + size.y * 0.54, wz), Color.WHITE)
			frame.material_override = frame_mat
			var glass := deco_box(parent, Vector3(1.92, 1.92, 0.18), Vector3(at.x + wx_off, at.y + size.y * 0.54, wz), Color(0.55, 0.82, 1.0))
			glass.material_override = win_mat
			var bar_v := deco_box(parent, Vector3(0.14, 2.0, 0.22), Vector3(at.x + wx_off, at.y + size.y * 0.54, wz), Color.WHITE)
			bar_v.material_override = frame_mat
			var bar_h := deco_box(parent, Vector3(2.0, 0.14, 0.22), Vector3(at.x + wx_off, at.y + size.y * 0.54, wz), Color.WHITE)
			bar_h.material_override = frame_mat


## Vertex-animated wind-rippling cloth team flag / banner (pinned along local -X / UV.x == 0).
static func waving_flag(parent: Node, pos: Vector3, flag_size: Vector2, main_color: Color,
		stripe_color: Color = Color(1.0, 0.96, 0.88), rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = flag_size
	plane.subdivide_width = 12
	plane.subdivide_depth = 4
	plane.orientation = PlaneMesh.FACE_X
	var flag_mat := ShaderMaterial.new()
	flag_mat.shader = CLOTH_FLAG_SHADER
	flag_mat.set_shader_parameter(&"flag_color", Color(main_color.r, main_color.g, main_color.b, 1.0))
	flag_mat.set_shader_parameter(&"stripe_color", Color(stripe_color.r, stripe_color.g, stripe_color.b, 1.0))
	var inst := MeshInstance3D.new()
	inst.mesh = plane
	inst.material_override = flag_mat
	inst.position = pos
	inst.rotation_degrees = rot_deg
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst


## Instantiates a 3D arena prop if available, positions it, and adds it to parent.
## Returns the instantiated Node3D, or null if models are disabled or missing.
static func prop(parent: Node, prop_id: StringName, pos: Vector3,
		rot_deg: Vector3 = Vector3.ZERO, prop_scale: Vector3 = Vector3.ONE) -> Node3D:
	if not ModelLoader.has_prop_model(prop_id):
		return null
	var instance := ModelLoader.instantiate_prop(prop_id)
	if instance == null:
		return null
	instance.position = pos
	instance.rotation_degrees = rot_deg
	if prop_scale != Vector3.ONE:
		instance.scale = prop_scale
	if _is_under_decor(parent):
		_strip_collision_recursive(instance)
	if not should_use_outlines(false):
		_strip_outlines_recursive(instance)
	parent.add_child(instance)
	return instance


static func _strip_outlines_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.material_override != null and mi.material_override.next_pass != null:
			var dup := mi.material_override.duplicate() as Material
			dup.next_pass = null
			mi.material_override = dup
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var sm := mi.get_surface_override_material(s)
				if sm != null and sm.next_pass != null:
					var dup2 := sm.duplicate() as Material
					dup2.next_pass = null
					mi.set_surface_override_material(s, dup2)
	for child in node.get_children():
		_strip_outlines_recursive(child)


static func _is_under_decor(node: Node) -> bool:
	var cur := node
	while cur != null:
		if cur.name == "Decor":
			return true
		cur = cur.get_parent()
	return false


static func _strip_collision_recursive(node: Node) -> void:
	if node is CollisionObject3D:
		(node as CollisionObject3D).collision_layer = 0
		(node as CollisionObject3D).collision_mask = 0
	for child in node.get_children():
		_strip_collision_recursive(child)


## A round cartoon tree. Uses 3D model if available with graceful procedural fallback.
static func tree(parent: Node, at: Vector3, tree_scale: float) -> void:
	if ModelLoader.has_prop_model(&"cartoon_tree"):
		var t := prop(parent, &"cartoon_tree", at, Vector3.ZERO, Vector3.ONE * tree_scale)
		if t != null:
			var trunk := t.find_child("TrunkBase", true, false) as MeshInstance3D
			if trunk != null:
				paint_shader_surface(trunk, 0, "bark", 0.72, Color.WHITE, true, 0.75)
			var canopy := t.find_child("CanopyBase", true, false) as MeshInstance3D
			if canopy != null and canopy.mesh != null:
				for s_idx in canopy.mesh.get_surface_count():
					paint_shader_surface(canopy, s_idx, "foliage", 1.15, Color(0.92, 0.97, 0.88), true, 0.55)
			return
	var trunk_mesh := deco_cylinder(parent, 0.5 * tree_scale, 5.0 * tree_scale, at + Vector3(0.0, 2.5 * tree_scale, 0.0), TRUNK, Vector3.ZERO, -1.0, SurfaceType.WOOD)
	paint_uhd(trunk_mesh, "bark", Color.WHITE, 0.65, true, 0.75)
	var lf_a := deco_sphere(parent, 3.2 * tree_scale, at + Vector3(0.0, 6.5 * tree_scale, 0.0), LEAF)
	paint_uhd(lf_a, "foliage", Color(0.76, 0.86, 0.70), 1.35, true, 0.65)
	var lf_b := deco_sphere(parent, 2.3 * tree_scale, at + Vector3(1.2, 8.3, -0.6) * tree_scale, LEAF_LIGHT)
	paint_uhd(lf_b, "foliage", Color(0.84, 0.93, 0.75), 1.45, true, 0.60)


## High-poly stylized wooden shipping crate with beveled frame rails, metal brackets, and cross-bracing.
static func crate(parent: Node, pos: Vector3, size: Vector3 = Vector3(1.8, 1.8, 1.8),
		rot_deg: Vector3 = Vector3.ZERO, is_center_pos: bool = false) -> Node3D:
	var base_pos := pos if not is_center_pos else (pos - Vector3(0.0, size.y * 0.5, 0.0))
	if ModelLoader.has_prop_model(&"tactical_crate"):
		var p_scale := Vector3(size.x / 1.8, size.y / 1.8, size.z / 1.8)
		var p := prop(parent, &"tactical_crate", base_pos, rot_deg, p_scale)
		if p != null:
			return p
	var center := base_pos + Vector3(0.0, size.y * 0.5, 0.0)
	return box(parent, size, center, Color(0.70, 0.48, 0.30), rot_deg, SurfaceType.WOOD)


## High-poly stylized 55-gallon ribbed barrel with metal chimes, swage ribs, and dual bung plugs.
static func barrel(parent: Node, pos: Vector3, radius: float = 0.45, height: float = 1.4,
		rot_deg: Vector3 = Vector3.ZERO, is_center_pos: bool = false) -> Node3D:
	var base_pos := pos if not is_center_pos else (pos - Vector3(0.0, height * 0.5, 0.0))
	if ModelLoader.has_prop_model(&"tactical_barrel"):
		var p_scale := Vector3(radius / 0.45, height / 1.4, radius / 0.45)
		var p := prop(parent, &"tactical_barrel", base_pos, rot_deg, p_scale)
		if p != null:
			return p
	var center := base_pos + Vector3(0.0, height * 0.5, 0.0)
	return cylinder(parent, radius, height, center, Color(0.95, 0.75, 0.12), SurfaceType.PLASTIC)


## High-poly curved pill-shaped vinyl air barrier.
static func barrier(parent: Node, pos: Vector3, size_or_rot: Vector3 = Vector3(2.4, 1.3, 0.65),
		rot_deg: Vector3 = Vector3.ZERO, is_center_pos: bool = false) -> Node3D:
	var size := size_or_rot
	var rotation := rot_deg
	# If caller passed rotation degrees as 3rd parameter (e.g. Vector3(0, yaw, 0) where x or z == 0):
	if size_or_rot.x <= 0.01 or size_or_rot.z <= 0.01:
		rotation = size_or_rot
		size = Vector3(2.4, 1.3, 0.65)
	var base_pos := pos if not is_center_pos else (pos - Vector3(0.0, size.y * 0.5, 0.0))
	if ModelLoader.has_prop_model(&"inflatable_barrier"):
		var p_scale := Vector3(maxf(size.x / 2.4, 0.01), maxf(size.y / 1.3, 0.01), maxf(size.z / 0.65, 0.01))
		var p := prop(parent, &"inflatable_barrier", base_pos, rotation, p_scale)
		if p != null:
			return p
	var center := base_pos + Vector3(0.0, size.y * 0.5, 0.0)
	return box(parent, size, center, Color(0.12, 0.55, 0.95), rotation, SurfaceType.PLASTIC)


## High-poly curved stone/sandstone archway with voussoirs and keystone.
static func arch(parent: Node, pos: Vector3, width: float = 5.2, height: float = 5.0,
		depth: float = 1.2, rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	if ModelLoader.has_prop_model(&"archway_curved"):
		var p_scale := Vector3(width / 5.2, height / 5.0, depth / 1.2)
		var p := prop(parent, &"archway_curved", pos, rot_deg, p_scale)
		if p != null:
			return p
	var body := _body(pos, rot_deg)
	var pillar_w := width * 0.18
	var span := width - pillar_w * 2.0
	box(body, Vector3(pillar_w, height, depth), Vector3(-span * 0.5 - pillar_w * 0.5, height * 0.5, 0.0), Color(0.86, 0.76, 0.58), Vector3.ZERO, SurfaceType.SANDSTONE_SMOOTH)
	box(body, Vector3(pillar_w, height, depth), Vector3(span * 0.5 + pillar_w * 0.5, height * 0.5, 0.0), Color(0.86, 0.76, 0.58), Vector3.ZERO, SurfaceType.SANDSTONE_SMOOTH)
	box(body, Vector3(width, height * 0.25, depth), Vector3(0.0, height * 0.875, 0.0), Color(0.74, 0.64, 0.46), Vector3.ZERO, SurfaceType.SANDSTONE_SMOOTH)
	parent.add_child(body)
	return body


## Stylized fabric market awning with diagonal wall mounting struts.
static func awning(parent: Node, pos: Vector3, width: float = 3.6, rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	if ModelLoader.has_prop_model(&"market_awning"):
		var p_scale := Vector3(width / 3.6, 1.0, 1.0)
		return prop(parent, &"market_awning", pos, rot_deg, p_scale)
	return null


## Terracotta amphora / pottery urn.
static func urn(parent: Node, pos: Vector3, scale_mult: float = 1.0, rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	if ModelLoader.has_prop_model(&"desert_urn"):
		return prop(parent, &"desert_urn", pos, rot_deg, Vector3.ONE * scale_mult)
	return null


## Heavy-duty wooden shipping pallet.
static func pallet(parent: Node, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> Node3D:
	if ModelLoader.has_prop_model(&"wooden_pallet"):
		return prop(parent, &"wooden_pallet", pos, rot_deg)
	return null


## Decorative architectural cornice / crown molding trim along walls.
static func cornice(parent: Node, pos: Vector3, size: Vector3, color: Color = Color(0.74, 0.64, 0.46),
		rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return deco_box(parent, size, pos, color, rot_deg, 0.0, SurfaceType.SANDSTONE_SMOOTH)


## Recursively applies a UHD material across all ShaderMaterial surfaces of a prop node.
static func paint_prop(node: Node, id: String, uv_scale: float = 1.0,
		normal_strength: float = 0.65, fallback_tint: Color = Color.WHITE) -> void:
	if node == null:
		return
	var painted := false
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh != null and mi.mesh.get_surface_count() > 0:
				var mat0 := mi.get_active_material(0)
				if mat0 is ShaderMaterial:
					for s_idx in mi.mesh.get_surface_count():
						paint_shader_surface(mi, s_idx, id, uv_scale, Color.WHITE, true, normal_strength)
					painted = true
					continue
		if child.get_child_count() > 0:
			paint_prop(child, id, uv_scale, normal_strength, fallback_tint)
			painted = true
	if not painted:
		paint_uhd(node, id, fallback_tint, uv_scale, true, normal_strength)


## Applies fabric (canopy/valance/stripes) and timber (wall struts) across market_awning props.
static func paint_awning(node: Node) -> void:
	if node == null:
		return
	for child in node.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			if mi.mesh == null:
				continue
			var s_mat := mi.get_active_material(0) as ShaderMaterial
			var is_wood := mi.name == &"WallStrut" or (s_mat != null and s_mat.resource_name == "wood_dark")
			var id := "timber" if is_wood else "fabric"
			var uv := 1.0 if is_wood else 1.8
			var nstr := 0.55 if is_wood else 0.60
			if s_mat != null:
				for s_idx in mi.mesh.get_surface_count():
					paint_shader_surface(mi, s_idx, id, uv, Color.WHITE, true, nstr)
			else:
				paint_uhd(mi, id, Color(0.95, 0.72, 0.35), uv, true, nstr)


static func paint_painted_wood(node: Node, tint: Color, plank_scale: float = 0.68, nstr: float = 0.75) -> void:
	if node == null:
		return
	var timber_alb := UhdPack.texture("timber_albedo")
	var timber_nrm := UhdPack.texture("timber_normal")
	var timber_orm := UhdPack.texture("timber_orm")
	if timber_alb == null or timber_nrm == null or timber_orm == null:
		return
	var sm := ShaderMaterial.new()
	sm.shader = WOOD_SHADER
	sm.set_shader_parameter(&"wood_tint", Color(tint.r, tint.g, tint.b, 1.0))
	sm.set_shader_parameter(&"plank_scale", plank_scale)
	sm.set_shader_parameter(&"normal_scale", nstr)
	sm.set_shader_parameter(&"use_uhd_albedo", true)
	sm.set_shader_parameter(&"texture_albedo", timber_alb)
	sm.set_shader_parameter(&"texture_normal", timber_nrm)
	sm.set_shader_parameter(&"texture_orm", timber_orm)
	var mi := node as MeshInstance3D
	if mi != null:
		mi.material_override = sm
		return
	var child_mesh := node.get_node_or_null("Mesh") as MeshInstance3D
	if child_mesh != null:
		child_mesh.material_override = sm


static func paint_flag_banners(parent: Node) -> void:
	if parent == null:
		return
	var alb := UhdPack.texture("fabric_albedo")
	if alb == null:
		return
	var norm := UhdPack.texture("fabric_normal")
	for child in parent.get_children():
		var mi := child as MeshInstance3D
		if mi == null or not (mi.material_override is ShaderMaterial):
			continue
		var sm := mi.material_override as ShaderMaterial
		if sm.get_shader_parameter(&"flag_color") is Color:
			sm.set_shader_parameter(&"fabric_albedo", alb)
			if norm != null:
				sm.set_shader_parameter(&"fabric_normal", norm)
			sm.set_shader_parameter(&"use_uhd_fabric", true)



static func _body(pos: Vector3, rot_deg: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.position = pos
	body.rotation_degrees = rot_deg
	return body


static func _add_mesh(body: Node3D, mesh: Mesh, color: Color, surface: int = SurfaceType.DEFAULT) -> void:
	var instance := MeshInstance3D.new()
	instance.name = "Mesh"
	instance.mesh = mesh
	instance.material_override = mat_styled(color, surface)
	body.add_child(instance)


static func _add_shape(body: Node3D, shape: Shape3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	body.add_child(node)
