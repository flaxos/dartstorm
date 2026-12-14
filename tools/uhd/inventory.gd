extends SceneTree
## Inventory the arena builders and actual spawned assets with the base pack off.
## godot --headless --path . -s res://tools/uhd/inventory.gd -- --out=/absolute/inventory.json


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out_path := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
	if out_path.is_empty():
		push_error("Pass --out=/absolute/inventory.json")
		quit(1)
		return
	var match_script := load("res://scripts/core/match.gd") as GDScript
	var scenes: Array = match_script.get_script_constant_map()["ARENAS"]
	var arenas: Array[Dictionary] = []
	for entry: Dictionary in scenes:
		var scene := load(entry["path"]) as PackedScene
		var arena := scene.instantiate() as Node3D
		arena.set("bake_navigation", false)
		root.add_child(arena)
		var models: Dictionary = {}
		var materials: Dictionary = {}
		var meshes := {"Geometry": 0, "Decor": 0, "Gameplay objects": 0}
		var unresolved: Array[String] = []
		_scan(arena, "Gameplay objects", models, materials, meshes, unresolved)
		arenas.append({
			"name": entry["name"], "scene": entry["path"], "builder": arena.get_script().resource_path,
			"mesh_instances": meshes, "spawn_count": (arena.get("spawn_points") as Array).size(),
			"models": models, "materials": materials, "unresolved_samples": unresolved,
		})
		arena.queue_free()
		await process_frame
	var scopes := {
		"lobby": "res://scripts/ui/main_menu.gd",
		"workbench": "res://scripts/ui/garage_workbench.gd",
		"heroes and cosmetics": "res://scripts/effects/character_model.gd",
		"first-person arms": "res://scripts/player/player.gd",
		"blasters and foam bat": "res://scripts/effects/blaster_model.gd",
		"elemental pickups": "res://scripts/systems/elemental_pickup.gd",
		"dart visuals": "res://scripts/combat/dart_projectile.gd",
		"combat effects": "res://scripts/effects/combat_fx.gd",
		"weather effects": "res://scripts/systems/weather_effects.gd",
	}
	var shared: Dictionary = {}
	var references := RegEx.new()
	references.compile('"(res://assets/[^"\n]+)"')
	for scope: String in scopes:
		var source_path: String = scopes[scope]
		var assets: Array[String] = []
		for match_result: RegExMatch in references.search_all(FileAccess.get_file_as_string(source_path)):
			var path := match_result.get_string(1)
			if path not in assets:
				assets.append(path)
		shared[scope] = {"builder": source_path, "direct_asset_references": assets}
	var out := FileAccess.open(out_path, FileAccess.WRITE)
	if out == null:
		push_error("Unable to write " + out_path)
		quit(1)
		return
	out.store_string(JSON.stringify({"arenas": arenas, "shared_scopes": shared}, "  ") + "\n")
	out.close()
	print("Mapped %d arenas and %d shared presentation scopes" % [arenas.size(), shared.size()])
	root.get_node("Sfx").call("quit_game")


func _scan(node: Node, scope: String, models: Dictionary, materials: Dictionary,
		meshes: Dictionary, unresolved: Array[String]) -> void:
	if node.name == &"Geometry" or node.name == &"Decor":
		scope = String(node.name)
	if not node.scene_file_path.is_empty():
		models[node.scene_file_path] = int(models.get(node.scene_file_path, 0)) + 1
	var instance := node as MeshInstance3D
	if instance != null and instance.mesh != null:
		meshes[scope] += 1
		for slot in instance.mesh.get_surface_count():
			var material := instance.get_active_material(slot)
			if material == null:
				if unresolved.size() < 30:
					unresolved.append("%s slot %d" % [node.get_path(), slot])
				continue
			var tag := material.get_class()
			if not material.resource_name.is_empty():
				tag += " " + material.resource_name
			if material is ShaderMaterial and material.shader != null:
				tag += " " + material.shader.resource_path
			materials[tag] = int(materials.get(tag, 0)) + 1
	for child: Node in node.get_children():
		_scan(child, scope, models, materials, meshes, unresolved)
