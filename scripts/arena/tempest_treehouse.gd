class_name TempestTreehouse
extends Arena
## TEMPEST TREEHOUSE: an Endor-inspired Ewok Tree Village suspended across 8 giant
## ancient redwoods with 3 interconnected canopy walkway lanes and a lush forest floor.
##
## Multi-tier Ewok Village layout (top-down, north is -Z):
##
##        [NW Watch Tree Y=7.2] ===== [Crow's Nest Y=10.5] ===== [NE Watch Tree Y=7.2]
##                 |                     (Ice Slide ↓)                    |
##   [BLUE TREE FORT Y=5.4] === [Center Crossroads Y=5.4] === [ORANGE TREE FORT Y=5.4]
##    (Flag @ X=-30.6)                    |                     (Flag @ X=+30.6)
##                 |                      |                               |
##        [SW Canopy Tree Y=5.4] == [South Hub Y=5.8] == [SE Canopy Tree Y=5.4]
##
## Features:
##   * 8 giant redwood trees with wrap-around timber decks and glowing village lanterns.
##   * 60.4m sheltered CTF flag separation across 3 elevated canopy lanes + forest floor.
##   * 4 gentle (24-deg) North & South ground-to-canopy ramps + 4 grounded jump pads.
##   * Unobstructed Canopy Escape Ice Slide descending from Crow's Nest onto Crossroads.
##   * Gale wind tunnel sweeping the center chasm, upward wind vent & bird-bath puddle.

const LAWN_SHADER := preload("res://assets/materials/lawn.gdshader")

const HALF_X := 38.0
const HALF_Z := 30.0
const DECK_Y := 5.4
const WATCH_Y := 7.2
const SOUTH_HUB_Y := 5.8
const HIGH_NEST_Y := 10.5

const WOOD := Color(0.72, 0.52, 0.32)
const WOOD_DARK := Color(0.48, 0.32, 0.18)
const ROPE := Color(0.80, 0.68, 0.46)
const LEAF := Color(0.20, 0.58, 0.22)
const LEAF_GOLD := Color(0.85, 0.65, 0.15)
const LEAF_LIGHT := Color(0.35, 0.75, 0.28)
const TRUNK := Color(0.42, 0.28, 0.16)
const THATCH := Color(0.78, 0.62, 0.34)
const BLUE := Color(0.15, 0.45, 1.0)
const ORANGE := Color(1.0, 0.5, 0.1)

var _time: float = 0.0
var _leaves: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _build() -> void:
	arena_name = "Tempest Treehouse"
	_rng.seed = 2026
	_build_sky_and_sun(-48.0, 0.15)
	_build_ground_and_trees()
	_build_base_tree_forts()
	_build_ewok_village_platforms()
	_build_canopy_walkways_and_ramps()
	_build_crow_nest()
	_build_traversals_and_hazards()
	_build_spawns_and_points()
	_build_scenery()


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	for i in _leaves.size():
		var sway := sin(_time * 2.2 + float(i) * 0.7) * 0.07
		_leaves[i].rotation.z = sway


# --- Environment, Forest Floor & 8 Giant Redwood Trees ---

