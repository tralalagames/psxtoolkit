@tool
extends RefCounted

const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const INK := Color("243347")
const TILE := Color("455e70")
const BRASS := Color("c09b69")
const GLOW := Color("8ef3da")
const AMBER := Color("ffcf83")

static func signboard(parent: Node3D, caption: String, at: Vector3, width: float, tint: Color) -> void:
	ART.box(parent, "EnamelSign", at, Vector3(width, 0.65, 0.12), INK)
	var label := Label3D.new()
	label.text = caption
	label.position = at + Vector3.BACK * 0.075
	label.font_size = 48
	label.pixel_size = 0.009
	label.outline_size = 0
	label.modulate = tint
	parent.add_child(label)

static func disc(parent: Node3D, title: String, at: Vector3, radius: float, depth: float, tint: Color) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = title
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 12
	cylinder.rings = 0
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = depth
	model.mesh = cylinder
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	model.material_override = material
	model.position = at
	parent.add_child(model, true)
	return model

static func courier() -> Node3D:
	var costume := PSXRPGCharacter.new()
	costume.color = Color("d18a45")
	var model := ART.character(costume)
	ART.box(model, "Cap", Vector3(0,1.69,0.06), Vector3(0.61,0.20,0.62), INK)
	ART.box(model, "DispatchBag", Vector3(0,0.87,-0.25), Vector3(0.48,0.48,0.21), Color("536471"))
	ART.box(model, "Reflector", Vector3(0,0.93,-0.37), Vector3(0.34,0.08,0.03), GLOW)
	var boots := model.get_children().filter(func(part): return part.position.y < 0.3)
	boots[0].name = "LeftBoot"
	boots[1].name = "RightBoot"
	ART.box(model,"HelmetBand",Vector3(0,1.62,-0.02),Vector3(0.59,0.065,0.57),Color("61798a"))
	ART.box(model,"HelmetStripe",Vector3(-0.13,1.8,0.05),Vector3(0.09,0.035,0.55),BRASS)
	ART.box(model,"Belt",Vector3(0,0.53,0),Vector3(0.67,0.12,0.44),INK)
	for x: float in [-0.38,0.38]:
		ART.box(model, "Sleeve", Vector3(x,1.01,0.03), Vector3(0.23,0.38,0.28), costume.color)
	ART.box(model, "PulseCaster", Vector3(-0.38,0.87,0.24), Vector3(0.21,0.19,0.55), INK)
	ART.box(model, "Emitter", Vector3(-0.38,0.87,0.52), Vector3(0.15,0.12,0.06), GLOW)
	return model

