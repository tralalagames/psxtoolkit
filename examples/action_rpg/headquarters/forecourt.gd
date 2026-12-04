extends "res://addons/psx_toolkit/primers/action_rpg/room.gd"

func _ready() -> void:
	secured = get_node("/root/PSX").get_flag(clear_flag)
	if secured:
		for enemy in [$Prone, $Supine]:
			enemy.current = 0
			enemy.hide()
			enemy.set_physics_process(false)
	$Player.facing = Vector3(.93, 0, -.37).normalized()
	super._ready()
	if not secured: $Player.message.emit("The bodies by the crossing are moving.")
	$Rain.finished.connect($Rain.play)

func _exit_tree() -> void:
	$Rain.stop()
	$Rain.stream = null
	super._exit_tree()

func battle_active() -> bool:
	return not secured

func _physics_process(_delta: float) -> void:
	if secured or $Player.dead: return
	if $Prone.current == 0 and $Supine.current == 0:
		secured = true
		get_node("/root/PSX").set_flag(clear_flag, true)
		$Player.message.emit("Crossing clear. The relay entrance is open.")

func objective_text() -> String:
	return "Enter the relay passage" if secured else "Clear the station crossing"
