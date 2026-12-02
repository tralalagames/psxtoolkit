class_name PSXAdventurePortal
extends Area2D
@export_file("*.tscn") var destination := ""
@export var required_flag: StringName = &""
@export var profile: PSXTransition
var busy := false
func _ready() -> void:
	body_entered.connect(_enter)
func _enter(body: Node2D) -> void:
	if busy or not body is PSXAdventurePlayer or body.dead: return
	var director := get_node_or_null("/root/PSX")
	if director == null or director.running or director.transitions.busy: return
	if required_flag != &"" and not director.get_flag(required_flag):
		body.message.emit("The way is sealed. Solve the room's puzzle.")
		return
	busy = true
	body.interaction.drop_carried()
	# The persistent director owns the coroutine because this room will be unloaded.
	director.enter_adventure_room(destination, profile)
