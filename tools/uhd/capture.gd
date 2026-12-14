extends SceneTree
## Native-resolution UHD A/B capture. Relaunch with the pack off and on using
## separate output folders. The viewport renders at 3840x2160 even on a smaller display.

const ARENA_ALIASES := {
	"backyard": 0, "backyard_fortress": 0,
	"home": 1, "home_turf": 1,
	"treehouse": 2, "tempest_treehouse": 2,
	"playground": 3,
	"sunny": 4, "sunny_park": 4,
	"soccer": 5, "soccer_field": 5, "soccer_stadium": 5,
	"two_forts": 6, "twoforts": 6,
	"dust_courtyard": 7, "courtyard": 7,
	"dust2": 8, "duststorm2": 8,
	"maple": 9, "manor": 9, "maple_manor": 9,
}

const ARENA_VIEWS := {
	0: {
		"name": "backyard",
		"scene": "res://scenes/arenas/backyard_fortress.tscn",
		"shots": {
			"treehouse": [Vector3(-18.0, 7.5, 16.0), Vector3(2.0, 5.5, -6.0)],
			"deck": [Vector3(-3.5, 6.15, 3.7), Vector3(3.7, 4.8, -2.8)],
			"mirror-alley": [Vector3(-12.5, 1.65, -13.5), Vector3(-7.0, 2.1, -22.5)],
		},
		"spawn": [Vector3(-13.5, 0.05, 11.0), Vector3(0.0, 0.05, -1.0)],
	},
	1: {
		"name": "home_turf",
		"scene": "res://scenes/arenas/home_turf.tscn",
		"shots": {
			"wide": [Vector3(36.0, 26.0, 42.0), Vector3(-4.0, 2.0, -10.0)],
			"garage": [Vector3(9.8, 1.8, 13.5), Vector3(10.5, 1.6, -4.0)],
			"closeup-garage": [Vector3(9.8, 1.15, 5.2), Vector3(7.5, 0.4, -0.5)],
			"house-interior": [Vector3(-6.0, 2.2, 14.0), Vector3(-6.0, 1.5, -18.0)],
			"street-driveway": [Vector3(12.0, 2.4, 46.5), Vector3(-2.0, 2.2, 16.0)],
		},
		"spawn": [Vector3(9.5, 0.1, 15.0), Vector3(6.0, 0.1, -2.0)],
	},
	2: {
		"name": "tempest_treehouse",
		"scene": "res://scenes/arenas/tempest_treehouse.tscn",
		"shots": {
			"wide": [Vector3(-32.0, 18.0, 26.0), Vector3(0.0, 6.0, 0.0)],
			"player-height": [Vector3(-16.0, 7.6, 12.0), Vector3(4.0, 6.5, -4.0)],
			"closeup": [Vector3(-6.0, 7.6, 6.0), Vector3(2.0, 6.2, -2.0)],
		},
		"spawn": [Vector3(-12.0, 5.9, 10.0), Vector3(0.0, 5.9, 0.0)],
	},
	3: {
		"name": "playground",
		"scene": "res://scenes/arenas/playground.tscn",
		"shots": {
			"wide": [Vector3(-24.0, 14.0, 22.0), Vector3(0.0, 2.0, 0.0)],
			"player-height": [Vector3(-14.0, 1.8, 12.0), Vector3(2.0, 2.0, -2.0)],
			"closeup": [Vector3(-6.0, 1.5, 6.0), Vector3(2.0, 1.2, -1.0)],
		},
		"spawn": [Vector3(-12.0, 0.1, 10.0), Vector3(0.0, 0.1, 0.0)],
	},
	4: {
		"name": "sunny_park",
		"scene": "res://scenes/arenas/sunny_park.tscn",
		"shots": {
			"wide": [Vector3(-28.0, 15.0, 24.0), Vector3(0.0, 2.0, 0.0)],
			"player-height": [Vector3(-15.0, 1.8, 12.0), Vector3(2.0, 1.8, -2.0)],
			"closeup": [Vector3(-4.0, 1.5, 6.0), Vector3(2.0, 1.2, -1.0)],
		},
		"spawn": [Vector3(-14.0, 0.1, 10.0), Vector3(0.0, 0.1, 0.0)],
	},
	5: {
		"name": "soccer_field",
		"scene": "res://scenes/arenas/soccer_field.tscn",
		"shots": {
			"wide": [Vector3(-28.0, 16.0, 22.0), Vector3(0.0, 1.5, 0.0)],
			"player-height": [Vector3(-22.0, 2.0, 11.5), Vector3(2.0, 1.5, -2.0)],
			"closeup": [Vector3(-6.5, 1.6, -13.0), Vector3(0.0, 1.2, -21.5)],
		},
		"spawn": [Vector3(-16.0, 0.1, 6.0), Vector3(0.0, 0.1, 0.0)],
	},
	6: {
		"name": "two_forts",
		"scene": "res://scenes/arenas/two_forts.tscn",
		"shots": {
			"wide": [Vector3(-24.0, 16.0, 28.0), Vector3(0.0, 2.5, 0.0)],
			"player-height": [Vector3(-10.0, 1.8, 14.0), Vector3(0.0, 2.5, -6.0)],
			"closeup": [Vector3(-5.0, 1.8, 4.2), Vector3(1.0, 1.4, -4.5)],
		},
		"spawn": [Vector3(-8.0, 0.1, 14.0), Vector3(0.0, 0.1, 0.0)],
	},
	7: {
		"name": "dust_courtyard",
		"scene": "res://scenes/arenas/dust_courtyard.tscn",
		"shots": {
			"wide": [Vector3(-34.0, 18.0, 30.0), Vector3(0.0, 2.5, 0.0)],
			"player-height": [Vector3(-13.0, 1.8, 7.0), Vector3(0.0, 2.0, -8.0)],
			"closeup": [Vector3(-6.0, 1.5, 6.0), Vector3(2.0, 1.4, -2.0)],
		},
		"spawn": [Vector3(-14.0, 0.1, 12.0), Vector3(0.0, 0.1, 0.0)],
	},
	8: {
		"name": "dust2",
		"scene": "res://scenes/arenas/dust2.tscn",
		"shots": {
			"wide": [Vector3(-36.0, 20.0, 36.0), Vector3(0.0, 2.5, 0.0)],
			"player-height": [Vector3(0.0, 2.2, 14.0), Vector3(0.0, 2.0, -6.0)],
			"closeup": [Vector3(-7.0, 1.8, 30.5), Vector3(-1.5, 1.2, 37.5)],
		},
		"spawn": [Vector3(-16.0, 0.1, 14.0), Vector3(0.0, 0.1, 0.0)],
	},
	9: {
		"name": "maple_manor",
		"scene": "res://scenes/arenas/maple_manor.tscn",
		"shots": {
			"wide-front": [Vector3(-34.0, 24.0, 42.0), Vector3(-2.0, 5.0, -4.0)],
			"wide-back": [Vector3(28.0, 24.0, -44.0), Vector3(-2.0, 5.0, -6.0)],
			"front-facade": [Vector3(-16.0, 3.8, 36.0), Vector3(-4.0, 5.2, 12.0)],
			"ground-stairs": [Vector3(0.0, 2.0, 12.8), Vector3(0.0, 5.4, -4.0)],
			"kitchen-family": [Vector3(-10.5, 2.2, -13.5), Vector3(9.0, 2.0, -14.5)],
			"upper-landing": [Vector3(0.0, 9.2, -5.8), Vector3(-6.0, 8.6, 8.0)],
			"upper-tv-room": [Vector3(-12.0, 9.4, 2.8), Vector3(4.0, 8.6, -5.0)],
			"backyard-pergola": [Vector3(-18.0, 3.5, -36.0), Vector3(2.0, 4.2, -18.0)],
		},
		"spawn": [Vector3(-22.0, 0.1, 24.0), Vector3(0.0, 0.1, 10.0)],
	},
}

