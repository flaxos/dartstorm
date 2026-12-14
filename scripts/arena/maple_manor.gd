class_name MapleManor
extends Arena
## MAPLE MANOR: an anonymized two-story suburban family home at toy-box scale.
## Everything is ~2.5x life size: chairs are steps, tables are crawl-under forts,
## beds are bouncy trampolines, cars in the drive-through double garage are huge
## cover, and the upper dollhouse floor is open to the sky so sunlight floods
## down through the central stairwell.
##
## Vertical circulation (accessible zero-jump for players & AI bots):
##   1. Grand Central Staircase: Foyer (Z=+10.0, Y=0.0) -> Upper Landing (Z=-3.5, Y=7.2)
##      at a smooth 28.1 deg ramp collider dressed with 18 honey-oak wooden treads.
##   2. Backyard Toy Race-Track Ramp: Lawn (Z=-40.0, Y=0.0) -> Alfresco Pergola Roof
##      (Z=-25.0, Y=7.2) at 25.6 deg -> Upper Bed 3 French Door & Meals Sunroom Roof.
##   3. Upper Bed 2 Terrace Door -> Double Garage Roof Deck (Y=7.2), reachable from
##      below via the west side-patio trampoline pad.
##
## Layout (top-down, north is -Z backyard, south is +Z street):
##   GROUND FLOOR (Y = 0.0..6.6):
##     [SW Garage (-30..-14, +2..+18)]   [Living / Dining (-14..-2.4)]  [Stairs (-2..+2)]  [Bed 5 / L'dry (+5.6..+14)]
##     [NW Alfresco Pergola (-14..+2)]   [Family (-14..+2, -16..-5.5)]  [Kitchen (+2..+14)] -> [Meals Bay (+2..+14, -26..-16)]
##   UPPER FLOOR (Y = 7.2..13.8):
##     [Garage Roof Terrace]  [Bed 2 / TV Room / Bed 3 (-14..-2.4)]  [Stairwell + Landing]  [Retreat / Master / Bath (+2.4..+14)]

const LAWN_SHADER := preload("res://assets/materials/lawn.gdshader")

## Two-story toy-box dimensions.
const FLOOR2_Y := 7.2
const SLAB_THICK := 0.6
const GROUND_WALL_H := 6.6
const UPPER_WALL_H := 6.6
const WALL_THICK := 0.6
const DOOR_WIDTH := 3.8
const DOOR_HEIGHT := 4.8

## Lot bounds (fenced yard + front suburban street).
const LOT_WEST := -38.0
const LOT_EAST := 30.0
const LOT_NORTH := -46.0
const LOT_SOUTH := 44.0
const FENCE_HEIGHT := 5.4
const FENCE_FRONT := 26.0

## Staircase & backyard ramp geometry (reused in tests & navigation checks).
const STAIR_LOW := Vector3(0.0, 0.0, 10.0)
const STAIR_HIGH := Vector3(0.0, FLOOR2_Y, -3.5)
const STAIR_WIDTH := 4.0
const PERGOLA_RAMP_LOW := Vector3(-8.0, 0.0, -40.0)
const PERGOLA_RAMP_HIGH := Vector3(-8.0, FLOOR2_Y, -25.0)
const PERGOLA_RAMP_WIDTH := 4.0

## Palette drawn from classic brick-veneer suburban architecture, brightened for toy-box readability.
const EXTERIOR_BRICK := Color(0.68, 0.36, 0.25)
const WALL_CREAM := Color(0.95, 0.90, 0.78)
const WALL_CAP := Color(0.64, 0.50, 0.40)
const TRIM_WHITE := Color(0.97, 0.97, 0.95)
const WINDOW_GLASS := Color(0.60, 0.84, 1.0)
const ROOF_SLATE := Color(0.36, 0.37, 0.41)
const PAVER_TERRA := Color(0.78, 0.44, 0.32)
const PAVER_BORDER := Color(0.84, 0.82, 0.78)
const FLOOR_TILE := Color(0.86, 0.78, 0.67)
const FLOOR_HONEY := Color(0.82, 0.56, 0.30)
const CARPET_CREAM := Color(0.89, 0.84, 0.75)
const CONCRETE := Color(0.70, 0.70, 0.72)
const ASPHALT := Color(0.26, 0.28, 0.32)
const BENCH_TAN := Color(0.74, 0.55, 0.38)
const BATH_TILE := Color(0.94, 0.93, 0.91)
const BATH_TAUPE := Color(0.75, 0.70, 0.65)
const PERGOLA_CREAM := Color(0.93, 0.89, 0.79)
const FURNITURE_OAK := Color(0.66, 0.46, 0.28)
const FURNITURE_LIGHT := Color(0.86, 0.70, 0.48)
const WALNUT_WOOD := Color(0.46, 0.28, 0.18)
const FAMILY_SOFA := Color(0.92, 0.88, 0.80)
const TV_SOFA_RED := Color(0.80, 0.22, 0.24)
const FENCE_WOOD := Color(0.74, 0.55, 0.37)
const LAWN := Color(0.36, 0.72, 0.28)

## Team bases (Blue at front driveway/porch, Orange in backyard).
const BLUE_BASE := Vector3(-22.0, 0.0, 24.0)
const ORANGE_BASE := Vector3(4.0, 0.0, -37.0)

var _rng := RandomNumberGenerator.new()


func _build() -> void:
	arena_name = "Maple Manor"
	_rng.seed = 6208
	_build_sky_and_sun(-66.0, 0.52)
	_build_lot_and_street()
	_build_ground_floor()
	_build_staircase()
	_build_garage()
	_build_pergola_and_meals_roof()
	_build_upper_floor()
	_build_ground_furniture()
	_build_upper_furniture()
	_build_yards()
	_build_features_and_lights()
	_build_spawns()
	_build_neighbourhood()


# --- Lot, lawn, fences and street ---------------------------------------------------

func _build_lot_and_street() -> void:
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

	var width := LOT_EAST - LOT_WEST
	var depth := LOT_SOUTH - LOT_NORTH
	var centre := Vector3((LOT_WEST + LOT_EAST) * 0.5, -0.5, (LOT_NORTH + LOT_SOUTH) * 0.5)
	var ground := ArenaKit.box(geometry, Vector3(width, 1.0, depth), centre, LAWN)
	(ground.get_node("Mesh") as MeshInstance3D).material_override = lawn_material

	var skirt := ArenaKit.deco_box(decor, Vector3(460.0, 0.2, 460.0), Vector3(0.0, -0.16, 0.0), Color(0.33, 0.66, 0.27))
	var skirt_mat := lawn_material.duplicate() as ShaderMaterial
	skirt_mat.set_shader_parameter(&"color_a", Color(0.34, 0.67, 0.27))
	skirt_mat.set_shader_parameter(&"color_b", Color(0.31, 0.62, 0.25))
	skirt.material_override = skirt_mat

	# Warm timber paling fences round the back and sides.
	var fence_z := (LOT_NORTH + FENCE_FRONT) * 0.5
	var fence_len := FENCE_FRONT - LOT_NORTH
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(width + WALL_THICK, FENCE_HEIGHT, 0.5),
			Vector3(centre.x, FENCE_HEIGHT * 0.5, LOT_NORTH), FENCE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.68, 0.46), 0.72, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.5, FENCE_HEIGHT, fence_len),
			Vector3(LOT_WEST, FENCE_HEIGHT * 0.5, fence_z), FENCE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.68, 0.46), 0.72, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.5, FENCE_HEIGHT, fence_len),
			Vector3(LOT_EAST, FENCE_HEIGHT * 0.5, fence_z), FENCE_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.88, 0.68, 0.46), 0.72, true, 0.70)
	var x := LOT_WEST
	while x <= LOT_EAST + 0.01:
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(0.5, FENCE_HEIGHT + 0.4, 0.8),
				Vector3(x, (FENCE_HEIGHT + 0.4) * 0.5, LOT_NORTH), FENCE_WOOD.darkened(0.16), Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.76, 0.58, 0.38), 0.72, true, 0.70)
		x += 4.0
	var z := LOT_NORTH
	while z <= FENCE_FRONT + 0.01:
		for side: float in [LOT_WEST, LOT_EAST]:
			ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(0.8, FENCE_HEIGHT + 0.4, 0.5),
					Vector3(side, (FENCE_HEIGHT + 0.4) * 0.5, z), FENCE_WOOD.darkened(0.16), Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
					"timber", Color(0.76, 0.58, 0.38), 0.72, true, 0.70)
		z += 4.0

	# Invisible perimeter sky walls (tall enough to cover bouncy beds on floor 2).
	var sky := 38.0
	ArenaKit.blocker(geometry, Vector3(width + 2.0, sky, 0.5), Vector3(centre.x, sky * 0.5, LOT_NORTH))
	ArenaKit.blocker(geometry, Vector3(width + 2.0, sky, 0.5), Vector3(centre.x, sky * 0.5, LOT_SOUTH))
	ArenaKit.blocker(geometry, Vector3(0.5, sky, depth), Vector3(LOT_WEST, sky * 0.5, centre.z))
	ArenaKit.blocker(geometry, Vector3(0.5, sky, depth), Vector3(LOT_EAST, sky * 0.5, centre.z))

	# Front suburban street: concrete footpath, kerb, asphalt road, parked car, anonymized maroon letterbox.
	var mid_x := (LOT_WEST + LOT_EAST) * 0.5
	ArenaKit.paint_uhd(_floor(Rect2(LOT_WEST, 31.0, width, 3.5), Color(0.83, 0.81, 0.77)),
			"concrete", Color(0.95, 0.93, 0.89), 0.45, true, 0.85)
	ArenaKit.paint_uhd(_floor(Rect2(LOT_WEST, 34.5, width, LOT_SOUTH - 34.5), ASPHALT, 0.05),
			"asphalt", Color(0.44, 0.46, 0.52), 0.50, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(width, 0.35, 0.5), Vector3(mid_x, 0.17, 34.6), Color(0.76, 0.76, 0.73)),
			"concrete", Color(0.89, 0.89, 0.86), 0.55, true, 0.85)
	var lx := LOT_WEST + 2.0
	while lx < LOT_EAST - 2.0:
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(3.0, 0.08, 0.35), Vector3(lx + 1.5, 0.09, 39.2), Color(0.96, 0.96, 0.92)),
				"plaster", Color(0.98, 0.98, 0.94), 1.2, true, 0.45)
		lx += 7.0
	_car(Vector3(10.0, 0.0, 39.6), Color(0.98, 0.76, 0.16), 90.0)
	# Maroon letterbox on the front lawn (anonymized: no street number).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.4, 2.8, 0.4), Vector3(-6.0, 1.4, 29.8), Color(0.42, 0.16, 0.22)),
			"anodized", Color(0.46, 0.18, 0.24), 0.9, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(1.5, 1.2, 1.8), Vector3(-6.0, 3.2, 29.8), Color(0.55, 0.15, 0.24)),
			"chassis", Color(0.62, 0.18, 0.28), 1.1, true, 0.42)


