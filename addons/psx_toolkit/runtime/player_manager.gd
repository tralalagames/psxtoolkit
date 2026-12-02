@tool
class_name PSXPlayerManager
extends Node
## Inspector properties forward into the game's shared settings resource.
@export_storage var settings: PSXPlayerSettings
static var dirty_settings := {}
var actor: Node
var fresh := false
func _get_property_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if settings == null: return result
	result.append({"name": "Player Settings", "type": TYPE_NIL, "usage": PROPERTY_USAGE_GROUP})
	for property in settings.get_property_list():
		if property.name in settings.visible_fields():
			var field: Dictionary = property.duplicate(); field.usage = PROPERTY_USAGE_EDITOR; result.append(field)
	return result
func _get(key: StringName) -> Variant:
	return settings.get(key) if settings != null and str(key) in settings.visible_fields() else null
func _set(key: StringName, value: Variant) -> bool:
	if settings == null or not str(key) in settings.visible_fields(): return false
	settings.set(key, value); settings.emit_changed()
	if Engine.is_editor_hint() and not settings.resource_path.is_empty(): dirty_settings[settings.resource_path] = settings
	return true
static func save_edited() -> void:
	for path in dirty_settings: ResourceSaver.save(dirty_settings[path], path)
	dirty_settings.clear()
func _get_configuration_warnings() -> PackedStringArray:
	if settings == null: return PackedStringArray(["Assign a game's player settings."])
	var error := settings.validate()
	return PackedStringArray([error]) if not error.is_empty() else PackedStringArray()
func _enter_tree() -> void:
	if Engine.is_editor_hint() or settings == null: return
	actor = get_parent().get_node_or_null("Player")
	if actor == null: push_error("PlayerManager needs a Player sibling."); return
	fresh = not get_node("/root/PSX").get_flag(actor.inventory.starter_grant_key)
	apply_settings(actor)
	actor.ready.connect(_start, CONNECT_ONE_SHOT)
func apply_settings(player: Node) -> void:
	player.inventory.starting_items = settings.starting_items
	player.inventory.starting_quantities = settings.starting_quantities
	player.health.maximum = settings.maximum_health
	if player is PSXSessionPlayer:
		player.profile.maximum_health = settings.maximum_health
		if player.profile is PSXRailShooterProfile: player.profile.aim_speed = settings.reticle_speed
		if player.profile is PSXRhythmProfile: player.profile.input_offset_ms = settings.rhythm_offset_ms; player.profile.note_speed = settings.rhythm_note_speed
	elif player is PSXArcadePlayer:
		player.profile.maximum_health = settings.maximum_health; player.profile.walk_speed = settings.walk_speed; player.profile.run_speed = settings.run_speed; player.profile.gravity = settings.gravity; player.profile.jump_speed = sqrt(2 * settings.gravity * settings.jump_height)
		if player is PSXShmupPlayer: player.profile.lives = settings.starting_lives; player.profile.focus_speed_multiplier = settings.focus_speed_multiplier
	elif player is PSXAdventurePlayer:
		player.movement.walk_speed = settings.walk_speed; player.movement.run_speed = settings.run_speed
		player.movement.gravity = settings.gravity; player.movement.jump_impulse = sqrt(2 * settings.gravity * settings.jump_height)
		player.movement.jump_enabled = settings.jump_enabled; player.movement.run_enabled = settings.run_enabled; player.movement.tackle_enabled = settings.tackle_enabled; player.combat.enabled = settings.melee
	elif player is PSXSidePlayer or player is PSXRailPlayer:
		player.preset.walk_speed = settings.walk_speed; player.preset.run_speed = settings.run_speed
		player.preset.gravity = settings.gravity; player.preset.jump_speed = sqrt(2 * settings.gravity * settings.jump_height)
		player.preset.maximum_health = settings.maximum_health
		player.preset.stomp = settings.stomp; player.preset.melee = settings.melee; player.preset.shooting = settings.shooting
	elif player is PSXRPGPlayer2D or player is PSXRPGPlayer3D:
		player.profile.party = settings.party
		player.profile.items = settings.starting_items; player.profile.quantities = settings.starting_quantities
		if player is Node2D: player.profile.walk_speed_2d = settings.walk_speed
		else: player.profile.walk_speed_3d = settings.walk_speed
		player.profile.run_multiplier = settings.run_speed / settings.walk_speed
	elif player is PSXHorrorPlayer:
		player.profile.maximum_health = settings.maximum_health; player.profile.walk_speed = settings.walk_speed; player.profile.run_multiplier = settings.run_speed / settings.walk_speed; player.profile.inventory_capacity = settings.inventory_capacity
		if player is PSXAction3DPlayer: player.profile.gravity = settings.gravity; player.profile.jump_speed = sqrt(2 * settings.gravity * settings.jump_height)
		if player is PSXFPSPlayer:
			player.profile.field_of_view = settings.field_of_view; player.profile.mouse_sensitivity = settings.mouse_sensitivity; player.profile.aim_speed = settings.look_speed; player.profile.invert_look_y = settings.invert_look_y
		if player is PSXDungeonPlayer: player.profile.maximum_mana = settings.maximum_mana; player.profile.maximum_stamina = settings.maximum_stamina
func _start() -> void:
	if not fresh: return
	if actor is PSXRPGPlayer2D or actor is PSXRPGPlayer3D:
		for index in actor.party.members.size():
			var stats: Dictionary = actor.party.stats(index)
			if index < settings.party_starting_health.size(): actor.party.members[index].hp = clampi(settings.party_starting_health[index], 1, stats.hp)
			if index < settings.party_starting_mana.size(): actor.party.members[index].mp = clampi(settings.party_starting_mana[index], 0, stats.mp)
		actor.party.sync_health()
	else:
		actor.health.current = clampi(settings.starting_health, 1, actor.health.maximum)
		actor.health.changed.emit(actor.health.current, actor.health.maximum)
