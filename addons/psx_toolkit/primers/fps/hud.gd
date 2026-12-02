extends "res://addons/psx_toolkit/primers/action_3d/hud.gd"
func _ready() -> void:
	super._ready()
	var room_name := _label(Vector2(8, 18), 8); room_name.text = actor.get_parent().title; room_name.modulate = Color("99c6c7")
func _process(delta: float) -> void:
	super._process(delta)
	var gun := actor.combat.weapon()
	var item := actor.inventory.equipped(&"weapon")
	var ammo := "--"
	if gun != null:
		var rounds: int = actor.combat.loaded()
		var reserve := "INF" if gun.ammunition == &"" else str(actor.inventory.count(gun.ammunition))
		ammo = "%d / %s" % [rounds, reserve] if gun is PSXFPSWeapon and gun.magazine_size > 0 else reserve
	status.text = "HP %d/%d   %s   %s" % [actor.health.current, actor.health.maximum, item.display_name if item != null else "UNARMED", ammo]
	if actor.combat.reload_left > 0: status.text += "  RELOADING"
	var nearby := actor.nearest()
	prompt.text = "E/Y: " + nearby.caption if nearby != null else "Mouse/RS: look  LMB/RT: fire  R/X: reload  Esc: pause"
