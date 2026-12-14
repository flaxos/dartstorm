class_name SunnyPark
extends Arena
## SUNNY PARK: vibrant municipal park battleground.
## Features a central raised wooden gazebo pavilion, a duck pond with an arched
## wooden footbridge, a picnic grove with tables and BBQ grills, boxwood hedge
## labyrinths, leafy oak trees, park benches, and winding gravel paths.

const LAWN_SHADER := preload("res://assets/materials/lawn.gdshader")

const HALF_X := 32.0
const HALF_Z := 26.0

const GRASS := Color(0.32, 0.68, 0.26)
const PATH := Color(0.84, 0.78, 0.68)
const STONE := Color(0.65, 0.65, 0.68)
const WATER := Color(0.2, 0.58, 0.88, 0.85)
const WOOD := Color(0.74, 0.52, 0.32)
const WHITE_WOOD := Color(0.95, 0.94, 0.9)
const ROOF_TILE := Color(0.72, 0.32, 0.2)
const TRUNK := Color(0.45, 0.3, 0.18)
const LEAF := Color(0.25, 0.65, 0.25)
const LEAF_LIGHT := Color(0.38, 0.78, 0.3)
const HEDGE := Color(0.18, 0.52, 0.22)
const BENCH_WOOD := Color(0.68, 0.44, 0.24)
const CAST_IRON := Color(0.22, 0.24, 0.26)

var _time: float = 0.0
var _leaves: Array[Node3D] = []
var _duck: Node3D


func _build() -> void:
	arena_name = "Sunny Park"
	_build_sky_and_sun(-45.0, 0.2)
	_build_ground_and_paths()
	_build_gazebo()
	_build_duck_pond_and_bridge()
	_build_picnic_grove()
	_build_hedges_and_trees()
	_build_park_benches_and_props()
	_build_spawns_and_points()


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	for i in _leaves.size():
		_leaves[i].rotation.y = sin(_time * 1.4 + float(i) * 0.9) * 0.05
	if _duck != null:
		_duck.position.y = 0.12 + sin(_time * 2.2) * 0.04
		_duck.rotation.y += delta * 0.35


func _build_ground_and_paths() -> void:
	# Main lawn with mower stripes
	var lawn_mat := ShaderMaterial.new()
	lawn_mat.shader = LAWN_SHADER
	var grass := UhdPack.texture("grass_albedo")
	if grass != null:
		lawn_mat.set_shader_parameter(&"use_grass_textures", true)
		lawn_mat.set_shader_parameter(&"grass_albedo", grass)
		lawn_mat.set_shader_parameter(&"grass_normal", UhdPack.texture("grass_normal", ArenaKit.GRASS_NORMAL))
		lawn_mat.set_shader_parameter(&"grass_orm", UhdPack.texture("grass_orm"))
		lawn_mat.set_shader_parameter(&"uhd_lawn", true)
	var ground := ArenaKit.box(geometry, Vector3(HALF_X * 2.0, 1.0, HALF_Z * 2.0), Vector3(0.0, -0.5, 0.0), GRASS)
	(ground.get_node("Mesh") as MeshInstance3D).material_override = lawn_mat

	# Backdrop surrounding park
	var skirt := ArenaKit.deco_box(decor, Vector3(400.0, 0.2, 400.0), Vector3(0.0, -0.55, 0.0), Color(0.28, 0.6, 0.24))
	if grass != null:
		var skirt_mat := lawn_mat.duplicate() as ShaderMaterial
		skirt_mat.set_shader_parameter(&"color_a", Color(0.29, 0.61, 0.25))
		skirt_mat.set_shader_parameter(&"color_b", Color(0.27, 0.58, 0.23))
		skirt.material_override = skirt_mat

	# Boundary stone wall + invisible sky blockers + perimeter trees
	var wall_h := 3.2
	var thick := 0.5
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, wall_h, thick), Vector3(0.0, wall_h * 0.5, -HALF_Z - thick * 0.5), STONE, Vector3.ZERO, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.20), 0.60, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, wall_h, thick), Vector3(0.0, wall_h * 0.5, HALF_Z + thick * 0.5), STONE, Vector3.ZERO, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.20), 0.60, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(thick, wall_h, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, wall_h * 0.5, 0.0), STONE, Vector3.ZERO, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.20), 0.60, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(thick, wall_h, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, wall_h * 0.5, 0.0), STONE, Vector3.ZERO, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.20), 0.60, true, 0.72)
	var sky_h := 16.0
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_h, thick), Vector3(0.0, wall_h + sky_h * 0.5, -HALF_Z - thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_h, thick), Vector3(0.0, wall_h + sky_h * 0.5, HALF_Z + thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(thick, sky_h, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, wall_h + sky_h * 0.5, 0.0))
	ArenaKit.blocker(geometry, Vector3(thick, sky_h, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, wall_h + sky_h * 0.5, 0.0))
	for i in 16:
		var ang := float(i) * TAU / 16.0
		ArenaKit.tree(decor, Vector3(cos(ang) * 48.0, 0.0, sin(ang) * 40.0), 1.2 + float(i % 3) * 0.25)

	# Cross walking paths (non-Z-fighting decorative gravel)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(HALF_X * 1.8, 0.05, 3.2), Vector3(0.0, 0.025, 0.0), PATH, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.SAND),
			"gravel", Color(0.96, 0.87, 0.72), 0.52, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(3.2, 0.05, HALF_Z * 1.8), Vector3(0.0, 0.032, 0.0), PATH, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.SAND),
			"gravel", Color(0.96, 0.87, 0.72), 0.52, true, 0.75)