# --- Ground floor shell & finishes (Y = 0.0..6.6) -----------------------------------

func _build_ground_floor() -> void:
	# Floor finishes (visual decor over solid lot ground).
	# Warm honey-oak floorboards: Living, Dining, Bed 5.
	ArenaKit.paint_uhd(_floor(Rect2(-14.0, -5.5, 11.8, 19.5), FLOOR_HONEY, 0.03, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.94, 0.70, 0.42), 0.72, true, 0.52)
	ArenaKit.paint_uhd(_floor(Rect2(5.6, 4.5, 8.4, 9.5), FLOOR_HONEY, 0.03, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.94, 0.70, 0.42), 0.72, true, 0.52)
	# Warm beige-sandstone ceramic floor tiles: Foyer, East Hall, Family, Kitchen, Meals Sunroom, Laundry/WC.
	ArenaKit.paint_uhd(_floor(Rect2(-2.2, -5.5, 7.8, 19.5), FLOOR_TILE, 0.03),
			"tile", Color(0.94, 0.86, 0.76), 0.78, true, 0.62)
	ArenaKit.paint_uhd(_floor(Rect2(-14.0, -16.0, 28.0, 10.5), FLOOR_TILE, 0.03),
			"tile", Color(0.94, 0.86, 0.76), 0.78, true, 0.62)
	ArenaKit.paint_uhd(_floor(Rect2(5.6, -5.5, 8.4, 2.5), FLOOR_TILE, 0.03),
			"tile", Color(0.94, 0.86, 0.76), 0.78, true, 0.62)
	ArenaKit.paint_uhd(_floor(Rect2(2.0, -26.0, 12.0, 10.0), FLOOR_TILE, 0.03),
			"tile", Color(0.94, 0.86, 0.76), 0.78, true, 0.62)
	ArenaKit.paint_uhd(_floor(Rect2(5.6, -3.0, 8.4, 7.5), BATH_TILE, 0.035),
			"tile", Color(0.96, 0.95, 0.93), 0.85, true, 0.65)

	# Ground-floor exterior walls (brick outer face, warm cream plaster inner face).
	# North wall (Family -> Alfresco Pergola sliding glass doors).
	_wall_ext(Vector2(-14.0, -16.0), Vector2(2.0, -16.0), 0.0, GROUND_WALL_H, -1.0, [_door(-6.0, 6.4, 5.0)], false)
	# Meals Sunroom Bay protruding north-east.
	_wall_ext(Vector2(2.0, -26.0), Vector2(14.0, -26.0), 0.0, GROUND_WALL_H, -1.0, [_door(8.0, 4.6, 5.0)], false)
	_wall_ext(Vector2(2.0, -26.0), Vector2(2.0, -16.0), 0.0, GROUND_WALL_H, -1.0, [_door(-21.0, 4.4, 5.0)], false)
	_wall_ext(Vector2(14.0, -26.0), Vector2(14.0, -16.0), 0.0, GROUND_WALL_H, 1.0, [], false)
	# Main East exterior wall (Kitchen, Laundry side door, Bed 5).
	_wall_ext(Vector2(14.0, -16.0), Vector2(14.0, 14.0), 0.0, GROUND_WALL_H, 1.0, [_door(1.0, 3.6, 4.8)], false)
	# Main South front facade (front double entry door).
	_wall_ext(Vector2(-14.0, 14.0), Vector2(14.0, 14.0), 0.0, GROUND_WALL_H, 1.0, [_door(0.0, 4.6, 5.0)], false)
	# Main West exterior wall (Family side exit to west patio, Dining, Garage internal doorway).
	_wall_ext(Vector2(-14.0, -16.0), Vector2(-14.0, 14.0), 0.0, GROUND_WALL_H, -1.0,
			[_door(-10.5, 3.8, 4.8), _door(7.5, 3.8, 4.8)], false)

	# Ground-floor interior walls (warm cream plaster).
	_wall_int(Vector2(-14.0, -5.5), Vector2(-8.6, -5.5), 0.0, GROUND_WALL_H, [], false)  # Dining | Family nib.
	_wall_int(Vector2(5.6, -3.0), Vector2(5.6, 14.0), 0.0, GROUND_WALL_H,
			[_door(0.8, 3.8, 4.8), _door(9.2, 3.8, 4.8)], false)                        # Hall | Laundry, Bed 5.
	_wall_int(Vector2(5.6, 4.5), Vector2(14.0, 4.5), 0.0, GROUND_WALL_H, [], false)     # Bed 5 | Laundry.
	_wall_int(Vector2(5.6, -3.0), Vector2(14.0, -3.0), 0.0, GROUND_WALL_H, [], false)   # Laundry | Kitchen.
	# Walk-in Pantry (P'TY) corner divider on Kitchen SE side.
	_wall_int(Vector2(10.6, -6.2), Vector2(10.6, -3.0), 0.0, GROUND_WALL_H, [], false)
	_wall_int(Vector2(10.6, -6.2), Vector2(14.0, -6.2), 0.0, GROUND_WALL_H, [_door(12.3, 2.2, 4.6)], false)

	# Ground-floor colonial-grid white windows (looks only).
	for spot: Vector3 in [Vector3(-8.5, 3.5, 14.0), Vector3(9.8, 3.5, 14.0),
			Vector3(4.1, 3.4, -26.0), Vector3(11.9, 3.4, -26.0)]:
		_window(spot, 3.2, 3.4, true)
	for spot: Vector3 in [Vector3(-14.0, 3.5, -1.2), Vector3(14.0, 3.5, -9.5),
			Vector3(14.0, 3.5, 9.2), Vector3(14.0, 3.4, -21.0)]:
		_window(spot, 4.4, 3.4, false)

	# Front covered brick portico framing the entry door.
	for px: float in [-3.4, 3.4]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.75, 5.8, 0.75), Vector3(px, 2.9, 17.6), EXTERIOR_BRICK),
				"brick", Color(0.84, 0.50, 0.36), 0.62, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.2, 0.65, 4.4), Vector3(0.0, 6.1, 16.0), PERGOLA_CREAM),
			"plaster", Color(0.96, 0.93, 0.86), 0.60, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.prism(geometry, Vector3(8.6, 1.4, 4.8), Vector3(0.0, 7.1, 16.0), ROOF_SLATE),
			"shingles", Color(0.58, 0.60, 0.66), 0.72, true, 0.78)

	# Subtle ground-floor orientation labels.
	for label: Array in [
		["FOYER", Vector3(0.0, 0.0, 12.2)],
		["STAIRS ^", Vector3(0.0, 0.0, 10.6)],
		["LIVING", Vector3(-8.2, 0.0, 9.5)],
		["DINING", Vector3(-8.2, 0.0, -0.5)],
		["FAMILY", Vector3(-6.0, 0.0, -11.5)],
		["KITCHEN", Vector3(8.0, 0.0, -10.5)],
		["MEALS", Vector3(8.0, 0.0, -21.0)],
		["BED 5", Vector3(9.8, 0.0, 9.2)],
		["GARAGE", Vector3(-22.0, 0.0, 10.0)],
		["PATIO", Vector3(-6.0, 0.0, -21.0)],
	]:
		ArenaKit.sign_text(decor, label[0], label[1] + Vector3(0.0, 0.09, 0.0), Vector3(-90.0, 0.0, 0.0),
				Color(1.0, 1.0, 1.0, 0.52), 115, 0.011)


# --- Accessible Grand Central Staircase (Y = 0.0 -> 7.2) ----------------------------

