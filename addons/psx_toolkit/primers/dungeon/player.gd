class_name PSXDungeonPlayer
extends PSXFPSPlayer
var regen_wait := 0.0
var spell_clock := 0.0
var swing_left := 0.0
func state() -> Dictionary:
	var psx := get_node("/root/PSX")
	if not psx.game_state.has("dungeon"): psx.game_state.dungeon = {"mana": profile.maximum_mana, "stamina": profile.maximum_stamina, "level": 1, "xp": 0}
	return psx.game_state.dungeon
func maximum_mana() -> int: return profile.maximum_mana + (int(state().level) - 1) * profile.mana_per_level
func _ready() -> void:
	super._ready(); health.maximum = profile.maximum_health + (int(state().level) - 1) * profile.health_per_level; health.current = health.maximum
func _physics_process(delta: float) -> void:
	var locked: bool = dead or get_node("/root/PSX").player_locked or paused
	super._physics_process(delta)
	if locked: return
	swing_left = maxf(0, swing_left - delta)
	var view := cameras.shoulder.get_node_or_null("ViewWeapon") as Node3D
	if view != null:
		view.rotation.z = -0.85 if aiming else sin(swing_left / 0.3 * PI) * 1.2
		view.position.y = 0.12 if aiming else 0.0
	regen_wait = maxf(0, regen_wait - delta); spell_clock = maxf(0, spell_clock - delta)
	if regen_wait <= 0 and not aiming: state().stamina = minf(profile.maximum_stamina, float(state().stamina) + profile.stamina_regeneration * delta)
	if not release_required and Input.is_action_just_pressed("dg_cast"): equipment.use_ability()
func cast_spell(spell: PSXDungeonSpell) -> bool:
	if dead or paused or get_node("/root/PSX").player_locked or spell_clock > 0: return false
	if state().mana < spell.mana_cost: message.emit("Not enough mana"); return false
	state().mana -= spell.mana_cost; spell_clock = spell.cooldown_seconds
	var bolt := preload("res://addons/psx_toolkit/primers/dungeon/bolt.gd").new(); bolt.source = self; bolt.direction = cameras.direction(); bolt.speed = spell.projectile_speed; bolt.damage = spell.damage + int(state().level) - 1; bolt.tint = spell.tint
	get_parent().add_child(bolt); bolt.global_position = cameras.shoulder.global_position + cameras.direction() * 0.2
	return true
func cycle_weapon(step: int) -> void: inventory.cycle_ability(step)
func receive_hit(amount: int, source: Node = null) -> bool:
	if dead or health.invulnerability > 0 or get_node("/root/PSX").player_locked: return false
	if aiming and source is Node3D and facing.dot((source.global_position - global_position).normalized()) > 0.25 and state().stamina >= profile.block_cost:
		state().stamina -= profile.block_cost; regen_wait = profile.regeneration_delay; amount = maxi(1, roundi(amount * (1.0 - profile.block_reduction))); message.emit("Blocked")
	return super.receive_hit(amount, source)
func gain_experience(amount: int) -> void:
	state().xp = int(state().xp) + amount
	while state().level < 99 and state().xp >= profile.experience_per_level * int(state().level):
		state().xp -= profile.experience_per_level * int(state().level); state().level += 1
		health.maximum += profile.health_per_level; health.current = mini(health.maximum, health.current + profile.health_per_level); state().mana = maximum_mana(); message.emit("Level %d / health and mana increased" % int(state().level))
func validate_player_save(data: Dictionary) -> String:
	var error := super.validate_player_save(data)
	if not error.is_empty(): return error
	var saved = data.get("game_state", {}).get("dungeon")
	if not saved is Dictionary: return "Missing dungeon progression."
	for key in ["mana", "stamina", "level", "xp"]:
		var value = saved.get(key)
		if not (value is int or value is float) or not is_finite(value) or value < 0: return "Invalid dungeon progression."
		if key != "stamina" and value != floor(value): return "Invalid dungeon progression."
	if saved.level < 1 or saved.level > 99 or saved.stamina > profile.maximum_stamina or saved.mana > profile.maximum_mana + (saved.level - 1) * profile.mana_per_level: return "Dungeon resources exceed their limits."
	return ""