func _build_ground_and_trees() -> void:
	var lawn_material := ShaderMaterial.new()
	lawn_material.shader = LAWN_SHADER
	lawn_material.set_shader_parameter(&"use_grass_textures", true)
	lawn_material.set_shader_parameter(&"grass_albedo", ArenaKit.GRASS_ALBEDO)
	lawn_material.set_shader_parameter(&"grass_normal", ArenaKit.GRASS_NORMAL)
	var grass := UhdPack.texture("grass_albedo")
	if grass != null:
		lawn_material.set_shader_parameter(&"grass_albedo", grass)
		lawn_material.set_shader_parameter(&"grass_normal", UhdPack.texture("grass_normal", ArenaKit.GRASS_NORMAL))
		lawn_material.set_shader_parameter(&"grass_orm", UhdPack.texture("grass_orm"))
		lawn_material.set_shader_parameter(&"uhd_lawn", true)
	var ground := ArenaKit.box(geometry, Vector3(HALF_X * 2.0, 1.0, HALF_Z * 2.0), Vector3(0.0, -0.5, 0.0), Color(0.32, 0.65, 0.26))
	(ground.get_node("Mesh") as MeshInstance3D).material_override = lawn_material

	# Surrounding forest floor backdrop
	var skirt := ArenaKit.deco_box(decor, Vector3(440.0, 0.2, 440.0), Vector3(0.0, -0.16, 0.0), Color(0.26, 0.55, 0.22))
	var skirt_mat := lawn_material.duplicate() as ShaderMaterial
	skirt_mat.set_shader_parameter(&"color_a", Color(0.28, 0.58, 0.24))
	skirt_mat.set_shader_parameter(&"color_b", Color(0.25, 0.53, 0.21))
	skirt.material_override = skirt_mat

	# Rustic wooden perimeter fence + invisible sky blockers
	var fence_h := 3.8
	var sky_h := 24.0
	var thick := 0.6
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, fence_h, thick), Vector3(0.0, fence_h * 0.5, -HALF_Z - thick * 0.5), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.68, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, fence_h, thick), Vector3(0.0, fence_h * 0.5, HALF_Z + thick * 0.5), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.68, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(thick, fence_h, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, fence_h * 0.5, 0.0), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.68, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(thick, fence_h, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, fence_h * 0.5, 0.0), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.68, true, 0.75)
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_h, thick), Vector3(0.0, fence_h + sky_h * 0.5, -HALF_Z - thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_h, thick), Vector3(0.0, fence_h + sky_h * 0.5, HALF_Z + thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(thick, sky_h, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, fence_h + sky_h * 0.5, 0.0))
	ArenaKit.blocker(geometry, Vector3(thick, sky_h, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, fence_h + sky_h * 0.5, 0.0))

	# 8 Giant Ancient Redwood Trunks forming the Ewok Tree Village
	_build_giant_tree(Vector3(-25.5, 0.0, 0.0), 1.9, 21.0)    # 1. Blue Home Redwood
	_build_giant_tree(Vector3(25.5, 0.0, 0.0), 1.9, 21.0)     # 2. Orange Home Redwood
	_build_giant_tree(Vector3(0.0, 0.0, -16.0), 1.5, 24.0)    # 3. North Crow's Nest Spire
	_build_giant_tree(Vector3(0.0, 0.0, 16.0), 1.7, 20.0)     # 4. South Ewok Hub Redwood
	_build_giant_tree(Vector3(-16.4, 0.0, -16.0), 1.35, 20.0) # 5. NW Watchtower Redwood
	_build_giant_tree(Vector3(16.4, 0.0, -16.0), 1.35, 20.0)  # 6. NE Watchtower Redwood
	_build_giant_tree(Vector3(-16.4, 0.0, 16.0), 1.35, 19.0)  # 7. SW Canopy Redwood
	_build_giant_tree(Vector3(16.4, 0.0, 16.0), 1.35, 19.0)   # 8. SE Canopy Redwood

	# Forest floor mossy boulders & buttress root logs for ground combat cover
	_build_root_cover(Vector3(-8.5, 0.0, 4.5), Vector3(4.5, 1.8, 1.3), 24.0)
	_build_root_cover(Vector3(8.5, 0.0, 4.5), Vector3(4.5, 1.8, 1.3), -24.0)
	_build_root_cover(Vector3(-8.5, 0.0, -5.0), Vector3(4.2, 1.7, 1.3), -28.0)
	_build_root_cover(Vector3(8.5, 0.0, -5.0), Vector3(4.2, 1.7, 1.3), 28.0)
	_build_root_cover(Vector3(-15.0, 0.0, 0.0), Vector3(1.5, 2.0, 4.4), 12.0)
	_build_root_cover(Vector3(15.0, 0.0, 0.0), Vector3(1.5, 2.0, 4.4), -12.0)


func _build_giant_tree(at: Vector3, radius: float, height: float) -> void:
	var trunk := ArenaKit.cylinder(geometry, radius, height, at + Vector3(0.0, height * 0.5, 0.0), TRUNK, ArenaKit.SurfaceType.WOOD)
	(trunk.get_node("Mesh") as MeshInstance3D).material_override = ArenaKit.bark_mat()
	ArenaKit.paint_uhd(trunk, "bark", Color.WHITE, 0.52, true, 0.85, 1.0)
	var leaf_m1 := ArenaKit.foliage_mat(Color(0.86, 0.96, 0.84), 0.25)
	var leaf_m2 := ArenaKit.foliage_mat(Color(1.02, 1.08, 0.90), 0.28)
	var leaf_m3 := ArenaKit.foliage_mat(Color(1.12, 1.06, 0.78), 0.30)
	var dome1 := ArenaKit.deco_sphere(decor, radius * 3.3, at + Vector3(0.0, height - 0.6, 0.0), LEAF, 0.72)
	dome1.material_override = ArenaKit.uhd_material("foliage", Color(0.82, 0.92, 0.76), leaf_m1, 1.25, true, 0.60)
	var dome2 := ArenaKit.deco_sphere(decor, radius * 2.6, at + Vector3(1.6, height + 2.0, -1.1), LEAF_LIGHT, 0.68)
	dome2.material_override = ArenaKit.uhd_material("foliage", Color(0.92, 0.98, 0.82), leaf_m2, 1.25, true, 0.60)
	var dome3 := ArenaKit.deco_sphere(decor, radius * 2.2, at + Vector3(-1.4, height + 3.0, 1.2), LEAF_GOLD, 0.65)
	dome3.material_override = ArenaKit.uhd_material("foliage", Color(0.98, 0.94, 0.70), leaf_m3, 1.25, true, 0.60)
	_leaves.append(dome1)
	_leaves.append(dome2)
	_leaves.append(dome3)


