class_name PSXBrawlerCombat
extends PSXAdventureModule
var cooldown := 0.0
var combo_left := 0.0
var combo := 0
var held: Node2D
func tick(delta: float, _frame: Dictionary) -> void:
	cooldown = maxf(0, cooldown - delta); combo_left = maxf(0, combo_left - delta)
	if combo_left == 0: combo = 0
	if is_instance_valid(held): held.global_position = actor.global_position + actor.facing * 16
func can_act() -> bool: return enabled and not actor.dead and not get_node("/root/PSX").player_locked and cooldown <= 0
func attack() -> bool:
	if not can_act(): return false
	var config := actor.profile as PSXBrawlerProfile
	cooldown = config.attack_interval
	if is_instance_valid(held):
		var target := held; held = null; target.held_by = null; target.receive_hit(config.throw_damage, actor); target.thrown = 0.65; target.velocity = actor.facing * 220; target.stun = 0.9; actor.message.emit("Throw!"); return true
	combo = combo % 3 + 1; combo_left = config.combo_window
	var weapon: PSXItem = actor.inventory.equipped(&"weapon")
	var damage: int = weapon.behavior.damage if weapon != null and weapon.behavior is PSXAdventureWeapon else config.attack_damage
	var reach: float = weapon.behavior.reach if weapon != null and weapon.behavior is PSXAdventureWeapon else 32
	if combo == 3: damage += config.combo_finisher_bonus
	if actor.height > 0: damage += 3; reach += 8
	for target in get_tree().get_nodes_in_group("brawler_target"):
		if not target.available(): continue
		var offset: Vector2 = target.global_position - actor.global_position
		if absf(offset.y) <= config.lane_depth and absf(offset.x) <= reach and offset.x * actor.facing.x >= -4:
			target.receive_hit(damage, actor, actor.facing * (150 if combo == 3 or actor.height > 0 else 30))
	actor.message.emit("Jump kick" if actor.height > 0 else "Combo %d / 3" % combo)
	return true
func grab() -> bool:
	if not can_act() or actor.height > 0 or is_instance_valid(held): return false
	var best: float = actor.profile.grab_range
	for target in get_tree().get_nodes_in_group("brawler_enemy"):
		if not target.available() or target.boss: continue
		var offset: Vector2 = target.global_position - actor.global_position
		if absf(offset.y) <= actor.profile.lane_depth and offset.length() < best:
			best = offset.length(); held = target
	if held == null: return false
	held.held_by = actor; actor.message.emit("Grabbed / J or X to throw"); return true
func special() -> bool:
	if not can_act() or actor.health.current <= actor.profile.special_health_cost: return false
	cancel_action(); cooldown = 0.8; actor.health.current -= actor.profile.special_health_cost; actor.health.invulnerability = 0.7
	for target in get_tree().get_nodes_in_group("brawler_target"):
		if target.available() and target.global_position.distance_to(actor.global_position) < 70: target.receive_hit(actor.profile.special_damage, actor, (target.global_position - actor.global_position).normalized() * 160)
	actor.message.emit("Special / costs health"); return true
func cancel_action() -> void:
	if is_instance_valid(held): held.held_by = null; held.stun = 0.4
	held = null; combo = 0; combo_left = 0
