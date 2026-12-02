extends Node3D
@export var horror_profile: PSXAction3DProfile
@export var title := "The Remembering Court"
@export var echo_item: PSXItem
const ECHO_FLAG := &"lost_echoes:remembered"
const GATE_FLAG := &"lost_echoes:gate_restored"
var pulse_left := 0.0
var completion_shown := false
var echo_ring: MeshInstance3D
func _enter_tree() -> void:
	get_node("/root/PSX").saves.select_game(horror_profile.save_profile)
func _ready() -> void:
	var hud := preload("res://lost_echoes/prototype/scripts/hud.gd").new()
	hud.name = "HUD"; hud.actor = $Player; add_child(hud)
	var inventory_ui := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new()
	inventory_ui.name = "InventoryUI"; inventory_ui.actor = $Player; inventory_ui.toggle_action = &"sh_inventory"; add_child(inventory_ui)
	$Player.after_spawn()
	echo_ring = MeshInstance3D.new()
	var ring := TorusMesh.new(); ring.inner_radius = 0.68; ring.outer_radius = 0.72; ring.rings = 32; ring.ring_segments = 4
	echo_ring.mesh = ring
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; material.albedo_color = Color(0.55, 0.95, 0.83, 0.6)
	echo_ring.material_override = material; echo_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(echo_ring); echo_ring.hide()
	_sync_past()
	get_node("/root/PSX").flag_changed.connect(_flag_changed)
func _flag_changed(_key: StringName, _value: Variant) -> void: _sync_past()
func _sync_past() -> void:
	var psx := get_node("/root/PSX")
	var opened: bool = psx.get_flag(GATE_FLAG)
	$RestoredLintel.visible = opened
	$Seal.visible = not opened
	$Seal.collision_layer = 0 if opened else 1
	$Seal/Shape.set_deferred("disabled", opened)
	$EchoMemory.visible = not psx.get_flag(ECHO_FLAG) or pulse_left > 0
func _process(delta: float) -> void:
	if echo_ring != null:
		echo_ring.visible = pulse_left > 0
		var radius := (1.0 - clampf(pulse_left / 2.5, 0, 1)) * 5.0 + 0.5
		echo_ring.scale = Vector3(radius, 1, radius)
	if pulse_left > 0:
		pulse_left = maxf(0.0, pulse_left - delta)
		$EchoMemory.position.y = 0.18 + sin(Time.get_ticks_msec() * 0.003) * 0.08
		if pulse_left == 0: _sync_past()
	if not completion_shown and get_node("/root/PSX").get_flag(GATE_FLAG) and $Player.position.z < -6.15:
		completion_shown = true
		$Player.message.emit("A door remembers. Beyond it, the future has changed.\nEnd of the courtyard prototype.")
func remember(actor: Node) -> bool:
	var psx := get_node("/root/PSX")
	if psx.get_flag(ECHO_FLAG): actor.message.emit("The stone remembers her promise. Use Echo Sight at the stair."); return true
	if not actor.inventory.grant(echo_item): actor.message.emit("Make room in your inventory first."); return false
	actor.inventory.equip(&"ability", echo_item.id)
	psx.set_flag(ECHO_FLAG, true)
	actor.message.emit("ECHO SIGHT AWAKENED\nA memory: 'I promised to leave the way open.'\nUse I / Y near the steps to restore her promise.")
	pulse_left = 3.0; $EchoMemory.show()
	echo_ring.position = actor.position + Vector3.UP * 0.06
	return true
func reveal_echo(actor: Node) -> bool:
	if not get_node("/root/PSX").get_flag(ECHO_FLAG): return false
	pulse_left = 2.5; $EchoMemory.show()
	echo_ring.position = actor.position + Vector3.UP * 0.06
	if actor.global_position.distance_to(Vector3(0, 0.8, -3.3)) > 4.0:
		actor.message.emit("The memory reaches toward the sealed doorway.")
		return true
	if get_node("/root/PSX").get_flag(GATE_FLAG): actor.message.emit("The promise holds. The path is open."); return true
	get_node("/root/PSX").set_flag(GATE_FLAG, true)
	actor.message.emit("The past answers. The seal falls away.\nThe path into the sanctuary is open.")
	return true

