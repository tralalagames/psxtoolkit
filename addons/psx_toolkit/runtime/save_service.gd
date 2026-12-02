extends Node
## Versioned JSON only; runtime objects/resources are resolved from authored paths.
signal saved(slot: int)
signal loaded(slot: int)
const VERSION := 2
const MAX_BYTES := 4 * 1024 * 1024
var profile: PSXSaveProfile = PSXSaveProfile.new()
var storage_root := "user://saves"
var room_states: Dictionary = {}
var play_seconds := 0.0
var busy := false
var menu: CanvasLayer
var director: Node
var _game_sessions := {}

func select_game(next: PSXSaveProfile) -> void:
	if next == null: return
	if profile.game_id != next.game_id:
		_game_sessions[profile.game_id] = _session_snapshot()
		if _game_sessions.has(next.game_id): _restore_session(_game_sessions[next.game_id])
		else:
			_clear_session()
	profile = next

## Start a fresh run for this profile while keeping its on-disk slots.
func start_new_game(next: PSXSaveProfile) -> void:
	if next == null: return
	select_game(next)
	_clear_session()

func _clear_session() -> void:
	_restore_session({"inventory": {}, "catalog": {}, "equipment": {}, "abilities": [], "flags": {}, "awards": {}, "rooms": {}, "play_seconds": 0.0})

func _ready() -> void:
	director = get_parent()
	menu = preload("res://addons/psx_toolkit/runtime/save_menu.gd").new()
	menu.service = self
	add_child(menu)

func _process(delta: float) -> void:
	if not busy and not director.player_locked and get_tree().get_first_node_in_group("psx_player") != null:
		play_seconds += delta

func open_menu(actor: Node = null, description := "", load_only := false) -> bool:
	if busy or menu.is_open or director.running or director._item_busy or director.transitions.busy or director.player_locked: return false
	if not load_only and (actor == null or not actor.has_method("save_block_reason") or not actor.save_block_reason().is_empty()): return false
	menu.open(actor, description, load_only)
	return true

func slot_path(slot: int) -> String:
	return storage_root.path_join(profile.game_id).path_join("slot_%02d.json" % slot)

func _slot_error(slot: int) -> String:
	var error := profile.validate()
	if not error.is_empty(): return error
	return "Invalid save slot." if slot < 1 or slot > profile.slot_count else ""

func capture_room() -> void:
	var room := get_tree().current_scene
	if room == null or room.scene_file_path.is_empty(): return
	var state := {}
	for node in get_tree().get_nodes_in_group("psx_save_state"):
		if room.is_ancestor_of(node) and node.has_method("capture_save_state"):
			state[str(room.get_path_to(node))] = node.capture_save_state()
	room_states[room.scene_file_path] = state

func restore_room() -> void:
	var room := get_tree().current_scene
	if room == null: return
	var state: Dictionary = room_states.get(room.scene_file_path, {})
	for node in get_tree().get_nodes_in_group("psx_save_state"):
		if room.is_ancestor_of(node) and node.has_method("restore_save_state"):
			var path := str(room.get_path_to(node))
			if state.has(path): node.restore_save_state(state[path])
	# Pressure flags are derived from restored objects, not stale serialized flags.
	for node in get_tree().get_nodes_in_group("adv_plate"): node.refresh()
	for node in get_tree().get_nodes_in_group("adv_gate"): node.refresh()