static func architecture(room: Node3D, mission: Node3D) -> void:
	BOX._box(room, "Ground", Vector3(0,-0.25,0), Vector3(26,0.5,38), Color("485965"))
	for x: float in [-13,13]:
		BOX._box(room, "StationWall", Vector3(x,3,0), Vector3(0.5,6,38), TILE)
	for z: float in [-19,19]:
		BOX._box(room, "EndWall", Vector3(0,3,z), Vector3(26,6,0.5), INK)
	# Alternating tile fields and glowing station bands break up the long sightlines.
	for row in range(-9,10):
		for col in range(-6,7):
			if posmod(row + col, 2) == 0:
				ART.box(mission,"Tile",Vector3(col*2,0.003,row*2),Vector3(1.97,0.005,1.97),Color("41515e"))
	for side: float in [-1,1]:
		ART.box(mission,"Wainscot",Vector3(side*12.58,0.63,0),Vector3(0.16,1.26,37.6),INK)
		ART.box(mission,"BrassRail",Vector3(side*12.46,1.3,0),Vector3(0.13,0.09,37.6),BRASS)
		ART.box(mission,"Cornice",Vector3(side*12.4,5.8,0),Vector3(0.7,0.3,37.6),BRASS)
	for z in range(-16,19,5):
		for side: float in [-1,1]:
			var x := side * 12.65
			ART.box(mission,"Window",Vector3(x,3.25,z),Vector3(0.14,2.6,3.9),Color("7893aa"))
			for bar in [-1,0,1]:
				ART.box(mission,"Mullion",Vector3(x-side*0.12,3.25,z+bar),Vector3(0.15,2.65,0.08), INK)
			ART.box(mission,"Column",Vector3(side*12.35,3,z+2.2),Vector3(0.78,6,0.72),TILE)
			ART.box(mission,"Sconce",Vector3(side*11.91,3.8,z+2.2),Vector3(0.12,0.9,0.38),AMBER)
		for side: float in [-1,1]:
			var brace := ART.box(mission,"ArchBracket",Vector3(10.8*side,5.07,z+2.2),Vector3(3.35,0.45,0.44),TILE)
			brace.rotation.z = deg_to_rad(-33 * side)
		ART.box(mission,"RoofRib",Vector3(0,6.1,z+2.2),Vector3(25.5,0.46,0.36),TILE)
		ART.box(mission,"StripLight",Vector3(0,5.84,z+2.2),Vector3(6.0,0.1,0.22),Color("c8dfd8"))
		ART.box(mission,"TileJoint",Vector3(0,0.008,z),Vector3(25,0.012,0.045),INK)
	for x: float in [-7.6,-7.35,7.35,7.6]:
		ART.box(mission,"GuideStripe",Vector3(x,0.013,0),Vector3(0.075,0.014,37), BRASS)
	for x: float in [-7.75,7.75]:
		BOX._box(mission,"ArchivePartition",Vector3(x,2,-3),Vector3(10.5,4,0.6),TILE)
		ART.box(mission,"Frieze",Vector3(x,2.8,-2.64),Vector3(10.5,0.17,0.15),BRASS)
	var shutter := BOX._box(mission,"Shutter",Vector3(0,1.75,-3),Vector3(5.05,3.5,0.5),INK)
	for y in range(6):
		ART.box(shutter,"Slat",Vector3(0,-1.5+y*0.54,0.28),Vector3(4.9,0.12,0.09), TILE)
	signboard(mission,"CENTRAL   /   ARCHIVE",Vector3(0,3.88,-2.58),6,AMBER)
	var face := disc(mission,"Clock",Vector3(0,5.1,-3),0.84,0.16,BRASS)
	face.rotation.x = PI/2
	for i in 12:
		var a := TAU*i/12
		var mark := ART.box(mission,"Hour",Vector3(sin(a)*0.67,5.1+cos(a)*0.67,-2.89),Vector3(0.065,0.14,0.035),INK)
		mark.rotation.z = -a
	ART.box(mission,"MinuteHand",Vector3(0,5.33,-2.82),Vector3(0.07,0.50,0.05),INK)
	ART.box(mission,"HourHand",Vector3(-0.14,5.16,-2.8),Vector3(0.32,0.07,0.05),INK).rotation.z = -0.35
	for row in [[-5,7,0.98],[-2,1.2,1.45],[4,9,1.65],[6,1,1.15],[-4,-9,1.65],[5,-8,1.12]]:
		var h: float = row[2]
		var kiosk := BOX._box(mission,"LuggageBank",Vector3(row[0],h/2,row[1]),Vector3(3.3,h,1.5),Color("415c63"))
		ART.box(kiosk,"Lip",Vector3(0,h/2,0),Vector3(3.36,0.08,1.56),BRASS)
		for x: float in [-1.15,1.15]:
			ART.box(kiosk,"Binding",Vector3(x,0,0.76),Vector3(0.1,h*0.94,0.06),INK)
		for x: float in [-1,0,1]:
			ART.box(kiosk,"Latch",Vector3(x,h*0.22,0.77),Vector3(0.22,0.1,0.05),AMBER)
	var board := ART.box(mission,"DepartureBoard",Vector3(6.6,3.55,5.4),Vector3(4.9,1.4,0.28),INK)
	signboard(board,"04   LAST TRAM",Vector3(0,0.3,0.16),4.75,AMBER)
	signboard(board,"CENTRAL   23.58",Vector3(0,-0.32,0.16),4.75,GLOW)
	for x: float in [-1.95,1.95]:
		ART.box(board,"Hanger",Vector3(x,1.62,0),Vector3(0.09,2.0,0.09),BRASS)
	_tram(mission)
	signboard(mission,"RELAY   01",Vector3(-9,2.1,3.4),3.4,GLOW)
	signboard(mission,"ARCHIVE   02",Vector3(8,2.15,-12.7),3.7,AMBER)
	signboard(mission,"PLATFORM   4",Vector3(-7,2.75,-15.6),4.0,GLOW)

static func _tram(parent: Node3D) -> void:
	var car := BOX._box(parent,"LastTram",Vector3(-4.5,1.4,-17.1),Vector3(13.5,2.7,2.2),Color("8c4248"))
	ART.box(car,"Roof",Vector3(0,1.48,0),Vector3(13.8,0.27,2.35),TILE)
	ART.box(car,"Waist",Vector3(0,-0.22,1.12),Vector3(13.5,0.13,0.06),BRASS)
	for x in range(-6,7,2):
		ART.box(car,"CabinLight",Vector3(x,0.54,1.12),Vector3(1.55,1.04,0.08),Color("ecc897"))
		ART.box(car,"Divider",Vector3(x,0.54,1.18),Vector3(0.08,1.06,0.06),INK)
	for x: float in [-5.7,5.7]:
		ART.box(car,"Lamp",Vector3(x,-0.68,1.17),Vector3(0.40,0.28,0.1),AMBER)
