class_name PSXAdventureEnemy
extends CharacterBody2D
signal defeated()
@export var health: PSXAdventureHealth
@export var brain: PSXAdventureEnemyBrain
@export var visual: CanvasItem
@export var boss := false
@export var title := "Moss sentinel"
@export var defeated_flag: StringName = &""
var dead := false
func _ready() -> void:
	var director := get_node_or_null("/root/PSX")
	if defeated_flag != &"" and director != null and director.get_flag(defeated_flag):
		queue_free()
		return
	add_to_group("adv_damageable")
	if boss: add_to_group("adv_boss")
	health.setup(self)
	brain.setup(self)
	health.depleted.connect(_defeat)
func _physics_process(delta: float) -> void:
	if dead: return
	var director := get_node_or_null("/root/PSX")
	if director != null and director.player_locked: return
	if health.enabled: health.tick(delta, {})
	if brain.enabled: brain.tick(delta, {})
	if visual != null:
		visual.modulate = Color("ff9780") if health.invulnerability > 0 else (Color("a4b8d0") if not health.vulnerable else Color.WHITE)
func receive_hit(amount: int, source: Node, _kind := "sword") -> bool:
	return health.receive(amount, source) if not dead else false
func _defeat() -> void:
	dead = true
	collision_layer = 0
	collision_mask = 0
	if visual != null: visual.hide()
	var director := get_node_or_null("/root/PSX")
	if director != null and defeated_flag != &"": director.set_flag(defeated_flag, true)
	defeated.emit()
	queue_redraw()
func _draw() -> void:
	if dead or brain == null: return
	if brain.state == "windup":
		draw_line(Vector2.ZERO, brain.aim * 65, Color(1, 0.5, 0.3, 0.6), 4)
		draw_arc(Vector2.ZERO, 17 if boss else 11, 0, TAU, 20, Color("ffc078"), 1)
	elif brain.state == "recover":
		draw_arc(Vector2.ZERO, 18 if boss else 12, 0, TAU, 20, Color("9de3d0"), 1)
