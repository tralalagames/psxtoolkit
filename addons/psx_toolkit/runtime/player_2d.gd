extends CharacterBody2D
## Replace this script or its visuals freely; psx_player is the spawn convention.
@export var speed: float = 75.0

func _physics_process(_delta: float) -> void:
	var director := get_node_or_null("/root/PSX")
	if director != null and director.player_locked:
		velocity = Vector2.ZERO
		return
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	direction += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	velocity = direction.limit_length() * speed
	move_and_slide()