func _build_staircase() -> void:
	# Smooth invisible ramp collider on Layers.WORLD (28.07 deg slope):
	# zero step-lip snagging for players and seamless NavMesh climbing for AI bots.
	_ramp_collider(STAIR_LOW, STAIR_HIGH, STAIR_WIDTH, 0.5)

	# 18 crisp decorative honey-oak treads with cream risers flush along the walking plane.
	var steps := 18
	var rise := FLOOR2_Y / float(steps)
	var run_total := STAIR_LOW.z - STAIR_HIGH.z
	var tread_depth := run_total / float(steps)
	for i in steps:
		var y_top := (float(i) + 1.0) * rise
		var z_front := STAIR_LOW.z - float(i + 1) * tread_depth
		var z_mid := z_front + tread_depth * 0.5
		# Solid-looking riser skirt under each step (zero collision; ramp carries actors).
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(STAIR_WIDTH - 0.16, rise + 0.06, tread_depth + 0.04),
				Vector3(0.0, y_top - rise * 0.5 - 0.04, z_mid), WALL_CREAM),
				"plaster", Color(0.97, 0.94, 0.87), 0.70, true, 0.55)
		# Honey-oak wooden tread cap with slight nosing lip.
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(STAIR_WIDTH - 0.08, 0.11, tread_depth + 0.10),
				Vector3(0.0, y_top - 0.055, z_mid), FLOOR_HONEY, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.95, 0.72, 0.44), 0.85, true, 0.48)

	# Closed cream plaster under-stair linen cupboard (LIN) cleanly tucked below the 28.1 deg ramp.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(STAIR_WIDTH + 0.1, 4.1, 4.5),
			Vector3(0.0, 2.05, -1.25), WALL_CREAM),
			"plaster", Color(0.96, 0.92, 0.83), 0.55, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(STAIR_WIDTH + 0.1, 2.0, 4.0),
			Vector3(0.0, 1.0, 3.0), WALL_CREAM),
			"plaster", Color(0.96, 0.92, 0.83), 0.55, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(STAIR_WIDTH + 0.1, 0.55, 3.0),
			Vector3(0.0, 0.275, 6.5), WALL_CREAM),
			"plaster", Color(0.96, 0.92, 0.83), 0.55, true, 0.55)
	# Decorative cupboard door trim facing north into Family/Hall.
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(2.4, 3.8, 0.14), Vector3(0.0, 1.95, -3.55), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.96), 0.85, true, 0.45)

	# Sloping cream plaster balustrades + honey-oak handrails neatly bounded between bottom & top newel posts.
	for side: float in [-1.0, 1.0]:
		var sx := side * (STAIR_WIDTH * 0.5 + 0.15)
		var rail_lo := Vector3(sx, 1.32, STAIR_LOW.z - 0.15)
		var rail_hi := Vector3(sx, FLOOR2_Y + 1.32, STAIR_HIGH.z + 0.52)
		ArenaKit.paint_uhd(ArenaKit.ramp(geometry, rail_lo, rail_hi, 0.24, WALL_CREAM, 0.85),
				"plaster", Color(0.97, 0.93, 0.85), 0.65, true, 0.52)
		ArenaKit.paint_uhd(ArenaKit.ramp(geometry,
				rail_lo + Vector3(0.0, 0.12, 0.0), rail_hi + Vector3(0.0, 0.12, 0.0),
				0.32, FURNITURE_OAK, 0.14, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.84, 0.58, 0.34), 0.90, true, 0.45)
		# Chunky newel posts at bottom and top.
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.42, 1.80, 0.42),
				Vector3(sx, 0.90, STAIR_LOW.z - 0.15), FURNITURE_OAK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.82, 0.56, 0.32), 0.90, true, 0.48)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.42, 1.80, 0.42),
				Vector3(sx, FLOOR2_Y + 0.90, STAIR_HIGH.z + 0.15), FURNITURE_OAK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.82, 0.56, 0.32), 0.90, true, 0.48)


# --- Drive-through Double Garage & Climbable Roof Terrace ---------------------------

func _build_garage() -> void:
	ArenaKit.paint_uhd(_floor(Rect2(-30.0, 2.0, 16.0, 16.0), CONCRETE),
			"concrete", Color(0.86, 0.86, 0.88), 0.55, true, 0.82)
	# Brick outer walls with cream interior: South double roller door, West wall, North drive-through roller door.
	_wall_ext(Vector2(-30.0, 18.0), Vector2(-14.3, 18.0), 0.0, GROUND_WALL_H, 1.0, [_door(-22.0, 12.0, 5.0)], false)
	_wall_ext(Vector2(-30.0, 2.0), Vector2(-30.0, 18.0), 0.0, GROUND_WALL_H, -1.0, [], false)
	_wall_ext(Vector2(-30.0, 2.0), Vector2(-14.3, 2.0), 0.0, GROUND_WALL_H, -1.0, [_door(-22.0, 7.2, 4.8)], false)

	# Decorative raised-panel cream roller door lintel trim on front & rear garage doors.
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(12.2, 1.15, 0.25), Vector3(-22.0, 5.65, 18.25), TRIM_WHITE),
			"plaster", Color(0.98, 0.97, 0.94), 0.75, true, 0.48)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(7.4, 1.05, 0.25), Vector3(-22.0, 5.45, 1.75), TRIM_WHITE),
			"plaster", Color(0.98, 0.97, 0.94), 0.75, true, 0.48)

	# Solid climbable Garage Roof Terrace flush at FLOOR2_Y = 7.2 (slate-tiled rooftop deck!).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(16.6, SLAB_THICK, 16.6),
			Vector3(-22.0, FLOOR2_Y - SLAB_THICK * 0.5, 10.0), ROOF_SLATE),
			"shingles", Color(0.60, 0.62, 0.68), 0.72, true, 0.78)
	# Crisp cream parapet trim around front & west edge (leaving north edge open for west-patio jump pad!).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(16.6, 0.8, 0.35),
			Vector3(-22.0, FLOOR2_Y + 0.4, 18.12), PERGOLA_CREAM),
			"plaster", Color(0.95, 0.92, 0.85), 0.65, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.35, 0.8, 16.6),
			Vector3(-30.12, FLOOR2_Y + 0.4, 10.0), PERGOLA_CREAM),
			"plaster", Color(0.95, 0.92, 0.85), 0.65, true, 0.55)
	# Signature front decorative brick gable pediment + circular cream gable vent above the garage roof lip!
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(16.2, 0.28, 0.45),
			Vector3(-22.0, FLOOR2_Y + 0.85, 18.12), TRIM_WHITE),
			"plaster", Color(0.98, 0.97, 0.94), 0.75, true, 0.50)
	ArenaKit.paint_uhd(ArenaKit.prism(geometry, Vector3(16.2, 2.3, 0.45),
			Vector3(-22.0, FLOOR2_Y + 2.1, 18.12), EXTERIOR_BRICK),
			"brick", Color(0.86, 0.52, 0.38), 0.62, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.deco_cylinder(decor, 0.85, 0.54, Vector3(-22.0, FLOOR2_Y + 1.85, 18.12),
			TRIM_WHITE, Vector3(90.0, 0.0, 0.0)),
			"plaster", Color(0.98, 0.97, 0.94), 0.80, true, 0.50)

	# Toys & skylight cover on Garage Roof Terrace.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.2, 1.5, 1.3), Vector3(-22.5, FLOOR2_Y + 0.75, 13.8),
			Color(0.24, 0.62, 0.94), Vector3(0.0, -14.0, 0.0), ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(0.28, 0.68, 0.98), 0.85, true, 0.42)
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 1.15, 2.2, Vector3(-26.5, FLOOR2_Y + 1.1, 6.0),
			Color(1.0, 0.55, 0.16), ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(1.0, 0.60, 0.20), 0.90, true, 0.45)

	# Two giant toy cars inside the double garage + workbench along east-north corner.
	_car(Vector3(-25.8, 0.0, 10.2), Color(0.88, 0.22, 0.24), 0.0)
	_car(Vector3(-18.6, 0.0, 10.6), Color(0.14, 0.68, 0.72), 0.0)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.4, 2.6, 1.6), Vector3(-16.5, 1.3, 3.1),
			FURNITURE_OAK, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.84, 0.62, 0.40), 0.80, true, 0.62)
	ArenaKit.sign_text(decor, "MAPLE MANOR", Vector3(-22.0, 5.75, 18.42), Vector3.ZERO,
			Color(1.0, 0.78, 0.28), 130, 0.012)


# --- Alfresco Pergola Roof, Meals Sunroom Roof & Backyard Toy Race-Track Ramp -------

func _build_pergola_and_meals_roof() -> void:
	# Walkable Alfresco Pergola Roof Deck (X = -14..+2, Z = -25..-16, top flush at FLOOR2_Y = 7.2).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(16.0, SLAB_THICK, 9.0),
			Vector3(-6.0, FLOOR2_Y - SLAB_THICK * 0.5, -20.5), PERGOLA_CREAM),
			"plaster", Color(0.95, 0.91, 0.82), 0.60, true, 0.55)
	# Walkable Meals Sunroom Roof Deck (X = +2..+14, Z = -26..-16, top flush at FLOOR2_Y = 7.2).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(12.2, SLAB_THICK, 10.2),
			Vector3(8.0, FLOOR2_Y - SLAB_THICK * 0.5, -21.0), ROOF_SLATE),
			"shingles", Color(0.60, 0.62, 0.68), 0.72, true, 0.78)

	# Slender cream pergola support posts down to the terracotta patio (clear of the ramp at X=-8!).
	for post: Vector3 in [Vector3(-13.6, 0.0, -24.6), Vector3(-4.0, 0.0, -24.6),
			Vector3(1.5, 0.0, -24.6), Vector3(-13.6, 0.0, -16.6)]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.55, GROUND_WALL_H, 0.55),
				post + Vector3(0.0, GROUND_WALL_H * 0.5, 0.0), PERGOLA_CREAM),
				"plaster", Color(0.97, 0.94, 0.87), 0.75, true, 0.52)

	# Low roof rims framing the rear roof terrace (leaving ramp entrance at X = -10..-6 open!).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.0, 0.7, 0.3), Vector3(-12.0, FLOOR2_Y + 0.35, -24.85), PERGOLA_CREAM),
			"plaster", Color(0.96, 0.93, 0.85), 0.65, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(8.0, 0.7, 0.3), Vector3(-2.0, FLOOR2_Y + 0.35, -24.85), PERGOLA_CREAM),
			"plaster", Color(0.96, 0.93, 0.85), 0.65, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(12.2, 0.7, 0.3), Vector3(8.0, FLOOR2_Y + 0.35, -25.95), PERGOLA_CREAM),
			"plaster", Color(0.96, 0.93, 0.85), 0.65, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.3, 0.7, 10.2), Vector3(13.95, FLOOR2_Y + 0.35, -21.0), PERGOLA_CREAM),
			"plaster", Color(0.96, 0.93, 0.85), 0.65, true, 0.55)

	# Rooftop toys for rear high-ground cover.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.4, 1.5, 1.2), Vector3(7.5, FLOOR2_Y + 0.75, -21.5),
			Color(0.96, 0.42, 0.56), Vector3(0.0, 18.0, 0.0), ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(0.98, 0.48, 0.62), 0.85, true, 0.42)
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 1.5, 0.6, Vector3(-1.5, FLOOR2_Y + 0.3, -21.0),
			Color(0.26, 0.78, 0.46), ArenaKit.SurfaceType.PLASTIC),
			"vinyl", Color(0.32, 0.84, 0.52), 1.0, true, 0.48)

	# Bright Toy Race-Track Ramp rising smoothly from Backyard Lawn (Z=-40) onto Pergola Roof (Z=-25, Y=7.2).
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, PERGOLA_RAMP_LOW, PERGOLA_RAMP_HIGH, PERGOLA_RAMP_WIDTH,
			Color(1.0, 0.48, 0.12), 0.35, ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(1.0, 0.54, 0.16), 0.75, true, 0.42)
	for side: float in [-1.0, 1.0]:
		ArenaKit.paint_uhd(ArenaKit.ramp(geometry,
				PERGOLA_RAMP_LOW + Vector3(side * 2.1, 0.35, 0.0),
				PERGOLA_RAMP_HIGH + Vector3(side * 2.1, 0.35, 0.0),
				0.28, Color(1.0, 0.84, 0.18), 0.70, ArenaKit.SurfaceType.PLASTIC),
				"slide", Color(1.0, 0.90, 0.24), 0.90, true, 0.42)


