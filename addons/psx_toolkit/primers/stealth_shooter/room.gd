extends "res://addons/psx_toolkit/primers/survival_horror/room.gd"

@onready var mission := get_node_or_null("Mission")
@onready var psx := get_node("/root/PSX")
var voices: Dictionary = {}

func _ready() -> void:
	var hud := preload("res://addons/psx_toolkit/primers/stealth_shooter/hud.gd").new()
	hud.name = "HUD"
	hud.actor = $Player
	add_child(hud)
	if $Player.inventory.show_inventory:
		var bag := preload("res://addons/psx_toolkit/primers/survival_horror/inventory_ui.gd").new()
		bag.name = "InventoryUI"
		bag.actor = $Player
		bag.toggle_action = &"sh_inventory"
		add_child(bag)
	for clip: AudioStream in [horror_profile.pulse_sound, horror_profile.switch_sound, horror_profile.alarm_sound]:
		if clip == null: continue
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -9
		voice.stream = clip
		add_child(voice)
		voices[clip] = voice
	$Player.combat.fired.connect(_on_pulse)
	if mission != null:
		if psx.get_flag(mission.get_node("Relay").completion_flag): mission.get_node("Shutter").position.y = 5.5
		for node in mission.get_children():
			if node is PSXHorrorInteraction: node.completed.connect(func(_actor): play_cue(horror_profile.switch_sound))
			if node.has_signal("detected"): node.detected.connect(func(): play_cue(horror_profile.alarm_sound))
		mission.get_node("Departure").completed.connect(func(_actor): hud.finish())
	$Player.after_spawn()

func _physics_process(delta: float) -> void:
	if mission == null or psx.player_locked: return
	var shutter: Node3D = mission.get_node("Shutter")
	var open: bool = psx.get_flag(mission.get_node("Relay").completion_flag)
	shutter.position.y = move_toward(shutter.position.y, 5.5 if open else 1.75, delta * 3.5)

func play_cue(clip: AudioStream) -> void:
	if voices.has(clip): voices[clip].play()

func _on_pulse(hit: Dictionary) -> void:
	play_cue(horror_profile.pulse_sound)
	if hit.is_empty(): return
	var sparks := Node3D.new()
	add_child(sparks)
	sparks.global_position = hit.position + hit.normal * 0.07
	var tint := Color("9affda") if hit.collider is PSXHorrorEnemy else Color("e6c392")
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = tint
	var shape := BoxMesh.new()
	shape.size = Vector3.ONE * 0.105
	var burst := create_tween().set_parallel(true)
	for i in 5:
		var phase := TAU * i / 5
		var mote := MeshInstance3D.new()
		mote.mesh = shape
		mote.material_override = glow
		sparks.add_child(mote)
		burst.tween_property(mote,"position",Vector3(cos(phase), 0.5 + sin(phase), sin(phase)) * 0.4,0.16)
		burst.tween_property(mote,"scale",Vector3.ONE * 0.12,0.16)
	burst.chain().tween_callback(sparks.queue_free)

func objective_text() -> String:
	if mission == null: return title
	if psx.get_flag(mission.get_node("Departure").completion_flag): return "Last tram departed"
	if psx.get_flag(mission.get_node("Reel").completion_flag): return "03   Board the last tram at Platform 4"
	if psx.get_flag(mission.get_node("Relay").completion_flag): return "02   Recover the amber reel in the archive"
	return "01   Open the archive at the teal relay"
