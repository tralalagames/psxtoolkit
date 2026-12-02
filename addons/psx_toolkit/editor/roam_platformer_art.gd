@tool
extends RefCounted

const BOX = preload("res://addons/psx_toolkit/editor/rail_builder.gd")
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const FUR := Color("bc6538")
const CREAM := Color("ffe8b0")
const BARK := Color("77513b")
const GOLD := Color("ffc94e")
const RED := Color("b64139")
const JADE := Color("4a9768")
static var turf_material: StandardMaterial3D

static func grass() -> StandardMaterial3D:
	if turf_material != null: return turf_material
	var tile := Image.create_empty(48,48,false,Image.FORMAT_RGB8)
	tile.fill(Color("678b49"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in 180:
		var tint := Color("799751") if i % 3 else Color("587e48")
		tile.fill_rect(Rect2i(rng.randi_range(0,45),rng.randi_range(0,46),rng.randi_range(1,3),2),tint)
	tile.generate_mipmaps()
	turf_material = StandardMaterial3D.new()
	turf_material.albedo_texture = ImageTexture.create_from_image(tile)
	turf_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	turf_material.uv1_scale = Vector3(4,4,1)
	return turf_material

static func group(parent: Node, id: String, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = id
	node.position = at
	parent.add_child(node, true)
	return node

static func part(parent: Node3D, at: Vector3, mesh: Mesh, tint: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.position = at
	node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	node.material_override = mat
	parent.add_child(node)
	return node

static func oval(parent: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radial_segments = 8
	shape.rings = 3
	var node := part(parent, at, shape, tint)
	node.scale = dimensions
	return node

static func drum(parent: Node3D, at: Vector3, bottom: float, top: float, height: float, tint: Color, sides := 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.rings = 0
	mesh.radial_segments = sides
	return part(parent, at, mesh, tint)

static func squirrel() -> Node3D:
	var root := Node3D.new()
	root.name = "Squirrel"
	oval(root, Vector3(0,0.65,0), Vector3(0.70,0.91,0.58), FUR)
	oval(root, Vector3(0,0.63,0.17), Vector3(0.51,0.64,0.41), CREAM)
	oval(root, Vector3(0,1.19,0.06), Vector3(0.86,0.66,0.70), FUR)
	oval(root, Vector3(0,1.09,0.32), Vector3(0.53,0.34,0.45), CREAM)
	oval(root, Vector3(0,1.17,0.54), Vector3(0.14,0.09,0.10), Color("382f33"))
	var wings := group(root, "Wings", Vector3.UP * 0.78)
	for side in [-1,1]:
		drum(root, Vector3(side*0.29,1.51,0),0.14,0.025,0.37,FUR)
		oval(root, Vector3(side*0.27,1.25,0.31),Vector3(0.105,0.15,0.09),Color("342b32"))
		oval(root, Vector3(side*0.23,0.15,0.12),Vector3(0.28,0.26,0.44),BARK)
		oval(wings,Vector3(side*0.38,0,0),Vector3(0.32,0.26,0.48),FUR)
	oval(root,Vector3(0,0.99,0.04),Vector3(0.72,0.20,0.64),RED)
	ART.box(root,"Scarf",Vector3(-0.29,0.80,-0.36),Vector3(0.20,0.15,0.6),RED).rotation.x = -0.3
	var tail := oval(root,Vector3(0,0.83,-0.62),Vector3(0.60,1.34,0.58),FUR)
	tail.rotation.x = -0.48
	oval(root,Vector3(0,1.40,-0.83),Vector3(0.48,0.45,0.45),CREAM)
	var net := group(root,"Net",Vector3(0.3,0.70,0.18))
	ART.box(net,"Handle",Vector3(0,0,0.42),Vector3(0.07,0.07,0.83),BARK)
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.35
	mesh.outer_radius = 0.40
	mesh.rings = 12
	mesh.ring_segments = 4
	part(net,Vector3(0,0,1.12),mesh,CREAM)
	for x in [-0.18,0,0.18]:
		ART.box(net,"Cord",Vector3(x,-0.03,1.12),Vector3(0.025,0.025,0.55),CREAM)
	net.hide()
	return root

static func island(root: Node3D, id: String, at: Vector3, width: float, length: float) -> Node3D:
	var body := StaticBody3D.new()
	body.name = id
	body.position = at
	root.add_child(body)
	var turf := drum(body, Vector3.DOWN * 0.20, 0.96, 1, 0.4, Color.WHITE, 12)
	turf.material_override = grass()
	turf.scale = Vector3(width/2, 1, length/2)
	var stone := drum(body, Vector3.DOWN * 1.55, 0.81, 0.96, 2.3, Color("c99867"), 12)
	stone.scale = turf.scale
	var base := drum(body, Vector3.DOWN * 3.55, 0.44, 0.81, 1.7, Color("a57659"), 12)
	base.scale = turf.scale
	var seam := drum(body,Vector3.DOWN*1.95,0.85,0.87,0.19,Color("976d50"),12)
	seam.scale = turf.scale
	# Match the dodecagonal rim exactly so a visible ledge is also landable.
	var points := PackedVector3Array()
	for i in 12:
		var angle := i * TAU / 12
		var rim := Vector3(sin(angle)*width/2, 0, cos(angle)*length/2)
		points.append(rim)
		points.append(rim * 0.82 + Vector3.DOWN * 2.7)
	var collision := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	collision.shape = hull
	body.add_child(collision)
	return body

static func pine(root: Node3D, at: Vector3, height: float) -> void:
	var tree := group(root,"Pine",at)
	tree.scale = Vector3.ONE * height
	drum(tree,Vector3.UP * 0.2,0.085,0.068,0.4,BARK)
	drum(tree,Vector3.UP * 0.47,0.31,0.045,0.49,Color("397559"),7)
	drum(tree,Vector3.UP * 0.71,0.23,0.008,0.59,Color("60965f"),7)

static func mill(root: Node3D, at: Vector3) -> void:
	var tower := group(root,"Mill",at)
	drum(tower,Vector3.UP*2.5,1.75,1.2,5.0,CREAM)
	BOX._shape(_mill_body(tower), Vector3(2.55,5,2.55),Vector3.UP*2.5)
	drum(tower,Vector3.UP*5.62,1.72,0.05,1.43,RED)
	for y in [0.25,2.7,4.9]: drum(tower,Vector3.UP*y,1.78-y*0.10,1.78-y*0.10,0.18,BARK)
	ART.box(tower,"Door",Vector3(0,0.78,1.50),Vector3(0.95,1.56,0.17),BARK)
	var sails := group(tower,"Sails",Vector3(0,4.0,1.78))
	sails.rotation.z = 0.5
	for i in 4:
		var arm := group(sails,"Arm",Vector3.ZERO)
		arm.rotation.z = i*PI/2
		ART.box(arm,"Spar",Vector3(0,1.57,0),Vector3(0.12,3.15,0.12),BARK)
		ART.box(arm,"Canvas",Vector3(0.32,1.90,0),Vector3(0.6,2.2,0.075),Color("f2d793"))
		for y in [1.0,1.6,2.2,2.8]: ART.box(arm,"Batten",Vector3(0.32,y,0.055),Vector3(0.62,0.055,0.05),BARK)
	oval(sails,Vector3.ZERO,Vector3(0.55,0.55,0.45),GOLD)

static func _mill_body(root: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	root.add_child(body)
	return body

static func bell(root: Node3D) -> void:
	drum(root,Vector3(0,0.04,0),0.42,0.23,0.5,GOLD)
	drum(root,Vector3(0,-0.19,0),0.45,0.42,0.11,Color("ffe192"))
	oval(root,Vector3(0,-0.27,0),Vector3.ONE*0.21,BARK)
	oval(root,Vector3(0,0.36,0),Vector3.ONE*0.18,GOLD)

static func field_model(root: Node3D, kind: int) -> void:
	match kind:
		0:
			drum(root,Vector3.UP*0.12,0.24,0.02,0.35,GOLD,5)
			drum(root,Vector3.DOWN*0.14,0.01,0.24,0.17,GOLD,5)
		1: bell(root)
		2:
			ART.box(root,"Crate",Vector3.UP*0.46,Vector3(1,0.92,1),Color("b68153"))
			for x in [-0.41,0.41]: ART.box(root,"Slat",Vector3(x,0.46,0),Vector3(0.12,1.0,1.05),CREAM)
			ART.box(root,"Brace",Vector3(0,0.46,0.52),Vector3(0.13,1.16,0.08),CREAM).rotation.z = -0.72
		3:
			oval(root,Vector3.UP*0.56,Vector3(0.8,0.69,0.76),Color("66c28c"))
			for side in [-1,1]:
				oval(root,Vector3(side*0.39,0.68,-0.06),Vector3(0.46,0.16,0.38),CREAM)
				oval(root,Vector3(side*0.17,0.64,0.33),Vector3.ONE*0.105,BARK)
			drum(root,Vector3.UP*0.98,0.16,0.02,0.37,Color("ecaa57"),5)