# --- Upper floor slab, rooms, stairwell rails & dollhouse walls (Y = 7.2..13.8) -----

func _build_upper_floor() -> void:
	# Solid Upper Floor Structural Slab (Y = 6.6..7.2) with clean stairwell cutout X in [-2.0, +2.0], Z in [-3.5, +10.2].
	var slab_y := FLOOR2_Y - SLAB_THICK * 0.5
	# West Slab: X = -14.0..-2.0, Z = -16.0..+14.0
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(12.0, SLAB_THICK, 30.0),
			Vector3(-8.0, slab_y, -1.0), WALL_CREAM),
			"plaster", Color(0.96, 0.93, 0.86), 0.55, true, 0.58)
	# East Slab: X = +2.0..+14.0, Z = -16.0..+14.0
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(12.0, SLAB_THICK, 30.0),
			Vector3(8.0, slab_y, -1.0), WALL_CREAM),
			"plaster", Color(0.96, 0.93, 0.86), 0.55, true, 0.58)
	# North Stair Landing Slab: X = -2.0..+2.0, Z = -16.0..-3.5 (flush with top of staircase!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.0, SLAB_THICK, 12.5),
			Vector3(0.0, slab_y, -9.75), WALL_CREAM),
			"plaster", Color(0.96, 0.93, 0.86), 0.55, true, 0.58)
	# South Front Bridge / Balcony Slab: X = -2.0..+2.0, Z = +10.2..+14.0
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.0, SLAB_THICK, 3.8),
			Vector3(0.0, slab_y, 12.1), WALL_CREAM),
			"plaster", Color(0.96, 0.93, 0.86), 0.55, true, 0.58)

	# Upper Floor Finish Surfaces (visual decor flush on top of Y = 7.2).
	# Honey-blonde laminate floorboards: Bed 3, TV Room, Bed 2.
	ArenaKit.paint_uhd(_floor(Rect2(-14.0, -16.0, 12.0, 30.0), FLOOR_HONEY.lightened(0.06), FLOOR2_Y + 0.03, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.96, 0.76, 0.50), 0.72, true, 0.50)
	# Warm plush cream carpet: Upper Landing, Bed 4, Retreat, Front Bridge, Master Suite.
	ArenaKit.paint_uhd(_floor(Rect2(-2.0, -16.0, 7.5, 12.5), CARPET_CREAM, FLOOR2_Y + 0.03),
			"carpet", Color(0.94, 0.89, 0.80), 2.0, true, 0.84)
	ArenaKit.paint_uhd(_floor(Rect2(-2.0, 10.2, 4.0, 3.8), CARPET_CREAM, FLOOR2_Y + 0.03),
			"carpet", Color(0.94, 0.89, 0.80), 2.0, true, 0.84)
	ArenaKit.paint_uhd(_floor(Rect2(2.0, -6.5, 12.0, 20.5), CARPET_CREAM, FLOOR2_Y + 0.03),
			"carpet", Color(0.94, 0.89, 0.80), 2.0, true, 0.84)
	# Crisp white/taupe bathroom tiles: Main Bath & Ensuite.
	ArenaKit.paint_uhd(_floor(Rect2(5.5, -16.0, 8.5, 9.5), BATH_TAUPE, FLOOR2_Y + 0.035),
			"tile", Color(0.84, 0.79, 0.74), 0.85, true, 0.65)
	ArenaKit.paint_uhd(_floor(Rect2(6.5, -6.5, 7.5, 9.0), BATH_TILE, FLOOR2_Y + 0.035),
			"tile", Color(0.96, 0.95, 0.93), 0.85, true, 0.62)

	# Upper Floor Exterior Walls (Y = 7.2..13.8, brick outer veneer + cream plaster inner + timber dollhouse cap!).
	# North wall: Bed 3 Terrace Door out to Pergola Roof (X = -8.2) + Bed 4 Terrace Door onto Meals Roof (X = +3.2).
	_wall_ext(Vector2(-14.0, -16.0), Vector2(14.0, -16.0), FLOOR2_Y, UPPER_WALL_H, -1.0,
			[_door(-8.2, 4.2, 4.8), _door(3.2, 3.6, 4.8)], true)
	# West wall: Bed 2 Terrace Door out to Garage Roof (Z = +9.0).
	_wall_ext(Vector2(-14.0, -16.0), Vector2(-14.0, 14.0), FLOOR2_Y, UPPER_WALL_H, -1.0,
			[_door(9.0, 4.0, 4.8)], true)
	# South front facade wall (signature arched window at center X = 0!).
	_wall_ext(Vector2(-14.0, 14.0), Vector2(14.0, 14.0), FLOOR2_Y, UPPER_WALL_H, 1.0, [], true)
	# East exterior wall.
	_wall_ext(Vector2(14.0, -16.0), Vector2(14.0, 14.0), FLOOR2_Y, UPPER_WALL_H, 1.0, [], true)

	# Upper Floor Interior Room Walls (open-topped dollhouse style with timber top caps).
	_wall_int(Vector2(-14.0, -6.5), Vector2(-4.0, -6.5), FLOOR2_Y, UPPER_WALL_H, [_door(-7.6, 3.8, 4.8)], true)   # Bed 3 | TV Room.
	_wall_int(Vector2(-14.0, 4.0), Vector2(-2.2, 4.0), FLOOR2_Y, UPPER_WALL_H, [_door(-7.2, 3.8, 4.8)], true)     # TV Room | Bed 2.
	_wall_int(Vector2(-4.0, -16.0), Vector2(-4.0, -6.5), FLOOR2_Y, UPPER_WALL_H, [], true)                         # Bed 3 | Bed 4.
	_wall_int(Vector2(-4.0, -6.5), Vector2(5.5, -6.5), FLOOR2_Y, UPPER_WALL_H, [_door(0.2, 4.0, 4.8)], true)       # Bed 4 | Landing.
	_wall_int(Vector2(5.5, -16.0), Vector2(5.5, -6.5), FLOOR2_Y, UPPER_WALL_H, [], true)                           # Bed 4 | Main Bath.
	_wall_int(Vector2(5.5, -6.5), Vector2(14.0, -6.5), FLOOR2_Y, UPPER_WALL_H, [_door(8.6, 3.8, 4.8)], true)       # Main Bath | East Hall.
	_wall_int(Vector2(6.5, -3.0), Vector2(14.0, -3.0), FLOOR2_Y, UPPER_WALL_H, [], true)                           # East Hall | Ensuite north wall.
	_wall_int(Vector2(6.5, -3.0), Vector2(6.5, 2.5), FLOOR2_Y, UPPER_WALL_H, [_door(-0.3, 3.6, 4.8)], true)        # East Hall | Ensuite/WIR.
	_wall_int(Vector2(6.5, 2.5), Vector2(14.0, 2.5), FLOOR2_Y, UPPER_WALL_H, [_door(9.8, 3.8, 4.8)], true)         # Ensuite | Master Suite.

	# Upper Stairwell Balustrades (1.6 m tall safe half-walls with honey-oak caps: great peek/shoot sightlines!).
	for side: float in [-1.0, 1.0]:
		var sx := side * 2.15
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.28, 1.6, 13.7),
				Vector3(sx, FLOOR2_Y + 0.8, 3.35), WALL_CREAM),
				"plaster", Color(0.97, 0.94, 0.86), 0.65, true, 0.52)
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(0.36, 0.16, 13.8),
				Vector3(sx, FLOOR2_Y + 1.66, 3.35), FURNITURE_OAK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.84, 0.58, 0.34), 0.85, true, 0.46)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.58, 1.6, 0.28),
			Vector3(0.0, FLOOR2_Y + 0.8, 10.2), WALL_CREAM),
			"plaster", Color(0.97, 0.94, 0.86), 0.65, true, 0.52)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(4.66, 0.16, 0.36),
			Vector3(0.0, FLOOR2_Y + 1.66, 10.2), FURNITURE_OAK, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.84, 0.58, 0.34), 0.85, true, 0.46)

	# Upper colonial-grid windows + signature tall arched front landing window at (0, FLOOR2_Y + 3.6, 14.0).
	_window(Vector3(0.0, FLOOR2_Y + 3.4, 14.0), 3.4, 4.4, true)
	ArenaKit.paint_uhd(ArenaKit.deco_cylinder(decor, 1.75, WALL_THICK + 0.16,
			Vector3(0.0, FLOOR2_Y + 5.5, 14.0), WINDOW_GLASS, Vector3(90.0, 0.0, 0.0)),
			"slide", Color(0.68, 0.88, 1.0), 1.0, true, 0.18)
	for spot: Vector3 in [Vector3(-8.5, FLOOR2_Y + 3.4, 14.0), Vector3(9.5, FLOOR2_Y + 3.4, 14.0),
			Vector3(-1.0, FLOOR2_Y + 3.4, -16.0), Vector3(9.5, FLOOR2_Y + 3.4, -16.0)]:
		_window(spot, 3.6, 3.2, true)
	for spot: Vector3 in [Vector3(-14.0, FLOOR2_Y + 3.4, -1.2), Vector3(-14.0, FLOOR2_Y + 3.4, -11.2),
			Vector3(14.0, FLOOR2_Y + 3.4, -11.2), Vector3(14.0, FLOOR2_Y + 3.4, -1.2), Vector3(14.0, FLOOR2_Y + 3.4, 8.5)]:
		_window(spot, 4.0, 3.2, false)

	# Upper-floor orientation labels.
	for label: Array in [
		["LANDING", Vector3(0.0, FLOOR2_Y, -5.0)],
		["TV ROOM", Vector3(-8.2, FLOOR2_Y, -1.2)],
		["BED 2", Vector3(-8.2, FLOOR2_Y, 9.0)],
		["BED 3", Vector3(-9.0, FLOOR2_Y, -11.2)],
		["BED 4", Vector3(0.8, FLOOR2_Y, -11.2)],
		["BATH", Vector3(9.8, FLOOR2_Y, -11.2)],
		["RETREAT", Vector3(4.2, FLOOR2_Y, 8.8)],
		["MASTER", Vector3(10.0, FLOOR2_Y, 8.8)],
		["ROOF DECK", Vector3(-21.2, FLOOR2_Y, 9.2)],
	]:
		ArenaKit.sign_text(decor, label[0], label[1] + Vector3(0.0, 0.09, 0.0), Vector3(-90.0, 0.0, 0.0),
				Color(1.0, 1.0, 1.0, 0.52), 115, 0.011)


