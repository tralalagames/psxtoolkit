extends Node3D

const CONTACT = preload("res://addons/psx_toolkit/primers/vector_shmup/contact.gd")
const CANNON_SPEED := 38.0
const CANNON_LIFETIME := 1.45
const MUZZLE_OFFSET := 0.72
var stage: Node
var contacts: Array[Node3D] = []
var bolts: Array[MeshInstance3D] = []
var gates: Array[MeshInstance3D] = []
var bolt_mesh := BoxMesh.new()
var orb := SphereMesh.new()
var ring := TorusMesh.new()
var gold := material(Color("ff9a4e"))
var cyan := material(Color("74fff1"))
var coral := material(Color("ff624f"))

static func material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	return mat

func _ready() -> void:
	stage = get_parent()
	bolt_mesh.size = Vector3(0.13, 0.13, 1.05)
	orb.radius = 0.22
	orb.height = 0.44
	orb.radial_segments = 8
	orb.rings = 4
	ring.inner_radius = 1.55
	ring.outer_radius = 1.7
	ring.rings = 24
	ring.ring_segments = 6

func spawn_wave(leg: PSXFlightLeg, number: int) -> void:
	for i in leg.ships_per_wave:
		var foe := CONTACT.new()
		foe.view = leg.view
		foe.battery = leg.formation == PSXFlightLeg.Formation.BATTERIES
		foe.stagger = i * 1.7 + number
		foe.cooldown += i * 0.35
		var lane := float((i + number) % leg.ships_per_wave + 1) / (leg.ships_per_wave + 1) * 2 - 1
		match leg.view:
			PSXFlightLeg.View.SIDE: foe.origin = Vector3(0, lane * 6, -11 - i * 1.35)
			PSXFlightLeg.View.OVERHEAD: foe.origin = Vector3(lane * 12, 0, -8.5 - i * 1.3)
			PSXFlightLeg.View.CHASE: foe.origin = Vector3(lane * 11, sin(foe.stagger) * 2.6, -27 - i * 2)
		foe.position = foe.origin
		var model: PackedScene = stage.battery_model if foe.battery else stage.escort_model
		foe.add_child(model.instantiate())
		if foe.battery:
			foe.hp = 3
			foe.scale = Vector3(1.1, 0.75, 1.1)
		add_child(foe)
		contacts.append(foe)

func spawn_carrier() -> void:
	var foe := CONTACT.new()
	foe.boss = true
	foe.radius = 2.2
	foe.hp = stage.profile.carrier_health
	foe.add_child(stage.carrier_model.instantiate())
	add_child(foe)
	foe.fly(0)
	contacts.append(foe)

func gate() -> void:
	var hoop := visual(ring, cyan, Vector3(2.5, 0.4, -27))
	hoop.rotation.x = PI / 2
	gates.append(hoop)

