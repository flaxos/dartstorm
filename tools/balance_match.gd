extends SceneTree
## Run an all-bot SOLO or Gun Game match with the normal arena, AI and scoring.
##
## godot --headless --fixed-fps 60 --path . -s res://tools/balance_match.gd -- --mode=solo --arena=0 --seed=1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var mode := "solo"
	var arena := 0
	var run_seed := 1
	var solo_weapon := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--mode="):
			mode = argument.trim_prefix("--mode=")
		elif argument.begins_with("--arena="):
			arena = _read_int(argument.trim_prefix("--arena="))
		elif argument.begins_with("--seed="):
			run_seed = _read_int(argument.trim_prefix("--seed="))
		elif argument.begins_with("--solo-weapon="):
			solo_weapon = argument.trim_prefix("--solo-weapon=")

	var match_scene := load("res://scenes/game/match.tscn") as PackedScene
	var game := match_scene.instantiate()
	var arenas: Array = game.get_script().get_script_constant_map()["ARENAS"]
	if mode not in ["solo", "gun-game"] or arena < 0 or arena >= arenas.size() or run_seed < 0:
		game.free()
		push_error("Use --mode=solo or --mode=gun-game, a valid --arena index and a nonnegative --seed.")
		quit(1)
		return

	var settings := root.get_node("GameSettings")
	settings.call("reset_to_defaults")
	settings.arena = arena
	settings.match_mode = settings.MatchMode.GUN_GAME if mode == "gun-game" else settings.MatchMode.FREE_FOR_ALL
	settings.bot_count = 4
	settings.bot_difficulty = 2
	settings.game_speed = 1.0
	game.bot_run_seed = run_seed
	game.process_mode = Node.PROCESS_MODE_DISABLED
	seed(run_seed)
	root.add_child(game)
	var controller: Node = game.controller
	if not solo_weapon.is_empty() and (mode != "solo" or not _lock_solo_loadout(game, controller, solo_weapon)):
		push_error("Use --solo-weapon with a weapon from the standard SOLO loadout.")
		game.queue_free()
		await process_frame
		root.get_node("Sfx").call("quit_game", 1)
		return
	var arena_node: Node = game.arena
	if not arena_node.is_navigation_ready:
		await arena_node.navigation_ready
	await physics_frame
	await physics_frame
	game.process_mode = Node.PROCESS_MODE_INHERIT
	print("Balance match: ", mode, ", arena ", arena, ", seed ", run_seed, ", 4 hard bots, loadout ", solo_weapon if not solo_weapon.is_empty() else "stock")
	await controller.match_ended
	var report: RefCounted = controller.match_report
	var status := 0 if not str(report.saved_path).is_empty() else 1
	game.queue_free()
	await process_frame
	# Fixed FPS advances scene timers faster than the audio thread can drain.
	var sfx := root.get_node("Sfx")
	sfx.call("stop_all")
	var drain_until := Time.get_ticks_msec() + int(sfx.QUIT_DRAIN_SECONDS * 1000.0)
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	sfx.call("quit_game", status)


func _lock_solo_loadout(game: Node, controller: Node, weapon_id: String) -> bool:
	var loadout: Array = controller.mode.loadout.filter(func(weapon: Resource) -> bool: return str(weapon.id) == weapon_id)
	if loadout.is_empty():
		return false
	controller.mode.loadout = loadout
	if game.bat_pickup != null:
		game.bat_pickup.queue_free()
		game.bat_pickup = null
	for actor: Node in controller.actors:
		controller.call("_equip", actor)
	return true


func _read_int(value: String) -> int:
	return int(value) if value.is_valid_int() else -1