func save_slot(slot: int, actor: Node, chapter: String, overwrite := false) -> Dictionary:
	var error := _slot_error(slot)
	if not error.is_empty(): return _failure(error)
	if busy or director.running or director._item_busy or director.transitions.busy: return _failure("Wait for the current action to finish.")
	if not is_instance_valid(actor) or not actor.has_method("capture_player_save"): return _failure("Player has no save adapter.")
	var blocked: String = actor.save_block_reason()
	if not blocked.is_empty(): return _failure(blocked)
	var path := slot_path(slot)
	if not overwrite and (FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")):
		return _failure("This slot already contains a save. Confirm overwrite first.")
	var room := get_tree().current_scene
	if room == null or room.scene_file_path.is_empty(): return _failure("The room must be saved as a scene first.")
	var catalog := {}
	for id in director.item_catalog:
		var item: PSXItem = director.item_catalog[id]
		if item.resource_path.is_empty(): return _failure("Save item definitions as resources first: " + str(id))
		catalog[str(id)] = item.resource_path
	capture_room()
	var data := {
		"version": VERSION, "game_id": profile.game_id,
		"saved_at": int(Time.get_unix_time_from_system()), "play_seconds": int(play_seconds),
		"chapter": chapter, "room": room.scene_file_path,
		"room_title": str(room.get("title")) if room.get("title") != null else str(room.name),
		"inventory": director.inventory.duplicate(true), "catalog": catalog,
		"equipment": director.equipment_slots.duplicate(true), "abilities": director.ability_order.duplicate(),
		"flags": director.flags.duplicate(true), "awards": director.granted_awards.duplicate(true),
		"rooms": room_states.duplicate(true), "game_state": director.game_state.duplicate(true)
	}
	data.merge(actor.capture_player_save(), true)
	# Validate the JSON representation (including extension data) before touching disk.
	var payload := JSON.stringify(data)
	var decoded = JSON.parse_string(payload)
	error = _validate(decoded)
	if not error.is_empty(): return _failure(error)
	var prepared := _prepare(decoded)
	if not prepared.ok: return prepared
	busy = true
	var result := _write(path, payload)
	busy = false
	if result.ok: saved.emit(slot)
	return result

func inspect_slot(slot: int) -> Dictionary:
	var error := _slot_error(slot)
	if not error.is_empty(): return {"status": "invalid", "error": error}
	var path := slot_path(slot)
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"): return {"status": "empty"}
	var primary := _read(path)
	if primary.ok: return {"status": "ready", "data": primary.data, "backup": false}
	var backup := _read(path + ".bak")
	if backup.ok: return {"status": "ready", "data": backup.data, "backup": true, "error": primary.error}
	return {"status": "invalid", "error": primary.error}

func load_slot(slot: int) -> Dictionary:
	if busy or director.running or director._item_busy or director.transitions.busy or menu.is_open:
		return _failure("Close the current menu or action before loading.")
	var info := inspect_slot(slot)
	if info.status != "ready": return _failure(info.get("error", "This slot is empty."))
	var data: Dictionary = info.data
	var prepared := _prepare(data)
	if not prepared.ok: return prepared
	busy = true
	var previous_lock: bool = director.player_locked
	director.player_locked = true
	director._cancelled = false
	var transition := PSXTransition.new()
	transition.duration = 0.3
	await director.transitions.cover(transition)
	# Scene validation and all resource resolution happen before mutation.
	var old := _session_snapshot()
	_apply(data, prepared.catalog)
	var error := get_tree().change_scene_to_packed(prepared.scene)
	if error != OK:
		_restore_session(old)
		await director.transitions.reveal(transition)
		director.player_locked = previous_lock
		busy = false
		return _failure("Could not open the saved room: " + error_string(error))
	await get_tree().scene_changed
	var actor := get_tree().current_scene.get_node("Player")
	actor.restore_player_save(data)
	restore_room()
	await director.transitions.reveal(transition)
	director.player_locked = previous_lock
	busy = false
	loaded.emit(slot)
	return {"ok": true, "backup": info.backup}

func _session_snapshot() -> Dictionary:
	return {"inventory": director.inventory, "catalog": director.item_catalog, "equipment": director.equipment_slots,
		"abilities": director.ability_order.duplicate(), "flags": director.flags, "awards": director.granted_awards,
		"rooms": room_states, "play_seconds": play_seconds, "game_state": director.game_state}

func _restore_session(data: Dictionary) -> void:
	director.inventory = data.inventory
	director.item_catalog = data.catalog
	director.equipment_slots = data.equipment
	director.ability_order.assign(data.abilities)
	director.flags = data.flags
	director.granted_awards = data.awards
	room_states = data.rooms
	director.game_state = data.get("game_state", {})
	play_seconds = data.play_seconds

func _apply(data: Dictionary, catalog: Dictionary) -> void:
	director.inventory = {}
	for id in data.inventory: director.inventory[StringName(id)] = int(data.inventory[id])
	director.item_catalog = catalog
	director.equipment_slots = {}
	for slot in data.equipment: director.equipment_slots[StringName(slot)] = StringName(data.equipment[slot])
	director.ability_order.clear()
	for id in data.abilities: director.ability_order.append(StringName(id))
	director.flags = data.flags.duplicate(true)
	director.granted_awards = data.awards.duplicate(true)
	room_states = data.rooms.duplicate(true)
	director.game_state = data.get("game_state", {}).duplicate(true)
	play_seconds = float(data.play_seconds)

func _prepare(data: Dictionary) -> Dictionary:
	if not ResourceLoader.exists(data.room, "PackedScene"): return _failure("The saved room is missing from this game.")
	var scene = load(data.room)
	if not scene is PackedScene: return _failure("The saved room is not a scene.")
	var probe: Node = scene.instantiate()
	var actor := probe.get_node_or_null("Player")
	var valid := actor != null and actor.has_method("restore_player_save") and actor.get("health") != null and actor.get("inventory") != null
	var starter := str(actor.inventory.starter_grant_key) if valid else ""
	var dimensions := 3 if actor is Node3D else 2
	var adapter_error := ""
	if valid and actor.has_method("validate_player_save"): adapter_error = actor.validate_player_save(data)
	probe.free()
	if not valid: return _failure("The saved room needs a Player save adapter with Health and Inventory components.")
	if int(data.get("dimensions", 2)) != dimensions: return _failure("Saved player dimensions do not match the room.")
	if not adapter_error.is_empty(): return _failure(adapter_error)
	if not data.flags.get(starter, false): return _failure("The save is missing its initial inventory marker.")
	var catalog := {}
	for id in data.catalog:
		if not ResourceLoader.exists(data.catalog[id]): return _failure("Missing item definition: " + str(id))
		var item = load(data.catalog[id])
		if not item is PSXItem or str(item.id) != id: return _failure("An item definition no longer matches: " + str(id))
		catalog[StringName(id)] = item
	for slot in data.equipment:
		var id: String = data.equipment[slot]
		if str(PSXAdventureInventory.slot_for(catalog[StringName(id)])) != slot: return _failure("Equipment slot no longer matches its item: " + slot)
		if slot != "item" and data.inventory.get(id, 0) <= 0: return _failure("Equipped item is not owned: " + id)
	for id in data.abilities:
		if PSXAdventureInventory.slot_for(catalog[StringName(id)]) != &"ability": return _failure("Invalid ability order.")
	return {"ok": true, "catalog": catalog, "scene": scene}

func _read(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null: return _failure("Save file is missing or unreadable.")
	if file.get_length() > MAX_BYTES: return _failure("Save file is too large.")
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK: return _failure("Save file is damaged.")
	var envelope = parser.data
	if not envelope is Dictionary or not envelope.get("payload") is String or not envelope.get("checksum") is String:
		return _failure("Save file is damaged.")
	if envelope.payload.sha256_text() != envelope.checksum: return _failure("Save checksum does not match.")
	if parser.parse(envelope.payload) != OK: return _failure("Save contents are damaged.")
	var data = parser.data
	var error := _validate(data)
	return {"ok": true, "data": data} if error.is_empty() else _failure(error)

func _write(path: String, payload: String) -> Dictionary:
	var parent := path.get_base_dir()
	while not parent.is_empty() and parent != "user:" and parent != "res:":
		if FileAccess.file_exists(parent): return _failure("Cannot create save folder: a file occupies the path.")
		var next := parent.get_base_dir()
		if next == parent: break
		parent = next
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK: return _failure("Cannot create save folder: " + error_string(error))
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null: return _failure("Cannot write save: " + error_string(FileAccess.get_open_error()))
	file.store_string(JSON.stringify({"payload": payload, "checksum": payload.sha256_text()}))
	file.flush()
	error = file.get_error()
	file.close()
	if error != OK or not _read(temp).ok: return _failure("Save write could not be verified; the previous save was kept.")
	# A failed promotion still leaves a recoverable .bak. Never replace a good
	# backup with a corrupt primary during an explicit overwrite/recovery.
	if FileAccess.file_exists(path):
		if _read(path).ok:
			if FileAccess.file_exists(path + ".bak"):
				error = DirAccess.remove_absolute(path + ".bak")
				if error != OK: return _failure("Cannot rotate the save backup.")
			error = DirAccess.rename_absolute(path, path + ".bak")
		else: error = DirAccess.remove_absolute(path)
		if error != OK: return _failure("Cannot replace the previous save.")
	error = DirAccess.rename_absolute(temp, path)
	if error != OK: return _failure("Cannot finish saving. The previous backup is still available.")
	return {"ok": true}

func _validate(data) -> String:
	if not data is Dictionary: return "Save data is not an object."
	if not data.get("game_state", {}) is Dictionary: return "Invalid genre state."
	if data.get("version") != 1 and data.get("version") != VERSION: return "This save uses an unsupported version."
	if data.get("game_id") != profile.game_id: return "This save belongs to another game."
	for field in ["chapter", "room_title", "room"]:
		if not data.get(field) is String or data[field].length() > 2048: return "Invalid save field: " + field
	if not _resource_path(data.room, ["tscn", "scn"]): return "Invalid saved room path."
	for field in ["saved_at", "play_seconds"]:
		if not _integer(data.get(field), 0, 99999999999): return "Invalid time field."
	var dimensions = data.get("dimensions", 2)
	if not _integer(dimensions, 2, 3): return "Invalid player dimensions."
	for field in ["position", "facing"]:
		if not _vector(data.get(field), int(dimensions)): return "Invalid player " + field
	if not data.get("health") is Dictionary: return "Missing player health."
	if not _integer(data.health.get("maximum"), 1, 9999) or not _integer(data.health.get("current"), 1, data.health.maximum): return "Invalid player health."
	for field in ["inventory", "catalog", "equipment", "flags", "awards", "rooms"]:
		if not data.get(field) is Dictionary or data[field].size() > 10000: return "Invalid save field: " + field
	for field in ["flags", "awards"]:
		for key in data[field]:
			if not data[field][key] is bool: return "Invalid progress flag."
	for id in data.catalog:
		if id.is_empty() or not data.catalog[id] is String or not _resource_path(data.catalog[id], ["tres", "res", "tscn", "scn"]): return "Invalid item definition path."
	for id in data.inventory:
		if not data.catalog.has(id) or not _integer(data.inventory[id], 0, 999999999): return "Invalid inventory quantity or unknown item."
	for slot in data.equipment:
		if slot not in ["weapon", "armor", "item", "ability"] or not data.equipment[slot] is String or not data.catalog.has(data.equipment[slot]): return "Invalid equipped item."
	if not data.get("abilities") is Array: return "Invalid ability order."
	var seen := {}
	for id in data.abilities:
		if not id is String or not data.catalog.has(id) or seen.has(id): return "Invalid or repeated ability."
		seen[id] = true
	for path in data.rooms:
		if not _resource_path(path, ["tscn", "scn"]) or not data.rooms[path] is Dictionary: return "Invalid room progress."
		for node_path in data.rooms[path]:
			if node_path.is_empty() or node_path.begins_with("/") or ".." in node_path or not data.rooms[path][node_path] is Dictionary: return "Invalid puzzle object state."
			var state: Dictionary = data.rooms[path][node_path]
			if state.has("position") and not (_vector(state.position) or _vector(state.position, 3)): return "Invalid puzzle object position."
	return ""

static func _resource_path(path: String, extensions: Array) -> bool:
	return path.begins_with("res://") and not ".." in path and path.get_slice("::", 0).get_extension() in extensions
static func _integer(value, minimum: float, maximum: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == floor(value) and value >= minimum and value <= maximum
static func _vector(value, dimensions := 2) -> bool:
	if not value is Array or value.size() != dimensions: return false
	for component in value:
		if not (component is float or component is int) or not is_finite(float(component)) or abs(component) > 1000000: return false
	return true
static func _failure(message: String) -> Dictionary:
	return {"ok": false, "error": message}