var output: String = ""
var viewport: SubViewport
var frame_count: int = 180
var arena_idx: int = 0
var scope: String = "arena"
var run_match: bool = true


func _initialize() -> void:
	_run.call_deferred()


func _parse_arena(spec: String) -> int:
	if spec.is_valid_int():
		return clampi(int(spec), 0, ARENA_VIEWS.size() - 1)
	var key := spec.to_lower()
	if ARENA_ALIASES.has(key):
		return int(ARENA_ALIASES[key])
	return -1


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			output = arg.trim_prefix("--shots=")
		elif arg.begins_with("--frames="):
			frame_count = maxi(1, int(arg.trim_prefix("--frames=")))
		elif arg.begins_with("--arena="):
			var parsed := _parse_arena(arg.trim_prefix("--arena="))
			if parsed < 0:
				push_error("Unknown --arena value: " + arg.trim_prefix("--arena="))
				quit(1)
				return
			arena_idx = parsed
		elif arg.begins_with("--scope="):
			scope = arg.trim_prefix("--scope=").to_lower()
		elif arg == "--no-match":
			run_match = false
	if output.is_empty() or DisplayServer.get_name() == "headless":
		push_error("A desktop display and --shots=/absolute/output are required.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Could not create capture directory.")
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(3840, 2160)
	viewport.size_2d_override = Vector2i(1280, 720)
	viewport.size_2d_override_stretch = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	if scope == "lobby" or scope == "workbench":
		await _run_menu_scope()
		return
	await _run_arena_scope()


