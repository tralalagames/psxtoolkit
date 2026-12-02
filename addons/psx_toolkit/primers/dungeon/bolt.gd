extends Node3D
var source: PSXDungeonPlayer
var direction := Vector3.FORWARD
var speed := 12.0
var damage := 25
var tint := Color("82c9f0")
var life := 3.0
func _ready() -> void:
	var mesh := MeshInstance3D.new(); var orb := SphereMesh.new(); orb.radius = 0.12; orb.height = 0.24; mesh.mesh = orb
	var material := StandardMaterial3D.new(); material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; material.albedo_color = tint; mesh.material_override = material; add_child(mesh)
func _physics_process(delta: float) -> void:
	if get_node("/root/PSX").player_locked: return
	life -= delta
	if life <= 0 or not is_instance_valid(source): queue_free(); return
	var end := global_position + direction * speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, end, 1 | 4, [source.get_rid()]))
	if not hit.is_empty():
		if hit.collider.has_method("receive_hit"): hit.collider.receive_hit(damage, source)
		queue_free(); return
	global_position = end
