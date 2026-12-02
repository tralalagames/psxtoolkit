@tool
extends RefCounted

const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
const IVORY := Color("ece5c8")
const INK := Color("243744")
const RUST := Color("b94334")
const COPPER := Color("ad674a")
const AQUA := Color("72fff1")
const GOLD := Color("ffd07b")

static func box(root: Node3D, at: Vector3, dimensions: Vector3, tint: Color, glow := false) -> MeshInstance3D:
	var part := ART.box(root, "Plate", at, dimensions, tint)
	if glow: part.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return part

# Polygonal cross sections running aft from the nose. Each row is (z, half-width, half-height).
static func hull(root: Node3D, at: Vector3, sections: Array, tint: Color, sweep := 0.0) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	var previous := PackedVector3Array()
	for section: Vector3 in sections:
		var ring := PackedVector3Array()
		for i in 8:
			var angle := i * TAU / 8
			ring.append(Vector3(cos(angle) * section.y + sweep * section.x, sin(angle) * section.z, section.x))
		if not previous.is_empty():
			for i in 8:
				var j := (i + 1) % 8
				for point in [previous[i], ring[i], ring[j], previous[i], ring[j], previous[j]]:
					surface.add_vertex(point)
		previous = ring
	for i in range(1, 7):
		for point in [previous[0], previous[i + 1], previous[i]]:
			surface.add_vertex(point)
	surface.generate_normals()
	var shell := MeshInstance3D.new()
	shell.mesh = surface.commit()
	shell.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	shell.material_override = material
	root.add_child(shell)

static func fighter() -> Node3D:
	var model := Node3D.new()
	model.name = "Kestrel"
	hull(model, Vector3.ZERO, [Vector3(-1.35, 0.015, 0.02), Vector3(-0.25, 0.38, 0.23), Vector3(0.88, 0.43, 0.19)], IVORY)
	hull(model, Vector3(0, 0.17, 0), [Vector3(-0.76, 0.03, 0.02), Vector3(-0.02, 0.24, 0.23), Vector3(0.27, 0.20, 0.09)], Color("27566b"))
	for side in [-1, 1]:
		hull(model, Vector3(side * 0.63, 0, 0), [Vector3(-0.49, 0.04, 0.04), Vector3(0.70, 0.62, 0.10), Vector3(0.87, 0.49, 0.06)], IVORY, side * 0.62)
		var stripe := box(model, Vector3(side * 0.91, 0.095, 0.54), Vector3(0.17, 0.02, 0.64), RUST)
		stripe.rotation.y = side * 0.55
		box(model, Vector3(side * 0.42, 0.02, 0.56), Vector3(0.27, 0.27, 0.84), INK)
		box(model, Vector3(side * 0.42, 0.03, 1.04), Vector3(0.19, 0.15, 0.22), AQUA, true)
		var fin := box(model, Vector3(side * 0.40, 0.32, 0.65), Vector3(0.09, 0.72, 0.37), RUST)
		fin.rotation = Vector3(0.36, 0, -side * 0.23)
	return model

static func battery() -> Node3D:
	var model := Node3D.new()
	model.name = "RelayBattery"
	box(model, Vector3.ZERO, Vector3(1.6, 0.45, 1.9), INK)
	box(model, Vector3(0, 0.27, 0), Vector3(1.35, 0.23, 1.56), COPPER)
	rock(model, Vector3(0, 0.38, 0.1), 0.54, 0.43, RUST, 0.72)
	for side in [-1, 1]:
		box(model, Vector3(side * 0.23, 0.66, 0.65), Vector3(0.16, 0.14, 1.25), IVORY)
		box(model, Vector3(side * 0.76, 0.26, 0), Vector3(0.11, 0.07, 0.91), GOLD, true)
	return model

