class_name Playground
extends Arena
## PLAYGROUND: colorful neighborhood schoolyard battleground.
## Features a multi-tier jungle gym fort, yellow plastic spiral slide, monkey bars,
## swinging tire sets, stacked giant tractor tires, crawl tubes, spring rockers,
## and a soft rubber mulch ground.

const LAWN_SHADER := preload("res://assets/materials/lawn.gdshader")

const HALF_X := 28.0
const HALF_Z := 24.0

const MULCH := Color(0.65, 0.28, 0.2)
const MULCH_ACCENT := Color(0.25, 0.52, 0.82)
const SAND := Color(0.92, 0.82, 0.58)
const WOOD := Color(0.72, 0.5, 0.3)
const LOG := Color(0.5, 0.35, 0.2)
const STEEL := Color(0.85, 0.88, 0.92)
const RED := Color(0.92, 0.22, 0.2)
const YELLOW := Color(1.0, 0.82, 0.1)
const BLUE := Color(0.18, 0.45, 0.95)
const GREEN := Color(0.24, 0.75, 0.3)
const PURPLE := Color(0.65, 0.35, 0.85)
const FENCE := Color(0.88, 0.86, 0.8)

var _time: float = 0.0
var _swings: Array[Node3D] = []
var _rockers: Array[Node3D] = []


func _build() -> void:
	arena_name = "Playground"
	_build_sky_and_sun(-50.0, 0.1)
	_build_ground_and_fences()
	_build_jungle_gym()
	_build_monkey_bars()
	_build_swing_sets()
	_build_tire_stacks_and_tubes()
	_build_seesaw_and_rockers()
	_build_sandpit()
	_build_spawns_and_points()


func _process(delta: float) -> void:
	super(delta)
	_time += delta
	for i in _swings.size():
		_swings[i].rotation.x = sin(_time * 1.8 + float(i) * 1.1) * 0.35
	for i in _rockers.size():
		_rockers[i].rotation.z = sin(_time * 2.4 + float(i) * 1.4) * 0.12


func _build_ground_and_fences() -> void:
	# Main rubber mulch ground
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0, 1.0, HALF_Z * 2.0), Vector3(0.0, -0.5, 0.0), MULCH, Vector3.ZERO, ArenaKit.SurfaceType.DEFAULT),
			"mulch", Color(0.84, 0.46, 0.36), 0.44, true, 0.78)
	# Center blue court inlay
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(18.0, 0.05, 16.0), Vector3(0.0, 0.02, 0.0), MULCH_ACCENT, Vector3.ZERO, ArenaKit.SurfaceType.DEFAULT),
			"rubber", Color(0.55, 0.88, 1.0), 0.70, true, 0.45)

	# Surrounding schoolyard perimeter fences + invisible sky blockers
	var wall_h := 3.8
	var thick := 0.4
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, wall_h, thick), Vector3(0.0, wall_h * 0.5, -HALF_Z - thick * 0.5), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"plaster", FENCE.lightened(0.08), 0.45, true, 0.50)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(HALF_X * 2.0 + thick * 2.0, wall_h, thick), Vector3(0.0, wall_h * 0.5, HALF_Z + thick * 0.5), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"plaster", FENCE.lightened(0.08), 0.45, true, 0.50)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(thick, wall_h, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, wall_h * 0.5, 0.0), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"plaster", FENCE.lightened(0.08), 0.45, true, 0.50)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(thick, wall_h, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, wall_h * 0.5, 0.0), FENCE, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"plaster", FENCE.lightened(0.08), 0.45, true, 0.50)
	var sky_h := 16.0
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_h, thick), Vector3(0.0, wall_h + sky_h * 0.5, -HALF_Z - thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(HALF_X * 2.0 + 2.0, sky_h, thick), Vector3(0.0, wall_h + sky_h * 0.5, HALF_Z + thick * 0.5))
	ArenaKit.blocker(geometry, Vector3(thick, sky_h, HALF_Z * 2.0), Vector3(-HALF_X - thick * 0.5, wall_h + sky_h * 0.5, 0.0))
	ArenaKit.blocker(geometry, Vector3(thick, sky_h, HALF_Z * 2.0), Vector3(HALF_X + thick * 0.5, wall_h + sky_h * 0.5, 0.0))

	# Schoolyard backdrop lawn + scenic perimeter trees & houses
	var skirt := ArenaKit.deco_box(decor, Vector3(300.0, 0.2, 300.0), Vector3(0.0, -0.6, 0.0), Color(0.32, 0.65, 0.28))
	var grass := UhdPack.texture("grass_albedo")
	if grass != null:
		var skirt_mat := ShaderMaterial.new()
		skirt_mat.shader = LAWN_SHADER
		skirt_mat.set_shader_parameter(&"use_grass_textures", true)
		skirt_mat.set_shader_parameter(&"grass_albedo", grass)
		skirt_mat.set_shader_parameter(&"grass_normal", UhdPack.texture("grass_normal", ArenaKit.GRASS_NORMAL))
		skirt_mat.set_shader_parameter(&"grass_orm", UhdPack.texture("grass_orm"))
		skirt_mat.set_shader_parameter(&"uhd_lawn", true)
		skirt_mat.set_shader_parameter(&"color_a", Color(0.34, 0.67, 0.29))
		skirt_mat.set_shader_parameter(&"color_b", Color(0.30, 0.62, 0.26))
		skirt.material_override = skirt_mat
	for i in 14:
		var ang := float(i) * TAU / 14.0
		var spot := Vector3(cos(ang) * 44.0, 0.0, sin(ang) * 38.0)
		ArenaKit.tree(decor, spot, 1.1 + float(i % 3) * 0.2)
	ArenaKit.house(decor, Vector3(-48.0, 0.0, -34.0), Vector3(16.0, 7.5, 13.0), Color(0.98, 0.9, 0.75), Color(0.78, 0.28, 0.22))
	ArenaKit.house(decor, Vector3(48.0, 0.0, -34.0), Vector3(15.0, 7.0, 12.0), Color(0.84, 0.92, 0.98), Color(0.28, 0.42, 0.62))