# --- Ground floor furniture & interactive toys --------------------------------------

func _build_ground_furniture() -> void:
	# Kitchen: glossy white cabinetry + speckled caramel-tan peninsula benchtop + oven + stainless fridge.
	# East wall counter run.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.0, 2.5, 8.4), Vector3(12.6, 1.25, -10.5), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.96), 0.70, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(2.15, 0.22, 8.55), Vector3(12.6, 2.56, -10.5), BENCH_TAN),
			"concrete", Color(0.84, 0.64, 0.44), 0.88, true, 0.45)
	# Wall oven & stainless rangehood detail.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.1, 4.8, 2.2), Vector3(12.6, 2.4, -14.8), Color(0.82, 0.85, 0.89)),
			"anodized", Color(0.92, 0.94, 0.98), 0.75, true, 0.42)
	# Iconic open Peninsula Counter Fort facing Family & Meals (leaves 2.2 m walk-through on east side!).
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(5.8, 2.5, 2.0), Vector3(6.5, 1.25, -14.5), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.96), 0.70, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(6.0, 0.24, 2.2), Vector3(6.5, 2.58, -14.5), BENCH_TAN),
			"concrete", Color(0.84, 0.64, 0.44), 0.88, true, 0.45)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.0, 2.5, 4.4), Vector3(4.2, 1.25, -11.5), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.96), 0.70, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(2.2, 0.24, 4.6), Vector3(4.2, 2.58, -11.5), BENCH_TAN),
			"concrete", Color(0.84, 0.64, 0.44), 0.88, true, 0.45)

	# Meals Sunroom Bay: honey timber dining table + climbable chair steps.
	_table(Vector3(8.2, 0.0, -21.0), Vector2(5.4, 4.2), 2.15, FURNITURE_OAK)
	_chair(Vector3(8.2, 0.0, -23.8), 0.0)
	_chair(Vector3(8.2, 0.0, -18.2), 180.0)

	# Family Room: cozy cream sofa along west wall, low coffee table, sleek white TV console.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.6, 1.25, 7.0), Vector3(-11.4, 0.625, -11.0), FAMILY_SOFA),
			"fabric", Color(0.96, 0.92, 0.84), 1.65, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.75, 2.4, 7.0), Vector3(-13.0, 1.2, -11.0), FAMILY_SOFA.darkened(0.08)),
			"fabric", Color(0.88, 0.84, 0.76), 1.65, true, 0.72)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.2, 1.0, 3.8), Vector3(-7.6, 0.5, -11.0), FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.74, 0.52), 0.85, true, 0.58)
	_rug(Vector3(-8.4, 0.0, -11.0), Vector2(8.0, 7.6), Color(0.76, 0.72, 0.66))

	# Dining Room: long timber table with chairs at ends (sides stay wide open for bot navigation!).
	_table(Vector3(-8.0, 0.0, -0.5), Vector2(7.0, 3.0), 2.15, FURNITURE_OAK)
	_chair(Vector3(-12.2, 0.0, -0.5), 90.0)
	_chair(Vector3(-3.8, 0.0, -0.5), -90.0)

	# Living Room (front-left): toy-box red lounge couch + coffee table + rug.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.5, 1.25, 5.8), Vector3(-11.5, 0.625, 9.8), TV_SOFA_RED),
			"fabric", Color(0.86, 0.26, 0.28), 1.65, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.7, 2.4, 5.8), Vector3(-13.0, 1.2, 9.8), TV_SOFA_RED.darkened(0.15)),
			"fabric", Color(0.74, 0.20, 0.22), 1.65, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.2, 1.05, 3.2), Vector3(-7.8, 0.525, 10.2), FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.74, 0.52), 0.85, true, 0.58)
	_rug(Vector3(-8.4, 0.0, 9.8), Vector2(7.6, 6.4), Color(0.42, 0.68, 0.90))

	# Bed 5 (front-right): bouncy guest bed trampoline + study desk.
	_bed(Vector3(10.8, 0.0, 10.4), Vector2(4.4, 5.4), Color(0.32, 0.68, 0.88), 11.5)
	_table(Vector3(12.2, 0.0, 6.2), Vector2(2.2, 2.6), 2.0, FURNITURE_LIGHT)

	# Laundry & Powder Room (mid-right): washer/dryer bench along north wall (clear of E/W doors) + ricochet mirror.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.8, 2.4, 1.8), Vector3(9.6, 1.2, -1.7), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.97), 0.80, true, 0.42)
	add_mirror(Vector3(9.8, 3.6, 4.05), 180.0, Vector2(2.8, 2.6))


# --- Upper floor furniture & bouncy beds (Y = 7.2) ----------------------------------

func _build_upper_furniture() -> void:
	# TV Room (mid-left): twin bright toy-box red sofas + timber coffee table + flatscreen TV on stair balustrade wall.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.4, 1.2, 6.0), Vector3(-11.8, FLOOR2_Y + 0.6, -1.2), TV_SOFA_RED),
			"fabric", Color(0.86, 0.26, 0.28), 1.65, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.7, 2.3, 6.0), Vector3(-13.1, FLOOR2_Y + 1.15, -1.2), TV_SOFA_RED.darkened(0.15)),
			"fabric", Color(0.74, 0.20, 0.22), 1.65, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.0, 1.0, 3.8), Vector3(-9.0, FLOOR2_Y + 0.5, -1.2), FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.74, 0.52), 0.85, true, 0.58)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.3, 1.6, 4.4), Vector3(-3.3, FLOOR2_Y + 0.8, -1.2), WALNUT_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.60, 0.40, 0.26), 0.85, true, 0.58)
	ArenaKit.deco_box(decor, Vector3(0.22, 2.6, 4.0), Vector3(-2.9, FLOOR2_Y + 3.0, -1.2), Color(0.08, 0.08, 0.12), Vector3.ZERO, 0.12)
	_rug(Vector3(-8.2, FLOOR2_Y, -1.2), Vector2(7.6, 7.2), Color(0.95, 0.78, 0.42))

	# Bed 2 (front-left): sky-blue bouncy toy bed tucked SE clear of the Garage Roof doorway (X=-14, Z=7..11) + corner wardrobe.
	_bed(Vector3(-6.8, FLOOR2_Y, 10.8), Vector2(4.2, 4.4), Color(0.35, 0.58, 0.96), 12.5)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.5, 5.2, 3.8), Vector3(-3.2, FLOOR2_Y + 2.6, 6.4), FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.74, 0.52), 0.85, true, 0.58)

	# Bed 3 (rear-left): teal bouncy toy bed + built-in robe along east divider (straight walk line to Pergola Roof!).
	_bed(Vector3(-11.4, FLOOR2_Y, -10.8), Vector2(3.8, 5.2), Color(0.22, 0.76, 0.72), 12.5)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.4, 5.2, 5.0), Vector3(-5.1, FLOOR2_Y + 2.6, -11.2), FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.74, 0.52), 0.85, true, 0.58)

	# Bed 4 (rear-middle): sunny lime-green bouncy bed clear of Meals Roof doorway.
	_bed(Vector3(-1.3, FLOOR2_Y, -12.2), Vector2(4.2, 5.0), Color(0.46, 0.82, 0.36), 12.5)

	# Main Bathroom (rear-right): soaking tub, corner shower screen, vanity & ricochet mirror.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(5.6, 1.5, 2.3), Vector3(10.6, FLOOR2_Y + 0.75, -14.4), BATH_TILE),
			"tile", Color(0.98, 0.98, 1.0), 1.0, true, 0.32)
	ArenaKit.deco_box(decor, Vector3(5.0, 0.1, 1.7), Vector3(10.6, FLOOR2_Y + 1.52, -14.4), Color(0.44, 0.76, 1.0))
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.0, 2.4, 3.6), Vector3(12.6, FLOOR2_Y + 1.2, -9.8), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.97), 0.80, true, 0.38)
	add_mirror(Vector3(13.45, FLOOR2_Y + 3.8, -9.8), -90.0, Vector2(3.4, 2.8))

	# Master Suite (front-right): walnut slatted king bouncy bed (matching ref photo!), twin nightstands & warm rug.
	_bed(Vector3(10.4, FLOOR2_Y, 10.2), Vector2(5.4, 5.8), Color(0.92, 0.54, 0.64), 13.0, WALNUT_WOOD)
	for nx: float in [6.8, 13.0]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.4, 1.6, 1.4), Vector3(nx, FLOOR2_Y + 0.8, 12.6), WALNUT_WOOD, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
				"timber", Color(0.56, 0.36, 0.24), 0.90, true, 0.55)
	_rug(Vector3(9.6, FLOOR2_Y, 9.2), Vector2(7.6, 7.6), Color(0.86, 0.76, 0.64))

	# Ensuite (east-middle): charcoal vanity benchtop + ricochet mirror.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.8, 2.4, 4.2), Vector3(12.6, FLOOR2_Y + 1.2, -0.8), TRIM_WHITE),
			"plaster", Color(0.98, 0.98, 0.97), 0.80, true, 0.40)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(1.9, 0.2, 4.3), Vector3(12.6, FLOOR2_Y + 2.45, -0.8), Color(0.24, 0.26, 0.29)),
			"concrete", Color(0.30, 0.32, 0.36), 0.90, true, 0.48)
	add_mirror(Vector3(13.45, FLOOR2_Y + 3.8, -0.8), -90.0, Vector2(3.8, 2.6))


