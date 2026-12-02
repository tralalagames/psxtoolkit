class_name PSXSideMotor
extends PSXAdventureModule
var coyote := 0.0
var buffer := 0.0
var extra_used := false
var dash_left := 0.0
var dash_cooldown := 0.0
func tick(delta: float, frame: Dictionary) -> void:
	var tuning: PSXSidePreset = actor.preset
	var grounded: bool = actor.is_on_floor()
	coyote = tuning.coyote_seconds if grounded else maxf(0, coyote - delta)
	buffer = tuning.buffer_seconds if frame.get("jump", false) else maxf(0, buffer - delta)
	dash_cooldown = maxf(0, dash_cooldown - delta)
	if grounded: extra_used = false
	var direction := float(frame.get("move", 0))
	if absf(direction) > 0.15: actor.facing = Vector2(signf(direction), 0)
	actor.velocity.x = move_toward(actor.velocity.x, direction * (tuning.run_speed if frame.get("run", false) else tuning.walk_speed), tuning.acceleration * delta)
	actor.velocity.y = minf(actor.velocity.y + tuning.gravity * delta, 380)
	if buffer > 0 and (coyote > 0 or (not extra_used and actor.inventory.count(tuning.double_jump_item) > 0)):
		extra_used = coyote <= 0
		actor.velocity.y = -tuning.jump_speed
		buffer = 0
		coyote = 0
	if frame.get("jump_up", false) and actor.velocity.y < 0: actor.velocity.y *= tuning.jump_cut
	if dash_left > 0:
		dash_left = maxf(0, dash_left - delta)
		actor.velocity = Vector2(actor.facing.x * 280, 0)
	actor.move_and_slide()
func dash() -> bool:
	if dash_cooldown > 0 or actor.inventory.count(actor.preset.dash_item) <= 0: return false
	dash_left = 0.14
	dash_cooldown = 0.6
	return true
func cancel_action() -> void:
	buffer = 0
	coyote = 0
	dash_left = 0
	if actor != null: actor.velocity = Vector2.ZERO