func _build_jungle_gym() -> void:
	# Tower A (West, height 2.2m)
	var pos_a := Vector3(-4.5, 0.0, 0.0)
	var deck_a_h := 2.2
	var size_a := Vector3(4.2, 0.3, 4.2)
	# 4 wooden support stilts
	for ox in [-1.8, 1.8]:
		for oz in [-1.8, 1.8]:
			ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.16, deck_a_h, pos_a + Vector3(ox, deck_a_h * 0.5, oz), WOOD, ArenaKit.SurfaceType.WOOD),
					"timber", WOOD.lightened(0.08), 0.85, true, 0.55)
	# Platform slab
	ArenaKit.paint_uhd(ArenaKit.box(geometry, size_a, pos_a + Vector3(0.0, deck_a_h, 0.0), RED, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", RED.lightened(0.10), 0.85, true, 0.30)
	# Under-Tower A Playhouse cover walls (West & North solid walls breaking the 56m flag-to-flag sightline!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.32, deck_a_h - 0.15, 3.6), pos_a + Vector3(-1.8, (deck_a_h - 0.15) * 0.5, 0.0), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", YELLOW.lightened(0.10), 0.85, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(3.6, deck_a_h - 0.15, 0.32), pos_a + Vector3(0.0, (deck_a_h - 0.15) * 0.5, -1.8), GREEN, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", GREEN.lightened(0.10), 0.85, true, 0.30)
	# Safety railings (South railing split cleanly to leave ramp entrance wide open!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.2, 0.9, 0.15), pos_a + Vector3(0.0, deck_a_h + 0.45, -2.0), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", YELLOW, 0.75, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.0, 0.9, 0.15), pos_a + Vector3(-1.6, deck_a_h + 0.45, 2.0), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", YELLOW, 0.75, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.0, 0.9, 0.15), pos_a + Vector3(1.6, deck_a_h + 0.45, 2.0), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", YELLOW, 0.75, true, 0.30)

	# Climbing Ramp onto Tower A from South
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_a + Vector3(0.0, 0.0, 5.5), pos_a + Vector3(0.0, deck_a_h + 0.15, 2.1), 2.1, BLUE, 0.25, ArenaKit.SurfaceType.PLASTIC),
			"slide", BLUE.lightened(0.10), 0.85, true, 0.35)

	# Tower B (East, height 3.5m)
	var pos_b := Vector3(4.5, 0.0, 0.0)
	var deck_b_h := 3.5
	var size_b := Vector3(4.5, 0.3, 4.5)
	for ox in [-2.0, 2.0]:
		for oz in [-2.0, 2.0]:
			ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.18, deck_b_h, pos_b + Vector3(ox, deck_b_h * 0.5, oz), WOOD, ArenaKit.SurfaceType.WOOD),
					"timber", WOOD.lightened(0.08), 0.85, true, 0.55)
			# Upper canopy posts supporting high pyramid roof above head clearance
			ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.12, 2.6, pos_b + Vector3(ox, deck_b_h + 1.4, oz), WOOD, ArenaKit.SurfaceType.WOOD),
					"timber", WOOD.lightened(0.08), 0.85, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, size_b, pos_b + Vector3(0.0, deck_b_h, 0.0), BLUE, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", BLUE.lightened(0.10), 0.85, true, 0.30)
	# Under-Tower B Playhouse cover walls (East & South solid walls framing a sheltered mid courtyard!)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.32, 2.4, 4.0), pos_b + Vector3(2.0, 1.2, 0.0), PURPLE, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", PURPLE.lightened(0.10), 0.85, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.0, 2.4, 0.32), pos_b + Vector3(0.0, 1.2, 2.0), RED, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", RED.lightened(0.10), 0.85, true, 0.30)
	# Tower B upper deck fort battlements (South full rail + West/East corner shields, keeping bridge/slide/jump-pad open)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(4.4, 1.2, 0.18), pos_b + Vector3(0.0, deck_b_h + 0.75, 2.15), RED, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", RED.lightened(0.10), 0.85, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.18, 1.15, 1.2), pos_b + Vector3(-2.15, deck_b_h + 0.72, -1.55), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", YELLOW.lightened(0.10), 0.85, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.18, 1.15, 1.2), pos_b + Vector3(2.15, deck_b_h + 0.72, 1.55), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", YELLOW.lightened(0.10), 0.85, true, 0.30)
	# Solid pyramid canopy roof raised clear of player heads
	ArenaKit.paint_uhd(ArenaKit.cone(geometry, 3.6, 2.2, pos_b + Vector3(0.0, deck_b_h + 3.7, 0.0), YELLOW, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", YELLOW.lightened(0.10), 0.75, true, 0.25)

	# Suspension bridge between Tower A and Tower B with sloped safety railings
	var bridge_w := 1.8
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_a + Vector3(2.1, deck_a_h + 0.15, 0.0), pos_b + Vector3(-2.2, deck_b_h + 0.15, 0.0), bridge_w, WOOD, 0.2, ArenaKit.SurfaceType.WOOD),
			"timber", WOOD.lightened(0.08), 0.85, true, 0.55)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_a + Vector3(2.1, deck_a_h + 0.65, -bridge_w * 0.5), pos_b + Vector3(-2.2, deck_b_h + 0.65, -bridge_w * 0.5), 0.12, RED, 0.75, ArenaKit.SurfaceType.METAL),
			"anodized", RED, 0.75, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_a + Vector3(2.1, deck_a_h + 0.65, bridge_w * 0.5), pos_b + Vector3(-2.2, deck_b_h + 0.65, bridge_w * 0.5), 0.12, RED, 0.75, ArenaKit.SurfaceType.METAL),
			"anodized", RED, 0.75, true, 0.30)

	# Flush Yellow plastic slide descending cleanly from Tower B to East
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_b + Vector3(2.2, deck_b_h + 0.15, 0.0), pos_b + Vector3(8.2, 0.0, 0.0), 1.6, YELLOW, 0.25, ArenaKit.SurfaceType.PLASTIC),
			"slide", YELLOW.lightened(0.10), 0.85, true, 0.25)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_b + Vector3(2.2, deck_b_h + 0.5, -0.85), pos_b + Vector3(8.2, 0.35, -0.85), 0.15, RED, 0.3, ArenaKit.SurfaceType.PLASTIC),
			"slide", RED.lightened(0.10), 0.85, true, 0.25)
	ArenaKit.paint_uhd(ArenaKit.ramp(geometry, pos_b + Vector3(2.2, deck_b_h + 0.5, 0.85), pos_b + Vector3(8.2, 0.35, 0.85), 0.15, RED, 0.3, ArenaKit.SurfaceType.PLASTIC),
			"slide", RED.lightened(0.10), 0.85, true, 0.25)

	# Jump Pad on North side bouncing onto Tower B
	add_jump_pad(pos_b + Vector3(0.0, 0.0, -4.5), 11.5)