func _run_menu_scope() -> void:
	var menu := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	viewport.add_child(menu)
	await process_frame
	await process_frame
	if scope == "workbench":
		menu.call("_show_workbench", true)
		await _screenshot("workbench-ui")
		var ui_layer := menu.get("_ui") as Control
		if ui_layer != null:
			ui_layer.visible = false
		await _screenshot("workbench-clean")
		var wb := menu.get("_workbench") as Node3D
		if wb != null:
			var cam := Camera3D.new()
			cam.fov = 62.0
			viewport.add_child(cam)
			cam.global_position = wb.global_position + Vector3(-2.2, 1.7, 2.3)
			cam.look_at(wb.global_position + Vector3(0.3, 0.75, -0.9), Vector3.UP)
			cam.make_current()
			await _screenshot("workbench-room")
			cam.queue_free()
	else:
		await _screenshot("lobby-ui")
		var ui_layer := menu.get("_ui") as Control
		if ui_layer != null:
			ui_layer.visible = false
		await _screenshot("lobby-island")
		menu.call("_show_customise", true)
		if ui_layer != null:
			ui_layer.visible = false
		await _screenshot("lobby-squad")
	var metrics := {
		"pack_active": root.get_node("UhdPack").call("active"),
		"scope": scope,
		"gpu_adapter": RenderingServer.get_video_adapter_name(),
		"resolution": [viewport.size.x, viewport.size.y],
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"vram_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
	}
	_write_metrics(metrics)
	menu.queue_free()
	await process_frame
	root.get_node("Sfx").call("quit_game")


