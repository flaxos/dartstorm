class_name MatchScene
extends Node3D
## The match scene: builds one round out of an arena, the player, some bots and
## the UI, then hands control to the MatchController. This is the only place
## that knows how those pieces are wired together.
##
## Hardened against broken data: if a mode or difficulty file is missing or
## corrupt it falls back to the defaults (with a warning) rather than crashing,
## and if the arena itself can't load it returns to the main menu.

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
## Indexed by GameSettings.arena. "name" is what the lobby shows.
const ARENAS: Array[Dictionary] = [
	{"name": "BACKYARD", "path": "res://scenes/arenas/backyard_fortress.tscn"},
	{"name": "HOME TURF", "path": "res://scenes/arenas/home_turf.tscn"},
	{"name": "TEMPEST TREEHOUSE", "path": "res://scenes/arenas/tempest_treehouse.tscn"},
	{"name": "PLAYGROUND", "path": "res://scenes/arenas/playground.tscn"},
	{"name": "SUNNY PARK", "path": "res://scenes/arenas/sunny_park.tscn"},
	{"name": "SOCCER STADIUM", "path": "res://scenes/arenas/soccer_field.tscn"},
	{"name": "TWO FORTS", "path": "res://scenes/arenas/two_forts.tscn"},
	{"name": "DUSTY COURTYARD", "path": "res://scenes/arenas/dust_courtyard.tscn"},
	{"name": "DUSTSTORM II", "path": "res://scenes/arenas/dust2.tscn"},
	{"name": "MAPLE MANOR", "path": "res://scenes/arenas/maple_manor.tscn"},
]
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const BOT_SCENE := preload("res://scenes/enemies/bot.tscn")
const HUD_SCENE := preload("res://scenes/ui/hud.tscn")
const PAUSE_SCENE := preload("res://scenes/ui/pause_menu.tscn")

## Indexed by GameSettings.match_mode.
const MODE_PATHS := [
	"res://resources/modes/free_for_all.tres",
	"res://resources/modes/gun_game.tres",
	"res://resources/modes/duos.tres",
	"res://resources/modes/blue_vs_orange.tres",
	"res://resources/modes/zombies.tres",
	"res://resources/modes/zombie_siege.tres",
	"res://resources/modes/floor_is_lava.tres",
	"res://resources/modes/realistic.tres",
	"res://resources/modes/capture_the_flag.tres",
	"res://resources/modes/plant_the_bomb.tres",
]
## Indexed by GameSettings.bot_difficulty.
const DIFFICULTY_PATHS := [
	"res://resources/bots/easy.tres",
	"res://resources/bots/normal.tres",
	"res://resources/bots/hard.tres",
]
const BOT_ROSTER := [
	{"name": "Blaze", "color": Color(1.0, 0.5, 0.1), "hat": &"cap"},
	{"name": "Pickle", "color": Color(0.55, 0.85, 0.15), "hat": &"beanie"},
	{"name": "Zoom", "color": Color(0.7, 0.4, 1.0), "hat": &"propeller"},
	{"name": "Sprinkles", "color": Color(1.0, 0.4, 0.7), "hat": &"party"},
	{"name": "Noodle", "color": Color(1.0, 0.85, 0.2), "hat": &"cowboy"},
	{"name": "Comet", "color": Color(0.1, 0.8, 0.78), "hat": &"goggles"},
	{"name": "Biscuit", "color": Color(0.95, 0.25, 0.3), "hat": &"bunny"},
]
## Seconds of podium celebration before the relaxed music returns.
const RESULTS_MUSIC_DELAY := 3.0

var arena: Arena
var controller: MatchController
var dart_pool: DartPool
var player: Player
var player2: Player
var remote_players: Dictionary = {}
var bots: Array[Bot] = []
var hud: Hud
var hud2: Hud
var split_container: BoxContainer
var viewport1: SubViewport
var viewport2: SubViewport
var pause_menu: PauseMenu
var podium: Podium
var power_up: PowerUpPickup
var bat_pickup: BatPickup = null
var base_core: BaseCore
var horde_director: HordeDirector
var lava_hazard: LavaHazard
var lava_director: LavaDirector
var weather_director: WeatherDirector
var flags: Array[FlagPickup] = []
var bomb_target: BombTarget = null
var collect_match_report := OS.get_cmdline_user_args().has("--match-report")
## Set by the headless balance runner before adding the match to the tree.
var bot_run_seed := -1
var bot_only: bool:
	get:
		return bot_run_seed >= 0