# --- Yards, terracotta brick paving, hedges, pergola dining & corner shed -----------

func _build_yards() -> void:
	# Terracotta herringbone brick driveway (front-left) with pale concrete soldier borders.
	ArenaKit.paint_uhd(_floor(Rect2(-29.2, 18.0, 14.4, 13.0), PAVER_TERRA, 0.04),
			"brick", Color(0.92, 0.56, 0.42), 0.68, true, 0.78)
	for bx: float in [-29.6, -14.8]:
		ArenaKit.paint_uhd(_floor(Rect2(bx, 18.0, 0.6, 13.0), PAVER_BORDER, 0.045),
				"concrete", Color(0.92, 0.90, 0.86), 0.80, true, 0.82)

	# Front entry porch & path linking driveway across to the front door.
	ArenaKit.paint_uhd(_floor(Rect2(-14.8, 14.0, 21.0, 4.6), PAVER_TERRA, 0.04),
			"brick", Color(0.92, 0.56, 0.42), 0.68, true, 0.78)

	# Wrap-around terracotta courtyard paving: West patio outside Garage, Alfresco Patio, East side path.
	ArenaKit.paint_uhd(_floor(Rect2(-30.0, -25.0, 16.0, 27.0), PAVER_TERRA, 0.04),
			"brick", Color(0.90, 0.54, 0.40), 0.68, true, 0.78)
	ArenaKit.paint_uhd(_floor(Rect2(-14.0, -25.5, 16.0, 9.5), PAVER_TERRA, 0.04),
			"brick", Color(0.92, 0.56, 0.42), 0.68, true, 0.78)
	ArenaKit.paint_uhd(_floor(Rect2(14.0, -25.5, 6.0, 40.0), PAVER_TERRA, 0.04),
			"brick", Color(0.90, 0.54, 0.40), 0.68, true, 0.78)

	# Alfresco outdoor BBQ, dark patio dining table & terracotta pots under the Pergola.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.4, 2.6, 1.9), Vector3(-11.8, 1.3, -22.2), Color(0.24, 0.26, 0.30)),
			"anodized", Color(0.36, 0.38, 0.42), 0.80, true, 0.52)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(3.5, 0.45, 2.0), Vector3(-11.8, 2.8, -22.2), Color(0.14, 0.14, 0.17)),
			"anodized", Color(0.22, 0.22, 0.26), 0.80, true, 0.42)
	_table(Vector3(-4.2, 0.0, -20.8), Vector2(5.6, 3.2), 2.1, Color(0.34, 0.36, 0.40))
	for pot: Vector3 in [Vector3(-12.6, 0.0, -17.6), Vector3(0.4, 0.0, -23.6), Vector3(15.6, 0.0, -23.8)]:
		ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.85, 1.7, pot + Vector3(0.0, 0.85, 0.0), Color(0.82, 0.46, 0.32)),
				"terracotta", Color(0.95, 0.58, 0.42), 0.85, true, 0.70)
		ArenaKit.paint_uhd(ArenaKit.deco_sphere(decor, 1.25, pot + Vector3(0.0, 2.5, 0.0), Color(0.24, 0.64, 0.28)),
				"foliage", Color(0.76, 0.90, 0.70), 1.45, true, 0.60, 1.0)

	# Signature neatly trimmed dark-green front box hedges (from ref facade photo!) + two ornamental front trees.
	for hedge: Array in [
		[Vector3(-9.2, 1.3, 19.8), Vector3(9.4, 2.6, 2.0)],
		[Vector3(9.8, 1.3, 19.8), Vector3(9.6, 2.6, 2.0)],
	]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, hedge[1] as Vector3, hedge[0] as Vector3, Color(0.18, 0.46, 0.20)),
				"foliage", Color(0.58, 0.78, 0.54), 1.35, true, 0.68, 1.0)
	_yard_tree(Vector3(12.0, 0.0, 27.5), 1.25)
	_yard_tree(Vector3(24.0, 0.0, 26.0), 1.15)
	_yard_tree(Vector3(23.5, 0.0, -37.0), 1.45)

	# West patio trampoline pad -> launches smoothly onto the Garage Roof Terrace (Y = 7.2)!
	_trampoline(Vector3(-24.0, 0.0, -3.5), 1.8, 18.0, Color(1.0, 0.58, 0.16))

	# Wheelie bins on the East side path.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.0, 3.1, 2.2), Vector3(26.5, 1.55, 6.0), Color(0.20, 0.46, 0.26)),
			"slide", Color(0.24, 0.52, 0.30), 0.80, true, 0.45)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.0, 3.1, 2.2), Vector3(26.5, 1.55, 9.2), Color(0.86, 0.22, 0.24)),
			"slide", Color(0.92, 0.26, 0.26), 0.80, true, 0.45)

	# NW Corner Backyard Garden Shed (matching site plan top-left!) with pitched charcoal roof & front door trim.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(9.0, 5.8, 7.2), Vector3(-29.5, 2.9, -39.5), Color(0.80, 0.82, 0.75)),
			"plaster", Color(0.88, 0.90, 0.84), 0.55, true, 0.62)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(2.8, 4.2, 0.16), Vector3(-29.5, 2.1, -35.85), Color(0.48, 0.50, 0.54)),
			"anodized", Color(0.56, 0.58, 0.62), 0.85, true, 0.52)
	ArenaKit.paint_uhd(ArenaKit.prism(geometry, Vector3(9.8, 2.2, 7.8), Vector3(-29.5, 6.9, -39.5), ROOF_SLATE),
			"shingles", Color(0.58, 0.60, 0.66), 0.72, true, 0.78)

	# Backyard toy sandpit + yellow dump truck + garden mulch bed.
	ArenaKit.paint_uhd(_floor(Rect2(10.0, -42.0, 8.5, 6.5), Color(0.95, 0.85, 0.55), 0.06),
			"sand", Color(0.98, 0.88, 0.60), 0.70, true, 0.75)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.2, 2.3, 2.4), Vector3(14.2, 1.15, -39.0),
			Color(1.0, 0.76, 0.12), Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", Color(1.0, 0.80, 0.16), 0.90, true, 0.40)
	ArenaKit.paint_uhd(_floor(Rect2(22.0, -14.0, 6.0, 14.0), Color(0.45, 0.32, 0.22), 0.06),
			"mulch", Color(0.86, 0.66, 0.50), 0.80, true, 0.85)
	for f in 6:
		var col := [Color(1.0, 0.42, 0.62), Color(1.0, 0.84, 0.20), Color(0.62, 0.46, 1.0)][f % 3] as Color
		ArenaKit.deco_sphere(decor, 0.48, Vector3(23.5 + (f % 2) * 2.8, 0.55, -12.0 + f * 2.0), col)
	for bush: Vector3 in [Vector3(-19.0, 0.0, -42.0), Vector3(-1.0, 0.0, -43.5), Vector3(25.5, 0.0, -24.0), Vector3(-34.5, 0.0, -14.0)]:
		_bush(bush, 1.45)


# --- Buckets, wind, targets, power-ups & cozy ground-floor lighting -----------------

func _build_features_and_lights() -> void:
	# Ammo buckets (ground & upper floor).
	add_bucket(Vector3(-16.5, 0.0, 6.0), Color(0.95, 0.45, 0.20))         # Garage.
	add_bucket(Vector3(10.8, 0.0, -19.2), Color(0.95, 0.75, 0.20))        # Meals Sunroom.
	add_bucket(Vector3(-23.0, 0.0, -39.5), Color(0.55, 0.85, 0.30))       # Backyard by Shed.
	add_bucket(Vector3(6.0, 0.0, 24.5), Color(0.95, 0.40, 0.70))          # Front yard.
	add_bucket(Vector3(11.8, FLOOR2_Y, -4.6), Color(0.30, 0.75, 0.95))    # Upper East Hall (clear of landing!).
	add_bucket(Vector3(-12.2, FLOOR2_Y, 2.8), Color(0.95, 0.55, 0.20))    # Upper TV Room corner (clear of Bed 2 door!).

	# Giant pedestal fan wind zone sweeping across Family Room toward the Alfresco Patio.
	add_wind_zone(Vector3(-6.0, 2.8, -11.0), Vector3(10.0, 5.2, 6.4), Vector3(0.0, 0.0, -1.0), 22.0, false)

	# Practice wobble targets (ground & upstairs).
	add_target(Vector3(-16.5, 4.4, 3.85), 0.0)                            # Garage workbench.
	add_target(Vector3(-4.0, 3.6, -45.1), 0.0)                            # Backyard fence.
	add_target(Vector3(-3.0, FLOOR2_Y + 4.0, -6.05), 0.0)                 # Upper TV Room.
	add_target(Vector3(10.0, FLOOR2_Y + 4.0, 3.05), 0.0)                  # Upper Master Suite.

	# Power-up blaster on the Upper Central Landing (prime high-ground objective!).
	add_power_up_spot(Vector3(0.0, FLOOR2_Y, -5.0))

	# Tactical pickups & environmental toys.
	add_shield_pickup(Vector3(-22.0, FLOOR2_Y, 10.0))                     # Garage Roof Terrace.
	add_shield_pickup(Vector3(-4.0, FLOOR2_Y, -21.0))                     # Alfresco Pergola Roof.
	add_grenade_pickup(Vector3(-8.0, 0.0, 3.6))                           # Dining / Living transition.
	add_grenade_pickup(Vector3(4.2, FLOOR2_Y, 8.8))                       # Upper Master Retreat.
	add_elemental_pickup(Vector3(7.6, 0.0, -9.8), DartData.Element.FIRE)
	add_elemental_pickup(Vector3(-24.0, 0.0, -32.0), DartData.Element.WATER)
	add_elemental_pickup(Vector3(-18.5, FLOOR2_Y, 6.5), DartData.Element.LIGHTNING)
	add_water_puddle(Vector3(-24.0, 0.0, -30.0), 2.4)
	add_water_puddle(Vector3(9.5, 0.0, -31.5), 2.3)

	# Warm interior ceiling light pools so the covered ground floor glows cleanly like a sunlit home.
	for light_pos: Vector3 in [
		Vector3(0.0, 5.8, 11.2),     # Foyer / Stair foot
		Vector3(-8.2, 5.8, 9.2),     # Living
		Vector3(-8.2, 5.8, -0.5),    # Dining
		Vector3(-6.0, 5.8, -11.0),   # Family
		Vector3(8.0, 5.8, -10.5),    # Kitchen
		Vector3(8.0, 5.8, -21.0),    # Meals Sunroom
		Vector3(9.8, 5.8, 9.2),      # Bed 5
		Vector3(-22.0, 5.8, 10.0),   # Double Garage
		Vector3(-6.0, 5.8, -20.5),   # Alfresco Pergola
	]:
		var room_light := OmniLight3D.new()
		room_light.position = light_pos
		room_light.light_color = Color(1.0, 0.94, 0.84)
		room_light.light_energy = 1.45
		room_light.omni_range = 19.0
		decor.add_child(room_light)