func _build_gazebo() -> void:
	# Central raised wooden gazebo
	var pos := Vector3(0.0, 0.0, 0.0)
	var deck_h := 1.8
	var top_y := deck_h + 0.2
	var radius := 5.2

	# Octagonal raised base
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, radius, deck_h, pos + Vector3(0.0, deck_h * 0.5, 0.0), WHITE_WOOD, ArenaKit.SurfaceType.WOOD),
			"plaster", WHITE_WOOD.lightened(0.08), 0.65, true, 0.32)
	# Floor platform (top at Y = 2.0)
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, radius + 0.3, 0.2, pos + Vector3(0.0, deck_h + 0.1, 0.0), WOOD, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.75, true, 0.55)

	# 8 Peripheral support pillars offset by PI/8 so N/S/E/W entrances stay completely clear!
	for i in 8:
		var angle := (float(i) + 0.5) * TAU / 8.0
		var pillar_pos := pos + Vector3(cos(angle) * (radius - 0.35), top_y + 1.8, sin(angle) * (radius - 0.35))
		ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.14, 3.6, pillar_pos, WHITE_WOOD, ArenaKit.SurfaceType.WOOD),
				"plaster", WHITE_WOOD.lightened(0.08), 0.75, true, 0.22)

	# Solid shingle pyramid roof (storms/jumps physically collide with the gazebo roof)
	ArenaKit.paint_uhd(ArenaKit.cone(geometry, radius + 0.8, 2.6, pos + Vector3(0.0, top_y + 4.2, 0.0), ROOF_TILE),
			"plaster", ROOF_TILE.lerp(Color.WHITE, 0.18), 0.65, true, 0.35)

	# Safety perimeter railings on the 4 diagonal faces (leaving N/S/E/W ramps open)
	# NW & SE diagonals include 1.85m wooden lattice privacy screens for real standing cover on the Gazebo!
	for i in [1, 3, 5, 7]:
		var angle := float(i) * TAU / 8.0
		var rail_rot := Vector3(0.0, -rad_to_deg(angle) + 90.0, 0.0)
		var is_screen: bool = (i == 1 or i == 5)
		var panel_h := 1.85 if is_screen else 0.85
		var rail_pos := pos + Vector3(cos(angle) * (radius - 0.35), top_y + panel_h * 0.5, sin(angle) * (radius - 0.35))
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.8, panel_h, 0.14), rail_pos, WHITE_WOOD, rail_rot, ArenaKit.SurfaceType.WOOD),
				"plaster", WHITE_WOOD.lightened(0.08), 0.70, true, 0.30)

	# 4 Access ramps aligned flush to top_y = 2.0
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos + Vector3(0.0, 0.0, -radius - 3.2), pos + Vector3(0.0, top_y, -radius), 2.4, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.75, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos + Vector3(0.0, 0.0, radius + 3.2), pos + Vector3(0.0, top_y, radius), 2.4, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.75, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos + Vector3(-radius - 3.2, 0.0, 0.0), pos + Vector3(-radius, top_y, 0.0), 2.4, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.75, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos + Vector3(radius + 3.2, 0.0, 0.0), pos + Vector3(radius, top_y, 0.0), 2.4, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.75, true, 0.55)