## Loads a resource without ever crashing: returns null if the file is missing
## or can't be parsed.
static func try_load(path: String) -> Resource:
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path)


## Loads `path`, or `fallback` if that fails, so a broken file never stops a match.
static func load_or_fallback(path: String, fallback: String) -> Resource:
	var resource := try_load(path)
	if resource == null:
		push_warning("Could not load %s, using %s instead." % [path, fallback])
		resource = try_load(fallback)
	return resource


## The GameMode for a menu index. Always returns something playable.
static func resolve_mode(index: int) -> GameMode:
	var path: String = MODE_PATHS[clampi(index, 0, MODE_PATHS.size() - 1)]
	var mode := load_or_fallback(path, MODE_PATHS[0]) as GameMode
	if mode == null:
		push_error("No usable game mode found, using built-in free-for-all rules.")
		mode = GameMode.new()
	return mode


## Colours for the bots: their usual colour, unless it's too close to the
## player's. Then they borrow an unused one from the palette.
static func bot_colors(player_color: Color, count: int, second_player_color: Color = Color.TRANSPARENT) -> Array[Color]:
	var taken: Array[Color] = [player_color]
	if second_player_color != Color.TRANSPARENT:
		taken.append(second_player_color)
	var out: Array[Color] = []
	for i in count:
		var wanted: Color = BOT_ROSTER[i]["color"]
		var conflicts := false
		for used in taken:
			conflicts = conflicts or Cosmetics.too_similar(wanted, used)
		if conflicts:
			for option in Cosmetics.COLORS:
				var candidate: Color = option["color"]
				var free := true
				for used in taken:
					free = free and not Cosmetics.too_similar(candidate, used)
				for roster_entry: Dictionary in BOT_ROSTER:
					free = free and not Cosmetics.too_similar(candidate, roster_entry["color"])
				if free:
					wanted = candidate
					break
		taken.append(wanted)
		out.append(wanted)
	return out


## The arena scene path for a lobby index (out-of-range picks the Backyard).
static func arena_path(index: int) -> String:
	return ARENAS[clampi(index, 0, ARENAS.size() - 1)]["path"]


## How many bots a match brings: the menu's number, plus one in team modes if
## the teams would otherwise be uneven (never more than the roster).
static func team_bot_count(mode: GameMode, requested: int) -> int:
	var wanted := clampi(requested, 1, BOT_ROSTER.size())
	var count := mini(mode.bots_for(wanted), BOT_ROSTER.size())
	var humans := 2 if (GameSettings != null and GameSettings.split_screen) else 1
	if mode.is_team_mode() and not (mode is ZombieMode or mode is ZombieSiegeMode) and (count + humans) % 2 == 1 and count > 1:
		count -= 1
	return count


## The BotDifficulty for a menu index. Always returns something usable.
static func resolve_difficulty(index: int) -> BotDifficulty:
	var path: String = DIFFICULTY_PATHS[clampi(index, 0, DIFFICULTY_PATHS.size() - 1)]
	var difficulty := load_or_fallback(path, DIFFICULTY_PATHS[1]) as BotDifficulty
	if difficulty == null:
		push_error("No usable bot difficulty found, using built-in Normal.")
		difficulty = BotDifficulty.new()
	return difficulty


