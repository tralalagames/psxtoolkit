extends "res://addons/psx_toolkit/primers/action_rpg/room.gd"

enum Room { VESTIBULE, LOBBY, SERVICE }
const BASE := "res://examples/action_rpg/headquarters/"
const LOCKDOWN := &"final_broadcast:hq_order"
const RELEASED := &"final_broadcast:hq_release"
const EVACUATED := &"final_broadcast:hq_evacuated"

@export var chapter_room: Room
var display := preload("res://examples/action_rpg/headquarters/field_display.gd").new()
var director: Node
var movie: Node
var curtain: Node3D
var pilot: MeshInstance3D
var rain := AudioStreamPlayer.new()
var wheel_turning := false

func _ready() -> void:
	director = get_node("/root/PSX")
	display.name = "HUD"
	add_child(display)
	$Player.message.connect(display.notice)
	$Player.after_spawn()
	add_child(rain)
	rain.stream = preload("res://examples/action_rpg/headquarters/audio/rain.wav")
	rain.volume_db = -13 if chapter_room == Room.LOBBY else -20
	rain.finished.connect(rain.play)
	rain.play()
	match chapter_room:
		Room.VESTIBULE:
			$ReaderUse.text = "Access ended at 17:00. Please use the public exit."
			$ReaderUse.completed.connect(func(_actor): sound("relay-click", -7))
			door($LobbyDoor, BASE + "street_lobby.tscn")
			var left: Node3D = $Lift.find_child("LeafL", true, false)
			var right: Node3D = $Lift.find_child("LeafR", true, false)
			left.position.x -= 0.58
			right.position.x += 0.58
			var doors := create_tween().set_parallel()
			doors.tween_property(left, "position:x", 0.0, 1.15).set_delay(0.35)
			doors.tween_property(right, "position:x", 0.0, 1.15).set_delay(0.35)
		Room.LOBBY:
			curtain = $Shutter.find_child("Curtain", true, false)
			pilot = $Speaker.find_child("Pilot", true, false)
			door($ServiceDoor, BASE + "service_bay.tscn", LOCKDOWN, "Your partner is waiting by the street doors.")
			$Talk.completed.connect(func(_actor): try_dialogue())
			movie = preload("res://examples/action_rpg/headquarters/lobby_sequence.gd").new()
			add_child(movie)
			$Umbrella.global_position = movie.grip.global_position - Vector3.UP * .74
			set_shutter(1.0)
			if director.get_flag(LOCKDOWN):
				apply_lockdown()
				$Entry.position = Vector3(5.2, 0.06, -2.60)
				$Player.position = $Entry.position
				$Player.after_spawn()
				if director.get_flag(RELEASED):
					evacuate()
		Room.SERVICE:
			$WheelUse.completed.connect(func(_actor): turn_wheel())
			door($LobbyReturn, BASE + "street_lobby.tscn")
			door($StreetExit, "res://examples/action_rpg/relay.tscn", RELEASED, "Get the shutter open for the people in the lobby first.")
			if director.get_flag(RELEASED): $WheelUse.caption = "Inspect released winch"

func door(marker: PSXHorrorInteraction, path: String, flag: StringName = &"", locked_message := "") -> void:
	marker.kind = PSXHorrorInteraction.Kind.DOOR
	marker.destination = path
	if flag != &"":
		marker.required_flags.assign([flag])
		marker.text = locked_message

func _physics_process(_delta: float) -> void:
	if chapter_room == Room.LOBBY and not director.player_locked and not director.get_flag(LOCKDOWN):
		if $Player.position.distance_to($Talk.position) < 1.13:
			try_dialogue()

func try_dialogue() -> void:
	if director.get_flag(LOCKDOWN):
		display.notice("The pair are clear." if director.get_flag(RELEASED) else "Partner   ·   I’ll keep them away from the shutter.")
	elif not director.player_locked:
		movie.begin()

func set_shutter(open_fraction: float) -> void:
	curtain.scale.y = maxf(0.015, 1.0 - open_fraction)
	curtain.position.y = 2.74 * (1.0 - curtain.scale.y)

