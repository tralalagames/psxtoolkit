extends Node3D
var direction := Vector3.RIGHT
var speed := 17.0
var damage := 1
var hostile := false
var source: Node
var life := 2.0
func _ready() -> void:
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12
	mesh.height = 0.24
	mesh.radial_segments = 8
	mesh.rings = 4
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("ff967c") if hostile else Color("ffe2a3")
	visual.material_override = material
	add_child(visual)
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	life -= delta
	if life <= 0: queue_free(); return
	var next := global_position + direction * speed * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next, 1 | (2 if hostile else 4))
	if is_instance_valid(source) and source is CollisionObject3D: query.exclude = [source.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		if hit.collider.has_method("receive_hit"): hit.collider.receive_hit(damage, source, "projectile")
		queue_free()
		return
	global_position = next
