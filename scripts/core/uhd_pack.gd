extends Node
## Installs official texture bundles and mounts the selected pack once per launch.

const TRUST := preload("res://scripts/core/uhd_trust.gd")
const PACK_ID := "dartstorm-uhd-showcase"
const SCHEMA := 1
const PACK_FILE := "dartstorm-uhd.pck"
const MANIFEST_FILE := "manifest.json"
const SIGNATURE_FILE := "manifest.sig"
const INSTALL_ROOT := "user://uhd"
const MAX_PACK_BYTES := 500 * 1024 * 1024
const MAX_MANIFEST_BYTES := 16 * 1024

var active_slot: String = ""
var startup_error: String = ""
var installing: bool = false
var _textures: Dictionary = {}
var _install_thread: Thread


func is_supported() -> bool:
	return (OS.has_feature("windows") or OS.has_feature("linux")) \
		and not OS.has_feature("dedicated_server") and DisplayServer.get_name() != "headless" \
		and RenderingServer.get_current_rendering_method() == "forward_plus"


func active() -> bool:
	return not active_slot.is_empty()


func has_install(slot: String) -> bool:
	return _valid_slot(slot) and FileAccess.file_exists(_installed_dir(slot).path_join(PACK_FILE))


func activate(slot: String) -> void:
	if active():
		return
	if not has_install(slot):
		startup_error = "Pack missing. Import it again."
		return
	var directory := _installed_dir(slot)
	var result := _inspect(directory, true)
	if result.has("error"):
		startup_error = result["error"]
		return
	var path := directory.path_join(PACK_FILE)
	if not ProjectSettings.load_resource_pack(path, false):
		startup_error = "Pack could not be opened. Import it again."
		return
	for key: String in result["textures"]:
		var resource_path := _texture_path(key)
		if not ResourceLoader.exists(resource_path, "Texture2D"):
			startup_error = "Pack textures are incomplete. Import it again."
			_textures.clear()
			return
		_textures[key] = resource_path
	active_slot = slot


func texture(key: String, fallback: Texture2D = null) -> Texture2D:
	if _textures.has(key):
		var resource := ResourceLoader.load(_textures[key], "Texture2D") as Texture2D
		if resource != null:
			return resource
	return fallback


func install(source_file: String) -> Dictionary:
	if not is_supported() or installing:
		return {"error": "UHD import is unavailable."}
	installing = true
	_install_thread = Thread.new()
	var started := _install_thread.start(_stage_install.bind(source_file))
	if started != OK:
		_install_thread = null
		installing = false
		return {"error": "Could not start UHD import."}
	while _install_thread.is_alive():
		await get_tree().process_frame
	var result: Dictionary = _install_thread.wait_to_finish()
	_install_thread = null
	installing = false
	return result


func _exit_tree() -> void:
	if _install_thread != null:
		var abandoned: Dictionary = _install_thread.wait_to_finish()
		discard(abandoned.get("slot", ""))


func discard(slot: String) -> void:
	if _valid_slot(slot) and slot != active_slot:
		_remove_install(_installed_dir(slot))


## All filesystem work for import stays off the UI thread. The caller commits
## the returned slot only after every copied file has been validated.
static func _stage_install(source_file: String) -> Dictionary:
	if source_file.get_file() != PACK_FILE:
		return {"error": "Select dartstorm-uhd.pck from the extracted release."}
	var source_dir := source_file.get_base_dir()
	var result := _inspect(source_dir, false)
	if result.has("error"):
		return result
	var slot := Crypto.new().generate_random_bytes(16).hex_encode()
	var destination := _installed_dir(slot)
	if DirAccess.make_dir_recursive_absolute(destination) != OK:
		return {"error": "Could not create the UHD install folder."}
	for filename: String in [PACK_FILE, MANIFEST_FILE, SIGNATURE_FILE]:
		if DirAccess.copy_absolute(source_dir.path_join(filename), destination.path_join(filename)) != OK:
			_remove_install(destination)
			return {"error": "Could not copy the UHD pack. Check free disk space."}
	result = _inspect(destination, true)
	if result.has("error"):
		_remove_install(destination)
		return result
	return {"slot": slot}


static func _inspect(directory: String, verify_pack: bool) -> Dictionary:
	var manifest := _read_small_file(directory.path_join(MANIFEST_FILE), MAX_MANIFEST_BYTES)
	var signature := _read_small_file(directory.path_join(SIGNATURE_FILE), 1024)
	if manifest.is_empty() or signature.is_empty():
		return {"error": "Extract the PCK, manifest and signature into one folder."}
	var crypto := Crypto.new()
	var manifest_hash := HashingContext.new()
	manifest_hash.start(HashingContext.HASH_SHA256)
	manifest_hash.update(manifest)
	var key := CryptoKey.new()
	if key.load_from_string(TRUST.PUBLIC_KEY, true) != OK \
			or not crypto.verify(HashingContext.HASH_SHA256, manifest_hash.finish(), signature, key):
		return {"error": "The UHD pack signature is invalid."}
	var value: Variant = JSON.parse_string(manifest.get_string_from_utf8())
	if not value is Dictionary:
		return {"error": "The UHD pack manifest is invalid."}
	var info: Dictionary = value
	if info.get("id") != PACK_ID or info.get("schema") != SCHEMA \
			or info.get("renderer") != "forward_plus" or info.get("platforms") != ["windows", "linux"]:
		return {"error": "This UHD pack needs a different game version."}
	var path := directory.path_join(PACK_FILE)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 1 or file.get_length() > MAX_PACK_BYTES \
			or file.get_length() != info.get("bytes"):
		return {"error": "The UHD pack file is missing or incomplete."}
	file.close()
	if verify_pack and FileAccess.get_sha256(path) != info.get("sha256"):
		return {"error": "The UHD pack checksum failed. Download it again."}
	var textures: Variant = info.get("textures")
	if not textures is Array or textures.is_empty():
		return {"error": "The UHD pack texture list is missing."}
	for texture_key: Variant in textures:
		if not texture_key is String or not texture_key.is_valid_ascii_identifier():
			return {"error": "The UHD pack texture list is invalid."}
	return info


static func _read_small_file(path: String, max_bytes: int) -> PackedByteArray:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > max_bytes:
		return PackedByteArray()
	return file.get_buffer(file.get_length())


static func _texture_path(key: String) -> String:
	return "res://uhd/%s.png" % key


static func _installed_dir(slot: String) -> String:
	return INSTALL_ROOT.path_join(slot)


static func _valid_slot(slot: String) -> bool:
	if slot.length() != 32:
		return false
	for digit: String in slot:
		if not "0123456789abcdef".contains(digit):
			return false
	return true


static func _remove_install(directory: String) -> void:
	for filename: String in [PACK_FILE, MANIFEST_FILE, SIGNATURE_FILE]:
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
