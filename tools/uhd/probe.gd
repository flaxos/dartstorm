extends SceneTree
## Exercises manual import, restart selection and the actual loaded material.
## Uses the normal settings store, so run with isolated XDG_DATA_HOME or APPDATA.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := root.get_node("GameSettings")
	var service := root.get_node("UhdPack")
	var expected := ""
	var import_error := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--import-pack="):
			import_error = await settings.call("install_uhd_pack", arg.trim_prefix("--import-pack="))
		elif arg.begins_with("--next="):
			settings.set("uhd_pack_enabled", arg == "--next=on")
			if settings.call("save_settings") != OK:
				push_error("Could not save test setting")
				quit(1)
				return
		elif arg.begins_with("--expect="):
			expected = arg.trim_prefix("--expect=")
	var active: bool = service.call("active")
	var installed: bool = service.call("has_install", settings.get("uhd_pack_slot"))
	var texture := service.call("texture", "timber_albedo") as Texture2D
	var state := "active" if active else ("installed" if installed else "missing")
	var startup_error: String = service.get("startup_error")
	print("UHD_PROBE ", JSON.stringify({"state": state, "startup_error": startup_error,
			"import_error": import_error, "texture": [texture.get_width(), texture.get_height()] if texture else []}))
	if not expected.is_empty() and expected != state:
		push_error("Expected UHD state %s, got %s" % [expected, state])
		quit(1)
		return
	root.get_node("Sfx").call("quit_game")