func _build_root_cover(at: Vector3, size: Vector3, rot_y: float) -> void:
	var root_box := ArenaKit.box(geometry, size, at + Vector3(0.0, size.y * 0.5, 0.0), TRUNK, Vector3(0.0, rot_y, 0.0), ArenaKit.SurfaceType.WOOD)
	(root_box.get_node("Mesh") as MeshInstance3D).material_override = ArenaKit.bark_mat()
	ArenaKit.paint_uhd(root_box, "bark", Color.WHITE, 0.65, true, 0.85, 2.0)


func _add_village_lantern(at: Vector3) -> void:
	var glow := ArenaKit.deco_sphere(decor, 0.22, at, Color(1.0, 0.92, 0.65), 1.0, 2.5)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = Color(1.0, 0.88, 0.55)
	light.light_energy = 1.4
	light.omni_range = 10.5
	decor.add_child(light)


# --- Base Canopy Treehouse Forts (West & East) ---

func _build_base_tree_forts() -> void:
	var c0 := GameMode.team_color(0)
	var c1 := GameMode.team_color(1)
	_build_base_fort_deck(Vector3(-25.5, DECK_Y, 0.0), -1.0, c0, c0.darkened(0.25), "%s TREE FORT" % GameMode.team_name(0))
	_build_base_fort_deck(Vector3(25.5, DECK_Y, 0.0), 1.0, c1, c1.darkened(0.25), "%s TREE FORT" % GameMode.team_name(1))


