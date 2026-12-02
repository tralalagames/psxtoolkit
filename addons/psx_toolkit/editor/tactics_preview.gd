@tool
extends Node3D
var fingerprint := ""
var wait := 0.0
func _process(delta: float) -> void:
	if not Engine.is_editor_hint(): set_process(false); return
	wait -= delta
	if wait > 0: return
	wait = 0.25
	var board: PSXTacticsBoard = get_parent().get("board"); var profile: PSXTacticsProfile = get_parent().get("profile")
	if board == null or profile == null: return
	var next := str([board.width,board.depth,board.elevations,board.blocked,board.party_cells,board.enemy_cells,profile.tile_size,profile.height_step])
	if next == fingerprint: return
	fingerprint = next
	for child in get_children(): remove_child(child); child.queue_free()
	for y in board.depth:
		for x in board.width:
			var cell := Vector2i(x,y); var mesh := MeshInstance3D.new(); var box := BoxMesh.new(); box.size = Vector3(profile.tile_size*0.96,0.25+board.height_at(cell)*profile.height_step,profile.tile_size*0.96); mesh.mesh = box; mesh.position = Vector3((x-(board.width-1)*0.5)*profile.tile_size,board.height_at(cell)*profile.height_step-box.size.y/2,(y-(board.depth-1)*0.5)*profile.tile_size)
			var material := StandardMaterial3D.new(); material.albedo_color = Color("3e4252") if cell in board.blocked else (Color("70bcb0") if cell in board.party_cells else (Color("c78789") if cell in board.enemy_cells else Color("7c8c7b"))); mesh.material_override = material; add_child(mesh)