func _run_arena_scope() -> void:
	var cfg: Dictionary = ARENA_VIEWS[arena_idx]
	var scene_path := String(cfg["scene"])
	var arena := (load(scene_path) as PackedScene).instantiate() as Node3D
	arena.set("bake_navigation", false)
	viewport.add_child(arena)
	var collider_rows: Array[String] = []
	_collider_rows(arena, collider_rows)
	collider_rows.sort()
	var digest := "\n".join(collider_rows).sha256_text()
	var camera := Camera3D.new()
	camera.fov = 74.0
	viewport.add_child(camera)
	camera.current = true
	var shots: Dictionary = cfg["shots"]
	for shot: String in shots:
		var view: Array = shots[shot]
		camera.position = view[0]
		camera.look_at(view[1], Vector3.UP)
		await _screenshot(shot)
	arena.queue_free()
	camera.queue_free()
	await process_frame

	var metrics := {
		"pack_active": root.get_node("UhdPack").call("active"),
		"scope": scope,
		"arena_index": arena_idx,
		"arena_name": String(cfg["name"]),
		"scene_path": scene_path,
		"gpu_adapter": RenderingServer.get_video_adapter_name(),
		"resolution": [viewport.size.x, viewport.size.y],
		"startup_collision_sha256": digest,
		"collider_count": collider_rows.size(),
		"texture_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
		"vram_bytes": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
	}

	if run_match:
		var settings := root.get_node("GameSettings")
		settings.set("arena", arena_idx)
		settings.set("match_mode", 3)
		settings.set("bot_count", 5)
		settings.set("weather_events", false)
		settings.set("split_screen", false)
		var match_scene := (load("res://scenes/game/match.tscn") as PackedScene).instantiate()
		viewport.add_child(match_scene)
		var pm := match_scene.get("pause_menu") as Node
		if pm != null:
			pm.set("_controller", null)
		paused = false
		var controller := match_scene.get("controller") as Node
		var deadline := Time.get_ticks_msec() + 60000
		while float(controller.get("play_time")) < 0.5 and Time.get_ticks_msec() < deadline:
			paused = false
			await physics_frame
		if float(controller.get("play_time")) < 0.5:
			push_error("The benchmark match did not start playing.")
			quit(1)
			return
		var player := match_scene.get("player") as Node3D
		if player == null:
			push_error("Match failed to create the first-person player.")
			quit(1)
			return
		var spawn_view: Array = cfg["spawn"]
		player.position = spawn_view[0]
		player.look_at(spawn_view[1], Vector3.UP)
		var arsenal := player.get("arsenal") as Node
		if arsenal != null:
			arsenal.call("select", 2, true)
		await _screenshot("first-person")
		var samples: Array[float] = []
		for i in 90:
			await RenderingServer.frame_post_draw
		var last := Time.get_ticks_usec()
		for i in frame_count:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append(float(now - last) / 1000.0)
			last = now
		samples.sort()
		var median := samples[floori(samples.size() * 0.5)]
		var p95 := samples[ceili(samples.size() * 0.95) - 1]
		metrics["frames"] = samples.size()
		metrics["median_fps"] = 1000.0 / median
		metrics["p95_frame_ms"] = p95
		metrics["texture_bytes"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
		metrics["vram_bytes"] = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
		match_scene.queue_free()
		await process_frame

	_write_metrics(metrics)
	root.get_node("Sfx").call("quit_game")


func _write_metrics(metrics: Dictionary) -> void:
	var result := FileAccess.open(output.path_join("metrics.json"), FileAccess.WRITE)
	if result != null:
		result.store_string(JSON.stringify(metrics, "  ") + "\n")
		result.close()
	print("UHD_CAPTURE ", JSON.stringify(metrics))


func _screenshot(shot: String) -> void:
	for i in 18:
		await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	if frame == null or frame.save_png(output.path_join(shot + ".png")) != OK:
		push_error("Could not save UHD capture " + shot)


func _collider_rows(node: Node, rows: Array[String]) -> void:
	var collider := node as CollisionShape3D
	if collider != null and collider.shape != null:
		var shape := collider.shape
		var detail: Variant = null
		if shape is BoxShape3D:
			detail = (shape as BoxShape3D).size
		elif shape is CylinderShape3D:
			var cylinder := shape as CylinderShape3D
			detail = Vector2(cylinder.radius, cylinder.height)
		elif shape is CapsuleShape3D:
			var capsule := shape as CapsuleShape3D
			detail = Vector2(capsule.radius, capsule.height)
		elif shape is SphereShape3D:
			detail = (shape as SphereShape3D).radius
		rows.append("%s %s %s" % [shape.get_class(), collider.global_transform, detail])
	for child: Node in node.get_children():
		_collider_rows(child, rows)