func _build_base_fort_deck(at: Vector3, side_sign: float, tint: Color, tint_dark: Color, sign_title: String) -> void:
	# 15m x 14m wrap-around timber deck: X in [±18.0, ±33.0], Z in [-7.0, +7.0]
	var deck_w := 15.0
	var deck_d := 14.0
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(deck_w, 0.6, deck_d), at - Vector3(0.0, 0.3, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.68, true, 0.70)

	var rail_h := 1.1
	var rail_t := 0.26
	var inner_x := at.x - side_sign * (deck_w * 0.5) # ±18.0 (chasm-facing edge)
	var outer_x := at.x + side_sign * (deck_w * 0.5) # ±33.0 (rear edge)

	# Outer rear railing (behind pavilion)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(rail_t, rail_h, deck_d), Vector3(outer_x, at.y + rail_h * 0.5, 0.0), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.78, true, 0.70)

	# Inner chasm-facing railing split for center rope bridge (Z in [-1.8, +1.8])
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(rail_t, rail_h, 5.0), Vector3(inner_x, at.y + rail_h * 0.5, -4.5), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.78, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(rail_t, rail_h, 5.0), Vector3(inner_x, at.y + rail_h * 0.5, 4.5), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.78, true, 0.70)

	# North & South railings split cleanly for:
	#   * Outer Ground Ramp at X = ±25.5 (opening X in [±23.8, ±27.2], width 3.4m)
	#   * Inner Village Catwalk at X = ±19.3 (opening X in [±18.0, ±20.6], width 2.6m)
	for edge_z: float in [-7.0, 7.0]:
		# Rear rail segment (X: ±27.2..±33.0, length 5.8)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(5.8, rail_h, rail_t), Vector3(side_sign * 30.1, at.y + rail_h * 0.5, edge_z), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.78, true, 0.70)
		# Middle rail segment between ground ramp and catwalk (X: ±20.6..±23.8, length 3.2)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.2, rail_h, rail_t), Vector3(side_sign * 22.2, at.y + rail_h * 0.5, edge_z), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.78, true, 0.70)

	# Sheltered Ewok Flag Pavilion tucked BEHIND the home trunk (clear 3.2m walk-through around trunk!)
	# Trunk sits at X = ±25.5 (r = 1.9 -> outer face ±27.4). Pavilion occupies X in [±29.0, ±32.6], Z in [-3.4, +3.4].
	var pav_center_x := side_sign * 30.8
	# Back wall
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.4, 3.2, 6.8), Vector3(side_sign * 32.6, at.y + 1.6, 0.0), tint, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", tint.lightened(0.22), 0.78, true, 0.65)
	# Side half-walls (leaves wide 2.4m walk-around lanes on N/S of pavilion!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.6, 3.2, 0.4), Vector3(pav_center_x, at.y + 1.6, -3.2), tint, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", tint.lightened(0.22), 0.78, true, 0.65)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.6, 3.2, 0.4), Vector3(pav_center_x, at.y + 1.6, 3.2), tint, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", tint.lightened(0.22), 0.78, true, 0.65)
	# Solid shingled Ewok pavilion roof
	var pav_roof := ArenaKit.box(geometry, Vector3(4.4, 0.3, 7.6), Vector3(pav_center_x, at.y + 3.35, 0.0), tint_dark)
	(pav_roof.get_node("Mesh") as MeshInstance3D).material_override = ArenaKit.shingle_mat(tint_dark, 0.38)
	ArenaKit.paint_uhd(pav_roof, "shingles", tint_dark.lerp(Color.WHITE, 0.55), 0.85, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.prism(geometry, Vector3(4.6, 1.5, 7.6), Vector3(pav_center_x, at.y + 4.25, 0.0), THATCH),
			"thatch", Color.WHITE, 0.85, true, 0.85)

	# Team sign & waving cloth banner facing across the village
	var sign_x := pav_center_x - side_sign * 2.15
	ArenaKit.sign_text(decor, sign_title, Vector3(sign_x, at.y + 3.85, 0.0),
			Vector3(0.0, 90.0 if side_sign < 0 else -90.0, 0.0), Color.WHITE, 72, 0.008)
	ArenaKit.waving_flag(decor, Vector3(sign_x, at.y + 5.8, 0.0), Vector2(2.8, 1.6), tint, Color(1.0, 0.96, 0.86),
			Vector3(0.0, 0.0 if side_sign < 0 else 180.0, 0.0))
	ArenaKit.paint_flag_banners(decor)

	# Tactical cover crates on the front deck flanking the trunk (clear of spawns & paths)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.3, 1.3, 1.3), Vector3(side_sign * 21.2, at.y + 0.65, -2.5), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.85, true, 0.70)
	ArenaKit.paint_painted_wood(ArenaKit.box(geometry, Vector3(1.3, 1.3, 1.3), Vector3(side_sign * 21.2, at.y + 0.65, 2.5), tint, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			tint.lightened(0.08), 0.85, 0.70)
	_add_village_lantern(Vector3(side_sign * 28.8, at.y + 3.0, 0.0))


# --- Ewok Satellite Tree Platforms & Center Crossroads ---

func _build_ewok_village_platforms() -> void:
	# 1. Center Chasm Crossroads Platform (Y = 5.4, 7.2 x 7.2 -> X: -3.6..+3.6, Z: -3.6..+3.6)
	var cross_pos := Vector3(0.0, DECK_Y, 0.0)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(7.2, 0.5, 7.2), cross_pos - Vector3(0.0, 0.25, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.72, true, 0.70)
	# Corner wooden corner posts + decorative hanging support cables
	for cx: float in [-3.4, 3.4]:
		for cz: float in [-3.4, 3.4]:
			ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.14, 1.2, cross_pos + Vector3(cx, 0.6, cz), WOOD_DARK, ArenaKit.SurfaceType.WOOD),
					"timber", Color(0.68, 0.48, 0.30), 0.85, true, 0.70)
	# Staggered chest-high cover shields on Crossroads (keeps all 4 bridge/slide entries wide open!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.4, 1.45, 2.0), cross_pos + Vector3(-2.4, 0.725, -2.1), WOOD_DARK, Vector3(0.0, 22.0, 0.0), ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.4, 1.45, 2.0), cross_pos + Vector3(2.4, 0.725, 2.1), WOOD_DARK, Vector3(0.0, 22.0, 0.0), ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
	_add_village_lantern(cross_pos + Vector3(-3.3, 1.5, -3.3))
	_add_village_lantern(cross_pos + Vector3(3.3, 1.5, 3.3))

	# 2. NW & NE High Watchtower Platforms (X = ±16.4, Z = -16.0, Y = 7.2, size 8.4 x 8.4)
	# Bounds: X in [±12.2, ±20.6], Z in [-20.2, -11.8]
	for side_sign: float in [-1.0, 1.0]:
		var wpos := Vector3(side_sign * 16.4, WATCH_Y, -16.0)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.4, 0.5, 8.4), wpos - Vector3(0.0, 0.25, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.88, 0.66, 0.44), 0.72, true, 0.70)
		# North & Outer railings
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.4, 1.05, 0.24), wpos + Vector3(0.0, 0.525, -4.1), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 8.4), wpos + Vector3(side_sign * 4.1, 0.525, 0.0), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		# Inner edge railing split for Crow's Nest ramp (Z in [-17.4, -14.6])
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 2.6), wpos + Vector3(-side_sign * 4.1, 0.525, -2.9), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 2.6), wpos + Vector3(-side_sign * 4.1, 0.525, 2.9), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		# South edge railing split for Base Fort catwalk at X = ±19.3 (X in [±18.0, ±20.6])
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(5.4, 1.05, 0.24), wpos + Vector3(-side_sign * 1.4, 0.525, 4.1), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		# Rustic Ewok corner hut canopy roof (solid!) & cover crate
		var hut_corner := wpos + Vector3(side_sign * 2.4, 0.0, -2.4)
		ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.14, 3.0, hut_corner + Vector3(-side_sign * 1.2, 1.5, 1.2), WOOD_DARK, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.85, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.2, 0.26, 3.2), hut_corner + Vector3(0.0, 3.05, 0.0), THATCH, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"thatch", Color.WHITE, 0.90, true, 0.80)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.2, 1.2, 1.2), wpos + Vector3(-side_sign * 2.1, 0.6, -2.3), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.85, true, 0.70)
		_add_village_lantern(wpos + Vector3(0.0, 2.6, 2.2))

	# 3. SW & SE Canopy Village Platforms (X = ±16.4, Z = +16.0, Y = 5.4, size 8.4 x 8.4)
	# Bounds: X in [±12.2, ±20.6], Z in [+11.8, +20.2]
	for side_sign: float in [-1.0, 1.0]:
		var spos := Vector3(side_sign * 16.4, DECK_Y, 16.0)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.4, 0.5, 8.4), spos - Vector3(0.0, 0.25, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.88, 0.66, 0.44), 0.72, true, 0.70)
		# South & Outer railings
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.4, 1.05, 0.24), spos + Vector3(0.0, 0.525, 4.1), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 8.4), spos + Vector3(side_sign * 4.1, 0.525, 0.0), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		# Inner edge railing split for South Hub bridge (Z in [+14.6, +17.4])
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 2.6), spos + Vector3(-side_sign * 4.1, 0.525, -2.9), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 2.6), spos + Vector3(-side_sign * 4.1, 0.525, 2.9), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		# North edge railing split for Base Fort bridge at X = ±19.3 (X in [±18.0, ±20.6])
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(5.4, 1.05, 0.24), spos + Vector3(-side_sign * 1.4, 0.525, -4.1), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		# Ewok awning cover & barrel
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.2, 1.3, 1.2), spos + Vector3(side_sign * 2.2, 0.65, 2.2), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.85, true, 0.70)
		_add_village_lantern(spos + Vector3(0.0, 2.5, -2.2))

	# 4. South Ewok Village Hub Platform (X = 0.0, Z = +16.0, Y = 5.8, size 9.6 x 9.6)
	# Bounds: X in [-4.8, +4.8], Z in [+11.2, +20.8]
	var hub_pos := Vector3(0.0, SOUTH_HUB_Y, 16.0)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(9.6, 0.5, 9.6), hub_pos - Vector3(0.0, 0.25, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.72, true, 0.70)
	# South railing
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(9.6, 1.05, 0.24), hub_pos + Vector3(0.0, 0.525, 4.7), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
	# North railing split for Center Crossroads bridge (X in [-1.7, +1.7])
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.1, 1.05, 0.24), hub_pos + Vector3(-3.25, 0.525, -4.7), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.1, 1.05, 0.24), hub_pos + Vector3(3.25, 0.525, -4.7), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
	# West & East railings split for SW/SE bridges (Z in [+14.6, +17.4])
	for sx: float in [-4.7, 4.7]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 3.2), hub_pos + Vector3(sx, 0.525, -3.2), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.24, 1.05, 3.2), hub_pos + Vector3(sx, 0.525, 3.2), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.80, true, 0.70)
	# Decorative rustic Ewok village totem & cover crates
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.2, 1.2, 1.2), hub_pos + Vector3(-2.6, 0.6, 2.5), Color(0.88, 0.55, 0.22), Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.96, 0.66, 0.32), 0.85, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.2, 1.2, 1.2), hub_pos + Vector3(2.6, 0.6, 2.5), Color(0.24, 0.68, 0.78), Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.36, 0.82, 0.90), 0.85, true, 0.70)
	_add_village_lantern(hub_pos + Vector3(0.0, 2.8, -3.5))