func _build_monkey_bars() -> void:
	var base_z := -12.0
	var h := 2.4
	# Left post and platform
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.4, h, 1.4), Vector3(-6.0, h * 0.5, base_z), GREEN, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", GREEN, 0.80, true, 0.30)
	# Right post and platform
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.4, h, 1.4), Vector3(6.0, h * 0.5, base_z), GREEN, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", GREEN, 0.80, true, 0.30)
	# Two horizontal ladder side rails
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(12.0, 0.14, 0.14), Vector3(0.0, h, base_z - 0.5), STEEL, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", STEEL, 0.80, true, 0.30)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(12.0, 0.14, 0.14), Vector3(0.0, h, base_z + 0.5), STEEL, Vector3.ZERO, ArenaKit.SurfaceType.METAL),
			"anodized", STEEL, 0.80, true, 0.30)
	# Horizontal cross rungs rotated along Z
	for i in range(-5, 6):
		ArenaKit.paint_uhd(ArenaKit.deco_cylinder(decor, 0.055, 1.05, Vector3(float(i), h, base_z), STEEL, Vector3(90.0, 0.0, 0.0), -1.0, ArenaKit.SurfaceType.METAL),
				"anodized", STEEL, 0.80, true, 0.30)


func _build_swing_sets() -> void:
	var at := Vector3(14.0, 0.0, 10.0)
	var h := 3.2
	# Horizontal top crossbar spanning X between A-frames
	var bar := ArenaKit.cylinder(geometry, 0.12, 11.0, at + Vector3(0.0, h, 0.0), RED, ArenaKit.SurfaceType.METAL)
	bar.rotation_degrees.z = 90.0
	ArenaKit.paint_uhd(bar, "anodized", RED, 0.80, true, 0.30)
	# A-frame legs
	for ox in [-5.2, 5.2]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.18, h * 1.1, 0.18), at + Vector3(ox, h * 0.5, -1.1), BLUE, Vector3(18.0, 0.0, 0.0), ArenaKit.SurfaceType.METAL),
				"anodized", BLUE, 0.80, true, 0.30)
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.18, h * 1.1, 0.18), at + Vector3(ox, h * 0.5, 1.1), BLUE, Vector3(-18.0, 0.0, 0.0), ArenaKit.SurfaceType.METAL),
				"anodized", BLUE, 0.80, true, 0.30)
	# 3 hanging swings (chains & seat move together under swing_root!)
	for i in [-1, 0, 1]:
		var swing_root := Node3D.new()
		swing_root.position = at + Vector3(float(i) * 2.8, h, 0.0)
		decor.add_child(swing_root)
		ArenaKit.paint_uhd(ArenaKit.deco_box(swing_root, Vector3(0.05, 2.2, 0.05), Vector3(-0.4, -1.1, 0.0), STEEL),
				"anodized", STEEL, 0.80, false, 0.30)
		ArenaKit.paint_uhd(ArenaKit.deco_box(swing_root, Vector3(0.05, 2.2, 0.05), Vector3(0.4, -1.1, 0.0), STEEL),
				"anodized", STEEL, 0.80, false, 0.30)
		ArenaKit.paint_uhd(ArenaKit.deco_box(swing_root, Vector3(1.1, 0.12, 0.45), Vector3(0.0, -2.2, 0.0), PURPLE, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.PLASTIC),
				"rubber", PURPLE.lightened(0.08), 1.0, false, 0.45)
		_swings.append(swing_root)


