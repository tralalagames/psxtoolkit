extends PSXHorrorEnemy

@export_range(1, 8) var wave := 1
@export var pulse_radius := 0.0
@export var pulse_damage := 24
var warning: MeshInstance3D
var windup := 0.0
var recovery := 1.4
var flash := 0.0

func _ready() -> void:
	super._ready()
	if pulse_radius > 0:
		warning = PSXActionRPGPlayer.ring(pulse_radius, Color("ff975f"))
		add_child(warning)
		warning.position.y = 0.07
		warning.hide()
	activate(false)

func activate(active: bool) -> void:
	visible = active and current > 0
	collision_layer = 4 if visible else 0
	set_physics_process(visible)

func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	var actor := get_parent().get_node("Player") as PSXActionRPGPlayer
	if actor.dead: return
	flash = maxf(0, flash - delta)
	$Carapace.scale = Vector3.ONE * (1 + flash)
	if warning != null:
		recovery -= delta
		var distance := global_position.distance_to(actor.global_position)
		if windup > 0:
			windup -= delta
			warning.visible = fmod(maxf(0, windup), 0.24) < 0.17
			if windup <= 0:
				warning.hide()
				if distance <= pulse_radius: actor.receive_hit(pulse_damage, self)
				recovery = 2.5
			return
		if recovery <= 0 and distance < pulse_radius + 0.4:
			windup = 1.15
			warning.show()
			actor.message.emit("Spindle discharging  ·  move outside the amber ring")
			return
	super._physics_process(delta)

func receive_hit(amount: int, source: Node = null) -> bool:
	var hit := super.receive_hit(amount, source)
	if hit: flash = 0.18
	return hit