func _build_duck_pond_and_bridge() -> void:
	var pond_pos := Vector3(16.0, 0.0, -10.0)
	var pond_rx := 6.5
	var pond_rz := 6.0

	# Interactive stylized water pond (splashes & conducts lightning!)
	add_water_puddle(pond_pos, 6.2)
	# Lily pads floating on pond
	for lp: Vector3 in [Vector3(-3.2, 0.06, -2.5), Vector3(3.4, 0.06, -1.8), Vector3(-2.6, 0.06, 2.8)]:
		ArenaKit.paint_uhd(ArenaKit.deco_cylinder(decor, 0.55, 0.03, pond_pos + lp, Color(0.22, 0.68, 0.26)),
				"foliage", Color(0.32, 0.78, 0.34), 1.2, true, 0.45)

	# Stone shore lip
	for i in 16:
		var a := float(i) * TAU / 16.0
		var sp := pond_pos + Vector3(cos(a) * (pond_rx + 0.35), 0.15, sin(a) * (pond_rz + 0.35))
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.8, 0.35, 1.2), sp, STONE, Vector3(0.0, -rad_to_deg(a), 0.0), ArenaKit.SurfaceType.COBBLE),
				"cobble", STONE.lightened(0.20), 0.70, true, 0.70)

	# Arched wooden footbridge spanning North-South across the pond with matching sloped railings
	var bridge_w := 2.2
	var bridge_arch_h := 1.25
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pond_pos + Vector3(0.0, 0.0, pond_rz + 1.2), pond_pos + Vector3(0.0, bridge_arch_h, 0.0), bridge_w, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.80, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pond_pos + Vector3(0.0, bridge_arch_h, 0.0), pond_pos + Vector3(0.0, 0.0, -pond_rz - 1.2), bridge_w, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.80, true, 0.55)
	for side_x: float in [-bridge_w * 0.5, bridge_w * 0.5]:
		ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pond_pos + Vector3(side_x, 0.45, pond_rz + 1.2), pond_pos + Vector3(side_x, bridge_arch_h + 0.45, 0.0), 0.12, WHITE_WOOD, 0.75, ArenaKit.SurfaceType.WOOD),
				"plaster", WHITE_WOOD.lightened(0.08), 0.75, true, 0.25)
		ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pond_pos + Vector3(side_x, bridge_arch_h + 0.45, 0.0), pond_pos + Vector3(side_x, 0.45, -pond_rz - 1.2), 0.12, WHITE_WOOD, 0.75, ArenaKit.SurfaceType.WOOD),
				"plaster", WHITE_WOOD.lightened(0.08), 0.75, true, 0.25)

	# Rubber duck toy floating in pond
	_duck = Node3D.new()
	_duck.position = pond_pos + Vector3(2.5, 0.12, 1.5)
	decor.add_child(_duck)
	ArenaKit.paint_uhd(ArenaKit.deco_sphere(_duck, 0.4, Vector3.ZERO, Color(1.0, 0.85, 0.15)),
			"slide", Color(1.0, 0.88, 0.22), 1.4, false, 0.20)
	ArenaKit.paint_uhd(ArenaKit.deco_box(_duck, Vector3(0.25, 0.15, 0.3), Vector3(0.0, 0.15, 0.3), Color(1.0, 0.45, 0.1)),
			"slide", Color(1.0, 0.50, 0.15), 1.4, false, 0.20)


func _build_picnic_grove() -> void:
	# 4 Picnic tables on West side
	var grove_origin := Vector3(-16.0, 0.0, 10.0)
	for ox in [-4.5, 4.5]:
		for oz in [-4.5, 4.5]:
			_build_picnic_table(grove_origin + Vector3(ox, 0.0, oz))

	# Brick BBQ grill station
	var bbq_pos := grove_origin + Vector3(0.0, 0.0, 7.5)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.2, 1.1, 1.4), bbq_pos + Vector3(0.0, 0.55, 0.0), Color(0.68, 0.28, 0.22), Vector3.ZERO, ArenaKit.SurfaceType.BRICK),
			"brick", Color(0.92, 0.62, 0.52), 0.85, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.8, 0.1, 1.1), bbq_pos + Vector3(0.0, 1.15, 0.0), CAST_IRON, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", CAST_IRON.lightened(0.15), 0.90, true, 0.40)


