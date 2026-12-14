class_name DustCourtyard
extends Arena
## DUSTY COURTYARD: Faithfully reconstructed after Counter-Strike's iconic de_dust (Dust 1).
## Designed strictly according to Dave Johnston's canonical layout and Hammer scale:
##   - T-Spawn: South-West staging plaza with crates, pallets, and urns
##   - The Sunken Underpass: Continuous sunken canal trench (Y = -2.5m) passing directly under the Sniper Bridge
##   - The Hallway: Covered arterial corridor with entrance stairs (Y = 1.5m), 90-degree turn, and iconic blind-corner choke
##   - The Double Doors Choke: Heavy arched gateway with propped wooden doors leading to Central Intersection
##   - The Overhead Sniper Bridge: Suspended deck (Y = 1.0m) over the Underpass with protective stone firing parapets
##   - Bombsite B & CT Spawn: Northern fortified garrison compound containing Bombsite B and CT spawn points
##   - Bombsite A: Expansive open desert courtyard with market awnings, sand dunes, and shipping crate plant zone
##   - Underpass Canal Exit: Curved stone arch portal delivering flanking Terrorists directly into the Courtyard

const HALF_X := 40.0
const HALF_Z := 36.0

const DESERT_SAND := Color(0.88, 0.76, 0.56)
const SANDSTONE := Color(0.85, 0.74, 0.55)
const SANDSTONE_DARK := Color(0.72, 0.62, 0.44)
const PAVER := Color(0.82, 0.72, 0.54)
const CRATE_WOOD := Color(0.68, 0.46, 0.28)
const TRIM_BLUE := Color(0.20, 0.45, 0.85)
const TRIM_ORANGE := Color(0.95, 0.45, 0.10)


func _build() -> void:
	arena_name = "Dusty Courtyard"
	_build_sky_and_sun(-44.0, 0.16)
	_build_ground_and_walls()
	_build_t_spawn_and_hallway()
	_build_underpass_and_bridge()
	_build_east_courtyard_and_bombsite_a()
	_build_ct_spawn_and_bombsite_b()
	_build_spawns_and_objectives()


func _sand(node: Node, uv_scale: float = 0.65, nstr: float = 0.70, tint: Color = Color(0.98, 0.88, 0.70)) -> void:
	ArenaKit.paint_uhd(node, "sand", tint, uv_scale, true, nstr)


func _stone(node: Node) -> void:
	ArenaKit.paint_uhd(node, "sandstone", Color(0.98, 0.88, 0.72), 0.45, true, 0.72)


func _stone_dark(node: Node) -> void:
	ArenaKit.paint_uhd(node, "sandstone", Color(0.84, 0.74, 0.56), 0.50, true, 0.75)


func _paver(node: Node) -> void:
	ArenaKit.paint_uhd(node, "cobble", Color(0.94, 0.84, 0.68), 0.65, true, 0.70)


func _wood_door(node: Node) -> void:
	ArenaKit.paint_uhd(node, "timber", CRATE_WOOD.lerp(Color.WHITE, 0.25), 0.80, true, 0.60)


func _arch(pos: Vector3, width: float, height: float, depth: float, rot_deg: Vector3 = Vector3.ZERO) -> void:
	ArenaKit.paint_prop(ArenaKit.arch(geometry, pos, width, height, depth, rot_deg), "sandstone", 0.50, 0.72, Color(0.98, 0.88, 0.72))