# --- Interconnected Canopy Walkways, Suspension Bridges & Ground Ramps ---

func _build_canopy_walkways_and_ramps() -> void:
	# 1. Center Suspension Rope Bridges (Blue Fort X=-18 <-> Crossroads X=-3.6, and X=+3.6 <-> Orange Fort X=+18)
	_build_rope_bridge_x(-18.0, -3.6, 0.0, DECK_Y, 3.4)
	_build_rope_bridge_x(3.6, 18.0, 0.0, DECK_Y, 3.4)

	# 2. South Hub -> Center Crossroads Suspension Bridge (X=0, Z: +11.2 -> +3.6, Y: 5.8 -> 5.4, 3.0 deg)
	_build_sloped_catwalk(Vector3(0.0, DECK_Y, 3.6), Vector3(0.0, SOUTH_HUB_Y, 11.2), 3.2)

	# 3. North High Canopy Ring (Blue -> NW -> Crow's Nest -> NE -> Orange)
	_build_sloped_catwalk(Vector3(-19.3, DECK_Y, -7.0), Vector3(-19.3, WATCH_Y, -11.8), 2.6)
	_build_sloped_catwalk(Vector3(19.3, DECK_Y, -7.0), Vector3(19.3, WATCH_Y, -11.8), 2.6)
	_build_sloped_catwalk(Vector3(-12.2, WATCH_Y, -16.0), Vector3(-4.4, HIGH_NEST_Y, -16.0), 2.6)
	_build_sloped_catwalk(Vector3(12.2, WATCH_Y, -16.0), Vector3(4.4, HIGH_NEST_Y, -16.0), 2.6)

	# 4. South Ewok Village Loop (Blue -> SW -> South Hub -> SE -> Orange)
	_build_sloped_catwalk(Vector3(-19.3, DECK_Y, 7.0), Vector3(-19.3, DECK_Y, 11.8), 2.6)
	_build_sloped_catwalk(Vector3(19.3, DECK_Y, 7.0), Vector3(19.3, DECK_Y, 11.8), 2.6)
	_build_sloped_catwalk(Vector3(-12.2, DECK_Y, 16.0), Vector3(-4.8, SOUTH_HUB_Y, 16.0), 2.6)
	_build_sloped_catwalk(Vector3(12.2, DECK_Y, 16.0), Vector3(4.8, SOUTH_HUB_Y, 16.0), 2.6)

	# 5. Four Gentle (24.2-deg) Ground-to-Canopy Ramps on BOTH North & South flanks!
	for sx: float in [-25.5, 25.5]:
		_build_sloped_catwalk(Vector3(sx, 0.0, 19.0), Vector3(sx, DECK_Y, 7.0), 3.0)
		_build_sloped_catwalk(Vector3(sx, 0.0, -19.0), Vector3(sx, DECK_Y, -7.0), 3.0)


