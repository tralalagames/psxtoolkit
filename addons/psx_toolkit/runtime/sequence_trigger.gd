@tool
extends Node
## Add under an Area2D/Area3D, assign a sequence, then configure in the Inspector.
@export var sequence: PSXSequence
@export var require_interaction: bool = true
@export var once_flag: StringName = &""
@export var required_flag: StringName = &""
@export var required_value: bool = true
var _players: Array[Node] = []

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var area := get_parent()
	if not (area is Area2D or area is Area3D):
		push_warning("SequenceTrigger must be a child of Area2D or Area3D.")
		return
	area.body_entered.connect(_entered)
	area.body_exited.connect(_exited)

func _entered(body: Node) -> void:
	if body.is_in_group("psx_player"):
		_players.append(body)
		if not require_interaction:
			_start()

func _exited(body: Node) -> void:
	_players.erase(body)

func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not require_interaction or _players.is_empty():
		return
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		_start()

func _start() -> void:
	var director := get_node_or_null("/root/PSX")
	if director == null or director.running or sequence == null:
		return
	if once_flag != &"" and director.get_flag(once_flag):
		return
	if required_flag != &"" and director.get_flag(required_flag) != required_value:
		return
	get_viewport().set_input_as_handled()
	# Defer so that entering an automatic trigger cannot change scenes in a physics callback.
	director.call_deferred("play", _with_once_flag())

func _with_once_flag() -> PSXSequence:
	if once_flag == &"":
		return sequence
	# The director must own completion even if the trigger's room is unloaded.
	var copy := sequence.duplicate(true) as PSXSequence
	var mark := PSXStep.new()
	mark.kind = PSXStep.Kind.SET_FLAG
	mark.flag_name = once_flag
	copy.steps.append(mark)
	return copy
