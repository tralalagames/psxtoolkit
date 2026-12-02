extends CharacterBody3D
@export var speed: float = 3.0
@export var turn_speed: float = 2.8
@export_enum("Tank", "Camera relative") var control_style: int = 0

func _physics_process(delta: float) -> void:
	var director := get_node_or_null("/root/PSX")
	if director != null and director.player_locked:
		velocity = Vector3.ZERO
		return
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	input += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	input = input.limit_length()
	var movement := Vector3.ZERO
	if control_style == 0:
		rotate_y(-input.x * turn_speed * delta)
		movement = global_basis.z * input.y
	else:
		var camera := get_viewport().get_camera_3d()
		if camera != null:
			var right := camera.global_basis.x
			var forward := camera.global_basis.z
			right.y = 0
			forward.y = 0
			movement = (right.normalized() * input.x + forward.normalized() * input.y).limit_length()
	velocity.x = movement.x * speed
	velocity.z = movement.z * speed
	velocity.y -= 20.0 * delta
	move_and_slide()
