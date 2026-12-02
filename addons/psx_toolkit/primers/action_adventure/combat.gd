class_name PSXAdventureCombat
extends PSXAdventureModule
signal attack_started(charged: bool)
@export var damage := 1
@export var charged_damage := 3
@export var reach := 27.0
@export var charged_reach := 37.0
@export var swing_duration := 0.18
@export var recovery := 0.13
@export var charge_seconds := 0.65
@export var charge_enabled := true
var swing_left := 0.0
var cooldown := 0.0
var charge := 0.0
var holding := false
var charged_swing := false
var struck := {}
func tick(delta: float, frame: Dictionary) -> void:
	var weapon: PSXItem = actor.inventory.equipped(&"weapon")
	if weapon != null and weapon.behavior is PSXAdventureWeapon:
		var stats: PSXAdventureWeapon = weapon.behavior
		damage = stats.damage
		charged_damage = stats.charged_damage
		reach = stats.reach
		charged_reach = stats.charged_reach
		charge_seconds = stats.charge_seconds
	cooldown = maxf(0, cooldown - delta)
	if holding and frame.get("primary_down", false): charge += delta
	if swing_left > 0:
		swing_left = maxf(0, swing_left - delta)
		hit(charged_damage if charged_swing else damage, charged_reach if charged_swing else reach, struck, "charged" if charged_swing else "sword")
func press() -> void:
	if not enabled or cooldown > 0 or actor.movement.height > 0: return
	holding = true
	charge = 0
	_swing(false)
func release() -> void:
	if holding and charge_enabled and charge >= charge_seconds and cooldown <= 0: _swing(true)
	holding = false
	charge = 0
func _swing(charged: bool) -> void:
	charged_swing = charged
	swing_left = swing_duration
	cooldown = swing_duration + recovery
	struck.clear()
	actor.movement.running = false
	attack_started.emit(charged)
func hit(amount: int, distance: float, already_hit: Dictionary, kind: String) -> void:
	if not enabled: return
	for target in actor.get_tree().get_nodes_in_group("adv_damageable"):
		if target == actor or not target.has_method("receive_hit") or already_hit.has(target): continue
		var offset: Vector2 = target.global_position - actor.global_position
		if offset.length() > distance + 6 or (offset.length() > 6 and offset.normalized().dot(actor.facing) < 0.3): continue
		if not actor.can_reach(target.global_position): continue
		if target.receive_hit(amount, actor, kind): already_hit[target] = true
func busy() -> bool:
	return swing_left > 0
func cancel_action() -> void:
	holding = false
	charge = 0
	swing_left = 0