func light_pilot() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ffc05c")
	material.emission_enabled = true
	material.emission = Color("ff9f32")
	material.emission_energy_multiplier = 2.0
	pilot.material_override = material

func apply_lockdown() -> void:
	set_shutter(0)
	light_pilot()
	rain.volume_db = -25
	$Partner.position = Vector3(3.14, 0, -2.58)
	$Partner.rotation.y = -0.7
	$Passenger.position = Vector3(3.69, 0, -2.45)
	$Clerk.position = Vector3(4.51, 0, -2.48)
	$Passenger.rotation.y = -1.1
	$Clerk.rotation.y = -1.3
	$Umbrella.position = Vector3(4.18, .52, -2.99)
	$Umbrella.rotation.z = 1.42
	$Talk.position = $Partner.position
	$Talk.caption = "Check on the civilians"

func turn_wheel() -> void:
	if wheel_turning: return
	if director.get_flag(RELEASED):
		display.notice("The shutter is clear. Take the street stairs.")
		return
	wheel_turning = true
	director.player_locked = true
	var wheel: Node3D = $Winch.find_child("Handwheel", true, false)
	sound("shutter-motor", -3)
	display.notice("Beyond the wall, the street shutter starts to rise.")
	var tween := create_tween()
	tween.tween_property(wheel, "rotation:z", wheel.rotation.z - TAU * 2, 2.3).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func():
		director.set_flag(LOCKDOWN, true)
		director.set_flag(RELEASED, true)
		wheel_turning = false
		director.player_locked = false
		$WheelUse.caption = "Inspect released winch"
		display.notice("Shutter released. Check the lobby or take the street stairs."))

func evacuate() -> void:
	if director.get_flag(EVACUATED):
		set_shutter(1.0)
		for person in [$Partner, $Passenger, $Clerk]: person.hide()
		$Talk.remove_from_group("sh_interactable")
		return
	$Talk.remove_from_group("sh_interactable")
	var tween := create_tween()
	tween.tween_method(set_shutter, 0.0, 1.0, 1.4)
	tween.tween_callback(func(): rain.volume_db = -13)
	for person: Node3D in [$Passenger, $Clerk, $Partner]:
		var walk := person.create_tween()
		var left: Node3D = person.find_child("LegL*", true, false)
		var right: Node3D = person.find_child("LegR*", true, false)
		walk.tween_interval(0.8 + 0.62 * [$Passenger, $Clerk, $Partner].find(person))
		walk.tween_callback(func(): person.rotation.y = -1.8)
		walk.tween_property(person, "position", Vector3(.40,0,-3.5), 2.2)
		if left and right:
			walk.parallel().tween_method(func(t: float):
				left.rotation.x = sin(t * TAU * 1.65) * .27
				right.rotation.x = -left.rotation.x, 0.0, 2.2, 2.2)
		walk.tween_callback(func(): person.rotation.y = PI)
		walk.tween_property(person, "position", Vector3(.40,0,-6.4), 1.7)
		if left and right:
			walk.parallel().tween_method(func(t: float):
				left.rotation.x = sin(t * TAU * 1.65) * .27
				right.rotation.x = -left.rotation.x, 2.2, 3.9, 1.7)
		walk.tween_callback(person.hide)
	tween.tween_interval(5)
	tween.tween_callback(func(): director.set_flag(EVACUATED, true))

func sound(cue: String, volume: float) -> void:
	var player := AudioStreamPlayer.new()
	add_child(player)
	player.stream = load(BASE + "audio/" + cue + ".wav")
	player.volume_db = volume
	player.finished.connect(player.queue_free)
	player.play()

func objective_text() -> String:
	match chapter_room:
		Room.VESTIBULE: return "Reach the public exit   ·   WASD / stick to move"
		Room.LOBBY: return "Find the east service door" if director.get_flag(LOCKDOWN) else "Meet your partner by the street doors"
		_: return "Take the street stairs to Glass Ward" if director.get_flag(RELEASED) else "Find the manual shutter control"

func _exit_tree() -> void:
	if is_instance_valid(rain):
		rain.stop()
		rain.stream = null
	if wheel_turning or (is_instance_valid(movie) and movie.playing):
		director.player_locked = false
	super._exit_tree()