func visual(mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	add_child(part)
	return part

func shoot(at: Vector3, direction: Vector3, hostile: bool) -> void:
	var bolt := visual(orb if hostile else bolt_mesh, gold if hostile else cyan, at)
	if not hostile: bolt.quaternion = Quaternion(Vector3.FORWARD, direction.normalized())
	bolt.set_meta("velocity", direction.normalized() * (6.0 if hostile else CANNON_SPEED))
	bolt.set_meta("hostile", hostile)
	bolt.set_meta("life", 5.0 if hostile else CANNON_LIFETIME)
	bolts.append(bolt)

func advance(delta: float, ship: Vector3) -> void:
	for foe in contacts.duplicate():
		foe.fly(delta)
		if not foe.boss and (foe.position.z > 12 or foe.age > 16):
			remove_contact(foe)
			continue
		if ship.distance_to(foe.position) < foe.radius + 0.48:
			stage.hit()
			if not foe.boss:
				remove_contact(foe)
				continue
		var onscreen: bool = stage.camera.is_position_in_frustum(foe.position)
		var steady: bool = stage.leg_index == 0 or stage.leg_time > stage.leg.blend_seconds
		if onscreen and steady and foe.cooldown <= 0 and (not foe.boss or not foe.exposed):
			var direction: Vector3 = foe.position.direction_to(ship)
			if direction.length_squared() > 0.5:
				shoot(foe.position, direction, true)
				if foe.boss:
					for side in [-1, 1]: shoot(foe.position, direction.rotated(Vector3.UP, side * 0.16), true)
			foe.cooldown = 0.55 if foe.boss else 3.6
	for bolt in bolts.duplicate():
		var previous: Vector3 = bolt.position
		bolt.position += Vector3(bolt.get_meta("velocity")) * delta
		var life := float(bolt.get_meta("life")) - delta
		bolt.set_meta("life", life)
		if life <= 0:
			remove_bolt(bolt)
		elif bolt.get_meta("hostile"):
			if near_segment(ship, previous, bolt.position, 0.60):
				stage.hit()
				remove_bolt(bolt)
		else:
			for foe in contacts:
				if near_segment(foe.position, previous, bolt.position, foe.radius):
					damage(foe, 1)
					remove_bolt(bolt)
					break
	for hoop in gates.duplicate():
		var old_z: float = hoop.position.z
		hoop.position.z += 8 * delta
		if old_z <= ship.z and hoop.position.z >= ship.z and Vector2(ship.x, ship.y).distance_to(Vector2(hoop.position.x, hoop.position.y)) < 1.55:
			stage.repair()
			gates.erase(hoop)
			hoop.queue_free()
		elif hoop.position.z > 9:
			gates.erase(hoop)
			hoop.queue_free()

static func near_segment(point: Vector3, start: Vector3, end: Vector3, radius: float) -> bool:
	var closest := Geometry3D.get_closest_point_to_segment(point, start, end) if start != end else start
	return point.distance_squared_to(closest) <= radius * radius

func damage(foe: Node3D, amount: int) -> void:
	if foe.boss and not foe.exposed: return
	foe.hp -= amount
	foe.flash = 0.15
	if foe.hp > 0: return
	stage.impact.play()
	stage.score += 1800 if foe.boss else 100
	ripple(foe.position, foe.radius * 1.8, coral)
	if foe.boss: stage.carrier_down = true
	remove_contact(foe)

func ripple(at: Vector3, radius: float, mat: Material) -> void:
	var fx := visual(ring, mat, at)
	fx.basis = stage.camera.basis.rotated(stage.camera.basis.x, PI / 2)
	fx.scale *= 0.06
	# Run effect time on the same clock as enemies and fire.
	fx.set_meta("radius", radius)
	fx.set_meta("age", 0.0)
	fx.add_to_group("vector_ripple")

func effects(delta: float) -> void:
	for fx in get_children():
		if not fx.is_in_group("vector_ripple"): continue
		var age := float(fx.get_meta("age")) + delta
		if age > 0.28:
			fx.queue_free()
			continue
		fx.set_meta("age", age)
		fx.scale = Vector3.ONE * maxf(0.06, age / 0.28 * float(fx.get_meta("radius")) / 1.7)

func pulse(ship: Vector3) -> void:
	ripple(ship, 8, cyan)
	for bolt in bolts.duplicate():
		if bolt.get_meta("hostile") and bolt.position.distance_to(ship) <= 8: remove_bolt(bolt)
	for foe in contacts.duplicate():
		if foe.position.distance_to(ship) <= 8: damage(foe, 3)

func remove_bolt(bolt: MeshInstance3D) -> void:
	bolts.erase(bolt)
	bolt.queue_free()

func remove_contact(foe: Node3D) -> void:
	if stage.chase_target == foe: stage.chase_target = null
	contacts.erase(foe)
	foe.queue_free()

func reset() -> void:
	contacts.clear()
	bolts.clear()
	gates.clear()
	for child in get_children(): child.queue_free()