func _ready() -> void:
	Engine.time_scale = GameSettings.game_speed
	DartProjectile.clear_resting_pickups()
	# A private copy, so per-match switches never leak into the shared .tres.
	var mode := resolve_mode(GameSettings.match_mode).duplicate() as GameMode
	var demo_powerup := OS.get_cmdline_user_args().has("--powerup")  # Screenshot runs only.
	mode.power_up_mode = (GameSettings.chainstorm_powerup or demo_powerup) and not mode is GunGameMode
	var difficulty := resolve_difficulty(GameSettings.bot_difficulty)

	var arena_file := arena_path(GameSettings.arena)
	var arena_scene := try_load(arena_file) as PackedScene
	arena = arena_scene.instantiate() as Arena if arena_scene != null else null
	if arena == null:
		push_error("Could not load the arena %s, returning to the menu." % arena_file)
		quit_to_menu.call_deferred()
		return
	add_child(arena)

	dart_pool = DartPool.new()
	dart_pool.name = "DartPool"
	dart_pool.wind_field = arena.wind_field
	if mode is RealisticMode:
		dart_pool.persists_as_pickup = true
		for b in arena.buckets:
			b.can_regenerate = false
	add_child(dart_pool)

	var fx := CombatFx.new()
	fx.name = "CombatFx"
	add_child(fx)
	fx.watch_pool(dart_pool)

	controller = MatchController.new()
	controller.name = "MatchController"
	controller.setup(mode, arena)
	if bot_only or collect_match_report:
		var network := "offline"
		if NetworkManager.is_online:
			network = "host" if NetworkManager.is_host else "client"
		controller.match_report = MatchReport.new({
			"mode": str(mode.id),
			"arena": arena.arena_name,
			"game_version": ProjectSettings.get_setting("application/config/version"),
			"bot_difficulty": difficulty.display_name,
			"bot_run_seed": bot_run_seed,
			"network": network,
			"chainstorm_powerup": mode.power_up_mode,
			"weather_events": GameSettings.weather_events,
		})
	add_child(controller)

	if GameSettings.split_screen:
		InputSetup.setup_split_screen_actions()

		if GameSettings.split_screen_horizontal:
			split_container = VBoxContainer.new()
		else:
			split_container = HBoxContainer.new()
		split_container.name = "SplitContainer"
		split_container.set_anchors_preset(Control.PRESET_FULL_RECT)
		split_container.add_theme_constant_override("separation", 4)
		add_child(split_container)

		var cont1 := SubViewportContainer.new()
		cont1.name = "ViewportContainer1"
		cont1.stretch = true
		cont1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cont1.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split_container.add_child(cont1)

		viewport1 = SubViewport.new()
		viewport1.name = "SubViewport1"
		viewport1.world_3d = get_viewport().find_world_3d()
		viewport1.audio_listener_enable_3d = true
		cont1.add_child(viewport1)

		var cont2 := SubViewportContainer.new()
		cont2.name = "ViewportContainer2"
		cont2.stretch = true
		cont2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cont2.size_flags_vertical = Control.SIZE_EXPAND_FILL
		split_container.add_child(cont2)

		viewport2 = SubViewport.new()
		viewport2.name = "SubViewport2"
		viewport2.world_3d = viewport1.world_3d
		viewport2.audio_listener_enable_3d = false
		cont2.add_child(viewport2)

		player = PLAYER_SCENE.instantiate() as Player
		player.player_index = 0
		player.action_prefix = "p1_"
		player.display_name = GameSettings.display_name()
		player.hat_id = GameSettings.player_hat
		player.skin_id = GameSettings.player_skin
		player.team_id = mode.team_for(0)
		player.color = GameMode.team_color(player.team_id) if mode.is_team_mode() else GameSettings.color()
		player.dart_pool = dart_pool
		viewport1.add_child(player)
		player.enable_body_model(2)
		player.set_view_layer(8)
		player.camera.cull_mask = 0xFFFFFFFF & ~2 & ~16
		fx.watch_actor(player)
		controller.register(player)

		player2 = PLAYER_SCENE.instantiate() as Player
		player2.player_index = 1
		player2.action_prefix = "p2_"
		player2.display_name = GameSettings.display_name_p2()
		player2.hat_id = GameSettings.player2_hat
		player2.skin_id = GameSettings.player2_skin
		if mode is ZombieMode or mode is ZombieSiegeMode:
			player2.team_id = mode.team_for(0)
		elif mode.teams == GameMode.Teams.DUOS:
			player2.team_id = mode.team_for(0)
		elif mode.teams == GameMode.Teams.BLUE_VS_ORANGE:
			player2.team_id = 1
		else:
			player2.team_id = mode.team_for(1)
		player2.color = GameMode.team_color(player2.team_id) if mode.is_team_mode() else GameSettings.color_p2()
		player2.dart_pool = dart_pool
		viewport2.add_child(player2)
		player2.enable_body_model(4)
		player2.set_view_layer(16)
		player2.camera.cull_mask = 0xFFFFFFFF & ~4 & ~8
		fx.watch_actor(player2)
		controller.register(player2)
	elif NetworkManager != null and NetworkManager.is_online:
		if not NetworkManager.is_dedicated_server:
			var my_entry: Dictionary = {}
			var my_slot := NetworkManager.roster.size()
			for slot in NetworkManager.roster.size():
				var entry := NetworkManager.roster[slot]
				if int(entry.get("peer_id", 0)) == NetworkManager.local_peer_id:
					my_entry = entry
					my_slot = slot
					break
			player = PLAYER_SCENE.instantiate() as Player
			player.display_name = str(my_entry.get("name", GameSettings.display_name()))
			player.hat_id = StringName(str(my_entry.get("hat", GameSettings.player_hat)))
			player.skin_id = StringName(str(my_entry.get("skin", GameSettings.player_skin)))
			player.team_id = int(my_entry.get("team_id", 0)) if mode.is_team_mode() else mode.team_for(my_slot)
			player.color = GameMode.team_color(player.team_id) if mode.is_team_mode() else Cosmetics.color_at(int(my_entry.get("color", 0)))
			player.dart_pool = dart_pool
			add_child(player)
			fx.watch_actor(player)
			controller.register(player)

		for slot in NetworkManager.roster.size():
			var entry := NetworkManager.roster[slot]
			var pid := int(entry.get("peer_id", 0))
			if pid != NetworkManager.local_peer_id:
				var net_p := NetworkPlayer.new()
				net_p.name = "NetPlayer_%d" % pid
				var r_team := int(entry.get("team_id", 0))
				net_p.team_id = r_team if mode.is_team_mode() else mode.team_for(slot)
				var r_col: Color = GameMode.team_color(net_p.team_id) if mode.is_team_mode() else Cosmetics.color_at(int(entry.get("color", 0)))
				net_p.dart_pool = dart_pool
				add_child(net_p)
				net_p.setup_profile(pid, str(entry.get("name", "Player")), r_col, StringName(str(entry.get("hat", &"cap"))), StringName(str(entry.get("skin", &"default"))))
				fx.watch_actor(net_p)
				controller.register(net_p)
				remote_players[pid] = net_p
	elif not bot_only:
		player = PLAYER_SCENE.instantiate() as Player
		player.display_name = GameSettings.display_name()
		player.hat_id = GameSettings.player_hat
		player.skin_id = GameSettings.player_skin
		player.team_id = mode.team_for(0)
		player.color = GameMode.team_color(player.team_id) if mode.is_team_mode() else GameSettings.color()
		player.dart_pool = dart_pool
		add_child(player)
		fx.watch_actor(player)
		controller.register(player)

	var bot_count := 0
	if NetworkManager != null and NetworkManager.is_online:
		if NetworkManager.is_host and NetworkManager.bot_fill_count > 0:
			bot_count = team_bot_count(mode, NetworkManager.bot_fill_count)
	else:
		bot_count = team_bot_count(mode, GameSettings.bot_count)
	var p_base_col: Color = player.color if player != null else Color.ORANGE
	var colors := bot_colors(p_base_col, bot_count, player2.color if player2 != null else Color.TRANSPARENT)
	var bot_team_offset := 2 if GameSettings.split_screen else 1
	if not mode.is_team_mode():
		bot_team_offset = controller.actors.size()
	for i in bot_count:
		var bot := BOT_SCENE.instantiate() as Bot
		bot.display_name = BOT_ROSTER[i]["name"]
		bot.hat_id = BOT_ROSTER[i]["hat"]
		bot.team_id = mode.team_for(i + bot_team_offset)
		bot.color = GameMode.team_color(bot.team_id) if mode.is_team_mode() else colors[i]
		bot.difficulty = difficulty
		bot.arena = arena
		bot.dart_pool = dart_pool
		add_child(bot)
		fx.watch_actor(bot)
		controller.register(bot)
		bots.append(bot)
	for bot in bots:
		for actor in controller.actors:
			if actor != bot:
				bot.rivals.append(actor)

	# In DUOS, link teammates together as buddies for coordinated spawning and support
	if mode.teams == GameMode.Teams.DUOS:
		for actor in controller.actors:
			for other in controller.actors:
				if other != actor and other.team_id == actor.team_id:
					actor.buddy_actor = other
					break

	if mode is ZombieMode:
		var alpha: Actor = player
		if not bots.is_empty():
			alpha = bots[bots.size() - 1]
		alpha.set_zombie(true)
		var alpha_entry := controller.board.entry_for(alpha)
		if alpha_entry != null:
			alpha_entry.team = ZombieMode.ZOMBIE_TEAM
			alpha_entry.color = ZombieMode.ZOMBIE_COLOR

	if mode is ZombieSiegeMode:
		var siege := mode as ZombieSiegeMode
		base_core = BaseCore.new()
		base_core.name = "BaseCore"
		var core_pos := arena.team_bases[0] if not arena.team_bases.is_empty() else Vector3(0.0, 0.0, 0.0)
		base_core.position = core_pos
		arena.add_child(base_core)
		siege.base_core = base_core

		var angles := [0.0, PI * 0.5, PI, PI * 1.5]
		for a: float in angles:
			var barricade := BaseBarricade.new()
			var b_offset := Vector3(cos(a) * 4.8, 0.0, sin(a) * 4.8)
			barricade.position = core_pos + b_offset
			barricade.rotation.y = a + PI * 0.5
			arena.add_child(barricade)
			siege.barricades.append(barricade)

		horde_director = HordeDirector.new()
		horde_director.name = "HordeDirector"
		add_child(horde_director)
		horde_director.setup(arena, controller, base_core, siege.barricades, dart_pool, difficulty)
		siege.horde_director = horde_director
		horde_director.all_waves_cleared.connect(controller.end_match)
		horde_director.defeat.connect(controller.end_match)

	if mode is FloorIsLavaMode:
		var lava_mode := mode as FloorIsLavaMode
		lava_hazard = LavaHazard.new()
		lava_hazard.name = "LavaHazard"
		arena.add_child(lava_hazard)
		arena.lava_hazard = lava_hazard
		lava_mode.lava_hazard = lava_hazard

		lava_director = LavaDirector.new()
		lava_director.name = "LavaDirector"
		add_child(lava_director)
		lava_director.setup(lava_hazard, controller)
		lava_mode.lava_director = lava_director
		lava_director.high_tide_survived.connect(func(_count: int) -> void:
			lava_mode.on_high_tide_survived(controller.board)
		)
		lava_director.start()

	if mode is CaptureTheFlagMode:
		var ctf := mode as CaptureTheFlagMode
		ctf.reset_captures()
		for t in 2:
			var flag := FlagPickup.new()
			flag.name = "Flag_Team_%d" % t
			flag.team_id = t
			var ped_pos := arena.get_flag_pedestal(t) if arena != null else (Vector3(-14.0, 0.0, 0.0) if t == 0 else Vector3(14.0, 0.0, 0.0))
			flag.position = ped_pos
			arena.add_child(flag)
			flags.append(flag)
		controller.setup_ctf(ctf, flags)

	if mode is PlantTheBombMode:
		var bomb_mode := mode as PlantTheBombMode
		bomb_mode.reset_rounds()
		bomb_target = BombTarget.new()
		bomb_target.name = "BombTarget"
		arena.add_child(bomb_target)
		var sites: Dictionary = arena.bomb_sites.duplicate() if arena != null else {}
		if sites.is_empty():
			sites["A"] = arena.get_bomb_site_pos("A") if arena != null else Vector3(0.0, 0.0, -12.0)
			sites["B"] = arena.get_bomb_site_pos("B") if arena != null else Vector3(0.0, 0.0, 12.0)
		bomb_target.setup_sites(sites)
		var b_spawn := arena.bomb_spawns[0] if (arena != null and not arena.bomb_spawns.is_empty()) else arena.team_bases[1] if (arena != null and arena.team_bases.size() > 1) else Vector3(0.0, 0.0, 15.0)
		var initial_carrier: Actor = null
		for act in controller.actors:
			if act.team_id == 1 and act.is_human:
				initial_carrier = act
				break
		if initial_carrier == null:
			for act in controller.actors:
				if act.team_id == 1:
					initial_carrier = act
					break
		controller.setup_bomb(bomb_mode, bomb_target)
		bomb_target.spawn_bomb(b_spawn, initial_carrier)

	if GameSettings.weather_events and not mode is FloorIsLavaMode:
		weather_director = WeatherDirector.new()
		weather_director.name = "WeatherDirector"
		add_child(weather_director)
		weather_director.setup(arena, controller)
		if arena != null:
			arena.weather_director = weather_director
		weather_director.start()

	if mode.uses_power_up() and not arena.power_up_spots.is_empty():
		_create_power_up(mode)

	if not (mode is GunGameMode or mode is ZombieMode or mode is ZombieSiegeMode):
		_create_bat_pickup()

	controller.state_changed.connect(func(state: MatchController.State) -> void:
		var playing := state == MatchController.State.PLAYING
		if bat_pickup != null:
			bat_pickup.active = playing
		if arena != null:
			for sp in arena.shield_pickups:
				if sp != null:
					sp.active = playing
			for gp in arena.grenade_pickups:
				if gp != null:
					gp.active = playing
			for ep in arena.elemental_pickups:
				if ep != null:
					ep.active = playing
		for fl in flags:
			if fl != null:
				fl.active = playing)

	for node in get_tree().get_nodes_in_group(&"wobble_targets"):
		var target := node as WobbleTarget
		if target != null:
			target.hit.connect(controller.award_target_hit)

	if not bot_only and not (NetworkManager != null and NetworkManager.is_dedicated_server):
		hud = HUD_SCENE.instantiate() as Hud
		if viewport1 != null:
			viewport1.add_child(hud)
		else:
			add_child(hud)
		hud.setup(player, controller)
		hud.restart_requested.connect(restart)
		hud.menu_requested.connect(quit_to_menu)

	if GameSettings.split_screen and player2 != null and viewport2 != null:
		hud2 = HUD_SCENE.instantiate() as Hud
		viewport2.add_child(hud2)
		hud2.setup(player2, controller)
		hud2.restart_requested.connect(restart)
		hud2.menu_requested.connect(quit_to_menu)
		GameSettings._apply_graphics_quality()

	if horde_director != null:
		horde_director.start()

	pause_menu = PAUSE_SCENE.instantiate() as PauseMenu
	add_child(pause_menu)
	pause_menu.setup(controller)
	pause_menu.restart_requested.connect(restart)
	pause_menu.menu_requested.connect(quit_to_menu)
	if hud != null:
		hud.pause_requested.connect(func() -> void:
			if pause_menu != null and not pause_menu.is_open():
				pause_menu.open())

	controller.match_ended.connect(_on_match_ended)
	if not OS.has_feature("mobile") and not OS.has_feature("web_android") and not OS.has_feature("web_ios") and GameSettings.touch_controls_mode != GameSettings.TouchMode.ALWAYS:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.play_music(&"match")
	controller.begin()

	if OS.get_cmdline_user_args().has("--demo"):
		add_child(DemoDriver.new())


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func quit_to_menu() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(MAIN_MENU)


