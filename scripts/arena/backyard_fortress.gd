class_name BackyardFortress
extends Arena
## BACKYARD FORTRESS: the classic blue-versus-orange backyard.
##
## Layout (top-down, north is -Z):
##
##            [mirror]      hedge      [mirror]        <- Mirror Alley
##   BLUE  ==walkway==>  TREEHOUSE  <==walkway==  ORANGE
##   FORT      crates & foam barriers             FORT
##                 ~~~ wind zone + giant fan ~~~       <- Windy Way
##
## Blue fort is at -X, orange at +X. Both forts are raised and joined to the
## treehouse by sloping walkways; a ramp (south) and a slide (north) also reach
## the treehouse deck, and two trampolines bounce you up onto it.

const LAWN_SHADER := preload("res://assets/materials/lawn.gdshader")

const HALF_X := 34.0
const HALF_Z := 24.0
const FORT_HEIGHT := 2.6
const DECK_HEIGHT := 4.6
const DECK_HALF := 4.5

const GRASS := Color(0.36, 0.72, 0.28)
const WOOD := Color(0.76, 0.55, 0.33)
const WOOD_DARK := Color(0.55, 0.37, 0.22)
const TRUNK := Color(0.45, 0.3, 0.18)
const FENCE := Color(0.97, 0.94, 0.86)
const FENCE_POST := Color(0.85, 0.8, 0.7)
const BLUE := Color(0.15, 0.45, 1.0)
const BLUE_DARK := Color(0.1, 0.3, 0.75)
const ORANGE := Color(1.0, 0.5, 0.1)
const ORANGE_DARK := Color(0.85, 0.38, 0.05)
const LEAF := Color(0.25, 0.65, 0.25)
const LEAF_LIGHT := Color(0.38, 0.78, 0.3)
const HEDGE := Color(0.18, 0.52, 0.24)
const SLIDE := Color(1.0, 0.85, 0.15)
const FOAM := [Color(1.0, 0.45, 0.7), Color(1.0, 0.85, 0.2), Color(0.3, 0.85, 0.95), Color(0.6, 0.9, 0.2)]

var _swings: Array[Node3D] = []
var _sprinkler_arm: Node3D
var _duck: Node3D
var _time: float = 0.0
var _chirp_left: float = 2.0
var _rng := RandomNumberGenerator.new()
var dog_house: DogHouse


func _build() -> void:
	arena_name = "Backyard Fortress"
	_build_sky_and_sun()
	_build_ground_and_fence()
	var c0 := GameMode.team_color(0)
	var c1 := GameMode.team_color(1)
	_build_fort(-1.0, c0, c0.darkened(0.25), "%s FORT" % GameMode.team_name(0))
	_build_fort(1.0, c1, c1.darkened(0.25), "%s FORT" % GameMode.team_name(1))
	_build_treehouse()
	_build_mirror_alley()
	_build_windy_way()
	_build_cover()
	_build_targets()
	_build_spawns()
	_build_props()
	_build_neighbourhood()


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	for i in _swings.size():
		_swings[i].rotation.x = sin(_time * 1.9 + i * 1.3) * 0.45
	if _sprinkler_arm != null:
		_sprinkler_arm.rotation.y = sin(_time * 0.9) * 1.1
	if _duck != null:
		_duck.position.y = 0.38 + sin(_time * 2.3) * 0.03
		_duck.rotation.y += delta * 0.4
	# Birdsong from the trees around the yard.
	_chirp_left -= delta
	if _chirp_left <= 0.0:
		_chirp_left = _rng.randf_range(2.5, 6.5)
		var angle := _rng.randf() * TAU
		var spot := Vector3(cos(angle) * 45.0, _rng.randf_range(6.0, 10.0), sin(angle) * 35.0)
		Sfx.play_at(&"chirp", spot, _rng.randf_range(0.85, 1.3), -8.0)


# --- Mood -------------------------------------------------------------------

# --- Yard -------------------------------------------------------------------

