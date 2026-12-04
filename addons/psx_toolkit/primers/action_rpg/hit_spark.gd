extends Node3D

const LIFE := 0.14
var elapsed := 0.0

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= LIFE:
		queue_free()
		return
	for shard: MeshInstance3D in get_children():
		shard.position += shard.basis.y.normalized() * delta * 1.4
		shard.scale = Vector3.ONE * (1.0 - pow(elapsed / LIFE, 2))
