extends SceneTree
## Run in the isolated UHD import project. Only approved texture remaps and
## their desktop imported payloads can enter the PCK.


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Pass the absolute output PCK path.")
		quit(1)
		return
	var packer := PCKPacker.new()
	if packer.pck_start(args[0]) != OK:
		_fail("could not create PCK")
		return
	var files := DirAccess.get_files_at("res://uhd")
	var count := 0
	for name: String in files:
		if not name.ends_with(".png"):
			continue
		var import_path := "res://uhd/" + name + ".import"
		var config := ConfigFile.new()
		if config.load(import_path) != OK:
			_fail("missing import for " + name)
			return
		var payload: String = config.get_value("remap", "path.bptc", config.get_value("remap", "path.s3tc", ""))
		var vram_mode: int = config.get_value("params", "compress/mode", 0)
		var mipmaps: bool = config.get_value("params", "mipmaps/generate", false)
		if not payload.begins_with("res://.godot/imported/") or not payload.ends_with(".ctex") \
				or vram_mode != 2 or not mipmaps:
			_fail("expected mipmapped desktop compression for " + name)
			return
		if packer.add_file(import_path, import_path) != OK or packer.add_file(payload, payload) != OK:
			_fail("could not pack " + name)
			return
		count += 1
	if count == 0 or packer.flush() != OK:
		_fail("could not finalize the PCK")
		return
	print("Packed %d UHD textures" % count)
	quit()


func _fail(reason: String) -> void:
	push_error("UHD packaging failed: " + reason)
	quit(1)