func _build_rope_bridge_x(x_start: float, x_end: float, z: float, y: float, width: float) -> void:
	var span := absf(x_end - x_start)
	var mid_x := (x_start + x_end) * 0.5
	# Flush continuous walking deck (zero lip or snag!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(span, 0.3, width), Vector3(mid_x, y - 0.15, z), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.76, true, 0.70)
	# Decorative slatted plank ribs slightly recessed so walking is glass-smooth
	var plank_count := 10
	var step := span / float(plank_count)
	for i in plank_count:
		var px := minf(x_start, x_end) + step * (float(i) + 0.5)
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(step * 0.72, 0.04, width + 0.18), Vector3(px, y - 0.01, z), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.68, 0.48, 0.30), 0.85, true, 0.70)
	# Rope side guardrails + wooden stanchion posts
	for sz: float in [-width * 0.5, width * 0.5]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(span, 0.9, 0.14), Vector3(mid_x, y + 0.45, z + sz), ROPE, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"rope", Color(0.95, 0.88, 0.72), 1.45, true, 0.85)
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(span + 0.2, 0.14, 0.16), Vector3(mid_x, y + 0.92, z + sz), ROPE),
				"rope", Color(0.98, 0.92, 0.76), 1.65, true, 0.85)
		for p in 3:
			var post_x := lerpf(x_start, x_end, float(p + 1) / 4.0)
			ArenaKit.paint_uhd(ArenaKit.deco_cylinder(decor, 0.08, 1.1, Vector3(post_x, y + 0.55, z + sz), WOOD_DARK, Vector3.ZERO, -1.0, ArenaKit.SurfaceType.WOOD),
					"timber", Color(0.68, 0.48, 0.30), 0.95, true, 0.70)


func _build_sloped_catwalk(low: Vector3, high: Vector3, width: float) -> void:
	# Flush walkable ramp (top surface runs exactly from low to high)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, low, high, width, WOOD, 0.3, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.76, true, 0.70)
	# Side rope-and-timber guardrails pitched identically alongside the catwalk
	var along := (high - low).normalized()
	var side := Vector3.UP.cross(along).normalized()
	var rail_offset := side * (width * 0.5 + 0.08)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, low + rail_offset + Vector3.UP * 0.78, high + rail_offset + Vector3.UP * 0.78, 0.14, ROPE, 0.78, ArenaKit.SurfaceType.WOOD),
			"rope", Color(0.95, 0.88, 0.72), 1.45, true, 0.85)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, low - rail_offset + Vector3.UP * 0.78, high - rail_offset + Vector3.UP * 0.78, 0.14, ROPE, 0.78, ArenaKit.SurfaceType.WOOD),
			"rope", Color(0.95, 0.88, 0.72), 1.45, true, 0.85)


# --- High Crow's Nest & Spire ---

func _build_crow_nest() -> void:
	# High center lookout around North Spire Tree at (0.0, HIGH_NEST_Y, -16.0), size 8.8 x 8.8
	# Bounds: X in [-4.4, +4.4], Z in [-20.4, -11.6]
	var nest_pos := Vector3(0.0, HIGH_NEST_Y, -16.0)
	var nest_size := Vector3(8.8, 0.5, 8.8)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, nest_size, nest_pos - Vector3(0.0, 0.25, 0.0), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.70, 0.50, 0.32), 0.72, true, 0.70)

	var rail_h := 1.15
	# North railing
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(nest_size.x, rail_h, 0.22), nest_pos + Vector3(0.0, rail_h * 0.5, -nest_size.z * 0.5), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.80, true, 0.70)
	# West & East railings split for NW/NE catwalk entries (Z in [-17.4, -14.6])
	for sx: float in [-nest_size.x * 0.5, nest_size.x * 0.5]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.22, rail_h, 2.9), nest_pos + Vector3(sx, rail_h * 0.5, -2.95), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.88, 0.66, 0.44), 0.80, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.22, rail_h, 2.9), nest_pos + Vector3(sx, rail_h * 0.5, 2.95), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.88, 0.66, 0.44), 0.80, true, 0.70)
	# South railing split wide open for Ice Slide Chute (X in [-1.5, +1.5])
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.9, rail_h, 0.22), nest_pos + Vector3(-2.95, rail_h * 0.5, nest_size.z * 0.5), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.80, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.9, rail_h, 0.22), nest_pos + Vector3(2.95, rail_h * 0.5, nest_size.z * 0.5), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.66, 0.44), 0.80, true, 0.70)

	# Cover crates on Crow's Nest
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.1, 1.1, 1.1), nest_pos + Vector3(-2.6, 0.55, -2.4), Color(1.0, 0.75, 0.2), Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(1.0, 0.82, 0.34), 0.85, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.1, 1.1, 1.1), nest_pos + Vector3(2.6, 0.55, -2.4), Color(0.2, 0.8, 0.9), Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.36, 0.90, 0.98), 0.85, true, 0.70)
	_add_village_lantern(nest_pos + Vector3(0.0, 2.8, 3.8))

	# Chainstorm Power-Up Spot (North of spire trunk)
	add_power_up_spot(nest_pos + Vector3(0.0, 0.0, -3.0))

	# High Canopy Foam Shield Pickup (South of spire trunk)
	add_shield_pickup(nest_pos + Vector3(0.0, 0.0, 2.8))


