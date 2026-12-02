class_name PSXHorrorInteraction
extends Node3D
signal completed(actor: Node)
enum Kind { PICKUP, PUZZLE, DOOR, SAVE, STORAGE, NOTE }
@export var kind: Kind = Kind.NOTE
@export var caption := "Inspect"
@export var show_world_label := true
@export_multiline var text := ""
@export_multiline var success_text := ""
@export var item: PSXItem
@export var quantity := 1
@export var required_item: StringName
@export var consume_item := true
@export var required_flags: Array[StringName] = []
@export var completion_flag: StringName
@export_file("*.tscn") var destination: String
@export var chapter := "Chapter 1: The silent ward"
func _ready() -> void: add_to_group("sh_interactable")
func available() -> bool:
	var complete: bool = completion_flag != &"" and get_node("/root/PSX").get_flag(completion_flag)
	return not (complete and kind == Kind.PICKUP)
func _process(_delta: float) -> void:
	if kind == Kind.PICKUP: visible = available()
	var actor := get_tree().get_first_node_in_group("psx_player")
	for child in get_children():
		if child is Label3D:
			var camera := get_viewport().get_camera_3d()
			child.visible = show_world_label and actor != null and camera != null and not actor.aiming and global_position.distance_to(actor.global_position) < 4 and camera.global_position.distance_to(child.global_position) > 3
func activate(actor: Node) -> bool:
	var psx := get_node("/root/PSX")
	if psx.player_locked or actor.aiming or not available(): return false
	for flag in required_flags:
		if not psx.get_flag(flag): actor.message.emit(text if not text.is_empty() else "It is locked."); return false
	if kind == Kind.PUZZLE and completion_flag != &"" and psx.get_flag(completion_flag): actor.message.emit("Already activated."); return false
	if required_item != &"" and actor.inventory.count(required_item) < 1: actor.message.emit(text); return false
	match kind:
		Kind.PICKUP:
			if not actor.inventory.grant(item, quantity): actor.message.emit("Bag or stack full. Use the storage box."); return false
			actor.message.emit("Found %s x%d" % [item.display_name, quantity])
		Kind.PUZZLE:
			if required_item != &"" and consume_item: actor.inventory.consume(required_item)
			actor.message.emit(success_text if not success_text.is_empty() else "Activated: " + caption)
		Kind.DOOR:
			actor.prepare_save_menu()
			psx.enter_adventure_room(destination, actor.profile.transition)
		Kind.SAVE: return psx.saves.open_menu(actor, chapter)
		Kind.STORAGE: get_parent().get_node("HUD").open_storage(); return true
		Kind.NOTE: actor.message.emit(text)
	if completion_flag != &"": psx.set_flag(completion_flag, true)
	completed.emit(actor)
	return true
