class_name PSXFPSCamera
extends PSXAction3DCamera
func snap() -> void:
	yaw = atan2(actor.facing.x, actor.facing.z); pitch = 0
	fixed = shoulder; track(0)
func track(_delta: float) -> void:
	var config := actor.profile as PSXFPSProfile
	shoulder.global_position = actor.global_position + Vector3.UP * config.eye_height
	shoulder.look_at(shoulder.global_position + direction(), Vector3.UP)
	shoulder.fov = config.zoom_field_of_view if actor.aiming else config.field_of_view
	var model := shoulder.get_node_or_null("ViewWeapon")
	if model != null: model.visible = config.show_view_weapon and actor.combat.weapon() != null and not actor.dead and not get_node("/root/PSX").player_locked
	shoulder.make_current()