func _build_tire_stacks_and_tubes() -> void:
	# Full-height 3-tire stacks (1.95m standing cover) across lanes & flanking Bomb Sites A/B
	_build_tire_pile(Vector3(-14.0, 0.0, 8.0), 3)
	_build_tire_pile(Vector3(-12.0, 0.0, -7.2), 3)
	_build_tire_pile(Vector3(12.0, 0.0, -8.0), 3)
	_build_tire_pile(Vector3(-9.8, 0.0, -4.5), 3)
	_build_tire_pile(Vector3(9.8, 0.0, -4.5), 3)

	# Plastic crawl tunnel 1 (Blue, SW lane)
	_build_crawl_tube(Vector3(-6.0, 0.0, 11.0), 1.2, 5.5, BLUE)
	# Plastic crawl tunnel 2 (Yellow, clear of both monkey-bar pillar and swing-set frame!)
	_build_crawl_tube(Vector3(4.5, 0.0, 11.5), 1.2, 5.5, YELLOW)

	# Base Play-Castle / Chalkboard Shield Walls protecting both Flag Bases (clear of Bomb Sites!)
	_build_play_wall(Vector3(-16.8, 0.0, 2.4), BLUE, YELLOW)
	_build_play_wall(Vector3(16.8, 0.0, 2.4), RED, YELLOW)

	# Giant Stacked Toy Play-Block Bunkers (2.2m standing cover filling SE, SW, North & South lanes)
	_build_toy_block_bunker(Vector3(16.0, 0.0, 18.5), RED, BLUE)
	_build_toy_block_bunker(Vector3(21.5, 0.0, 10.5), GREEN, YELLOW)
	_build_toy_block_bunker(Vector3(-20.0, 0.0, 10.5), PURPLE, YELLOW)
	_build_toy_block_bunker(Vector3(-5.8, 0.0, -17.5), BLUE, GREEN)
	_build_toy_block_bunker(Vector3(5.8, 0.0, -17.5), RED, PURPLE)
	_build_toy_block_bunker(Vector3(-12.5, 0.0, 16.5), YELLOW, BLUE)
	_build_toy_block_bunker(Vector3(5.8, 0.0, 17.5), GREEN, RED)


