class_name PSXAdventureEnemyBrain
extends PSXAdventureModule
signal phase_changed(index: int)
@export var phases: Array[PSXAdventureBossPhase] = []
@export var detection_radius := 210.0
@export var vulnerable_only_in_recovery := false
var state := "idle"
var remaining := 0.3
var phase_index := 0
var aim := Vector2.DOWN
var projectile_script = preload("res://addons/psx_toolkit/primers/action_adventure/projectile.gd")
func tick(delta: float, _frame: Dictionary) -> void:
	if phases.is_empty() or actor.health.current <= 0: return
	var player := actor.get_tree().get_first_node_in_group("psx_player") as PSXAdventurePlayer
	if player == null or player.dead: return
	var index := 0
	var ratio: float = float(actor.health.current) / actor.health.maximum
	for i in phases.size():
		if ratio <= phases[i].at_health_ratio: index = i
	if index != phase_index:
		phase_index = index
		phase_changed.emit(index)
	var phase := phases[phase_index]
	actor.health.vulnerable = not vulnerable_only_in_recovery or state == "recover"
	if actor.global_position.distance_to(player.global_position) > detection_radius and state == "idle": return
	remaining -= delta
	match state:
		"idle":
			if remaining <= 0: _windup(player, phase)
		"windup":
			if remaining <= 0:
				state = "dash"
				remaining = phase.dash_seconds
		"dash":
			actor.velocity = aim * phase.speed
			actor.move_and_slide()
			if actor.global_position.distance_to(player.global_position) < 22: player.receive_hit(phase.contact_damage, actor)
			if remaining <= 0 or actor.get_slide_collision_count() > 0:
				state = "recover"
				remaining = phase.recovery_seconds
				_burst(phase)
		"recover":
			if remaining <= 0: _windup(player, phase)
	actor.queue_redraw()
func _windup(player: Node2D, phase: PSXAdventureBossPhase) -> void:
	state = "windup"
	remaining = phase.windup_seconds
	aim = actor.global_position.direction_to(player.global_position)
func _burst(phase: PSXAdventureBossPhase) -> void:
	for index in phase.projectile_count:
		var shot := projectile_script.new()
		shot.position = actor.global_position
		shot.direction = Vector2.RIGHT.rotated(TAU * index / phase.projectile_count)
		shot.speed = phase.projectile_speed
		shot.source = actor
		actor.get_tree().current_scene.add_child(shot)