func _on_match_ended(ranking: Array[ScoreEntry]) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.stop_music()
	# In split-screen, reparent P1's HUD to root before hiding split_container
	# so the end-of-match results & Rematch/Menu buttons remain visible and clickable!
	if split_container != null:
		if hud != null and hud.get_parent() != self:
			hud.reparent(self)
		if hud2 != null:
			hud2.visible = false
		split_container.visible = false
	if power_up != null:
		power_up.active = false
	if bat_pickup != null:
		bat_pickup.active = false
	if arena != null:
		for sp in arena.shield_pickups:
			if sp != null:
				sp.active = false
		for gp in arena.grenade_pickups:
			if gp != null:
				gp.active = false
		for ep in arena.elemental_pickups:
			if ep != null:
				ep.active = false
	for fl in flags:
		if fl != null:
			fl.active = false
	podium = Podium.new()
	podium.name = "Podium"
	add_child(podium)
	var mode := controller.mode

	if NetworkManager != null and NetworkManager.is_dedicated_server:
		var summary_text := "MATCH COMPLETED"
		if not ranking.is_empty():
			if not mode.is_team_mode():
				summary_text = "%s WON (%d TAGS)" % [ranking[0].display_name, ranking[0].tags]
			else:
				var team := mode.winning_team(controller.board)
				summary_text = "%s TEAM WON" % mode.get_team_name(team)
		var srv: Node = get_node_or_null("/root/DedicatedServer")
		if srv != null and srv.has_method("on_match_completed"):
			srv.call("on_match_completed", summary_text)
		_write_match_report(ranking)
		return

	var prog: Node = get_node_or_null("/root/Progression")
	if prog != null:
		var humans: Array[Player] = []
		if player != null:
			humans.append(player)
		if player2 != null:
			humans.append(player2)
		for p in humans:
			var human_entry: ScoreEntry = controller.board.entry_for(p)
			var tags := human_entry.tags if human_entry != null else 0
			var won := false
			if not ranking.is_empty():
				if not mode.is_team_mode():
					won = ranking[0].is_human and ranking[0].actor == p
				else:
					var winning_team := mode.winning_team(controller.board)
					won = winning_team == p.team_id
			prog.call("award_match_rewards", p.player_index, tags, won, true)
	_write_match_report(ranking)
	if bot_only:
		return
	if ranking.is_empty():
		podium.show_places([], "MATCH\nOVER", UiKit.ORANGE_HOT)
	elif not mode.is_team_mode():
		podium.show_places(mode.podium_places(controller.board), "DARTSTORM\nCHAMPIONS", UiKit.ORANGE_HOT)
	else:
		var team := mode.winning_team(controller.board)
		var banner: String
		var tint: Color
		if team < 0:
			banner = "IT'S A\nDRAW!"
			tint = UiKit.CREAM
		elif mode is ZombieMode or mode is ZombieSiegeMode or mode is PlantTheBombMode:
			banner = "%s\nWIN!" % mode.get_team_name(team)
			tint = mode.get_team_color(team).lightened(0.25)
		else:
			banner = "%s TEAM\nWINS!" % GameMode.team_name(team)
			tint = GameMode.team_color(team).lightened(0.25)
		podium.show_places(mode.podium_places(controller.board), banner, tint, mode is ZombieMode or mode is ZombieSiegeMode)
	get_tree().create_timer(RESULTS_MUSIC_DELAY).timeout.connect(func() -> void: Sfx.play_music(&"menu"))