# --- Traversals, Grounded Jump-Pads & Elemental Hazards ---

func _build_traversals_and_hazards() -> void:
	# 1. Grounded Kinetic Jump-Pads (100% resting on solid platforms or forest floor, clear sky overhead!)
	add_jump_pad(Vector3(-13.8, WATCH_Y, -13.2), 13.8) # NW Watch Tree -> Crow's Nest
	add_jump_pad(Vector3(13.8, WATCH_Y, -13.2), 13.8)  # NE Watch Tree -> Crow's Nest
	add_jump_pad(Vector3(-6.2, 0.0, -5.8), 15.8)       # Forest Floor NW Chasm -> West Bridge / Crossroads
	add_jump_pad(Vector3(6.2, 0.0, -5.8), 15.8)        # Forest Floor NE Chasm -> East Bridge / Crossroads

	# 2. Unobstructed Canopy Escape Ice Slide Chute: Crow's Nest (Z=-11.6, Y=10.5) -> Center Crossroads (Z=-3.6, Y=5.4)
	var slide_drop := HIGH_NEST_Y - DECK_Y
	var slide_run := 8.0
	var slide_len := sqrt(slide_drop * slide_drop + slide_run * slide_run)
	var slide_mid := Vector3(0.0, (HIGH_NEST_Y + DECK_Y) * 0.5, -7.6)
	var slide_angle := rad_to_deg(atan2(slide_drop, slide_run))
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, Vector3(0.0, DECK_Y, -3.6), Vector3(0.0, HIGH_NEST_Y, -11.6), 2.6, Color(0.65, 0.85, 0.95), 0.3, ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(0.74, 0.92, 1.0), 0.90, true, 0.35)
	add_ice_slick(slide_mid + Vector3(0.0, 0.14, 0.0), Vector3(2.4, 0.16, slide_len),
			Vector3(0.0, 0.0, 1.0), Vector3(slide_angle, 0.0, 0.0))

	# 3. Gale-Force Wind Tunnel sweeping across the center canopy chasm (clear of shielded forest pockets)
	add_wind_zone(Vector3(0.0, DECK_Y + 2.5, 0.0), Vector3(32.0, 6.0, 12.0), Vector3(1.0, 0.0, 0.0), 26.0, true)
	# Forest floor cross-breeze
	add_wind_zone(Vector3(0.0, 2.0, 11.0), Vector3(26.0, 4.0, 10.0), Vector3(-1.0, 0.0, 0.0), 12.0, false)

	# 4. Canopy Wind Vent on the Forest Floor (clear of bridges overhead)
	add_wind_vent(Vector3(6.2, 0.0, 6.5), 1.8, 16.5)

	# 5. Conductive Bird-Bath Puddle on the forest floor
	add_water_puddle(Vector3(-6.2, 0.0, 6.5), 3.2)

	# 6. Ammo Buckets (Blue fort, Orange fort, South Ewok Hub, Forest floor)
	add_bucket(Vector3(-23.2, DECK_Y, 5.2), BLUE, 150)
	add_bucket(Vector3(23.2, DECK_Y, 5.2), ORANGE, 150)
	add_bucket(Vector3(0.0, SOUTH_HUB_Y, 19.0), Color(0.95, 0.78, 0.20), 150)
	add_bucket(Vector3(0.0, 0.0, 0.0), Color(0.25, 0.80, 0.40), 150)

	# 7. Reflective Mirrors for Trick Ricochet Tags (clear of ramps & trunks)
	add_mirror(Vector3(-29.0, DECK_Y + 1.5, -6.5), 25.0, Vector2(3.2, 2.2))
	add_mirror(Vector3(29.0, DECK_Y + 1.5, -6.5), -25.0, Vector2(3.2, 2.2))
	add_mirror(Vector3(0.0, HIGH_NEST_Y + 1.6, -20.1), 0.0, Vector2(4.0, 2.4))

	# 8. Wobble Bullseye Targets
	add_target(Vector3(-12.0, DECK_Y + 2.2, 4.0), 45.0)
	add_target(Vector3(12.0, DECK_Y + 2.2, 4.0), -45.0)
	add_target(Vector3(0.0, 1.8, -13.5), 0.0)