func _build_picnic_table(at: Vector3) -> void:
	if ModelLoader.has_prop_model(&"picnic_table"):
		var p := ArenaKit.prop(geometry, &"picnic_table", at)
		if p != null:
			for child in p.get_children():
				if child is MeshInstance3D:
					var mi := child as MeshInstance3D
					if mi.mesh == null:
						continue
					var is_cooler := mi.name.begins_with("Cooler")
					var mat_id := "slide" if is_cooler else "timber"
					var uv_scale := 1.4 if is_cooler else 1.05
					var nstr := 0.25 if is_cooler else 0.55
					for s_idx in mi.mesh.get_surface_count():
						ArenaKit.paint_shader_surface(mi, s_idx, mat_id, uv_scale, Color.WHITE, true, nstr)
			return
	# Tabletop (waist-high cover)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.4, 0.12, 1.4), at + Vector3(0.0, 0.85, 0.0), BENCH_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", BENCH_WOOD.lightened(0.10), 0.90, true, 0.55)
	# 4 Legs
	for lx in [-0.9, 0.9]:
		for lz in [-0.5, 0.5]:
			ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.12, 0.85, 0.12), at + Vector3(lx, 0.425, lz), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
					"timber", WOOD.lightened(0.10), 0.95, true, 0.55)
	# 2 Benches
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.4, 0.1, 0.45), at + Vector3(0.0, 0.48, -1.0), BENCH_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", BENCH_WOOD.lightened(0.10), 0.90, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.4, 0.1, 0.45), at + Vector3(0.0, 0.48, 1.0), BENCH_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", BENCH_WOOD.lightened(0.10), 0.90, true, 0.55)
	# Cooler on table
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.6, 0.4, 0.4), at + Vector3(0.5, 1.1, 0.0), Color(0.95, 0.2, 0.2), Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(0.98, 0.26, 0.26), 1.4, true, 0.25)


func _build_hedges_and_trees() -> void:
	# Full-height (2.15m) boxwood topiary hedges providing genuine standing cover across all 4 quadrants!
	var h_h := 2.15
	var h_th := 0.85
	# NW & SE L-shaped garden hedges
	_build_hedge(Vector3(-16.0, 0.0, -12.0), Vector3(8.0, h_h, h_th))
	_build_hedge(Vector3(-12.0, 0.0, -8.5), Vector3(h_th, h_h, 7.0))
	_build_hedge(Vector3(16.0, 0.0, 12.0), Vector3(8.0, h_h, h_th))
	_build_hedge(Vector3(12.0, 0.0, 8.5), Vector3(h_th, h_h, 7.0))

	# Mid-lane angled garden hedge screens breaking long W-E sightlines (clear of buckets & ramps)
	_build_hedge(Vector3(-11.2, 0.0, 3.6), Vector3(4.8, h_h, h_th), 20.0)
	_build_hedge(Vector3(11.2, 0.0, -3.6), Vector3(4.8, h_h, h_th), 20.0)

	# North & South meadow hedge wings flanking the Fountain and Bandstand
	_build_hedge(Vector3(-8.5, 0.0, -16.5), Vector3(6.0, h_h, h_th))
	_build_hedge(Vector3(8.5, 0.0, -16.5), Vector3(6.0, h_h, h_th))
	_build_hedge(Vector3(-8.5, 0.0, 16.5), Vector3(6.0, h_h, h_th))
	_build_hedge(Vector3(8.5, 0.0, 16.5), Vector3(6.0, h_h, h_th))

	# 4 Raised Stone & Topiary Planters (2.0m standing cover in mid-field quadrants)
	for pl: Array in [
		[Vector3(-15.5, 0.0, 2.8), 15.0],
		[Vector3(15.5, 0.0, -2.5), -15.0],
		[Vector3(7.2, 0.0, 6.2), 30.0],
		[Vector3(-7.2, 0.0, -6.2), -30.0],
	]:
		_build_planter_cover(pl[0] as Vector3, float(pl[1]))

	# Full-Height Park Landmarks shielding both Flag Bases and breaking N-S meadows!
	_build_park_kiosk(Vector3(-19.0, 0.0, -1.5), Color(0.86, 0.34, 0.24))
	_build_park_kiosk(Vector3(19.0, 0.0, 1.5), Color(0.24, 0.56, 0.78))
	_build_north_fountain(Vector3(0.0, 0.0, -20.5))
	_build_south_bandstand(Vector3(0.0, 0.0, 20.5))

	# 12 Oak Trees (6 perimeter + 6 interior tactical sightline breakers)
	var tree_spots: Array[Vector3] = [
		Vector3(-24.0, 0.0, -18.0),
		Vector3(-24.0, 0.0, 18.0),
		Vector3(-8.0, 0.0, -21.0),
		Vector3(8.0, 0.0, 21.0),
		Vector3(24.0, 0.0, -20.0),
		Vector3(25.0, 0.0, 18.0),
		# Interior sightline-breaking oaks (clear of spawns, pond, buckets & paths)
		Vector3(-18.5, 0.0, -10.0),
		Vector3(-6.2, 0.0, 11.5),
		Vector3(6.2, 0.0, -11.5),
		Vector3(22.0, 0.0, 9.0),
		Vector3(-23.5, 0.0, 11.5),
		Vector3(23.5, 0.0, -16.5),
	]
	for p in tree_spots:
		_build_oak_tree(p)


