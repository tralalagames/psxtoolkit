extends RefCounted
static func box(parent: Node3D, title: String, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = title
	mesh.position = at
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1
	mesh.material_override = material
	parent.add_child(mesh)
	return mesh
static func character(definition: PSXRPGCharacter) -> Node3D:
	if definition.model != null: return definition.model.instantiate()
	var root := Node3D.new()
	root.name = "Visual"
	var color := definition.color
	if definition.monster:
		box(root, "Shell", Vector3(0, 0.6, 0), Vector3(1.2, 1.0, 1), color)
		box(root, "Crown", Vector3(0, 1.2, 0), Vector3(0.65, 0.3, 0.65), color.lightened(0.2))
		for x in [-0.3, 0.3]: box(root, "Eye", Vector3(x, 0.85, 0.52), Vector3(0.2, 0.2, 0.08), Color("f6dd9d"))
	else:
		box(root, "Coat", Vector3(0, 0.8, 0), Vector3(0.65, 0.75, 0.4), color)
		box(root, "Head", Vector3(0, 1.45, 0), Vector3(0.5, 0.5, 0.46), Color("ebc897"))
		box(root, "Hair", Vector3(0, 1.7, 0), Vector3(0.58, 0.17, 0.52), color.darkened(0.25))
		box(root, "Scarf", Vector3(0, 1.2, 0.02), Vector3(0.7, 0.12, 0.5), Color("e6be75"))
		for x in [-0.2, 0.2]: box(root, "Boot", Vector3(x, 0.2, 0.02), Vector3(0.25, 0.4, 0.5), Color("263443"))
		for x in [-0.13, 0.13]: box(root, "Eye", Vector3(x, 1.5, 0.24), Vector3(0.08, 0.08, 0.03), Color("263443"))
	return root