func _write_match_report(ranking: Array[ScoreEntry]) -> void:
	if controller.match_report != null:
		controller.match_report.write(controller.play_time, controller.mode, controller.board, ranking)


func _create_power_up(mode: GameMode) -> void:
	power_up = PowerUpPickup.new()
	power_up.name = "PowerUp"
	power_up.setup(mode.power_weapon, mode.power_weapon_belt, mode.power_weapon_first_delay, mode.power_weapon_respawn)
	arena.add_child(power_up)
	power_up.global_position = arena.power_up_spots[0]
	for bot in bots:
		bot.power_up = power_up
	controller.state_changed.connect(func(state: MatchController.State) -> void:
		power_up.active = state == MatchController.State.PLAYING)
	power_up.spawned.connect(func() -> void:
		controller.announce(null, "%s HAS LANDED!" % mode.power_weapon.display_name.to_upper(), UiKit.ORANGE_HOT, &"powerup"))
	power_up.collected.connect(func(actor: Actor) -> void:
		var entry := controller.board.entry_for(actor)
		var prize := mode.power_weapon.display_name.to_upper()
		var text := "%s GRABBED %s!" % [actor.display_name.to_upper(), prize] if (not actor.is_human or GameSettings.split_screen) else "YOU GRABBED %s!" % prize
		controller.announce(entry, text, MatchController.color_for(entry), &"announce"))