func _build_play_wall(at: Vector3, main_col: Color, trim_col: Color) -> void:
	# 0.65m thick x 2.3m tall x 4.8m wide crenellated schoolyard fort wall
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.65, 2.25, 4.8), at + Vector3(0.0, 1.125, 0.0), main_col, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", main_col.lightened(0.10), 0.85, true, 0.35)
	for cz: float in [-1.8, 0.0, 1.8]:
		ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.75, 0.35, 0.9), at + Vector3(0.0, 2.42, cz), trim_col, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
				"slide", trim_col.lightened(0.10), 0.85, true, 0.35)


func _build_toy_block_bunker(at: Vector3, col_a: Color, col_b: Color) -> void:
	# Giant colorful stacked schoolyard play blocks (~2.25m tall standing cover)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.4, 1.25, 1.6), at + Vector3(0.0, 0.625, 0.0), col_a, Vector3(0.0, 12.0, 0.0), ArenaKit.SurfaceType.PLASTIC),
			"slide", col_a.lightened(0.10), 0.85, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(1.5, 1.1, 1.4), at + Vector3(0.15, 1.8, 0.0), col_b, Vector3(0.0, -10.0, 0.0), ArenaKit.SurfaceType.PLASTIC),
			"slide", col_b.lightened(0.10), 0.85, true, 0.35)


func _build_tire_pile(at: Vector3, count: int) -> void:
	var radius := 1.2
	var h := 0.65
	for i in count:
		var c: Color = [Color(0.2, 0.2, 0.22), YELLOW, GREEN, PURPLE][i % 4]
		ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, radius, h, at + Vector3(0.0, h * 0.5 + float(i) * h, 0.0), c, ArenaKit.SurfaceType.DEFAULT),
				"rubber", c.lightened(0.08), 1.3, true, 0.85)


