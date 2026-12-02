class_name PSXAdventureMovement
extends PSXAdventureModule
signal jumped()
signal landed()
signal tackled()
@export var walk_speed := 70.0
@export var run_speed := 118.0
@export var jump_impulse := 135.0
@export var gravity := 370.0
@export var tackle_speed := 190.0
@export var tackle_duration := 0.26
@export var tackle_damage := 2
@export var tackle_cooldown := 0.45
@export var jump_enabled := true
@export var run_enabled := true
@export var tackle_enabled := true
var running := false
var height := 0.0
var vertical_speed := 0.0
var tackle_left := 0.0
var cooldown := 0.0
var tackle_direction := Vector2.DOWN
var struck := {}

func tick(delta: float, frame: Dictionary) -> void:
	cooldown = maxf(0, cooldown - delta)
	var direction: Vector2 = frame.get("move", Vector2.ZERO)
	if direction.length() < 0.15: running = false
	if run_enabled and frame.get("run", Vector2.ZERO) != Vector2.ZERO and direction.length() > 0.15: running = true
	if height > 0 or vertical_speed > 0:
		height = maxf(0, height + vertical_speed * delta)
		vertical_speed -= gravity * delta
		if height == 0:
			vertical_speed = 0
			landed.emit()
	# Layer 3 is for low obstacles only. Solid walls always block jumping.
	actor.set_collision_mask_value(3, height < 8)
	if tackle_left > 0:
		tackle_left = maxf(0, tackle_left - delta)
		actor.velocity = tackle_direction * tackle_speed
		actor.move_and_slide()
		actor.combat.hit(tackle_damage, 22, struck, "tackle")
		if actor.get_slide_collision_count() > 0: tackle_left = 0
		return
	if direction.length() > 0.15: actor.facing = direction.normalized()
	var speed := run_speed if running else walk_speed
	if actor.combat.busy(): speed *= 0.4
	actor.velocity = direction.limit_length() * speed
	actor.move_and_slide()

func jump() -> bool:
	if not enabled or not jump_enabled or height > 0 or tackle_left > 0: return false
	vertical_speed = jump_impulse
	height = 0.1
	running = false
	jumped.emit()
	return true

func tackle() -> bool:
	if not enabled or not tackle_enabled or not running or height > 0 or cooldown > 0: return false
	tackle_direction = actor.facing
	tackle_left = tackle_duration
	cooldown = tackle_duration + tackle_cooldown
	running = false
	struck.clear()
	actor.combat.cancel_action()
	tackled.emit()
	return true

func cancel_action() -> void:
	running = false
	tackle_left = 0
	actor.velocity = Vector2.ZERO