func _create_bat_pickup() -> void:
	if arena == null:
		return
	var bat_pos := Vector3.ZERO
	var power_pos := power_up.global_position if power_up != null else (arena.power_up_spots[0] if not arena.power_up_spots.is_empty() else Vector3(9999.0, 9999.0, 9999.0))
	if not arena.bat_pickup_spots.is_empty():
		bat_pos = arena.bat_pickup_spots[0]
	elif arena.power_up_spots.size() >= 2:
		bat_pos = arena.power_up_spots[1]
	else:
		# Pick an open ground-level roam point near the centre of the arena, well clear
		# of Chainstorm, Shield pickups, flag pedestals, and ammo buckets.
		var found := false
		for min_clear: float in [8.0, 5.5, 3.5]:
			var best_dist := INF
			for rp in arena.roam_points:
				if rp.distance_to(power_pos) < min_clear:
					continue
				if rp.y < -1.0 or rp.y > 4.0:
					continue
				var too_close := false
				for sp in arena.shield_pickups:
					if is_instance_valid(sp) and rp.distance_to(sp.global_position) < min_clear:
						too_close = true
						break
				if not too_close:
					for fp in arena.flag_pedestals:
						if rp.distance_to(fp) < minf(min_clear, 5.0):
							too_close = true
							break
				if not too_close:
					for b in arena.buckets:
						if is_instance_valid(b) and rp.distance_to(b.global_position) < minf(min_clear * 0.5, 3.5):
							too_close = true
							break
				if too_close:
					continue
				var d := Vector2(rp.x, rp.z).length()
				if d < best_dist:
					best_dist = d
					bat_pos = rp
					found = true
			if found:
				break
		if not found and not arena.power_up_spots.is_empty():
			bat_pos = arena.power_up_spots[0] + Vector3(6.5, 0.0, 0.0)
	bat_pickup = BatPickup.new()
	bat_pickup.name = "FoamBatPickup"
	bat_pickup.active = false
	arena.add_child(bat_pickup)
	bat_pickup.global_position = bat_pos
	bat_pickup.collected.connect(func(actor: Actor) -> void:
		var entry := controller.board.entry_for(actor)
		var text := "%s GRABBED THE FOAM BAT!" % actor.display_name.to_upper() if (not actor.is_human or GameSettings.split_screen) else "YOU GRABBED THE FOAM BAT!"
		controller.announce(entry, text, Color(1.0, 0.65, 0.15), &"announce"))


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	InputSetup.clear_split_screen_actions()
	DartProjectile.clear_resting_pickups()


func on_network_state_received(peer_id: int, pos: Vector3, rot_y: float, pitch: float, vel: Vector3, is_aiming: bool, is_sprinting: bool) -> void:
	if remote_players.has(peer_id):
		remote_players[peer_id].apply_network_state(pos, rot_y, pitch, vel, is_aiming, is_sprinting)


func on_network_fire_dart(shooter_id: int, weapon_idx: int, origin: Vector3, dir: Vector3, charge: float, element: int) -> void:
	if remote_players.has(shooter_id):
		remote_players[shooter_id].fire_network_dart(weapon_idx, origin, dir, charge, element)


func on_network_actor_tagged(_victim_id: int, _attacker_id: int, _weapon_name: String, _ricochet: bool) -> void:
	pass


func on_network_actor_respawn(peer_id: int, spawn_pos: Vector3) -> void:
	if remote_players.has(peer_id):
		remote_players[peer_id].global_position = spawn_pos

