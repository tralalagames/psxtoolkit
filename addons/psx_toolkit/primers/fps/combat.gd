class_name PSXFPSCombat
extends PSXAction3DCombat
var reload_left := 0.0
var reload_weapon: StringName
func setup(owner_actor: Node) -> void:
	super.setup(owner_actor)
	actor.inventory.equipped_changed.connect(func(slot, _item):
		if slot == &"weapon": cancel_reload()
	)
func magazines() -> Dictionary:
	var psx := get_node("/root/PSX")
	if not psx.game_state.has("fps"): psx.game_state.fps = {"magazines": {}}
	return psx.game_state.fps.magazines
func loaded() -> int:
	var gun := weapon() as PSXFPSWeapon
	if gun == null or gun.magazine_size == 0: return 0
	var id: String = str(actor.inventory.equipped(&"weapon").id)
	var state := magazines()
	if not state.has(id):
		# First equip loads from the same reserve used for subsequent reloads.
		var amount: int = gun.magazine_size if gun.ammunition == &"" else mini(gun.magazine_size, actor.inventory.count(gun.ammunition))
		if gun.ammunition != &"" and amount > 0: actor.inventory.consume(gun.ammunition, amount)
		state[id] = amount
	return int(state[id])
func reload() -> bool:
	var gun := weapon() as PSXFPSWeapon
	if not enabled or actor.dead or actor.paused or get_node("/root/PSX").player_locked or reload_left > 0 or gun == null or gun.magazine_size <= 0: return false
	if loaded() >= gun.magazine_size or (gun.ammunition != &"" and actor.inventory.count(gun.ammunition) == 0): return false
	reload_weapon = actor.inventory.equipped(&"weapon").id; reload_left = gun.reload_seconds
	return true
func cancel_reload() -> void: reload_left = 0; reload_weapon = &""
func tick(delta: float, frame: Dictionary) -> void:
	super.tick(delta, frame)
	if reload_left <= 0: return
	reload_left = maxf(0, reload_left - delta)
	if reload_left > 0: return
	var gun := weapon() as PSXFPSWeapon
	if gun == null or actor.inventory.equipped(&"weapon").id != reload_weapon: cancel_reload(); return
	var amount: int = gun.magazine_size - loaded()
	if gun.ammunition != &"": amount = mini(amount, actor.inventory.count(gun.ammunition))
	if amount > 0 and (gun.ammunition == &"" or actor.inventory.consume(gun.ammunition, amount)): magazines()[str(reload_weapon)] = loaded() + amount
	cancel_reload()
func can_fire() -> bool: return super.can_fire() and reload_left <= 0
func fire() -> bool:
	if not can_fire(): return false
	var gun := weapon()
	if gun == null: return false
	if gun is PSXFPSWeapon and gun.magazine_size > 0:
		if loaded() <= 0: actor.message.emit("Empty magazine / R or X to reload"); cooldown = 0.2; return false
		magazines()[str(actor.inventory.equipped(&"weapon").id)] = loaded() - 1
	elif gun.ammunition != &"" and not actor.inventory.consume(gun.ammunition):
		actor.message.emit("No ammunition"); cooldown = 0.2; return false
	cooldown = gun.fire_interval
	var camera: Camera3D = actor.cameras.shoulder
	var origin := camera.global_position
	var end := origin - camera.global_basis.z * gun.range_metres
	var hit := _ray(origin, end)
	if not hit.is_empty():
		end = hit.position
		if hit.collider.has_method("receive_hit"): hit.collider.receive_hit(gun.damage, actor)
	_tracer(origin + camera.global_basis.x * 0.12 - camera.global_basis.y * 0.1, end, gun.tracer_color)
	fired.emit(hit)
	return true