static func hostile(boss: bool) -> Node3D:
	var model := Node3D.new()
	model.name = "Citadel" if boss else "Hornet"
	hull(model, Vector3.ZERO, [Vector3(-1.3, 0.05, 0.08), Vector3(-0.65, 0.64, 0.38), Vector3(0.66, 0.70, 0.34), Vector3(1.05, 0.42, 0.28)], COPPER)
	for side in [-1, 1]:
		hull(model, Vector3(side * 0.76, 0, 0), [Vector3(-0.73, 0.12, 0.10), Vector3(0.37, 0.53, 0.21), Vector3(0.75, 0.37, 0.13)], INK, side * 0.34)
		box(model, Vector3(side * 0.87, 0.20, 0.20), Vector3(0.52, 0.12, 0.7), RUST)
		box(model, Vector3(side * 0.89, 0.02, 0.82), Vector3(0.36, 0.12, 0.16), GOLD, true)
	box(model, Vector3(0, 0.34, 0.22), Vector3(0.48, 0.20, 0.49), INK)
	if boss:
		model.scale = Vector3(2.45, 2.35, 2.4)
		for side in [-1, 1]:
			box(model, Vector3(side * 0.68, 0.42, -0.3), Vector3(0.19, 0.36, 1.1), IVORY)
		var core := box(model, Vector3(0, 0.02, 1.07), Vector3(0.63, 0.45, 0.11), AQUA, true)
		core.name = "Core"
	return model

static func rock(root: Node3D, at: Vector3, rad: float, height: float, tint: Color, top: float) -> void:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 7
	mesh.rings = 0
	mesh.height = height
	mesh.bottom_radius = rad
	mesh.top_radius = rad * top
	part.mesh = mesh
	part.position = at + Vector3.UP * height * 0.5
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	part.material_override = material
	root.add_child(part)

static func terrain() -> Node3D:
	var root := Node3D.new()
	root.name = "Viaduct"
	# The stage streams this 40 m section past the formation.
	var sand := box(root, Vector3(0, -7.6, 0), Vector3(170, 1, 40), Color.WHITE)
	var sand_material: StandardMaterial3D = sand.material_override
	var noise := FastNoiseLite.new()
	noise.seed = 83
	noise.frequency = 0.06
	var texture := Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
	for x in 128:
		for y in 128:
			var value := (noise.get_noise_2d(x, y * 2.7) + 1.0) * 0.5
			texture.set_pixel(x, y, Color("98624f").lerp(Color("d8ad77"), snappedf(value, 0.12)))
	sand_material.albedo_texture = ImageTexture.create_from_image(texture)
	sand_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	sand_material.uv1_scale = Vector3(12, 3, 1)
	for x in [-2.7, 2.7]:
		box(root, Vector3(x, -5.6, 0), Vector3(1.25, 0.45, 40), INK)
		for edge in [-0.44, 0.44]:
			box(root, Vector3(x + edge, -5.32, 0), Vector3(0.12, 0.1, 40), IVORY)
		for z in [-15, -5, 5, 15]:
			box(root, Vector3(x, -6.45, z), Vector3(0.64, 1.45, 1), COPPER)
	for z in range(-19, 20, 2):
		box(root, Vector3(0, -5.88, z), Vector3(7.1, 0.19, 0.32), Color("765448"))
	for side in [-1, 1]:
		var pad := Vector3(side * 8.7, -6.95, side * 6.3)
		box(root, pad, Vector3(3.7, 0.35, 7.4), Color("414953"))
		for dz in [-2, 1]:
			box(root, pad + Vector3(0, 0.75, dz), Vector3(2.3, 1.2, 1.65), COPPER)
			box(root, pad + Vector3(0, 1.37, dz), Vector3(1.8, 0.08, 1), IVORY)
		var mast := Vector3(side * 5.3, -4.65, side * 16)
		box(root, mast, Vector3(0.27, 4.7, 0.35), INK)
		box(root, mast + Vector3(0, 2.45, 0), Vector3(0.35, 0.28, 0.4), GOLD, true)
	for i in 6:
		var x := [-20, -43, -63, 19, 42, 57][i] as int
		var z := [-10, 13, -1, 11, -11, 6][i] as int
		var radius := 4.0 + (i % 3) * 2.8
		var height := [7, 13, 20, 3, 12, 17][i] as int
		rock(root, Vector3(x, -7.1, z), radius, height * 0.60, Color("995e4d"), 0.82)
		rock(root, Vector3(x, -7.1 + height * 0.60, z), radius * 0.82, height * 0.24, Color("d09568"), 0.94)
		rock(root, Vector3(x, -7.1 + height * 0.84, z), radius * 0.77, height * 0.16, Color("a66e54"), 0.90)
		rock(root, Vector3(x + 2.8, -7.1, z - 7), radius * 0.68, height * 0.45, Color("ac785d"), 0.66)
	return root