# --- Spawns, objectives & bot roam points (both floors + rooftops + yards) ----------

func _build_spawns() -> void:
	team_bases = [BLUE_BASE, ORANGE_BASE]
	flag_pedestals = [BLUE_BASE, ORANGE_BASE]
	bomb_sites = {
		"A": Vector3(-6.0, 0.0, -21.0),       # Backyard Alfresco Patio
		"B": Vector3(-7.5, FLOOR2_Y, -1.2),   # Upper Floor TV Room
	}
	bomb_spawns = [Vector3(-2.0, 0.0, 29.0)]

	var centre := Vector3(0.0, 0.0, -2.0)
	# Front / Blue half (9 spawns, ground + upstairs front rooms).
	add_spawn(Vector3(-22.0, 0.0, 24.0), centre)
	add_spawn(Vector3(0.0, 0.0, 24.0), centre)
	add_spawn(Vector3(16.0, 0.0, 23.0), centre)
	add_spawn(Vector3(-22.0, 0.0, 38.0), centre)
	add_spawn(Vector3(-22.0, 0.0, 4.0), centre)
	add_spawn(Vector3(-6.0, 0.0, 6.2), centre)
	add_spawn(Vector3(7.6, 0.0, 8.2), centre)
	add_spawn(Vector3(-10.8, FLOOR2_Y, 7.6), Vector3(0.0, FLOOR2_Y, 0.0))
	add_spawn(Vector3(4.2, FLOOR2_Y, 9.2), Vector3(0.0, FLOOR2_Y, 0.0))

	# Back / Orange half (9 spawns, ground + upstairs rear rooms).
	add_spawn(Vector3(4.0, 0.0, -37.0), centre)
	add_spawn(Vector3(-18.0, 0.0, -37.0), centre)
	add_spawn(Vector3(22.0, 0.0, -30.0), centre)
	add_spawn(Vector3(-32.5, 0.0, -8.5), centre)
	add_spawn(Vector3(-0.2, 0.0, -20.5), centre)
	add_spawn(Vector3(7.5, 0.0, -10.5), centre)
	add_spawn(Vector3(-5.8, FLOOR2_Y, -1.2), Vector3(0.0, FLOOR2_Y, -4.0))
	add_spawn(Vector3(-8.2, FLOOR2_Y, -11.2), Vector3(0.0, FLOOR2_Y, -4.0))
	add_spawn(Vector3(2.8, FLOOR2_Y, -11.2), Vector3(0.0, FLOOR2_Y, -4.0))

	# Explicit roam points covering EVERY room downstairs, upstairs, both rooftops, and yards.
	for spot: Vector3 in [
		# Ground floor rooms & yard flanks
		Vector3(0.0, 0.0, 12.2),               # Foyer (foot of stairs)
		Vector3(4.0, 0.0, 4.0),                # Ground East Hall
		Vector3(-8.0, 0.0, -11.0),             # Family Room
		Vector3(-8.0, 0.0, 3.0),               # Dining / Living
		Vector3(8.5, 0.0, -19.5),              # Meals Sunroom
		Vector3(8.5, 0.0, 1.0),                # Laundry
		Vector3(-22.0, 0.0, -8.0),             # West Patio
		Vector3(17.0, 0.0, -6.0),              # East Side Path
		Vector3(2.0, 0.0, 38.0),               # Suburban Street
		# Upper floor rooms & connected rooftops (all reachable zero-jump via stairs & pergola ramp!)
		Vector3(0.0, FLOOR2_Y, -5.0),          # Upper Central Landing (top of stairs)
		Vector3(-6.0, FLOOR2_Y, -1.2),         # Upper TV Room (open floor)
		Vector3(-10.8, FLOOR2_Y, 7.6),         # Upper Bed 2 (open walk to Garage Roof)
		Vector3(-8.2, FLOOR2_Y, -11.2),        # Upper Bed 3
		Vector3(2.5, FLOOR2_Y, -11.2),         # Upper Bed 4
		Vector3(8.5, FLOOR2_Y, -11.0),         # Upper Main Bathroom
		Vector3(8.8, FLOOR2_Y, -0.5),          # Upper Ensuite / WIR
		Vector3(4.2, FLOOR2_Y, 8.8),           # Upper Retreat
		Vector3(8.0, FLOOR2_Y, 5.2),           # Upper Master Suite
		Vector3(0.0, FLOOR2_Y, 12.0),          # Upper Front Arched Window Bridge
		Vector3(-8.0, FLOOR2_Y, -20.5),        # Alfresco Pergola Roof
		Vector3(8.0, FLOOR2_Y, -21.0),         # Meals Sunroom Roof
		Vector3(-21.0, FLOOR2_Y, 9.5),         # Double Garage Roof Terrace
	]:
		add_roam_point(spot)


# --- Neighbourhood skyline ----------------------------------------------------------

func _build_neighbourhood() -> void:
	var houses := [
		[Vector3(-30.0, 0.0, 62.0), Vector3(18.0, 8.5, 13.0), Color(0.84, 0.62, 0.50), Color(0.36, 0.37, 0.41)],
		[Vector3(2.0, 0.0, 64.0), Vector3(17.0, 9.0, 12.0), Color(0.95, 0.90, 0.78), Color(0.45, 0.32, 0.28)],
		[Vector3(32.0, 0.0, 62.0), Vector3(16.0, 7.5, 12.0), Color(0.86, 0.92, 0.96), Color(0.34, 0.42, 0.56)],
		[Vector3(-22.0, 0.0, -66.0), Vector3(18.0, 8.5, 13.0), Color(0.92, 0.84, 0.72), Color(0.44, 0.38, 0.36)],
		[Vector3(18.0, 0.0, -68.0), Vector3(17.0, 8.0, 12.0), Color(0.88, 0.95, 0.86), Color(0.35, 0.46, 0.44)],
		[Vector3(-58.0, 0.0, -6.0), Vector3(13.0, 8.5, 18.0), Color(0.92, 0.78, 0.66), Color(0.42, 0.34, 0.32)],
		[Vector3(52.0, 0.0, -4.0), Vector3(13.0, 8.0, 17.0), Color(0.86, 0.92, 0.94), Color(0.32, 0.38, 0.48)],
	]
	for house: Array in houses:
		ArenaKit.house(decor, house[0], house[1], house[2], house[3])
	for i in 22:
		var angle := _rng.randf() * TAU
		var distance := _rng.randf_range(64.0, 108.0)
		var spot := Vector3(cos(angle) * distance, 0.0, sin(angle) * distance)
		if spot.x > LOT_WEST - 6.0 and spot.x < LOT_EAST + 6.0 and spot.z > LOT_NORTH - 6.0 and spot.z < LOT_SOUTH + 6.0:
			continue
		var overlaps := false
		for h: Array in houses:
			if spot.distance_to(h[0] as Vector3) < 15.0:
				overlaps = true
				break
		if not overlaps:
			ArenaKit.tree(decor, spot, _rng.randf_range(0.95, 1.5))


# --- Reusable builders (walls with brick outer veneer, smooth ramp collider, toys) --

func _door(centre: float, width: float = DOOR_WIDTH, height: float = DOOR_HEIGHT) -> Vector3:
	return Vector3(centre, width, height)


## Exterior wall: warm cream plaster collider inside + terracotta brick veneer skin on `ext_dir` (+1 or -1).
func _wall_ext(a: Vector2, b: Vector2, base_y: float, wall_h: float, ext_dir: float,
		openings: Array[Vector3] = [], add_cap: bool = true) -> void:
	_build_wall_segments(a, b, base_y, wall_h, openings, true, ext_dir, add_cap)


## Interior wall: warm cream plaster on both faces.
func _wall_int(a: Vector2, b: Vector2, base_y: float, wall_h: float,
		openings: Array[Vector3] = [], add_cap: bool = true) -> void:
	_build_wall_segments(a, b, base_y, wall_h, openings, false, 0.0, add_cap)


func _build_wall_segments(a: Vector2, b: Vector2, base_y: float, wall_h: float,
		openings: Array[Vector3], is_exterior: bool, ext_dir: float, add_cap: bool) -> void:
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var line := a.y if along_x else a.x
	var start := (minf(a.x, b.x) if along_x else minf(a.y, b.y)) - WALL_THICK * 0.5
	var end := (maxf(a.x, b.x) if along_x else maxf(a.y, b.y)) + WALL_THICK * 0.5
	var gaps := openings.duplicate()
	gaps.sort_custom(func(p: Vector3, q: Vector3) -> bool: return p.x < q.x)
	var cursor := start
	for gap: Vector3 in gaps:
		var left := gap.x - gap.y * 0.5
		_wall_piece(along_x, line, cursor, left, base_y, 0.0, wall_h, is_exterior, ext_dir, add_cap)
		if gap.z > 0.0 and gap.z < wall_h - 0.05:
			_wall_piece(along_x, line, left, left + gap.y, base_y, gap.z, wall_h, is_exterior, ext_dir, add_cap)
		cursor = left + gap.y
	_wall_piece(along_x, line, cursor, end, base_y, 0.0, wall_h, is_exterior, ext_dir, add_cap)