func _build_crawl_tube(at: Vector3, radius: float, length: float, color: Color) -> void:
	# Walk-through open-ended play tunnel (left wall, right wall, roof)
	var wall_t := 0.24
	var h := radius * 1.9
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(wall_t, h, length), at + Vector3(-radius, h * 0.5, 0.0), color, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", color.lightened(0.10), 0.85, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(wall_t, h, length), at + Vector3(radius, h * 0.5, 0.0), color, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", color.lightened(0.10), 0.85, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(radius * 2.0 + wall_t, wall_t, length), at + Vector3(0.0, h + wall_t * 0.5, 0.0), color.lightened(0.08), Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", color.lightened(0.18), 0.85, true, 0.35)


func _build_seesaw_and_rockers() -> void:
	# Seesaw on South-West
	var pos_sw := Vector3(-14.0, 0.0, -12.0)
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.25, 0.8, pos_sw + Vector3(0.0, 0.4, 0.0), RED, ArenaKit.SurfaceType.METAL),
			"anodized", RED.lightened(0.14), 1.2, true, 0.40)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(5.0, 0.15, 0.55), pos_sw + Vector3(0.0, 0.8, 0.0), YELLOW, Vector3(0.0, 0.0, 12.0), ArenaKit.SurfaceType.WOOD),
			"timber", Color(1.0, 0.88, 0.28), 0.90, true, 0.55)
	# Seats
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.6, 0.1, 0.55), pos_sw + Vector3(-2.2, 0.35, 0.0), BLUE, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", BLUE.lightened(0.12), 1.1, true, 0.35)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.6, 0.1, 0.55), pos_sw + Vector3(2.2, 1.25, 0.0), BLUE, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
			"slide", BLUE.lightened(0.12), 1.1, true, 0.35)

	# Spring rockers
	_build_rocker(Vector3(-18.0, 0.0, -4.0), YELLOW, "duck")
	_build_rocker(Vector3(-18.0, 0.0, 4.0), RED, "horse")


func _build_rocker(at: Vector3, color: Color, _kind: String) -> void:
	# Solid spring base in geometry
	ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.2, 0.5, at + Vector3(0.0, 0.25, 0.0), STEEL, ArenaKit.SurfaceType.METAL),
			"anodized", Color(0.95, 0.97, 1.0), 1.4, true, 0.35)
	# Animated rocking saddle parented to root
	var root := Node3D.new()
	root.position = at + Vector3(0.0, 0.5, 0.0)
	decor.add_child(root)
	ArenaKit.paint_uhd(ArenaKit.deco_box(root, Vector3(1.2, 0.55, 0.45), Vector3(0.0, 0.3, 0.0), color, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.PLASTIC),
			"slide", color.lightened(0.10), 1.0, false, 0.35)
	_rockers.append(root)


func _build_sandpit() -> void:
	var at := Vector3(15.0, 0.0, -14.0)
	var w := 7.0
	var d := 6.0
	# Sand ground
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(w, 0.1, d), at + Vector3(0.0, 0.05, 0.0), SAND, Vector3.ZERO, ArenaKit.SurfaceType.DEFAULT),
			"sand", SAND.lightened(0.08), 0.90, true, 0.80)
	# Border timber logs
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(w + 0.6, 0.4, 0.4), at + Vector3(0.0, 0.2, -d * 0.5), LOG, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.76, 0.54, 0.36), 0.85, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(w + 0.6, 0.4, 0.4), at + Vector3(0.0, 0.2, d * 0.5), LOG, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.76, 0.54, 0.36), 0.85, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.4, 0.4, d), at + Vector3(-w * 0.5, 0.2, 0.0), LOG, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.76, 0.54, 0.36), 0.85, true, 0.70)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(0.4, 0.4, d), at + Vector3(w * 0.5, 0.2, 0.0), LOG, Vector3.ZERO, ArenaKit.SurfaceType.WOOD),
			"timber", Color(0.76, 0.54, 0.36), 0.85, true, 0.70)
	# Giant playable Sandcastle (2.15m tall cover inside the sandpit!)
	var castle_sand := SAND.darkened(0.08)
	ArenaKit.paint_uhd(ArenaKit.box(geometry, Vector3(2.4, 2.0, 2.0), at + Vector3(0.0, 1.05, 0.0), castle_sand, Vector3.ZERO, ArenaKit.SurfaceType.SAND),
			"sand", castle_sand.lightened(0.10), 0.95, true, 0.80)
	for tx: float in [-1.15, 1.15]:
		for tz: float in [-0.95, 0.95]:
			ArenaKit.paint_uhd(ArenaKit.cylinder(geometry, 0.5, 2.25, at + Vector3(tx, 1.18, tz), castle_sand, ArenaKit.SurfaceType.SAND),
					"sand", castle_sand.lightened(0.10), 0.95, true, 0.80)
			ArenaKit.paint_uhd(ArenaKit.cone(geometry, 0.58, 0.65, at + Vector3(tx, 2.62, tz), RED, Vector3.ZERO, ArenaKit.SurfaceType.PLASTIC),
					"slide", RED.lightened(0.12), 1.1, true, 0.35)