func _build_hedge(at: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	ArenaKit.paint_uhd(ArenaKit.box(geometry, size, at + Vector3(0.0, size.y * 0.5, 0.0), HEDGE, Vector3(0.0, rot_y, 0.0)),
			"foliage", HEDGE.lightened(0.28), 0.85, true, 0.65)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(size.x + 0.12, 0.22, size.z + 0.12), at + Vector3(0.0, size.y + 0.08, 0.0), LEAF_LIGHT, Vector3(0.0, rot_y, 0.0)),
			"foliage", LEAF_LIGHT.lightened(0.25), 0.95, true, 0.55)


func _build_planter_cover(at: Vector3, rot_y: float) -> void:
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.6, 0.9, 1.2), at + Vector3(0.0, 0.45, 0.0), STONE, Vector3(0.0, rot_y, 0.0), ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.20), 0.75, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.3, 1.15, 0.95), at + Vector3(0.0, 1.475, 0.0), HEDGE, Vector3(0.0, rot_y, 0.0)),
			"foliage", HEDGE.lightened(0.28), 0.85, true, 0.65)


func _build_park_kiosk(at: Vector3, roof_col: Color) -> void:
	# Compact 3.4m x 2.8m x 3.8m park concession / garden shed with solid pitched roof
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.4, 2.7, 3.8), at + Vector3(0.0, 1.35, 0.0), WHITE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"plaster", WHITE_WOOD.lightened(0.08), 0.65, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(3.55, 0.35, 3.95), at + Vector3(0.0, 0.18, 0.0), STONE, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.20), 0.75, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(3.55, 0.18, 3.95), at + Vector3(0.0, 1.15, 0.0), WOOD, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.80, true, 0.50)
	ArenaKit.paint_uhd(ArenaKit.prism(geometry, Vector3(4.1, 1.25, 4.4), at + Vector3(0.0, 3.325, 0.0), roof_col, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"plaster", roof_col.lerp(Color.WHITE, 0.16), 0.65, true, 0.35)


func _build_north_fountain(at: Vector3) -> void:
	# Tiered stone fountain providing 2.5m central cover in the North meadow
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 2.8, 0.75, at + Vector3(0.0, 0.375, 0.0), STONE, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.22), 0.65, true, 0.70)
	ArenaKit.deco_cylinder(decor, 2.45, 0.08, at + Vector3(0.0, 0.74, 0.0), Color(0.28, 0.72, 0.96))
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 1.15, 2.4, at + Vector3(0.0, 1.2, 0.0), STONE, ArenaKit.SurfaceType.COBBLE),
			"cobble", STONE.lightened(0.22), 0.65, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 1.65, 0.25, at + Vector3(0.0, 2.4, 0.0), WHITE_WOOD, ArenaKit.SurfaceType.COBBLE),
			"concrete", WHITE_WOOD, 0.75, true, 0.50)
	ArenaKit.deco_sphere(decor, 0.55, at + Vector3(0.0, 2.9, 0.0), Color(0.62, 0.88, 1.0), 1.3)


