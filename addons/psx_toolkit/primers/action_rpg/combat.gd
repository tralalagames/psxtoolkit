extends PSXHorrorCombat

const RELOAD_SECONDS := 1.65
var reload_left := 0.0

func begin_reload() -> void:
	reload_left = RELOAD_SECONDS
	if actor.visual.has_method("set_reload_phase"): actor.visual.set_reload_phase(0.0, RELOAD_SECONDS)

func tick(delta: float, frame: Dictionary) -> void:
	super.tick(delta, frame)
	if reload_left <= 0: return
	reload_left = maxf(0.0, reload_left - delta)
	if actor.visual.has_method("set_reload_phase"):
		actor.visual.set_reload_phase(1.0 - reload_left / RELOAD_SECONDS, RELOAD_SECONDS)
	if reload_left == 0:
		rounds = capacity()
		actor.message.emit("Reloaded  ·  %d rounds" % rounds)

var rounds: int:
	get:
		return int(get_node("/root/PSX").game_state.get("field_magazine", capacity()))
	set(value):
		get_node("/root/PSX").game_state["field_magazine"] = clampi(value, 0, capacity())

func capacity() -> int:
	return (actor.profile as PSXActionRPGProfile).magazine_capacity

func needs_reload() -> bool:
	return capacity() > 0 and rounds < capacity()

func fire() -> bool:
	if capacity() > 0 and rounds == 0:
		if can_fire() and Input.is_action_just_pressed("sh_fire"):
			actor.message.emit("Magazine empty  ·  use Reload at full CMD")
		return false
	if not super.fire(): return false
	if capacity() > 0: rounds -= 1
	return true

func _shot_effect(start: Vector3, end: Vector3, color: Color, hit: Dictionary) -> void:
	if not actor.visual.has_method("fire_sidearm"):
		super._shot_effect(start, end, color, hit)
		return
	actor.visual.fire_sidearm()
	var enemy := hit.get("collider") as PSXHorrorEnemy
	if enemy != null:
		var spark := preload("res://addons/psx_toolkit/primers/action_rpg/hit_spark.tscn").instantiate() as Node3D
		enemy.add_child(spark)
		var normal: Vector3 = hit.normal
		spark.global_position = hit.position + normal * .035
		if normal.length_squared() > .01:
			spark.global_basis = Basis.looking_at(-normal, Vector3.UP if absf(normal.y) < .95 else Vector3.RIGHT)

func can_fire() -> bool:
	return enabled and reload_left <= 0 and cooldown <= 0 and not actor.dead and not get_node("/root/PSX").player_locked
