@tool
class_name PSXBrawlerEnemy
extends CharacterBody2D
@export var maximum_health := 25
@export var damage := 3
@export var speed := 35.0
@export var boss := false
@export var defeated_flag: StringName
@export var reward: PSXItem
var current := 25
var dead := false
var stun := 0.0
var cooldown := 0.0
var thrown := 0.0
var held_by: Node2D
var throw_hits := {}
func _ready() -> void:
	if Engine.is_editor_hint(): return
	add_to_group("brawler_enemy"); add_to_group("brawler_target"); add_to_group("psx_save_state")
	current = maximum_health; dead = get_node("/root/PSX").get_flag(defeated_flag); visible = not dead
func available() -> bool: return not dead and get_parent().active
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not available() or get_node("/root/PSX").player_locked: return
	z_index = int(global_position.y); cooldown = maxf(0, cooldown - delta)
	if is_instance_valid(held_by): return
	if thrown > 0:
		thrown -= delta; move_and_slide()
		for other in get_tree().get_nodes_in_group("brawler_enemy"):
			if other != self and other.available() and not throw_hits.has(other.get_instance_id()) and other.global_position.distance_to(global_position) < 20:
				throw_hits[other.get_instance_id()] = true; other.receive_hit(10, self, velocity * 0.5)
		queue_redraw(); return
	throw_hits.clear()
	if stun > 0: stun -= delta; velocity = velocity.move_toward(Vector2.ZERO, 300 * delta); move_and_slide(); queue_redraw(); return
	var hero: PSXBrawlerPlayer = get_tree().get_first_node_in_group("psx_player")
	if hero == null or hero.dead: return
	var offset := hero.global_position - global_position
	velocity = offset.normalized() * speed if offset.length() > 20 else Vector2.ZERO
	move_and_slide()
	if absf(offset.x) < (40 if boss else 25) and absf(offset.y) < 14 and cooldown <= 0:
		cooldown = 0.8 if boss else 1.0; hero.receive_hit(damage, self)
	queue_redraw()
func receive_hit(amount: int, source: Node = null, knockback := Vector2.ZERO) -> bool:
	if dead: return false
	current = maxi(0, current - amount); stun = 0.18 if not boss else 0.08; velocity = knockback
	if current == 0:
		dead = true; hide(); collision_layer = 0
		var psx := get_node("/root/PSX")
		if not psx.get_flag(defeated_flag):
			psx.set_flag(defeated_flag, true)
			var hero := get_tree().get_first_node_in_group("psx_player")
			if hero != null and reward != null: hero.inventory.grant(reward, 20 if boss else 5)
	return true
func capture_save_state() -> Dictionary: return {"hp": current}
func restore_save_state(state: Dictionary) -> void:
	current = clampi(int(state.get("hp", maximum_health)), 0, maximum_health); dead = current == 0; visible = not dead; collision_layer = 0 if dead else 4
func _draw() -> void:
	if get_node_or_null("Visual") != null: return
	var tint := Color("c16d78") if not boss else Color("bfa06c")
	draw_rect(Rect2(-10, -29 if stun <= 0 else -12, 20, 26 if stun <= 0 else 10), tint); draw_circle(Vector2(0, -34 if stun <= 0 else -10), 7, Color("d7b493"))
	if boss: draw_rect(Rect2(-17, -47, 34 * float(current) / maximum_health, 3), Color("efcf8d"))