func _build_south_bandstand(at: Vector3) -> void:
	# Curved park bandstand wall + solid roof canopy in the South meadow
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(7.4, 0.4, 3.2), at + Vector3(0.0, 0.2, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.10), 0.75, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(7.4, 2.6, 0.7), at + Vector3(0.0, 1.7, 1.25), WHITE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"plaster", WHITE_WOOD.lightened(0.08), 0.65, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.7, 2.6, 2.2), at + Vector3(-3.35, 1.7, 0.15), WHITE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"plaster", WHITE_WOOD.lightened(0.08), 0.65, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.7, 2.6, 2.2), at + Vector3(3.35, 1.7, 0.15), WHITE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"plaster", WHITE_WOOD.lightened(0.08), 0.65, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.0, 0.3, 3.8), at + Vector3(0.0, 3.15, 0.0), ROOF_TILE, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"plaster", ROOF_TILE.lerp(Color.WHITE, 0.18), 0.65, true, 0.35)


func _build_oak_tree(at: Vector3) -> void:
	if ModelLoader.has_prop_model(&"cartoon_tree"):
		var t := ArenaKit.prop(geometry, &"cartoon_tree", at, Vector3.ZERO, Vector3.ONE * 1.15)
		if t != null:
			var trunk := t.get_node_or_null("Prop_cartoon_tree/TrunkBase") as MeshInstance3D
			if trunk != null:
				ArenaKit.paint_shader_surface(trunk, 0, "bark", 0.72, Color.WHITE, true, 0.75)
			var canopy := t.get_node_or_null("Prop_cartoon_tree/CanopyBase") as MeshInstance3D
			if canopy != null and canopy.mesh != null:
				for s_idx in canopy.mesh.get_surface_count():
					ArenaKit.paint_shader_surface(canopy, s_idx, "foliage", 1.15, Color(0.92, 0.97, 0.88), true, 0.55)
			return
	var trunk_h := 5.5
	var trunk_r := 0.7
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, trunk_r, trunk_h, at + Vector3(0.0, trunk_h * 0.5, 0.0), TRUNK, ArenaKit.SurfaceType.WOOD),
			"bark", Color.WHITE, 0.65, true, 0.75)
	# Leafy spheres in decor
	var dome1 := ArenaKit.deco_sphere(decor, 3.2, at + Vector3(0.0, trunk_h + 0.8, 0.0), LEAF, 0.75)
	ArenaKit.paint_uhd(dome1, "foliage", LEAF.lightened(0.20), 1.35, false, 0.65)
	var dome2 := ArenaKit.deco_sphere(decor, 2.4, at + Vector3(1.2, trunk_h + 2.2, -0.8), LEAF_LIGHT, 0.7)
	ArenaKit.paint_uhd(dome2, "foliage", LEAF_LIGHT.lightened(0.20), 1.45, false, 0.60)
	_leaves.append(dome1)
	_leaves.append(dome2)


func _build_park_benches_and_props() -> void:
	# Park benches along path
	_build_bench(Vector3(-7.5, 0.0, -2.5), 0.0)
	_build_bench(Vector3(7.5, 0.0, 2.5), 180.0)
	_build_bench(Vector3(-2.5, 0.0, 7.5), 90.0)
	_build_bench(Vector3(2.5, 0.0, -7.5), -90.0)

	# Cast iron street lamps with warm glowing globes
	for lp: Vector3 in [Vector3(-10.0, 0.0, 2.2), Vector3(10.0, 0.0, -2.2), Vector3(2.2, 0.0, -10.0), Vector3(-2.2, 0.0, 10.0)]:
		ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.12, 3.8, lp + Vector3(0.0, 1.9, 0.0), CAST_IRON, ArenaKit.SurfaceType.METAL),
				"anodized", CAST_IRON.lightened(0.15), 0.90, true, 0.40)
		ArenaKit.deco_sphere(decor, 0.35, lp + Vector3(0.0, 3.9, 0.0), Color(1.0, 0.94, 0.78), 1.0, 2.2)
		var lamp_light := OmniLight3D.new()
		lamp_light.position = lp + Vector3(0.0, 3.9, 0.0)
		lamp_light.light_color = Color(1.0, 0.9, 0.7)
		lamp_light.light_energy = 1.1
		lamp_light.omni_range = 10.0
		decor.add_child(lamp_light)


