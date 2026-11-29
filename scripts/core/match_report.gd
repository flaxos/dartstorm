class_name MatchReport
extends RefCounted
## Opt-in, local-only measurements. Actor IDs are used in memory; the report
## contains anonymous match slots so it can be shared without player names.

const DIRECTORY := "user://match_reports"

var saved_path := ""

var _context: Dictionary
var _players: Dictionary = {}
var _coin_starts: Dictionary = {}
var _playing := false


func _init(context: Dictionary) -> void:
	_context = context


func register(actor: Actor) -> void:
	var id := actor.get_instance_id()
	_players[id] = {
		"slot": _players.size() + 1,
		"kind": "local" if actor is Player else ("remote" if actor is NetworkPlayer else "bot"),
		"weapons": {},
		"deflected_dart_hits": 0,
	}
	if actor is Player:
		_coin_starts[actor.player_index] = 0
	actor.weapon_used.connect(_record_use.bind(id))
	actor.direct_weapon_hit.connect(_record_hit)


func start() -> void:
	for profile: int in _coin_starts:
		_coin_starts[profile] = _coin_balance(profile)
	_playing = true


func stop() -> void:
	_playing = false


func record_equipped_time(actors: Array[Actor], delta: float) -> void:
	for actor in actors:
		if not is_instance_valid(actor) or not actor.alive or actor.is_tagged_out:
			continue
		var held := actor.arsenal.current()
		if held != null:
			var row := _weapon_row(actor.get_instance_id(), held.data)
			row["equipped_seconds"] += delta


func _coin_balance(profile: int) -> int:
	return int(Progression.get_profile_data(profile)["coins"])


func _record_use(weapon: WeaponData, darts: int, id: int) -> void:
	if not _playing:
		return
	var row := _weapon_row(id, weapon)
	row["actions"] += 1
	row["darts_fired"] += darts


func _record_hit(attacker: Actor, weapon: WeaponData, deflected: bool) -> void:
	if not _playing or weapon == null or not is_instance_valid(attacker):
		return
	var id := attacker.get_instance_id()
	if not _players.has(id):
		return
	if deflected:
		var player: Dictionary = _players[id]
		player["deflected_dart_hits"] += 1
		return
	var row := _weapon_row(id, weapon)
	var key := "melee_hits" if weapon.is_melee() else "dart_hits"
	row[key] += 1


func record_tag(attacker: Actor, weapon: WeaponData, ricochet: bool) -> void:
	if not _playing or weapon == null or not _players.has(attacker.get_instance_id()):
		return
	var row := _weapon_row(attacker.get_instance_id(), weapon)
	row["tags"] += 1
	if ricochet:
		row["ricochet_tags"] += 1


func _weapon_row(id: int, weapon: WeaponData) -> Dictionary:
	var weapons: Dictionary = _players[id]["weapons"]
	if not weapons.has(weapon.id):
		weapons[weapon.id] = {
			"actions": 0, "darts_fired": 0, "dart_hits": 0, "melee_hits": 0,
			"tags": 0, "ricochet_tags": 0, "equipped_seconds": 0.0,
		}
	return weapons[weapon.id]


## Called after match rewards so the wallet snapshot includes the payout.
func write(play_seconds: float, mode: GameMode, board: Scoreboard, ranking: Array[ScoreEntry]) -> void:
	if play_seconds <= 0.0:
		return
	var results: Array[Dictionary] = []
	var winning_team := mode.winning_team(board) if mode.is_team_mode() else -1
	for entry in ranking:
		if not is_instance_valid(entry.actor) or not _players.has(entry.actor.get_instance_id()):
			continue
		var row: Dictionary = _players[entry.actor.get_instance_id()]
		var won := entry.team == winning_team if mode.is_team_mode() else entry == ranking[0]
		row.merge({
			"place": results.size() + 1,
			"team": entry.team,
			"score": entry.score,
			"tags": entry.tags,
			"outs": entry.outs,
			"darts_collected": entry.darts_collected,
			"targets_hit": entry.targets_hit,
		})
		var base_reward := Progression.match_reward_coins(entry.tags, won, true)
		if entry.actor is Player:
			var profile := (entry.actor as Player).player_index
			row["base_reward_coins"] = base_reward
			row["net_coins"] = _coin_balance(profile) - int(_coin_starts[profile])
		elif row["kind"] == "bot":
			row["projected_base_reward_coins"] = base_reward
		results.append(row)
	var report := {
		"schema_version": 1,
		"context": _context,
		"play_seconds": play_seconds,
		"participants": results,
	}
	saved_path = _save(report)


func _save(report: Dictionary) -> String:
	var folder := ProjectSettings.globalize_path(DIRECTORY)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_warning("Could not create match report directory: " + folder)
		return ""
	var timestamp := Time.get_datetime_string_from_system(true).replace(":", "")
	var suffix := Crypto.new().generate_random_bytes(8).hex_encode()
	var path := folder.path_join("%s-%s.json" % [timestamp, suffix])
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not open match report: " + path)
		return ""
	file.store_string(JSON.stringify(report, "\t") + "\n")
	var write_error := file.get_error()
	file.close()
	if write_error != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		DirAccess.remove_absolute(path + ".tmp")
		push_warning("Could not save match report: " + path)
		return ""
	print("Match report saved: ", path)
	return path