func _build_spawns_and_points() -> void:
	# Team bases, Flag pedestals & Bomb sites
	team_bases = [Vector3(-20.0, 0.0, 0.0), Vector3(20.0, 0.0, 0.0)]
	flag_pedestals = [Vector3(-20.0, 0.0, 0.0), Vector3(20.0, 0.0, 0.0)]
	bomb_sites = {
		"A": Vector3(-14.0, 0.0, -3.5),
		"B": Vector3(14.0, 0.0, -3.5),
	}
	bomb_spawns = [Vector3(20.0, 0.0, 2.5)]

	# 12 Spawn points spread evenly
	var spawn_coords: Array[Vector3] = [
		Vector3(-22.0, 0.0, -6.0),
		Vector3(-22.0, 0.0, 6.0),
		Vector3(-18.0, 0.0, -14.0),
		Vector3(-18.0, 0.0, 14.0),
		Vector3(-4.5, 2.35, 0.0),   # On Tower A deck
		Vector3(4.5, 3.65, 0.0),    # On Tower B deck
		Vector3(0.0, 0.0, -16.0),
		Vector3(0.0, 0.0, 16.0),
		Vector3(18.0, 0.0, -18.0),
		Vector3(18.0, 0.0, 15.0),
		Vector3(22.0, 0.0, -6.0),
		Vector3(22.0, 0.0, 6.0),
	]
	for p in spawn_coords:
		add_spawn(p, Vector3(0.0, p.y, 0.0))

	# Clear unobstructed roam points for bot navigation
	roam_points.clear()
	roam_points.append(Vector3(-4.5, 2.35, 0.0))
	roam_points.append(Vector3(4.5, 3.65, 0.0))
	roam_points.append(Vector3(0.0, 0.0, 0.0))
	roam_points.append(Vector3(0.0, 0.0, -8.5))
	roam_points.append(Vector3(0.0, 0.0, 12.0))
	roam_points.append(Vector3(-10.5, 0.0, 8.0))
	roam_points.append(Vector3(10.0, 0.0, 14.0))
	roam_points.append(Vector3(10.0, 0.0, -14.0))
	roam_points.append(Vector3(-10.0, 0.0, -16.0))

	# Power-up spot (Top of Tower B lookout) & separated Foam Bat spot (North-Center)
	power_up_spots.clear()
	power_up_spots.append(Vector3(4.5, 3.65, 0.0))
	bat_pickup_spots.clear()
	bat_pickup_spots.append(Vector3(0.0, 0.0, -15.0))

	# Ammo buckets
	add_bucket(Vector3(-12.0, 0.0, 0.0), Color(0.95, 0.45, 0.2))
	add_bucket(Vector3(12.0, 0.0, 0.0), Color(0.2, 0.65, 0.95))
	add_bucket(Vector3(0.0, 0.0, -7.0), Color(0.95, 0.85, 0.2))
	add_bucket(Vector3(0.0, 0.0, 8.0), Color(0.3, 0.85, 0.4))

	# Foam shield pickup grounded cleanly in court center
	add_shield_pickup(Vector3(0.0, 0.0, 0.0))
