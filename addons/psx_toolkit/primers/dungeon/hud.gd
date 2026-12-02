extends "res://addons/psx_toolkit/primers/action_3d/hud.gd"
var resources: Label
func _ready() -> void:
	super._ready(); resources = _label(Vector2(8, 18), 9)
func _process(delta: float) -> void:
	super._process(delta)
	var hero := actor as PSXDungeonPlayer
	status.text = "HP %d/%d  MP %d/%d  ST %d  LV %d" % [hero.health.current, hero.health.maximum, int(hero.state().mana), hero.maximum_mana(), int(hero.state().stamina), int(hero.state().level)]
	var spell := hero.inventory.equipped(&"ability")
	resources.text = "%s / %s" % [hero.get_parent().title, spell.display_name if spell != null else "No spell equipped"]
	var target := hero.nearest()
	prompt.text = "E/X: " + target.caption if target != null else "LMB/RT: strike  RMB/LT: block  I/Y: spell  U/O: cycle"
