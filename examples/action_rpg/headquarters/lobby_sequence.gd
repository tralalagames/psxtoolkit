extends Node

@onready var room = get_parent()
@onready var camera: Camera3D = room.get_node("DialogueCamera")
@onready var actor: PSXActionRPGPlayer = room.get_node("Player")
@onready var partner: Node3D = room.get_node("Partner")
@onready var head: Node3D = partner.find_child("Head", true, false)
@onready var offer_arm: Node3D = partner.find_child("OfferArm", true, false)
@onready var grip: Node3D = partner.find_child("UmbrellaGrip", true, false)
@onready var arm_rest := offer_arm.rotation
var playing := false
var elapsed := 0.0
var beat := -1
var previous_eye: Vector3
var previous_focus: Vector3
const CUTS := [0.0, 2.7, 5.0, 9.0, 13.0, 15.7, 19.0, 24.0]
const LINES := [
	["PARTNER", "Take it. You always forget."],
	["KEIKO", "Then how are you getting home?"],
	["PUBLIC ADDRESS  /  PARTNER’S VOICE", "Seal the street doors."],
	["PUBLIC ADDRESS  /  PARTNER’S VOICE", "All personnel accounted for."],
	["PARTNER", "My radio’s upstairs."],
	["KEIKO", "Stay with those two. I’ll lift it by hand."],
	["", ""]
]

func begin() -> void:
	if playing: return
	playing = true
	room.director.player_locked = true
	var field: Camera3D = room.get_node("RoomCamera")
	previous_eye = field.global_position
	previous_focus = field.global_position - field.global_basis.z * field.global_position.distance_to(actor.position + Vector3.UP)
	actor.position = Vector3(-.76, .02, -1.35)
	actor.facing = Vector3(.85, 0, .53).normalized()
	actor.visual.rotation.y = atan2(actor.facing.x, actor.facing.z)
	camera.make_current()
	elapsed = 0
	beat = -1
	advance(0)

func _process(delta: float) -> void:
	if playing: advance(delta)

func _input(event: InputEvent) -> void:
	if playing and elapsed > 0.35 and not event.is_echo() and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		finish()

func advance(delta: float) -> void:
	elapsed += delta
	if elapsed >= CUTS.back():
		finish()
		return
	var next := 0
	while next + 1 < CUTS.size() and elapsed >= CUTS[next+1]: next += 1
	if beat != next:
		beat = next
		room.display.show_line(LINES[beat][0], LINES[beat][1])
		if beat == 2: room.sound("relay-click", -5)
		if beat == 3:
			room.light_pilot()
			room.sound("shutter-motor", -4)
		if beat >= 4:
			room.set_shutter(0)
			room.rain.volume_db = -25
		if beat == 6: room.display.dialogue.hide()
	var focus: Vector3
	var eye: Vector3
	if elapsed < 5:
		var approach := smoothstep(0, 1.15, elapsed)
		focus = previous_focus.lerp(Vector3(.02, 1.12, -1.48), approach)
		eye = previous_eye.lerp(Vector3(-.62 + .2 * elapsed, 1.59, 1.64), approach)
		camera.fov = lerpf(37.0, 32.0, approach)
		var offer := smoothstep(.2,1.25,elapsed)
		offer_arm.rotation.x = arm_rest.x - .45 * offer
		room.get_node("Umbrella").rotation.z = -.19 * offer
	elif elapsed < 9:
		var reaction := smoothstep(5.5, 7.2, elapsed)
		focus = partner.position + Vector3(-.03, 1.62, .03)
		eye = partner.position + Vector3(-.64, 1.68, 1.07)
		head.rotation.x = -.09 * reaction
		head.rotation.y = .12 * reaction
		camera.fov = 27
	elif elapsed < 13:
		focus = room.get_node("Speaker").position + Vector3(0,.16,0)
		eye = focus + Vector3(-.18,-.19,1.6)
		camera.fov = 29
		room.set_shutter(1.0 - smoothstep(9.1,11.5,elapsed))
		room.rain.volume_db = lerpf(-13,-25,smoothstep(9.1,11.5,elapsed))
	elif elapsed < 19:
		var move := smoothstep(13,19,elapsed)
		focus = actor.position + Vector3(.03,1.53,0)
		eye = focus + Vector3(.57,-.015,1.32 - .22 * move)
		camera.fov = 30
		actor.visual.rotation.y = lerp_angle(1.02,1.39,move)
	else:
		var pullback := smoothstep(19,24,elapsed)
		partner.position = Vector3(.90,0,-1.58).lerp(Vector3(3.14,0,-2.58),pullback)
		room.get_node("Passenger").position = Vector3(-.65,0,-3.68).lerp(Vector3(3.69,0,-2.45),pullback)
		room.get_node("Clerk").position = Vector3(.50,0,-3.6).lerp(Vector3(4.51,0,-2.48),pullback)
		var field: Camera3D = room.get_node("RoomCamera")
		focus = (actor.position + Vector3(.03,1.53,0)).lerp(previous_focus,pullback)
		eye = (actor.position + Vector3(.60,1.53,1.10)).lerp(previous_eye,pullback)
		camera.fov = lerpf(30, rad_to_deg(2*atan(field.size/(2*eye.distance_to(focus)))), pullback)
	var umbrella: Node3D = room.get_node("Umbrella")
	umbrella.global_position = grip.global_position - umbrella.global_basis.y * .74
	camera.look_at_from_position(eye, focus)

func finish() -> void:
	if not playing: return
	playing = false
	room.director.set_flag(room.LOCKDOWN, true)
	room.apply_lockdown()
	head.rotation = Vector3.ZERO
	offer_arm.rotation = arm_rest
	actor.facing = Vector3.RIGHT
	actor.visual.rotation.y = PI / 2
	room.director.player_locked = false
	room.get_node("Cameras").snap()
	actor.release_required = true
	room.display.explore()
	room.display.notice("Reach the service door beneath the turquoise light.")

func _exit_tree() -> void:
	if playing and is_instance_valid(room): room.director.player_locked = false
