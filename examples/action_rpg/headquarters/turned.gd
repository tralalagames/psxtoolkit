extends PSXHorrorEnemy

enum State { RISING, APPROACH, STRIKE, FALLEN }
@export var on_back := false
@onready var motion := find_child("AnimationPlayer", true, false) as AnimationPlayer
var state := State.RISING
var jolt := preload("res://examples/action_rpg/headquarters/upper_body_jolt.gd").new()
var impact_pending := false

# Forward extension in the edited slash, measured in source animation seconds.
const CONTACT := 1.08
const REACH := 1.24

func _ready() -> void:
	super._ready()
	remove_from_group("sh_enemy")
	collision_layer = 0
	motion.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in [&"Stumble", &"Reach"]:
		motion.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	motion.play(&"RiseSupine" if on_back else &"RiseProne", 0, 1.40)
	motion.advance(0)
	jolt.fighter = self
	find_children("*", "Skeleton3D", true, false)[0].add_child(jolt)

func _physics_process(delta: float) -> void:
	var hero: PSXActionRPGPlayer = get_parent().get_node("Player")
	if hero.dead or get_node("/root/PSX").player_locked: return
	motion.advance(delta)
	cooldown = maxf(0, cooldown - delta)
	jolt.time_left = maxf(0, jolt.time_left - delta)
	var offset := (hero.global_position - global_position).slide(Vector3.UP)
	var distance := offset.length()
	match state:
		State.RISING:
			if not motion.is_playing():
				state = State.APPROACH
				if not is_in_group("sh_enemy"): add_to_group("sh_enemy")
				collision_layer = 4
		State.APPROACH:
			var direction := offset.normalized()
			rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), 1 - exp(-7 * delta))
			if distance <= 1.03 and cooldown <= 0 and global_basis.z.dot(direction) > .87:
				state = State.STRIKE
				impact_pending = true
				motion.play(&"Slash", .15, 1.52)
			else:
				var clip := &"Reach" if distance < 2.6 else &"Stumble"
				if motion.current_animation != clip: motion.play(clip, .22)
				velocity = direction * minf(speed, maxf(0, distance - .85) / delta)
				velocity.y = -1
				move_and_slide()
		State.STRIKE:
			if impact_pending and motion.current_animation_position >= CONTACT:
				impact_pending = false
				if distance <= REACH and global_basis.z.dot(offset.normalized()) > .42:
					hero.receive_hit(damage, self)
			if not motion.is_playing():
				state = State.APPROACH
				cooldown = attack_interval
		State.FALLEN:
			if not motion.is_playing(): set_physics_process(false)

func receive_hit(amount: int, _source: Node = null) -> bool:
	if current <= 0 or amount <= 0 or state == State.RISING: return false
	current = maxi(0, current - amount)
	if current == 0:
		state = State.FALLEN
		jolt.time_left = 0
		collision_layer = 0
		remove_from_group("sh_enemy")
		motion.play(&"Death", .12)
	else:
		jolt.time_left = jolt.DURATION
	return true