func _wall_piece(along_x: bool, line: float, from: float, to: float, base_y: float,
		bottom_rel: float, wall_h: float, is_exterior: bool, ext_dir: float, add_cap: bool) -> void:
	var length := to - from
	if length < 0.05:
		return
	var mid := (from + to) * 0.5
	var height := wall_h - bottom_rel
	var y_mid := base_y + bottom_rel + height * 0.5
	var dims := Vector3(length, height, WALL_THICK) if along_x else Vector3(WALL_THICK, height, length)
	var centre := Vector3(mid, y_mid, line) if along_x else Vector3(line, y_mid, mid)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, dims, centre, WALL_CREAM),
			"plaster", Color(0.99, 0.95, 0.88), 0.52, true, 0.52)
	if is_exterior:
		var skin_t := 0.08
		var offset := ext_dir * (WALL_THICK * 0.5 + skin_t * 0.5 - 0.01)
		var skin_dims := Vector3(length, height, skin_t) if along_x else Vector3(skin_t, height, length)
		var skin_pos := Vector3(mid, y_mid, line + offset) if along_x else Vector3(line + offset, y_mid, mid)
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, skin_dims, skin_pos, EXTERIOR_BRICK),
				"brick", Color(0.86, 0.52, 0.38), 0.62, true, 0.72)
	if add_cap:
		var cap_y := base_y + wall_h + (0.10 if along_x else 0.115)
		ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(dims.x + 0.06, 0.20, dims.z + 0.06),
				Vector3(centre.x, cap_y, centre.z), WALL_CAP),
				"timber", Color(0.84, 0.64, 0.42), 0.80, true, 0.55)


## Invisible sloped collider under `geometry` for silky-smooth stairs & bot NavMesh baking.
func _ramp_collider(low: Vector3, high: Vector3, width: float, thickness: float) -> StaticBody3D:
	var along := (high - low).normalized()
	var side := Vector3.UP.cross(along).normalized()
	var up := along.cross(side).normalized()
	var length := low.distance_to(high)
	var body := StaticBody3D.new()
	body.collision_layer = Layers.WORLD
	body.collision_mask = 0
	body.transform = Transform3D(Basis(side, up, along), (low + high) * 0.5 - up * thickness * 0.5)
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, thickness, length)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	geometry.add_child(body)
	return body


func _window(at: Vector3, width: float, height: float, along_x: bool) -> void:
	var thick := WALL_THICK + 0.22
	var dims := Vector3(width, height, thick) if along_x else Vector3(thick, height, width)
	ArenaKit.deco_box(decor, dims, at, WINDOW_GLASS, Vector3.ZERO, 0.14)
	# Crisp colonial white horizontal & vertical window mullions.
	var hbar := Vector3(width + 0.12, 0.16, thick + 0.05) if along_x else Vector3(thick + 0.05, 0.16, width + 0.12)
	ArenaKit.deco_box(decor, hbar, at, TRIM_WHITE)
	var vbar := Vector3(0.16, height + 0.12, thick + 0.05) if along_x else Vector3(thick + 0.05, height + 0.12, 0.16)
	ArenaKit.deco_box(decor, vbar, at, TRIM_WHITE)


func _floor(rect: Rect2, color: Color, lift: float = 0.03, surface: int = ArenaKit.SurfaceType.DEFAULT) -> MeshInstance3D:
	return ArenaKit.deco_box(decor, Vector3(rect.size.x, 0.06, rect.size.y),
			Vector3(rect.position.x + rect.size.x * 0.5, lift, rect.position.y + rect.size.y * 0.5), color,
			Vector3.ZERO, 0.0, surface)


func _car(at: Vector3, color: Color, yaw: float) -> void:
	var car := Node3D.new()
	car.position = at
	car.rotation_degrees.y = yaw
	geometry.add_child(car)
	ArenaKit.paint_uhd(ArenaKit.box(car, Vector3(5.0, 2.1, 10.6), Vector3(0.0, 1.25, 0.0), color, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", color.lightened(0.08), 0.85, true, 0.22)
	ArenaKit.paint_uhd(ArenaKit.box(car, Vector3(4.4, 1.7, 5.8), Vector3(0.0, 3.15, 0.5), color.lightened(0.1), Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", color.lightened(0.18), 0.85, true, 0.22)
	for side: float in [-1.0, 1.0]:
		ArenaKit.deco_box(car, Vector3(0.1, 1.15, 4.9), Vector3(side * 2.22, 3.25, 0.5), WINDOW_GLASS)
		for end: float in [-1.0, 1.0]:
			ArenaKit.paint_uhd(ArenaKit.deco_cylinder(car, 0.90, 0.85, Vector3(side * 2.3, 0.90, end * 3.4),
					Color(0.12, 0.12, 0.14), Vector3(0.0, 0.0, 90.0)),
					"rubber", Color(0.19, 0.19, 0.22), 1.4, true, 0.85)
	ArenaKit.deco_box(car, Vector3(4.0, 0.95, 0.1), Vector3(0.0, 3.35, -2.42), WINDOW_GLASS)


func _table(at: Vector3, top: Vector2, height: float, color: Color) -> void:
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(top.x, 0.3, top.y), at + Vector3(0.0, height - 0.15, 0.0),
			color, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", color.lightened(0.16), 0.85, true, 0.58)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var leg := at + Vector3(sx * (top.x * 0.5 - 0.42), (height - 0.3) * 0.5, sz * (top.y * 0.5 - 0.42))
			ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.42, height - 0.3, 0.42), leg,
					color.darkened(0.15), Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
					"timber", color, 0.85, true, 0.58)


func _chair(at: Vector3, yaw: float) -> void:
	var chair := Node3D.new()
	chair.position = at
	chair.rotation_degrees.y = yaw
	geometry.add_child(chair)
	ArenaKit.paint_uhd(ArenaKit.box(chair, Vector3(1.5, 1.15, 1.5), Vector3(0.0, 0.575, 0.0),
			FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.72, 0.50), 0.90, true, 0.58)
	ArenaKit.paint_uhd(ArenaKit.box(chair, Vector3(1.5, 1.8, 0.28), Vector3(0.0, 2.05, -0.61),
			FURNITURE_LIGHT, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.92, 0.72, 0.50), 0.90, true, 0.58)


func _bed(at: Vector3, top: Vector2, color: Color, launch: float, frame_color: Color = FURNITURE_LIGHT) -> void:
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(top.x, 1.1, top.y), at + Vector3(0.0, 0.55, 0.0), Color(0.95, 0.95, 0.97)),
			"fabric", Color(0.98, 0.98, 1.0), 1.4, true, 0.65)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(top.x + 0.05, 0.2, top.y * 0.7), at + Vector3(0.0, 1.05, top.y * 0.15), color),
			"fabric", color.lightened(0.12), 1.7, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(top.x * 0.7, 0.38, 0.85), at + Vector3(0.0, 1.28, -top.y * 0.5 + 0.65), Color.WHITE),
			"fabric", Color.WHITE, 1.9, true, 0.70)
	# Toy headboard accent.
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(top.x + 0.16, 2.1, 0.3),
			at + Vector3(0.0, 1.05, -top.y * 0.5 - 0.15), frame_color, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", frame_color.lightened(0.12), 0.85, true, 0.56)
	_trampoline(at + Vector3(0.0, 1.1, top.y * 0.12), minf(top.x, top.y) * 0.30, launch, color.lightened(0.2))


func _trampoline(at: Vector3, radius: float, launch: float, color: Color) -> void:
	var pad := JUMP_PAD_SCENE.instantiate() as JumpPad
	pad.position = at
	pad.pad_radius = radius
	pad.launch_speed = launch
	pad.pad_color = color
	add_child(pad)


func _rug(at: Vector3, extent: Vector2, color: Color) -> void:
	ArenaKit.paint_uhd(ArenaKit.deco_box(decor, Vector3(extent.x, 0.05, extent.y), at + Vector3(0.0, 0.07, 0.0), color),
			"fabric", color.lightened(0.12), 1.65, true, 0.75)


func _yard_tree(at: Vector3, tree_scale: float) -> void:
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.7 * tree_scale, 6.0 * tree_scale,
			at + Vector3(0.0, 3.0 * tree_scale, 0.0), ArenaKit.TRUNK, ArenaKit.SurfaceType.WOOD),
			"bark", Color.WHITE, 0.62, true, 0.80)
	ArenaKit.paint_uhd(ArenaKit.deco_sphere(decor, 3.7 * tree_scale, at + Vector3(0.0, 7.6 * tree_scale, 0.0), ArenaKit.LEAF),
			"foliage", Color(0.76, 0.88, 0.70), 1.35, true, 0.65, 1.0)
	ArenaKit.paint_uhd(ArenaKit.deco_sphere(decor, 2.5 * tree_scale, at + Vector3(1.5, 9.0, -0.8) * tree_scale, ArenaKit.LEAF_LIGHT),
			"foliage", Color(0.84, 0.94, 0.76), 1.45, true, 0.60, 1.0)


func _bush(at: Vector3, radius: float) -> void:
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, radius * 0.8, radius * 1.4,
			at + Vector3(0.0, radius * 0.7, 0.0), Color(0.20, 0.54, 0.24)),
			"foliage", Color(0.66, 0.84, 0.64), 1.45, true, 0.65, 1.0)
	ArenaKit.paint_uhd(ArenaKit.deco_sphere(decor, radius, at + Vector3(0.0, radius * 1.3, 0.0), Color(0.26, 0.62, 0.28)),
			"foliage", Color(0.76, 0.90, 0.70), 1.45, true, 0.65, 1.0)