# --- Team-Safe Spawns, Wide-Separated CTF Flags & Roam Points ---

func _build_spawns_and_points() -> void:
	# Sheltered Team Bases & Flag Pedestals tucked deep inside rear Ewok pavilions (60.4m apart!)
	team_bases = [Vector3(-30.2, DECK_Y, 0.0), Vector3(30.2, DECK_Y, 0.0)]
	flag_pedestals = [Vector3(-30.2, DECK_Y, 0.0), Vector3(30.2, DECK_Y, 0.0)]
	bomb_sites = {
		"A": Vector3(0.0, DECK_Y, 0.0),          # Center Chasm Crossroads
		"B": Vector3(-16.4, WATCH_Y, -13.6),     # NW Watchtower Deck
	}
	bomb_spawns = [Vector3(22.0, DECK_Y, 0.0)]

	# Foam Bat Pickup on South Ewok Hub (completely separated from Crow's Nest Shield & Chainstorm!)
	bat_pickup_spots.clear()
	bat_pickup_spots.append(Vector3(0.0, SOUTH_HUB_Y, 13.0))

	# 14 Clean, Grounded, Team-Safe Spawns (7 Blue X <= -21, 7 Orange X >= +21; zero bridge/nest face-offs!)
	# Blue Home Spawns (West Tree Fort & West Ground Ramp Heads)
	add_spawn(Vector3(-30.2, DECK_Y, -5.2), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(-30.2, DECK_Y, 5.2), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(-21.2, DECK_Y, -4.6), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(-21.2, DECK_Y, 4.6), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(-25.5, 0.0, 21.5), Vector3(-25.5, 0.0, 14.0))
	add_spawn(Vector3(-25.5, 0.0, -21.5), Vector3(-25.5, 0.0, -14.0))
	add_spawn(Vector3(-31.5, 0.0, 12.0), Vector3(0.0, 0.0, 0.0))

	# Orange Home Spawns (East Tree Fort & East Ground Ramp Heads)
	add_spawn(Vector3(30.2, DECK_Y, -5.2), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(30.2, DECK_Y, 5.2), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(21.2, DECK_Y, -4.6), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(21.2, DECK_Y, 4.6), Vector3(0.0, DECK_Y, 0.0))
	add_spawn(Vector3(25.5, 0.0, 21.5), Vector3(25.5, 0.0, 14.0))
	add_spawn(Vector3(25.5, 0.0, -21.5), Vector3(25.5, 0.0, -14.0))
	add_spawn(Vector3(31.5, 0.0, 12.0), Vector3(0.0, 0.0, 0.0))

	# Roam Points covering ALL 3 elevated canopy lanes, Crow's Nest, and Forest Floor
	add_roam_point(Vector3(0.0, DECK_Y, 0.0))             # Center Crossroads
	add_roam_point(Vector3(-10.8, DECK_Y, 0.0))           # West Rope Bridge
	add_roam_point(Vector3(10.8, DECK_Y, 0.0))            # East Rope Bridge
	add_roam_point(Vector3(-16.4, WATCH_Y, -13.6))        # NW Watch Tree
	add_roam_point(Vector3(16.4, WATCH_Y, -13.6))         # NE Watch Tree
	add_roam_point(Vector3(0.0, HIGH_NEST_Y, -18.6))      # Crow's Nest North
	add_roam_point(Vector3(-16.4, DECK_Y, 13.6))          # SW Canopy Tree
	add_roam_point(Vector3(16.4, DECK_Y, 13.6))           # SE Canopy Tree
	add_roam_point(Vector3(0.0, SOUTH_HUB_Y, 13.0))       # South Ewok Village Hub
	add_roam_point(Vector3(0.0, 0.0, 10.0))               # Forest Floor South
	add_roam_point(Vector3(0.0, 0.0, -10.0))              # Forest Floor North
	add_roam_point(Vector3(-12.0, 0.0, 0.0))              # Forest Floor West
	add_roam_point(Vector3(12.0, 0.0, 0.0))               # Forest Floor East


# --- Decorative Scenery ---

func _build_scenery() -> void:
	for i in 18:
		var ang := float(i) * TAU / 18.0
		var radius_x := HALF_X + 12.0 + _rng.randf_range(0.0, 8.0)
		var radius_z := HALF_Z + 10.0 + _rng.randf_range(0.0, 8.0)
		var pos := Vector3(cos(ang) * radius_x, 0.0, sin(ang) * radius_z)
		ArenaKit.tree(decor, pos, _rng.randf_range(1.6, 2.4))

	ArenaKit.house(decor, Vector3(-56.0, 0.0, -44.0), Vector3(16.0, 7.5, 13.0), Color(0.95, 0.88, 0.72), Color(0.65, 0.25, 0.2))
	ArenaKit.house(decor, Vector3(56.0, 0.0, -44.0), Vector3(15.0, 7.0, 12.0), Color(0.85, 0.92, 0.96), Color(0.28, 0.42, 0.62))
