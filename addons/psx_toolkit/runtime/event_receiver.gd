class_name PSXEventReceiver
extends Node
## Configure a timeline event response in the Inspector; no custom script required.
signal activated(payload: Dictionary)
enum Response { SIGNAL_ONLY, PLAY_ANIMATION, SHOW_TARGET, HIDE_TARGET, SET_FLAG }
@export var event_name: StringName = &""
@export var response: Response = Response.PLAY_ANIMATION
@export_node_path("AnimationPlayer", "Node2D", "Node3D") var target: NodePath
@export var animation_name: StringName = &""
@export var flag_name: StringName = &""
@export var flag_value: bool = true

func _ready() -> void:
	var director := get_node_or_null("/root/PSX")
	if director != null:
		director.event_requested.connect(_receive)

func _receive(key: StringName, payload: Dictionary) -> void:
	if key != event_name:
		return
	activated.emit(payload)
	var node := get_node_or_null(target)
	match response:
		Response.PLAY_ANIMATION:
			if node is AnimationPlayer and node.has_animation(animation_name):
				node.play(animation_name)
			else:
				push_warning("PSXEventReceiver: animation target/clip missing for " + event_name)
		Response.SHOW_TARGET, Response.HIDE_TARGET:
			if node is Node2D or node is Node3D:
				node.visible = response == Response.SHOW_TARGET
		Response.SET_FLAG:
			get_node("/root/PSX").set_flag(flag_name, flag_value)