func _build_bench(at: Vector3, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation_degrees.y = rot_y
	geometry.add_child(root)
	# Seat
	ArenaKit.paint_uhd(ArenaKit.box(root, Vector3(2.0, 0.08, 0.6), Vector3(0.0, 0.45, 0.0), BENCH_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", BENCH_WOOD.lightened(0.10), 0.90, true, 0.55)
	# Backrest
	ArenaKit.paint_uhd(ArenaKit.box(root, Vector3(2.0, 0.5, 0.08), Vector3(0.0, 0.75, -0.26), BENCH_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", BENCH_WOOD.lightened(0.10), 0.90, true, 0.55)
	# Cast iron legs
	ArenaKit.paint_uhd(ArenaKit.box(root, Vector3(0.1, 0.45, 0.6), Vector3(-0.85, 0.225, 0.0), CAST_IRON, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", CAST_IRON.lightened(0.15), 0.90, true, 0.40)
	ArenaKit.paint_uhd(ArenaKit.box(root, Vector3(0.1, 0.45, 0.6), Vector3(0.85, 0.225, 0.0), CAST_IRON, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", CAST_IRON.lightened(0.15), 0.90, true, 0.40)


func _build_spawns_and_points() -> void:
	# Team bases, Flag pedestals & Bomb sites
	team_bases = [Vector3(-24.0, 0.0, 0.0), Vector3(24.0, 0.0, 0.0)]
	flag_pedestals = [Vector3(-24.0, 0.0, 0.0), Vector3(24.0, 0.0, 0.0)]
	bomb_sites = {
		"A": Vector3(0.0, 2.0, 0.0),
		"B": Vector3(-16.0, 0.0, -5.0),
	}
	bomb_spawns = [Vector3(24.0, 0.0, 2.5)]

	# 12 Spawns (bridge spawn accurately placed on duck pond bridge at Z=-10!)
	var spawns: Array[Vector3] = [
		Vector3(-26.0, 0.0, -8.0),
		Vector3(-26.0, 0.0, 8.0),
		Vector3(-20.0, 0.0, -18.0),
		Vector3(-20.0, 0.0, 18.0),
		Vector3(0.0, 2.0, 0.0),     # Inside Gazebo
		Vector3(0.0, 0.0, -14.0),
		Vector3(0.0, 0.0, 14.0),
		Vector3(16.0, 1.3, -10.0),  # On Pond Bridge
		Vector3(20.0, 0.0, -18.0),
		Vector3(20.0, 0.0, 18.0),
		Vector3(26.0, 0.0, -8.0),
		Vector3(26.0, 0.0, 8.0),
	]
	for p in spawns:
		add_spawn(p, Vector3(0.0, p.y, 0.0))

	# Clear unobstructed roam points for bots
	roam_points.clear()
	roam_points.append(Vector3(0.0, 2.0, 0.0))
	roam_points.append(Vector3(16.0, 1.3, -10.0))
	roam_points.append(Vector3(-16.0, 0.0, 10.0))
	roam_points.append(Vector3(-16.0, 0.0, -6.0))
	roam_points.append(Vector3(16.0, 0.0, 6.0))
	roam_points.append(Vector3(0.0, 0.0, -12.0))
	roam_points.append(Vector3(0.0, 0.0, 12.0))
	roam_points.append(Vector3(-12.0, 0.0, 0.0))
	roam_points.append(Vector3(12.0, 0.0, 0.0))

	# Power-up spot (Center of Gazebo) & separated Foam Bat spot (South Lawn)
	power_up_spots.clear()
	power_up_spots.append(Vector3(0.0, 2.0, 0.0))
	bat_pickup_spots.clear()
	bat_pickup_spots.append(Vector3(-5.5, 0.0, 14.5))

	# Ammo buckets
	add_bucket(Vector3(-14.0, 0.0, 0.0), Color(0.3, 0.75, 0.95))
	add_bucket(Vector3(14.0, 0.0, 0.0), Color(0.95, 0.5, 0.2))
	add_bucket(Vector3(0.0, 0.0, -8.5), Color(0.85, 0.9, 0.3))
	add_bucket(Vector3(0.0, 0.0, 8.5), Color(0.9, 0.35, 0.7))

	# Foam shield pickup grounded cleanly on the arched pond footbridge
	add_shield_pickup(Vector3(16.0, 1.25, -10.0))