func _build_ground_and_fence() -> void:
	var lawn_material := ShaderMaterial.new()
	lawn_material.shader = LAWN_SHADER
	lawn_material.set_shader_parameter(&"use_grass_textures", true)
	lawn_material.set_shader_parameter(&"grass_albedo", ArenaKit.GRASS_ALBEDO)
	lawn_material.set_shader_parameter(&"grass_normal", ArenaKit.GRASS_NORMAL)
	var ground := ArenaKit.box(geometry, Vector3(HALF_X * 2.0, 1.0, HALF_Z * 2.0), Vector3(0.0, -0.5, 0.0), GRASS)
	(ground.get_node("Mesh") as MeshInstance3D).material_override = lawn_material
	# Lush surrounding neighbourhood meadow (looks only).
	var outer_grass := ArenaKit.deco_box(decor, Vector3(460.0, 0.2, 460.0), Vector3(0.0, -0.16, 0.0), Color(0.30, 0.62, 0.24))
	outer_grass.material_override = lawn_material

	var height := 4.0
	var thick := 0.5
	ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, height, thick), Vector3(0.0, height * 0.5, -HALF_Z - thick * 0.5), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, height, thick), Vector3(0.0, height * 0.5, HALF_Z + thick * 0.5), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	ArenaKit.box(geometry, Vector3(thick, height, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, height * 0.5, 0.0), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	ArenaKit.box(geometry, Vector3(thick, height, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, height * 0.5, 0.0), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	# Posts with cozy pyramid finial caps so it reads as a handcrafted garden picket fence.
	var cap_mat := ArenaKit.toon_mat(FENCE_POST.lightened(0.06), 0.65, 0.25, 0.0, false)
	var x := -HALF_X
	while x <= HALF_X + 0.01:
		for z_side: float in [-1.0, 1.0]:
			ArenaKit.deco_box(decor, Vector3(0.45, height + 0.5, 0.75), Vector3(x, (height + 0.5) * 0.5, z_side * (HALF_Z + thick * 0.5)), FENCE_POST, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
			var cap := ArenaKit.deco_box(decor, Vector3(0.62, 0.16, 0.90), Vector3(x, height + 0.56, z_side * (HALF_Z + thick * 0.5)), FENCE_POST)
			cap.material_override = cap_mat
		x += 4.0
	var z := -HALF_Z
	while z <= HALF_Z + 0.01:
		for x_side: float in [-1.0, 1.0]:
			ArenaKit.deco_box(decor, Vector3(0.75, height + 0.5, 0.45), Vector3(x_side * (HALF_X + thick * 0.5), (height + 0.5) * 0.5, z), FENCE_POST, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
			var cap2 := ArenaKit.deco_box(decor, Vector3(0.90, 0.16, 0.62), Vector3(x_side * (HALF_X + thick * 0.5), height + 0.56, z), FENCE_POST)
			cap2.material_override = cap_mat
		z += 4.0
	# Invisible walls above the fence so nobody trampolines into next door.
	var sky_wall := 14.0
	var wall_y := height + sky_wall * 0.5
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_wall, thick), Vector3(0.0, wall_y, -HALF_Z - thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_wall, thick), Vector3(0.0, wall_y, HALF_Z + thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(thick, sky_wall, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, wall_y, 0.0))
	ArenaKit.blocker(geometry, Vector3(thick, sky_wall, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, wall_y, 0.0))


## One team fort. `side` is -1 for the west (blue) end, +1 for the east (orange).
func _build_fort(side: float, main: Color, dark: Color, title: String) -> void:
	var front := side * 24.0
	var back := side * 32.0
	var centre_x := side * 28.0
	var top := FORT_HEIGHT

	# Raised timber-framed fort platform (crafty backyard play-fort aesthetic).
	ArenaKit.box(geometry, Vector3(8.0, FORT_HEIGHT, 12.0), Vector3(centre_x, FORT_HEIGHT * 0.5, 0.0), main.darkened(0.12), Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	ArenaKit.deco_box(decor, Vector3(8.16, 0.26, 12.16), Vector3(centre_x, FORT_HEIGHT - 0.12, 0.0), WOOD, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	ArenaKit.deco_box(decor, Vector3(8.22, 0.32, 12.22), Vector3(centre_x, 0.16, 0.0), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	# Vertical corner timber posts & decorative painted team stripe
	for px: float in [-3.95, 3.95]:
		for pz: float in [-5.95, 5.95]:
			ArenaKit.deco_box(decor, Vector3(0.32, FORT_HEIGHT + 0.1, 0.32), Vector3(centre_x + px, FORT_HEIGHT * 0.5, pz), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	ArenaKit.deco_box(decor, Vector3(8.14, 0.42, 12.14), Vector3(centre_x, FORT_HEIGHT * 0.52, 0.0), main, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.PLASTIC)

	# Two ramps down toward the middle of the yard.
	for ramp_z: float in [-4.5, 4.5]:
		ArenaKit.ramp(geometry, Vector3(side * 17.5, 0.0, ramp_z), Vector3(front, top, ramp_z), 3.0, WOOD, 0.3, ArenaKit.SurfaceType.WOOD)

	# Battlements: low walls to duck behind, with gaps to shoot through + timber caps.
	var wall_y := top + 0.5
	for wall_z: float in [-2.15, 2.15]:
		ArenaKit.box(geometry, Vector3(0.3, 1.0, 1.7), Vector3(front - side * 0.16, wall_y, wall_z), dark, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
		ArenaKit.deco_box(decor, Vector3(0.36, 0.1, 1.76), Vector3(front - side * 0.16, top + 1.02, wall_z), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	for wall_z: float in [-5.84, 5.84]:
		ArenaKit.box(geometry, Vector3(2.96, 1.0, 0.3), Vector3(side * 25.52, wall_y, wall_z), dark, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
		ArenaKit.box(geometry, Vector3(3.34, 1.0, 0.3), Vector3(side * 30.18, wall_y, wall_z), dark, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	ArenaKit.box(geometry, Vector3(0.3, 2.4, 11.96), Vector3(back - side * 0.15, top + 1.2, 0.0), dark, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)

	# Roof over the back half, on four posts.
	for post_z: float in [-5.6, 5.6]:
		ArenaKit.cylinder(geometry, 0.16, 3.0, Vector3(side * 28.2, top + 1.5, post_z), WOOD_DARK)
	ArenaKit.box(geometry, Vector3(4.6, 0.25, 12.6), Vector3(side * 29.9, top + 3.1, 0.0), dark.lightened(0.1))

	# Landmark: a huge wind-rippling cloth team flag and a sign you can read from across the yard.
	var pole := ArenaKit.deco_cylinder(decor, 0.12, 8.2, Vector3(side * 30.6, top + 3.2 + 4.1, 0.0), Color(0.92, 0.92, 0.96))
	pole.material_override = ArenaKit.toon_mat(Color(0.94, 0.95, 0.98), 0.28, 0.68, 0.65, false)
	var finial := ArenaKit.deco_sphere(decor, 0.24, Vector3(side * 30.6, top + 3.2 + 8.3, 0.0), Color(1.0, 0.86, 0.18))
	finial.material_override = ArenaKit.toon_mat(Color(1.0, 0.86, 0.18), 0.24, 0.78, 0.65, false)
	ArenaKit.waving_flag(decor, Vector3(side * 30.6, top + 3.2 + 6.9, 1.9), Vector2(3.8, 2.2), main, Color(1.0, 0.97, 0.88), Vector3(0.0, 0.0, 0.0))
	ArenaKit.sign_text(decor, title, Vector3(back - side * 0.35, top + 1.5, 0.0), Vector3(0.0, -90.0 * side, 0.0), Color(1.0, 0.96, 0.88), 120, 0.012)

	add_bucket(Vector3(side * 21.6, 0.0, 0.0), main)


func _build_treehouse() -> void:
	# Trunk (warm textured oak bark!) and deck.
	var trunk_body := ArenaKit.cylinder(geometry, 1.5, 10.6, Vector3(0.0, 5.3, 0.0), TRUNK, ArenaKit.SurfaceType.WOOD)
	(trunk_body.get_node("Mesh") as MeshInstance3D).material_override = ArenaKit.bark_mat()
	ArenaKit.box(geometry, Vector3(DECK_HALF * 2.0, 0.4, DECK_HALF * 2.0), Vector3(0.0, DECK_HEIGHT - 0.2, 0.0), WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
	for post_x: float in [-4.1, 4.1]:
		for post_z: float in [-4.1, 4.1]:
			ArenaKit.cylinder(geometry, 0.25, DECK_HEIGHT - 0.4, Vector3(post_x, (DECK_HEIGHT - 0.4) * 0.5, post_z), WOOD_DARK, ArenaKit.SurfaceType.WOOD)

	# Railings with a gap in the middle of each side for the four ways up.
	var rail_y := DECK_HEIGHT + 0.5
	for edge: float in [-1.0, 1.0]:
		for piece: float in [-2.95, 2.95]:
			ArenaKit.box(geometry, Vector3(0.2, 1.0, 3.1), Vector3(edge * (DECK_HALF - 0.1), rail_y, piece), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)
			ArenaKit.box(geometry, Vector3(3.1, 1.0, 0.2), Vector3(piece, rail_y, edge * (DECK_HALF - 0.1)), WOOD_DARK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD)

	# Crafted Pixar Backyard Treehouse Roof Pavilion (strictly decor above head clearance: Y = 8.1+!)
	var eave_y := DECK_HEIGHT + 3.45
	for px: float in [-4.05, 4.05]:
		for pz: float in [-4.05, 4.05]:
			ArenaKit.deco_cylinder(decor, 0.18, 3.45, Vector3(px, DECK_HEIGHT + 1.72, pz), WOOD_DARK, Vector3.ZERO, 0.16, ArenaKit.SurfaceType.WOOD)
	# Perimeter header beams + charming scalloped shingle pitched gable roof
	ArenaKit.deco_box(decor, Vector3(8.5, 0.28, 0.28), Vector3(0.0, eave_y, -4.05), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	ArenaKit.deco_box(decor, Vector3(8.5, 0.28, 0.28), Vector3(0.0, eave_y,  4.05), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	ArenaKit.deco_box(decor, Vector3(0.28, 0.28, 8.5), Vector3(-4.05, eave_y, 0.0), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	ArenaKit.deco_box(decor, Vector3(0.28, 0.28, 8.5), Vector3( 4.05, eave_y, 0.0), WOOD_DARK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD)
	var shingle_roof_mat := ArenaKit.shingle_mat(Color(0.84, 0.42, 0.22), 0.36)
	var roof_l := ArenaKit.box(geometry, Vector3(5.6, 0.24, 9.6), Vector3(-2.35, eave_y + 1.15, 0.0), Color(0.84, 0.42, 0.22), Vector3(0.0, 0.0, 26.0))
	(roof_l.get_node("Mesh") as MeshInstance3D).material_override = shingle_roof_mat
	var roof_r := ArenaKit.box(geometry, Vector3(5.6, 0.24, 9.6), Vector3( 2.35, eave_y + 1.15, 0.0), Color(0.84, 0.42, 0.22), Vector3(0.0, 0.0, -26.0))
	(roof_r.get_node("Mesh") as MeshInstance3D).material_override = shingle_roof_mat
	ArenaKit.cylinder(geometry, 0.18, 9.8, Vector3(0.0, eave_y + 2.32, 0.0), WOOD_DARK, ArenaKit.SurfaceType.WOOD).rotation_degrees = Vector3(90.0, 0.0, 0.0)
	# Warm glowing backyard string-light bulbs under the south & north eaves!
	var bulb_mat := StandardMaterial3D.new()
	bulb_mat.albedo_color = Color(1.0, 0.94, 0.72)
	bulb_mat.emission_enabled = true
	bulb_mat.emission = Color(1.0, 0.86, 0.48)
	bulb_mat.emission_energy_multiplier = 2.4
	for ez: float in [-4.15, 4.15]:
		for bx: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
			var sag := 0.22 * (1.0 - absf(bx) / 3.6)
			var bulb := ArenaKit.deco_sphere(decor, 0.11, Vector3(bx, eave_y - 0.22 - sag, ez), Color(1.0, 0.94, 0.72))
			bulb.material_override = bulb_mat
			bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Lush organically sculpted textured oak canopy (painted foliage leaves + SSS glow, ZERO smooth spheres!)
	var leaf_dark_m := ArenaKit.foliage_mat(Color(0.84, 0.95, 0.84), 0.26)
	var leaf_hi_m := ArenaKit.foliage_mat(Color(1.02, 1.06, 0.92), 0.28)
	var leaf_sun_m := ArenaKit.foliage_mat(Color(1.12, 1.12, 0.90), 0.30)
	var leaves := [
		[Vector3(0.0, 12.6, 0.0),    4.5, 0.74, leaf_dark_m, 1.0],
		[Vector3(3.6, 11.8, 1.6),    2.9, 0.78, leaf_dark_m, 2.0],
		[Vector3(-3.5, 11.9, -1.8),  3.0, 0.78, leaf_dark_m, 3.0],
		[Vector3(1.2, 11.6, -3.7),   2.8, 0.76, leaf_dark_m, 4.0],
		[Vector3(-1.5, 11.7, 3.7),   2.8, 0.76, leaf_dark_m, 5.0],
		[Vector3(-3.4, 12.0, 2.1),   2.5, 0.80, leaf_hi_m,   6.0],
		[Vector3(3.3, 12.0, -2.2),   2.5, 0.80, leaf_hi_m,   7.0],
		[Vector3(2.3, 13.8, 1.3),    2.6, 0.82, leaf_hi_m,   8.0],
		[Vector3(-2.2, 13.9, -1.4),  2.7, 0.82, leaf_hi_m,   9.0],
		[Vector3(0.4, 13.6, -2.5),   2.4, 0.82, leaf_hi_m,  10.0],
		[Vector3(-0.6, 13.7, 2.4),   2.4, 0.82, leaf_hi_m,  11.0],
		[Vector3(0.1, 15.5, -0.2),   2.8, 0.78, leaf_sun_m, 12.0],
		[Vector3(1.6, 14.9, -0.9),   2.0, 0.80, leaf_sun_m, 13.0],
		[Vector3(-1.5, 15.0, 0.8),   2.0, 0.80, leaf_sun_m, 14.0],
	]
	for leaf: Array in leaves:
		var puff := MeshInstance3D.new()
		puff.mesh = _make_organic_foliage_mesh(float(leaf[1]), float(leaf[2]), float(leaf[4]))
		puff.position = leaf[0] as Vector3
		puff.material_override = leaf[3] as Material
		decor.add_child(puff)
	# Chunky bark oak limbs fanning from trunk into the canopy (decor-only)
	var bark_m := ArenaKit.bark_mat()
	for limb_ang: float in [25.0, 145.0, 260.0]:
		var rad := deg_to_rad(limb_ang)
		var limb := ArenaKit.deco_cylinder(decor, 0.36, 3.8, Vector3(cos(rad) * 1.6, 10.6, sin(rad) * 1.6), TRUNK, Vector3(sin(rad) * 42.0, 0.0, -cos(rad) * 42.0), 0.22)
		limb.material_override = bark_m
	# Decorative rope ladder hanging cleanly off the southwest deck edge (pure decor!)
	for rx: float in [-3.4, -2.5]:
		ArenaKit.deco_cylinder(decor, 0.032, DECK_HEIGHT - 0.3, Vector3(rx, (DECK_HEIGHT - 0.3) * 0.5, DECK_HALF + 0.14), Color(0.86, 0.74, 0.50))
	for rung_i in 9:
		var ry := 0.38 + float(rung_i) * 0.46
		ArenaKit.deco_cylinder(decor, 0.042, 0.96, Vector3(-2.95, ry, DECK_HALF + 0.16), WOOD, Vector3(0.0, 0.0, 90.0), -1.0, ArenaKit.SurfaceType.WOOD)

	# Walkways from each fort up to the deck, with side rails for cover.
	for side: float in [-1.0, 1.0]:
		var low := Vector3(side * 24.0, FORT_HEIGHT, 0.0)
		var high := Vector3(side * DECK_HALF, DECK_HEIGHT, 0.0)
		ArenaKit.ramp(geometry, low, high, 2.6, WOOD, 0.3, ArenaKit.SurfaceType.WOOD)
		for rail_z: float in [-1.3, 1.3]:
			var lift := Vector3(0.0, 0.7, rail_z)
			ArenaKit.ramp(geometry, low + lift, high + lift, 0.15, WOOD_DARK, 0.7, ArenaKit.SurfaceType.WOOD)
		for post_x: float in [10.0, 17.0]:
			var deck_y := lerpf(DECK_HEIGHT, FORT_HEIGHT, (post_x - DECK_HALF) / (24.0 - DECK_HALF))
			ArenaKit.cylinder(geometry, 0.22, deck_y - 0.3, Vector3(side * post_x, (deck_y - 0.3) * 0.5, 0.0), WOOD_DARK, ArenaKit.SurfaceType.WOOD)

	# South: a wooden ramp. North: a bright yellow slide.
	ArenaKit.ramp(geometry, Vector3(0.0, 0.0, 14.5), Vector3(0.0, DECK_HEIGHT, DECK_HALF), 2.8, WOOD_DARK, 0.3, ArenaKit.SurfaceType.WOOD)
	var slide_low := Vector3(0.0, 0.0, -14.0)
	var slide_high := Vector3(0.0, DECK_HEIGHT, -DECK_HALF)
	ArenaKit.ramp(geometry, slide_low, slide_high, 2.4, SLIDE, 0.3, ArenaKit.SurfaceType.PLASTIC)
	for rail_x: float in [-1.25, 1.25]:
		var lift := Vector3(rail_x, 0.35, 0.0)
		ArenaKit.ramp(geometry, slide_low + lift, slide_high + lift, 0.12, SLIDE.darkened(0.2), 0.35, ArenaKit.SurfaceType.PLASTIC)

	# Environmental hazards and power-ups:
	# Ice slick aligned flush down the yellow slide!
	add_ice_slick(Vector3(0.0, DECK_HEIGHT * 0.5 + 0.08, -9.25), Vector3(2.2, 0.14, 9.4), Vector3(0.0, 0.0, -1.0), Vector3(-25.8, 0.0, 0.0))
	# Foam Shield on the treehouse deck
	add_shield_pickup(Vector3(0.0, DECK_HEIGHT, -2.2))
	# Water puddles in the courtyard and near the garden tap
	add_water_puddle(Vector3(0.0, 0.0, 8.5), 2.5)
	add_water_puddle(Vector3(-11.5, 0.0, 6.0), 2.6)
	# Updraft wind vent near the central walkway
	add_wind_vent(Vector3(8.5, 0.0, 0.0), 1.8, 14.5)
	# Foam Grenades and Elemental Infusion pickups (clear of ramp/slide bases)
	add_grenade_pickup(Vector3(-14.0, 0.0, -14.0))
	add_grenade_pickup(Vector3(14.0, 0.0, 14.0))
	add_elemental_pickup(Vector3(4.5, 0.0, 13.5), DartData.Element.FIRE)
	add_elemental_pickup(Vector3(3.2, DECK_HEIGHT, 0.0), DartData.Element.ICE)
	add_elemental_pickup(Vector3(-4.5, 0.0, -13.5), DartData.Element.LIGHTNING)

	# Trampolines that bounce you onto the deck corners.
	add_jump_pad(Vector3(6.8, 0.0, -6.8))
	add_jump_pad(Vector3(-6.8, 0.0, 6.8))
	# Where the Chainstorm lands in power-up mode: the treehouse deck.
	add_power_up_spot(Vector3(0.0, DECK_HEIGHT, 3.0))

	add_bucket(Vector3(0.0, 0.0, 3.0), Color(0.95, 0.95, 0.9))
	add_roam_point(Vector3(0.0, DECK_HEIGHT, 3.2))
	add_roam_point(Vector3(3.2, DECK_HEIGHT, 0.0))
	add_roam_point(Vector3(-3.2, DECK_HEIGHT, 0.0))
	add_roam_point(Vector3(-28.0, FORT_HEIGHT, 0.0))
	add_roam_point(Vector3(28.0, FORT_HEIGHT, 0.0))


## North lane: a big hedge with a corridor behind it and two angled mirrors on
## the fence, so you can bank shots around the hedge.
func _build_mirror_alley() -> void:
	var hedge_body := ArenaKit.box(geometry, Vector3(9.0, 2.6, 4.0), Vector3(0.0, 1.3, -18.5), HEDGE)
	(hedge_body.get_node("Mesh") as MeshInstance3D).material_override = ArenaKit.foliage_mat(Color(0.62, 0.80, 0.68), 0.45)
	var hedge_m1 := ArenaKit.foliage_mat(Color(0.72, 0.88, 0.72), 0.42)
	var hedge_m2 := ArenaKit.foliage_mat(Color(0.86, 0.96, 0.78), 0.44)
	var h_puffs := [
		[Vector3(-3.3, 2.5, -18.5), 2.2, hedge_m1, 21.0],
		[Vector3(-1.1, 2.8, -18.3), 2.3, hedge_m2, 22.0],
		[Vector3(1.3, 2.7, -18.7), 2.3, hedge_m1, 23.0],
		[Vector3(3.5, 2.5, -18.5), 2.1, hedge_m2, 24.0],
	]
	for hp: Array in h_puffs:
		var sp := MeshInstance3D.new()
		sp.mesh = _make_organic_foliage_mesh(float(hp[1]), 0.72, float(hp[3]))
		sp.position = hp[0] as Vector3
		sp.material_override = hp[2] as Material
		decor.add_child(sp)
	add_mirror(Vector3(-9.0, 2.2, -22.8), 15.0, Vector2(6.0, 3.6), 0.4)
	add_mirror(Vector3(9.0, 2.2, -22.8), -15.0, Vector2(6.0, 3.6), 0.4)
	ArenaKit.sign_text(decor, "MIRROR ALLEY", Vector3(0.0, 3.5, -16.0), Vector3.ZERO, Color(0.6, 0.95, 1.0), 72, 0.01)
	add_bucket(Vector3(0.0, 0.0, -22.0), Color(0.3, 0.85, 0.95))


## South lane: a cross-wind from a giant fan pushes darts toward the middle.
func _build_windy_way() -> void:
	add_wind_zone(Vector3(0.0, 2.6, 17.6), Vector3(24.0, 5.2, 12.4), Vector3(0.0, 0.0, -1.0), 40.0)
	ArenaKit.sign_text(decor, "WINDY WAY", Vector3(0.0, 5.8, 23.7), Vector3(0.0, 180.0, 0.0), Color(1.0, 0.96, 0.88), 72, 0.01)
	add_bucket(Vector3(0.0, 0.0, 20.5), Color(0.6, 0.9, 0.2))


func _build_cover() -> void:
	for side: float in [-1.0, 1.0]:
		# Wooden crates: low enough to hop onto.
		_crate(Vector3(side * 11.0, 0.0, 5.5))
		_crate(Vector3(side * 11.0, 0.0, 6.65))
		_crate(Vector3(side * 11.0, 1.1, 6.1))
		_crate(Vector3(side * 13.0, 0.0, -6.0))
		_crate(Vector3(side * 17.0, 0.0, -13.0))
		_crate(Vector3(side * 18.15, 0.0, -13.0))
		_crate(Vector3(side * 9.5, 0.0, 18.0))
		_crate(Vector3(side * 20.0, 0.0, 14.0))
		# Squishy foam barriers in loud colours.
		_barrier(Vector3(side * 15.0, 0.0, 2.6), 90.0, 0)
		_barrier(Vector3(side * 8.0, 0.0, -9.5), 30.0 * side, 1)
		_barrier(Vector3(side * 8.5, 0.0, 9.8), -30.0 * side, 2)
		_barrier(Vector3(side * 14.0, 0.0, -19.5), 0.0, 3)
		_barrier(Vector3(side * 15.0, 0.0, 21.0), 0.0, 0)
		_barrier(Vector3(side * 21.0, 0.0, -8.6), 90.0, 2)
		_barrier(Vector3(side * 21.0, 0.0, 8.6), 90.0, 1)
		add_roam_point(Vector3(side * 13.0, 0.0, -10.0))
		add_roam_point(Vector3(side * 13.0, 0.0, 11.0))
		add_roam_point(Vector3(side * 6.5, 0.0, -20.0))


func _crate(at: Vector3) -> void:
	ArenaKit.crate(geometry, at, Vector3.ONE * 1.1)


func _barrier(at: Vector3, yaw_degrees: float, _color_index: int) -> void:
	ArenaKit.barrier(geometry, at, Vector3(2.6, 1.3, 0.6), Vector3(0.0, yaw_degrees, 0.0))


func _build_targets() -> void:
	add_target(Vector3(-19.0, 2.7, -23.7), 0.0)
	add_target(Vector3(19.0, 2.7, -23.7), 0.0)
	add_target(Vector3(-15.0, 2.7, 23.7), 180.0)
	add_target(Vector3(15.0, 2.7, 23.7), 180.0)
	add_target(Vector3(0.0, 7.4, 1.62), 0.0)
	add_target(Vector3(0.0, 7.4, -1.62), 180.0)


func _build_spawns() -> void:
	var centre := Vector3.ZERO
	team_bases = [Vector3(-28.0, FORT_HEIGHT, 0.0), Vector3(28.0, FORT_HEIGHT, 0.0)]
	flag_pedestals = [Vector3(-28.0, FORT_HEIGHT, 0.0), Vector3(28.0, FORT_HEIGHT, 0.0)]
	bomb_sites = {
		"A": Vector3(0.0, DECK_HEIGHT, 2.8),
		"B": Vector3(-28.0, FORT_HEIGHT, 0.0),
	}
	bomb_spawns = [Vector3(26.0, FORT_HEIGHT, 0.0)]
	for side: float in [-1.0, 1.0]:
		add_spawn(Vector3(side * 28.5, FORT_HEIGHT, -3.0), centre)
		add_spawn(Vector3(side * 28.5, FORT_HEIGHT, 3.0), centre)
		add_spawn(Vector3(side * 24.0, 0.0, -18.0), centre)
		add_spawn(Vector3(side * 24.0, 0.0, 18.0), centre)
	add_spawn(Vector3(-12.0, 0.0, -21.5), centre)
	add_spawn(Vector3(12.0, 0.0, 21.5), centre)


# --- Backyard life (mostly looks; the dog house and swing legs are solid) ---

func _build_props() -> void:
	_rng.seed = 4242
	# Dog house in the orange half; the door faces the middle of the yard.
	dog_house = DogHouse.new()
	dog_house.position = Vector3(29.5, 0.0, -15.5)
	dog_house.rotation_degrees.y = -90.0
	geometry.add_child(dog_house)
	_build_swing_set(Vector3(-29.5, 0.0, 15.0))
	_build_paddling_pool(Vector3(-28.5, 0.0, -15.5))
	_build_sprinkler(Vector3(-31.5, 0.0, -20.0))
	_build_gnome(Vector3(5.6, 0.0, -16.0), 160.0)
	_build_gnome(Vector3(-2.4, 0.0, -2.4), 45.0)
	_build_gnome(Vector3(22.8, 0.0, 7.4), -100.0)
	_build_flower_bed(Vector3(-24.5, 0.0, 23.3), 14.0)
	_build_flower_bed(Vector3(24.5, 0.0, 23.3), 14.0)
	_build_flower_bed(Vector3(-25.0, 0.0, -23.3), 12.0)


func _build_swing_set(at: Vector3) -> void:
	var frame := Color(0.95, 0.35, 0.35)
	var height := 2.6
	for z_side: float in [-1.0, 1.0]:
		for x_side: float in [-1.0, 1.0]:
			# Four splayed legs (solid, so you can't walk through them).
			var leg := ArenaKit.box(geometry, Vector3(0.12, height + 0.1, 0.12),
					at + Vector3(x_side * 0.55, height * 0.5, z_side * 2.0), frame)
			leg.rotation_degrees.z = -x_side * 12.0
	ArenaKit.deco_cylinder(decor, 0.08, 4.3, at + Vector3(0.0, height, 0.0), frame, Vector3(90.0, 0.0, 0.0))
	for z_offset: float in [-0.9, 0.9]:
		var pivot := Node3D.new()
		pivot.position = at + Vector3(0.0, height, z_offset)
		decor.add_child(pivot)
		for rope_z: float in [-0.25, 0.25]:
			ArenaKit.deco_cylinder(pivot, 0.015, 1.9, Vector3(0.0, -0.95, rope_z), Color(0.9, 0.9, 0.85))
		ArenaKit.deco_box(pivot, Vector3(0.36, 0.06, 0.6), Vector3(0.0, -1.9, 0.0), Color(1.0, 0.85, 0.2))
		_swings.append(pivot)


func _build_paddling_pool(at: Vector3) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 1.85
	ring.outer_radius = 2.25
	ArenaKit.deco(decor, ring, at + Vector3(0.0, 0.2, 0.0), Color(0.2, 0.55, 1.0)).scale = Vector3(1.0, 1.4, 1.0)
	var water := ArenaKit.deco_cylinder(decor, 1.95, 0.05, at + Vector3(0.0, 0.32, 0.0), Color(0.45, 0.8, 1.0, 0.75))
	var water_mat := ShaderMaterial.new()
	water_mat.shader = preload("res://assets/materials/stylized_water.gdshader")
	water_mat.set_shader_parameter(&"shallow_color", Color(0.35, 0.84, 1.0, 0.82))
	water_mat.set_shader_parameter(&"deep_color", Color(0.12, 0.52, 0.88, 0.92))
	water_mat.set_shader_parameter(&"puddle_radius", 1.95)
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_duck = Node3D.new()
	_duck.position = at + Vector3(0.6, 0.38, 0.3)
	decor.add_child(_duck)
	ArenaKit.deco_sphere(_duck, 0.18, Vector3.ZERO, Color(1.0, 0.85, 0.15), 0.8)
	ArenaKit.deco_sphere(_duck, 0.11, Vector3(0.0, 0.16, -0.12), Color(1.0, 0.85, 0.15))
	ArenaKit.deco_box(_duck, Vector3(0.08, 0.04, 0.1), Vector3(0.0, 0.15, -0.24), Color(1.0, 0.5, 0.1))


func _build_sprinkler(at: Vector3) -> void:
	ArenaKit.deco_cylinder(decor, 0.18, 0.12, at + Vector3(0.0, 0.06, 0.0), Color(0.2, 0.7, 0.35))
	_sprinkler_arm = Node3D.new()
	_sprinkler_arm.position = at + Vector3(0.0, 0.2, 0.0)
	decor.add_child(_sprinkler_arm)
	ArenaKit.deco_box(_sprinkler_arm, Vector3(0.06, 0.06, 0.5), Vector3(0.0, 0.0, -0.2), Color(0.85, 0.85, 0.9))
	var spray := CPUParticles3D.new()
	spray.amount = int(clampf(60.0 * GameSettings.visual_intensity, 10.0, 90.0))
	spray.lifetime = 1.1
	spray.local_coords = false
	spray.position = Vector3(0.0, 0.05, -0.45)
	spray.direction = Vector3(0.0, 1.0, -1.2)
	spray.spread = 6.0
	spray.gravity = Vector3(0.0, -9.8, 0.0)
	spray.initial_velocity_min = 5.0
	spray.initial_velocity_max = 6.0
	spray.scale_amount_min = 0.6
	var drop := SphereMesh.new()
	drop.radius = 0.04
	drop.height = 0.08
	drop.radial_segments = 6
	drop.rings = 3
	var drop_material := StandardMaterial3D.new()
	drop_material.albedo_color = Color(0.6, 0.85, 1.0, 0.8)
	drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop.material = drop_material
	spray.mesh = drop
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sprinkler_arm.add_child(spray)
	spray.emitting = true


func _build_gnome(at: Vector3, yaw_degrees: float) -> void:
	var gnome := Node3D.new()
	gnome.position = at
	gnome.rotation_degrees.y = yaw_degrees
	decor.add_child(gnome)
	ArenaKit.deco_cylinder(gnome, 0.2, 0.36, Vector3(0.0, 0.18, 0.0), Color(0.2, 0.4, 0.9), Vector3.ZERO, 0.14)
	ArenaKit.deco_sphere(gnome, 0.13, Vector3(0.0, 0.46, 0.0), Color(1.0, 0.82, 0.66))
	ArenaKit.deco_cylinder(gnome, 0.11, 0.2, Vector3(0.0, 0.36, -0.08), Color.WHITE, Vector3(-20.0, 0.0, 0.0), 0.0)
	ArenaKit.deco_cylinder(gnome, 0.15, 0.34, Vector3(0.0, 0.7, 0.0), Color(0.95, 0.2, 0.2), Vector3.ZERO, 0.0)
	ArenaKit.deco_sphere(gnome, 0.04, Vector3(0.0, 0.47, -0.13), Color(1.0, 0.6, 0.55))


func _build_flower_bed(centre: Vector3, length: float) -> void:
	var colors: Array[Color] = [Color(1.0, 0.35, 0.5), Color(1.0, 0.85, 0.2), Color(0.7, 0.45, 1.0), Color(1.0, 1.0, 1.0), Color(1.0, 0.55, 0.15)]
	ArenaKit.deco_box(decor, Vector3(length, 0.08, 0.9), centre + Vector3(0.0, 0.04, 0.0), Color(0.45, 0.3, 0.18))
	var count := int(length * 1.4)
	for i in count:
		var x := -length * 0.5 + (float(i) + 0.5) * length / float(count)
		var spot := centre + Vector3(x, 0.0, _rng.randf_range(-0.3, 0.3))
		var stem_height := _rng.randf_range(0.3, 0.55)
		ArenaKit.deco_cylinder(decor, 0.02, stem_height, spot + Vector3(0.0, stem_height * 0.5, 0.0), Color(0.2, 0.55, 0.2))
		ArenaKit.deco_sphere(decor, 0.09, spot + Vector3(0.0, stem_height, 0.0), colors[i % colors.size()], 0.7)


# --- Looks only ---------------------------------------------------------------

func _build_neighbourhood() -> void:
	_house(Vector3(-30.0, 0.0, -48.0), Vector3(16.0, 7.0, 12.0), Color(0.98, 0.90, 0.74), Color(0.82, 0.34, 0.24))
	_house(Vector3(8.0, 0.0, -52.0), Vector3(18.0, 8.0, 13.0), Color(0.84, 0.91, 0.98), Color(0.32, 0.42, 0.58))
	_house(Vector3(44.0, 0.0, -46.0), Vector3(14.0, 6.5, 12.0), Color(0.98, 0.84, 0.86), Color(0.56, 0.36, 0.28))
	_house(Vector3(-20.0, 0.0, 50.0), Vector3(17.0, 7.5, 13.0), Color(0.90, 0.96, 0.84), Color(0.76, 0.46, 0.22))
	_house(Vector3(30.0, 0.0, 52.0), Vector3(15.0, 7.0, 12.0), Color(0.98, 0.94, 0.78), Color(0.36, 0.50, 0.44))
	_house(Vector3(-56.0, 0.0, -14.0), Vector3(15.0, 7.2, 13.0), Color(0.95, 0.89, 0.78), Color(0.68, 0.36, 0.26))
	_house(Vector3(58.0, 0.0, 16.0), Vector3(16.0, 7.0, 12.0), Color(0.88, 0.93, 0.96), Color(0.36, 0.46, 0.60))

	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 30:
		var angle := rng.randf() * TAU
		var distance := rng.randf_range(50.0, 102.0)
		var spot := Vector3(cos(angle) * distance * 1.2, 0.0, sin(angle) * distance)
		if absf(spot.x) < HALF_X + 6.0 and absf(spot.z) < HALF_Z + 6.0:
			continue
		_tree(spot, rng.randf_range(0.85, 1.65))

	# Rolling sunlit Pixar valley treeline hills ringing the horizon (eliminates empty flat void!)
	var hill_near_m := ArenaKit.toon_mat(Color(0.30, 0.62, 0.28), 0.92, 0.08, 0.0, false, Color(0.18, 0.38, 0.32))
	var hill_far_m := ArenaKit.toon_mat(Color(0.36, 0.60, 0.42), 0.94, 0.06, 0.0, false, Color(0.24, 0.42, 0.52))
	for h_i in 18:
		var ang := TAU * float(h_i) / 18.0 + rng.randf_range(-0.12, 0.12)
		var dist := rng.randf_range(125.0, 165.0)
		var rad := rng.randf_range(38.0, 62.0)
		var h_pos := Vector3(cos(ang) * dist, -rad * 0.22, sin(ang) * dist)
		var hill := ArenaKit.deco_sphere(decor, rad, h_pos, Color(0.32, 0.62, 0.30), 0.42)
		hill.material_override = hill_near_m if (h_i % 2 == 0) else hill_far_m
		hill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Builds an organically sculpted multi-octave billowing foliage cluster mesh (no smooth balls!).
static func _make_organic_foliage_mesh(radius: float, squash: float, seed_val: float) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0 * squash
	sphere.radial_segments = 24
	sphere.rings = 14
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i in verts.size():
		var v := verts[i]
		var n := norms[i]
		var px := v.x / maxf(radius, 0.1) + seed_val * 1.7
		var py := v.y / maxf(radius * squash, 0.1) + seed_val * 2.3
		var pz := v.z / maxf(radius, 0.1) + seed_val * 3.1
		var b1 := sin(px * 3.2 + py * 2.1) * cos(pz * 3.4 - py * 1.9)
		var b2 := cos(px * 5.6 - pz * 5.0 + py * 4.2) * 0.42
		verts[i] = v + n * ((b1 + b2) * radius * 0.13)
	arrays[Mesh.ARRAY_VERTEX] = verts
	var st := SurfaceTool.new()
	st.create_from_arrays(arrays, Mesh.PRIMITIVE_TRIANGLES)
	st.generate_normals()
	return st.commit()


func _house(at: Vector3, size: Vector3, wall: Color, roof: Color) -> void:
	ArenaKit.house(decor, at, size, wall, roof)


func _tree(at: Vector3, tree_scale: float) -> void:
	ArenaKit.tree(decor, at, tree_scale)