func _crate(pos: Vector3, size: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	ArenaKit.paint_prop(ArenaKit.crate(geometry, pos, size, rot_deg), "timber", 1.0, 0.55, Color(0.82, 0.62, 0.42))


func _barrel(pos: Vector3) -> void:
	ArenaKit.paint_prop(ArenaKit.barrel(geometry, pos), "anodized", 0.95, 0.40, Color(0.75, 0.78, 0.82))


func _urn(pos: Vector3, scale_mult: float = 1.0) -> void:
	ArenaKit.paint_prop(ArenaKit.urn(geometry, pos, scale_mult), "terracotta", 1.2, 0.55, Color(0.94, 0.70, 0.55))


func _pallet(pos: Vector3) -> void:
	ArenaKit.paint_prop(ArenaKit.pallet(geometry, pos), "timber", 1.1, 0.55, Color(0.80, 0.62, 0.42))


func _barrier(pos: Vector3, rot_deg: Vector3) -> void:
	ArenaKit.paint_prop(ArenaKit.barrier(geometry, pos, rot_deg), "vinyl", 1.1, 0.35, Color(0.90, 0.55, 0.25))


func _build_ground_and_walls() -> void:
	# Continuous infinite background desert floor (placed deep at Y = -4.0 with 0.0 emission)
	_sand(ArenaKit.deco_box(decor, Vector3(500.0, 0.2, 500.0), Vector3(0.0, -4.0, 0.0), DESERT_SAND, Vector3.ZERO, 0.0, ArenaKit.SurfaceType.SAND), 0.35, 0.35, Color(0.95, 0.85, 0.68))

	# Safety bedrock base floor underneath entire map (at Y = -4.0)
	_sand(ArenaKit.box(geometry, Vector3(HALF_X * 2.0, 1.0, HALF_Z * 2.0), Vector3(0.0, -4.5, 0.0), DESERT_SAND, Vector3.ZERO, ArenaKit.SurfaceType.SAND))

	# --- Segmented Ground Slabs at Y = 0.0 (Leaving Underpass Canal completely open!) ---
	# 1. West Ground Slab: T-Spawn West, Hallway, and West boundary (X: -40.0 to -15.5, Z: -36.0 to 36.0)
	_sand(ArenaKit.box(geometry, Vector3(24.5, 1.0, 72.0), Vector3(-27.75, -0.5, 0.0), DESERT_SAND, Vector3.ZERO, ArenaKit.SurfaceType.SAND))

	# 2. East Ground Slab: Grand Courtyard, Bombsite A, and East boundary (X: 5.0 to 40.0, Z: -36.0 to 36.0)
	_sand(ArenaKit.box(geometry, Vector3(35.0, 1.0, 72.0), Vector3(22.5, -0.5, 0.0), DESERT_SAND, Vector3.ZERO, ArenaKit.SurfaceType.SAND))

	# 3. South Ground Slab: Behind T-Spawn (X: -15.5 to 5.0, Z: 20.0 to 36.0)
	_sand(ArenaKit.box(geometry, Vector3(20.5, 1.0, 16.0), Vector3(-5.25, -0.5, 28.0), DESERT_SAND, Vector3.ZERO, ArenaKit.SurfaceType.SAND))

	# 4. North Ground Slab: CT Spawn Garrison & North area (X: -15.5 to 5.0, Z: -36.0 to -12.65, sealed flush to North Canal Wall)
	_sand(ArenaKit.box(geometry, Vector3(20.5, 1.0, 23.35), Vector3(-5.25, -0.5, -24.325), DESERT_SAND, Vector3.ZERO, ArenaKit.SurfaceType.SAND))

	# 5. Central Island: Between Underpass canal and Courtyard dividing wall (X: -10.5 to 5.0, Z: -6.0 to 20.0)
	_sand(ArenaKit.box(geometry, Vector3(15.5, 1.0, 26.0), Vector3(-2.75, -0.5, 7.0), DESERT_SAND, Vector3.ZERO, ArenaKit.SurfaceType.SAND))

	# High canyon fortress boundary walls with architectural coping cornices
	var wall_h := 7.5
	var thick := 1.4
	_stone(ArenaKit.box(geometry, Vector3(HALF_X * 2.0, wall_h, thick), Vector3(0.0, wall_h * 0.5, -HALF_Z), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(HALF_X * 2.0, wall_h, thick), Vector3(0.0, wall_h * 0.5, HALF_Z), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(thick, wall_h, HALF_Z * 2.0), Vector3(-HALF_X, wall_h * 0.5, 0.0), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(thick, wall_h, HALF_Z * 2.0), Vector3(HALF_X, wall_h * 0.5, 0.0), SANDSTONE))

	# Decorative coping trim along wall tops
	_stone_dark(ArenaKit.cornice(decor, Vector3(0.0, wall_h + 0.15, -HALF_Z), Vector3(HALF_X * 2.0 + 0.6, 0.35, thick + 0.4)))
	_stone_dark(ArenaKit.cornice(decor, Vector3(0.0, wall_h + 0.15, HALF_Z), Vector3(HALF_X * 2.0 + 0.6, 0.35, thick + 0.4)))
	_stone_dark(ArenaKit.cornice(decor, Vector3(-HALF_X, wall_h + 0.15, 0.0), Vector3(thick + 0.4, 0.35, HALF_Z * 2.0 + 0.6)))
	_stone_dark(ArenaKit.cornice(decor, Vector3(HALF_X, wall_h + 0.15, 0.0), Vector3(thick + 0.4, 0.35, HALF_Z * 2.0 + 0.6)))


func _build_t_spawn_and_hallway() -> void:
	# --- T-Spawn Plaza (South: X: -30 to -10, Z: 18 to 32; paver top at +0.015) ---
	_paver(ArenaKit.box(geometry, Vector3(20.0, 0.3, 14.0), Vector3(-20.0, -0.135, 25.0), PAVER))
	# Decorative flush curb border split clear of Underpass (X: -15.5..-10.5) and Hallway (X: -26.7..-21.3)
	_stone_dark(ArenaKit.deco_box(decor, Vector3(3.3, 0.03, 0.4), Vector3(-28.35, 0.015, 18.0), SANDSTONE_DARK))
	_stone_dark(ArenaKit.deco_box(decor, Vector3(5.8, 0.03, 0.4), Vector3(-18.4, 0.015, 18.0), SANDSTONE_DARK))

	# High-poly T-Spawn staging equipment: pallets, stacked crates, barrels, and terracotta urns
	_pallet(Vector3(-24.0, 0.015, 26.0))
	_crate(Vector3(-24.0, 0.215, 26.0), Vector3(1.8, 1.8, 1.8))
	_crate(Vector3(-22.0, 0.015, 26.0), Vector3(1.6, 1.6, 1.6), Vector3(0.0, 15.0, 0.0))
	_crate(Vector3(-23.0, 1.615, 26.0), Vector3(1.5, 1.5, 1.5), Vector3(0.0, -10.0, 0.0))
	_barrel(Vector3(-26.0, 0.015, 28.0))
	_urn(Vector3(-17.0, 0.015, 28.0), 1.2)
	_urn(Vector3(-15.5, 0.015, 27.0), 1.0)

	# --- West Long Hallway (leading North from T-Spawn along X = -24.0) ---
	var hall_w := 5.4
	# West exterior wall
	_stone(ArenaKit.box(geometry, Vector3(0.9, 5.0, 30.0), Vector3(-27.0, 2.5, 3.0), SANDSTONE))
	# East interior partition wall separating Hallway from Underpass
	_stone(ArenaKit.box(geometry, Vector3(0.9, 5.0, 26.0), Vector3(-21.0, 2.5, 5.0), SANDSTONE))

	# Hallway paved floor (Z: 18.0 down to 14.0 at Y = 0.015)
	_paver(ArenaKit.box(geometry, Vector3(hall_w, 0.3, 4.0), Vector3(-24.0, -0.135, 16.0), PAVER))

	# Stairs rising up in the hallway from Y = 0.015 to Y = 1.5 (between Z = 14.0 and Z = 8.0)
	_stone(ArenaKit.ramp(geometry, Vector3(-24.0, 0.015, 14.0), Vector3(-24.0, 1.5, 8.0), hall_w, SANDSTONE))

	# Elevated Upper Hallway (Y = 1.5, Z from 8.0 down to -8.0)
	_stone(ArenaKit.box(geometry, Vector3(hall_w, 1.5, 16.0), Vector3(-24.0, 0.75, 0.0), SANDSTONE))

	# Hallway turns East at Z = -8.0 towards Double Doors (X: -24.0 to -8.0)
	var turn_len := 16.0
	_stone(ArenaKit.box(geometry, Vector3(turn_len, 1.5, hall_w), Vector3(-16.0, 0.75, -8.0), SANDSTONE))

	# North and South walls framing the East-heading hallway
	_stone(ArenaKit.box(geometry, Vector3(18.0, 5.0, 0.9), Vector3(-18.0, 2.5, -8.0 - hall_w * 0.5 - 0.45), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(12.0, 5.0, 0.9), Vector3(-15.0, 2.5, -8.0 + hall_w * 0.5 + 0.45), SANDSTONE))

	# --- The Iconic Blind-Corner Crate Stack at Hallway Turn ---
	_crate(Vector3(-24.0, 1.5, -5.5), Vector3(1.8, 1.8, 1.8))
	_crate(Vector3(-24.0, 1.5, -3.5), Vector3(1.6, 1.6, 1.6), Vector3(0.0, 18.0, 0.0))
	_crate(Vector3(-24.0, 3.1, -4.5), Vector3(1.4, 1.4, 1.4), Vector3(0.0, -12.0, 0.0))
	_barrel(Vector3(-22.0, 1.5, -4.5))

	# Tactical crates along hallway corridor
	_crate(Vector3(-15.0, 1.5, -10.0), Vector3(1.5, 1.5, 1.5))
	_barrel(Vector3(-17.0, 1.5, -6.2))

	# --- Double Doors Choke (at X = -10.0, Z = -8.0, Y = 1.5) ---
	_arch(Vector3(-10.0, 1.5, -8.0), hall_w, 4.8, 1.2, Vector3(0.0, 90.0, 0.0))

	# Heavy propped open wooden double doors
	_wood_door(ArenaKit.box(geometry, Vector3(0.2, 3.2, 1.4), Vector3(-9.5, 3.1, -8.0 - 1.3), CRATE_WOOD, Vector3(0.0, 32.0, 0.0), ArenaKit.SurfaceType.WOOD))
	_wood_door(ArenaKit.box(geometry, Vector3(0.2, 3.2, 1.4), Vector3(-9.5, 3.1, -8.0 + 1.3), CRATE_WOOD, Vector3(0.0, -32.0, 0.0), ArenaKit.SurfaceType.WOOD))

	# Ramp descending from Double Doors flush at Hallway edge (X = -8.0, Y = 1.5) down to Central Intersection (X = -5.5, Y = 1.0)
	_stone(ArenaKit.ramp(geometry, Vector3(-8.0, 1.5, -8.0), Vector3(-5.5, 1.0, -8.0), hall_w, SANDSTONE))


func _build_underpass_and_bridge() -> void:
	# --- The Sunken Underpass Trench (depth Y = -2.5) ---
	var tun_w := 5.0
	# Smooth decline ramp starting flush at T-Spawn Plaza north edge (Z = 18.0, Y = 0.015) down to (Z = 11.0, Y = -2.5)
	_stone(ArenaKit.ramp(geometry, Vector3(-13.0, 0.015, 18.0), Vector3(-13.0, -2.5, 11.0), tun_w, SANDSTONE))

	# Continuous straight underpass canal + full L-turn elbow floor (X: -15.5..-10.5, Z: -12.2..11.0 at Y = -2.5)
	_paver(ArenaKit.box(geometry, Vector3(tun_w, 0.4, 23.2), Vector3(-13.0, -2.7, -0.6), PAVER))

	# Sturdy retaining stone walls extending deep into bedrock (Y: -4.2..+1.1) so under-map access is impossible
	var ret_h := 5.3
	var ret_y := -1.55
	# Left retaining wall (X = -15.95, runs flush from Z = -13.1 to Z = 20.0)
	_stone_dark(ArenaKit.box(geometry, Vector3(0.9, ret_h, 33.1), Vector3(-13.0 - tun_w * 0.5 - 0.45, ret_y, 3.45), SANDSTONE_DARK))
	# Right retaining wall (X = -10.05, runs flush from Z = -6.8 to Z = 20.0)
	_stone_dark(ArenaKit.box(geometry, Vector3(0.9, ret_h, 26.8), Vector3(-13.0 + tun_w * 0.5 + 0.45, ret_y, 6.6), SANDSTONE_DARK))

	# Retaining wall coping cornices
	_stone_dark(ArenaKit.cornice(decor, Vector3(-13.0 - tun_w * 0.5 - 0.45, 1.15, 3.45), Vector3(1.3, 0.3, 33.1)))
	_stone_dark(ArenaKit.cornice(decor, Vector3(-13.0 + tun_w * 0.5 + 0.45, 1.15, 6.6), Vector3(1.3, 0.3, 26.8)))

	# Underpass tactical cover underneath and approaching the bridge
	_pallet(Vector3(-14.0, -2.5, 5.0))
	_crate(Vector3(-14.0, -2.3, 5.0), Vector3(1.6, 1.6, 1.6))
	_barrel(Vector3(-11.5, -2.5, 4.5))
	_crate(Vector3(-12.0, -2.5, -3.0), Vector3(1.5, 1.5, 1.5), Vector3(0.0, 15.0, 0.0))
	_barrel(Vector3(-14.2, -2.5, -3.5))

	# --- The Overhead Sniper Bridge (top flush at Y = 1.0, spanning underpass at Z = 0.0) ---
	var bridge_w := 4.4
	# Elevated walkway deck crossing over the underpass (center Y = 0.8, top = 1.0)
	_paver(ArenaKit.box(geometry, Vector3(tun_w + 1.8, 0.4, bridge_w), Vector3(-13.0, 0.8, 0.0), PAVER))

	# High-poly stone arch underneath the bridge framing the underpass passage
	_arch(Vector3(-13.0, -2.5, 0.0), tun_w + 0.4, 3.5, bridge_w)

	# Solid stone parapet railings on both sides of the bridge (resting flush on Y = 1.0)
	_stone_dark(ArenaKit.box(geometry, Vector3(tun_w + 1.8, 1.0, 0.4), Vector3(-13.0, 1.5, -bridge_w * 0.5 + 0.2), SANDSTONE_DARK))
	_stone_dark(ArenaKit.box(geometry, Vector3(tun_w + 1.8, 1.0, 0.4), Vector3(-13.0, 1.5, bridge_w * 0.5 - 0.2), SANDSTONE_DARK))

	# Central Intersection walkway deck flush at Y = 1.0 (joins Double Doors, Bridge, and Courtyard ramp)
	_paver(ArenaKit.box(geometry, Vector3(6.2, 0.4, 12.7), Vector3(-7.1, 0.8, -4.15), PAVER))

	# Bridge walkway continuing North and curving to align with CT Compound South Arch (X = -6.0, Z = -16.0)
	_paver(ArenaKit.box(geometry, Vector3(bridge_w, 0.4, 10.0), Vector3(-13.0, 0.8, -7.2), PAVER))
	_paver(ArenaKit.box(geometry, Vector3(11.4, 0.4, 4.4), Vector3(-9.5, 0.8, -12.0), PAVER))
	# Smooth ramp descending flush from North Bridge deck edge (Y = 1.0, Z = -14.2) straight into CT Arch (Y = 0.52, Z = -16.0)
	_stone(ArenaKit.ramp(geometry, Vector3(-6.0, 1.0, -14.2), Vector3(-6.0, 0.52, -16.0), 5.0, SANDSTONE))

	# --- Underpass Canal Exit into Courtyard ---
	var exit_w := 5.4
	_paver(ArenaKit.box(geometry, Vector3(8.5, 0.4, exit_w), Vector3(-7.25, -2.7, -9.5), PAVER))
	# North retaining wall of canal turn (Z = -12.65, sealed X = -16.4..+5.2 down to bedrock)
	_stone_dark(ArenaKit.box(geometry, Vector3(21.6, ret_h, 0.9), Vector3(-5.6, ret_y, -12.65), SANDSTONE_DARK))
	_stone_dark(ArenaKit.cornice(decor, Vector3(-5.6, 1.15, -12.65), Vector3(21.6, 0.3, 1.3)))
	# South retaining wall of canal turn (Z = -6.35, sealed X = -10.5..+5.2 down to bedrock)
	_stone_dark(ArenaKit.box(geometry, Vector3(15.7, ret_h, 0.9), Vector3(-2.65, ret_y, -6.35), SANDSTONE_DARK))
	_stone_dark(ArenaKit.cornice(decor, Vector3(-2.65, 1.15, -6.35), Vector3(15.7, 0.3, 1.3)))

	# Ramp ascending from Underpass canal (Y = -2.5) up to Courtyard (Y = 0.0)
	_stone(ArenaKit.ramp(geometry, Vector3(-3.0, -2.5, -9.5), Vector3(5.0, 0.0, -9.5), exit_w, SANDSTONE))

	# High-poly curved arch framing the Underpass exit portal into the open Courtyard
	_arch(Vector3(5.0, 0.0, -9.5), exit_w + 0.8, 4.8, 1.4, Vector3(0.0, 90.0, 0.0))


func _build_east_courtyard_and_bombsite_a() -> void:
	# Dividing barrier south of the Main Courtyard Arch (Z = 0.0..24.0 so Z = -6..0 arch is wide open!)
	_stone(ArenaKit.box(geometry, Vector3(1.0, 5.5, 24.0), Vector3(5.0, 2.75, 12.0), SANDSTONE))

	# High-poly Curved Arch connecting Central Intersection into Courtyard (at X = 5.0, Z = -3.0)
	_arch(Vector3(5.0, 0.0, -3.0), 5.6, 5.0, 1.4, Vector3(0.0, 90.0, 0.0))
	# Single clean ramp descending from Central Intersection (X = -4.0, Y = 1.0) through the arch to Courtyard (X = 4.5, Y = 0.0)
	_stone(ArenaKit.ramp(geometry, Vector3(-4.0, 1.0, -3.0), Vector3(4.5, 0.0, -3.0), 5.0, SANDSTONE))

	# Market awnings solid on geometry so storms/jumps can land cleanly on them
	ArenaKit.paint_awning(ArenaKit.awning(geometry, Vector3(5.6, 3.6, 4.0), 4.2, Vector3(0.0, -90.0, 0.0)))
	ArenaKit.paint_awning(ArenaKit.awning(geometry, Vector3(5.6, 3.6, 16.0), 4.2, Vector3(0.0, -90.0, 0.0)))
	ArenaKit.paint_awning(ArenaKit.awning(geometry, Vector3(39.0, 3.6, 6.0), 4.5, Vector3(0.0, 90.0, 0.0)))

	# --- Bombsite A: The Grand Sandstone Courtyard (centered at X = 24.0, Z = 8.0) ---
	var a_pos := Vector3(24.0, 0.0, 8.0)
	var platform_size := 14.0

	# Paved apron stone terrace for Bombsite A (top at +0.015) with flush decorative border trim
	_paver(ArenaKit.box(geometry, Vector3(platform_size, 0.3, platform_size), a_pos + Vector3(0.0, -0.135, 0.0), PAVER))
	_stone_dark(ArenaKit.deco_box(decor, Vector3(platform_size + 0.6, 0.03, 0.4), a_pos + Vector3(0.0, 0.015, -platform_size * 0.5 - 0.2), SANDSTONE_DARK))
	_stone_dark(ArenaKit.deco_box(decor, Vector3(platform_size + 0.6, 0.03, 0.4), a_pos + Vector3(0.0, 0.015, platform_size * 0.5 + 0.2), SANDSTONE_DARK))
	_stone_dark(ArenaKit.deco_box(decor, Vector3(0.4, 0.03, platform_size + 0.6), a_pos + Vector3(-platform_size * 0.5 - 0.2, 0.015, 0.0), SANDSTONE_DARK))
	_stone_dark(ArenaKit.deco_box(decor, Vector3(0.4, 0.03, platform_size + 0.6), a_pos + Vector3(platform_size * 0.5 + 0.2, 0.015, 0.0), SANDSTONE_DARK))

	# CS 1.6 de_dust Bombsite A Target crates offset slightly off (24, 0, 8) so plant zone center stays open
	var a_stack := a_pos + Vector3(1.8, 0.015, -1.8)
	_pallet(a_stack)
	_crate(a_stack + Vector3(0.0, 0.20, 0.0), Vector3(2.0, 1.8, 2.0))
	_crate(a_stack + Vector3(1.8, 0.0, -0.2), Vector3(1.6, 1.6, 1.6), Vector3(0.0, 12.0, 0.0))
	_crate(a_stack + Vector3(-1.6, 0.0, 0.4), Vector3(1.6, 1.6, 1.6), Vector3(0.0, -15.0, 0.0))
	_crate(a_stack + Vector3(0.2, 2.0, 0.0), Vector3(1.5, 1.5, 1.5), Vector3(0.0, 8.0, 0.0))

	# Heavy tactical inflatable barriers framing the perimeter of Site A
	_barrier(a_pos + Vector3(4.5, 0.015, -4.5), Vector3(0.0, 45.0, 0.0))
	_barrier(a_pos + Vector3(-4.5, 0.015, 4.0), Vector3(0.0, -45.0, 0.0))

	# Barrels and terracotta urns decorating the courtyard (collidable)
	_barrel(a_pos + Vector3(-5.0, 0.015, -3.5))
	_barrel(a_pos + Vector3(-5.0, 0.015, -4.9))
	_urn(a_pos + Vector3(5.5, 0.015, 3.5), 1.25)
	_urn(a_pos + Vector3(6.5, 0.015, 2.0), 1.05)

	# Southern Courtyard open sand dunes with cover obstacles
	_pallet(Vector3(18.0, 0.0, 22.0))
	_crate(Vector3(18.0, 0.20, 22.0), Vector3(1.8, 1.8, 1.8))
	_crate(Vector3(20.0, 0.0, 22.0), Vector3(1.5, 1.5, 1.5), Vector3(0.0, 20.0, 0.0))
	_urn(Vector3(15.5, 0.0, 24.0), 1.15)


func _build_ct_spawn_and_bombsite_b() -> void:
	# --- CT Spawn & Bombsite B Fortified Compound (North: X = -18 to 6, Z = -16 to -34) ---
	# Grounded sandstone base flush at Y = 0.52 across full footprint (zero step into arches/ramps!)
	var ct_center := Vector3(-6.0, 0.52, -25.0)
	_stone(ArenaKit.box(geometry, Vector3(24.0, 0.52, 18.0), Vector3(-6.0, 0.26, -25.0), SANDSTONE))
	_paver(ArenaKit.deco_box(decor, Vector3(22.0, 0.015, 16.0), Vector3(-6.0, 0.522, -25.0), PAVER))

	# Perimeter compound walls resting cleanly on Y = 0.50
	_stone(ArenaKit.box(geometry, Vector3(24.0, 5.0, 0.9), Vector3(-6.0, 3.0, -34.0), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(0.9, 5.0, 18.0), Vector3(-18.0, 3.0, -25.0), SANDSTONE))

	# South wall flanking the Sniper Bridge entry arch (at X = -6.0, Z = -16.0)
	_stone(ArenaKit.box(geometry, Vector3(9.3, 5.0, 0.9), Vector3(-13.35, 3.0, -16.0), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(9.3, 5.0, 0.9), Vector3(1.35, 3.0, -16.0), SANDSTONE))

	# Curved archway at South entrance from Sniper Bridge into CT compound
	_arch(Vector3(-6.0, 0.52, -16.0), 5.6, 4.8, 1.4)

	# --- Bombsite B: Inside CT Spawn compound, crate cluster offset slightly off (-8, 0.52, -24) ---
	var b_stack := Vector3(-10.5, 0.52, -25.5)
	_pallet(b_stack)
	_crate(b_stack + Vector3(0.0, 0.20, 0.0), Vector3(1.8, 1.8, 1.8))
	_crate(b_stack + Vector3(1.8, 0.0, 0.2), Vector3(1.6, 1.6, 1.6), Vector3(0.0, -15.0, 0.0))
	_crate(b_stack + Vector3(-0.2, 0.0, -1.8), Vector3(1.5, 1.5, 1.5), Vector3(0.0, 18.0, 0.0))
	_crate(b_stack + Vector3(0.8, 1.8, 0.0), Vector3(1.4, 1.4, 1.4), Vector3(0.0, -8.0, 0.0))
	_barrel(b_stack + Vector3(-2.2, 0.0, 1.2))
	_barrel(b_stack + Vector3(-2.2, 0.0, 2.6))
	_urn(b_stack + Vector3(3.2, 0.0, -1.5), 1.2)

	# Inflatable tactical barricade covering CT Spawn angles
	_barrier(ct_center + Vector3(5.0, 0.0, -2.0), Vector3(0.0, 90.0, 0.0))

	# --- CT Connector Eastward into North Courtyard (X from 6.0 to 22.0, Z = -22.0) ---
	var con_w := 5.2
	_paver(ArenaKit.box(geometry, Vector3(16.0, 0.3, con_w), Vector3(14.0, -0.135, -22.0), PAVER))
	# Smooth ramp bridging CT Compound terrace (X = 6.0, Y = 0.52) down to CT Connector (X = 8.5, Y = 0.015)
	_stone(ArenaKit.ramp(geometry, Vector3(6.0, 0.52, -22.0), Vector3(8.5, 0.015, -22.0), con_w, SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(16.0, 5.0, 0.9), Vector3(14.0, 2.5, -22.0 - con_w * 0.5 - 0.45), SANDSTONE))
	_stone(ArenaKit.box(geometry, Vector3(12.0, 5.0, 0.9), Vector3(12.0, 2.5, -22.0 + con_w * 0.5 + 0.45), SANDSTONE))

	# Gateway arches framing the exit from CT compound into North Courtyard
	_arch(Vector3(6.0, 0.52, -22.0), con_w, 4.8, 1.2, Vector3(0.0, 90.0, 0.0))
	_arch(Vector3(22.0, 0.015, -22.0), con_w, 4.8, 1.2, Vector3(0.0, 90.0, 0.0))


func _build_spawns_and_objectives() -> void:
	# Team bases: Team 0 (CT / Blue) at North Compound, Team 1 (T / Orange) at South Plaza
	team_bases.clear()
	team_bases.append(Vector3(-6.0, 0.52, -28.0))   # CT Base
	team_bases.append(Vector3(-20.0, 0.015, 25.0))  # T Base

	# Flag Pedestals for CTF
	flag_pedestals.clear()
	flag_pedestals.append(Vector3(-7.0, 0.52, -23.0))  # Blue Flag at Bombsite B (CT compound)
	flag_pedestals.append(Vector3(-20.0, 0.015, 25.0)) # Orange Flag at T Spawn

	# Bomb Sites for Plant The Bomb
	bomb_sites.clear()
	bomb_sites["A"] = Vector3(24.0, 0.015, 8.0)    # Site A: The Grand Courtyard
	bomb_sites["B"] = Vector3(-7.0, 0.52, -23.0)   # Site B: CT Spawn Garrison Compound
	bomb_spawns.clear()
	bomb_spawns.append(Vector3(-18.0, 0.015, 24.0))

	# Player / Bot Spawns (CT vs T)
	spawn_points.clear()
	roam_points.clear()
	var ct_spawns := [
		Vector3(-10.0, 0.52, -28.0), Vector3(-2.0, 0.52, -28.0),
		Vector3(-8.0, 0.52, -31.0), Vector3(-4.0, 0.52, -31.0),
		Vector3(-12.0, 0.52, -29.5), Vector3(0.0, 0.52, -26.0),
	]
	var t_spawns := [
		Vector3(-24.0, 0.015, 22.0), Vector3(-16.0, 0.015, 22.0),
		Vector3(-21.0, 0.015, 28.0), Vector3(-14.0, 0.015, 27.0),
		Vector3(-25.0, 0.015, 30.0), Vector3(-17.0, 0.015, 30.0),
	]
	for p in ct_spawns:
		add_spawn(p, Vector3(0.0, 0.0, 1.0))
	for p in t_spawns:
		add_spawn(p, Vector3(0.0, 0.0, -1.0))

	# Tactical Roam Points across the canonical de_dust routes
	roam_points.append(Vector3(-20.0, 0.015, 25.0)) # T Spawn
	roam_points.append(Vector3(-24.0, 0.015, 16.0)) # Lower Long Hallway
	roam_points.append(Vector3(-24.0, 1.5, 4.0))    # Upper Long Hallway
	roam_points.append(Vector3(-24.0, 1.5, -8.0))   # Hallway Blind Corner
	roam_points.append(Vector3(-10.0, 1.5, -8.0))   # Double Doors Choke
	roam_points.append(Vector3(-7.0, 1.0, -4.0))    # Central Intersection
	roam_points.append(Vector3(-13.0, 1.0, 0.0))    # Overhead Sniper Bridge
	roam_points.append(Vector3(-13.0, -2.5, 12.0))  # Underpass Entrance
	roam_points.append(Vector3(-13.0, -2.5, 0.0))   # Underpass beneath Bridge
	roam_points.append(Vector3(5.0, 0.0, -9.5))     # Underpass Courtyard Exit Portal
	roam_points.append(Vector3(12.0, 0.0, 0.0))     # West Courtyard
	roam_points.append(Vector3(24.0, 0.015, 8.0))   # Bombsite A (Grand Courtyard)
	roam_points.append(Vector3(30.0, 0.0, 18.0))    # South-East Courtyard
	roam_points.append(Vector3(22.0, 0.0, -16.0))   # North Courtyard
	roam_points.append(Vector3(14.0, 0.015, -22.0)) # CT Courtyard Connector
	roam_points.append(Vector3(-7.0, 0.52, -23.0))  # Bombsite B
	roam_points.append(Vector3(-6.0, 0.52, -28.0))  # CT Spawn

	# Power-up Spot (Suspended on the Sniper Bridge over the Underpass)
	power_up_spots.clear()
	power_up_spots.append(Vector3(-13.0, 1.0, 0.0))

	# Foam Bat Pickup in West Courtyard (well separated from Shield & Chainstorm!)
	bat_pickup_spots.clear()
	bat_pickup_spots.append(Vector3(12.0, 0.015, 0.0))

	# Tactical Ammo Buckets
	add_bucket(Vector3(-24.0, 0.015, 20.0), Color(0.95, 0.45, 0.15)) # T Hallway start
	add_bucket(Vector3(-10.0, 1.5, -6.0), Color(0.95, 0.45, 0.15))   # Choke Double Doors
	add_bucket(Vector3(-13.0, -2.5, 0.0), Color(0.95, 0.45, 0.15))   # Sunken Underpass
	add_bucket(Vector3(24.0, 0.015, 14.0), Color(0.20, 0.50, 0.95))  # Bombsite A Courtyard
	add_bucket(Vector3(-7.0, 0.52, -19.5), Color(0.20, 0.50, 0.95))  # Bombsite B
	add_bucket(Vector3(-6.0, 0.52, -31.0), Color(0.20, 0.50, 0.95))  # CT Spawn

	# Tactical Foam Shield Pickup grounded on Central Bridge Intersection
	add_shield_pickup(Vector3(-7.0, 1.0, -4.5))
