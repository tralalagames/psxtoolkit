@tool
extends RefCounted
## Cross sections traced on the character sheet. Each row records height on the
## sheet, front center/half-width, then depth center/half-width in sheet pixels.
const SHEET := Vector2(1320,887)
const PIXELS_PER_METRE := 450.0
const SIDES := 10
const ART = preload("res://addons/psx_toolkit/primers/turn_based_rpg/art_3d.gd")
var surface_material := StandardMaterial3D.new()

func build() -> Node3D:
	surface_material.albedo_texture = load("res://addons/psx_toolkit/primers/action_rpg/art/investigator-atlas.png")
	surface_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	surface_material.roughness = 1
	var rig := preload("res://addons/psx_toolkit/primers/action_rpg/investigator.gd").new()
	rig.name = "Investigator"
	var torso := _part(rig,"Jacket",Vector3.ZERO,[
		[165,270,32,0,25],[184,270,60,0,36],[213,270,62,2,43],
		[258,270,55,1,39],[301,270,57,0,36]])
	_part(torso,"Waist",Vector3.ZERO,[[275,270,44,1,31],[322,270,42,1,30],[349,270,49,0,36]])
	_part(rig,"Belt",Vector3.ZERO,[[330,270,49,0,35],[354,270,55,0,38],[387,270,62,-1,43],[412,270,61,-2,39],[426,270,54,-1,34]])
	_part(torso,"Neck",Vector3.ZERO,[[140,270,18,6,17],[167,270,21,5,19],[194,270,26,6,21]])
	_part(torso,"Head",Vector3.ZERO,[[48,270,27,0,28],[73,270,40,0,41],
		[100,270,37,4,46],[125,270,31,9,43],[145,270,21,13,32],[153,270,11,16,20]])
	# The bob has an open face. The changing hem makes bangs at the front and
	# longer panels behind the ears, preserving the profile of the painting.
	_part(torso,"Bob",Vector3.ZERO,[[35,269,9,-8,12],[43,268,32,-8,35],
		[62,268,47,-6,48],[82,268,51,-7,52],[105,268,58,-7,52]],true)
	for side in [-1,1]:
		var prefix := "Right" if side == -1 else "Left"
		var shoulder := _point(270+side*66,193,0)
		var elbow := _point(270+side*128,303,-4)
		var arm := _limb(torso,prefix+"Arm",shoulder,side,[
			[182,58,15,0,20],[197,68,22,0,25],[229,86,22,-1,23],
			[262,103,21,-2,22],[282,112,26,-3,24],[310,127,21,-4,22]])
		var hand := _limb(arm,prefix+"Forearm",elbow,side,[
			[297,125,18,-4,16],[320,137,16,-4,17],[352,157,12,-6,11],
			[375,173,10,-7,9],[382,176,14,-7,13],[404,184,14,-6,13],
			[426,193,12,-5,12],[448,202,8,-5,9],[456,205,4,-5,5]])
		if side == -1:
			var grip := _point(270-195,427,2) - elbow
			# Local emitter points down in the rest pose and forward as the arm lifts.
			ART.box(hand,"ArcCaster",grip+Vector3(0,-0.046,0.025),Vector3(0.053,0.15,0.058),Color("343e45"))
			ART.box(hand,"ChargeLight",grip+Vector3(0,-0.105,0.054),Vector3(0.032,0.02,0.012),Color("efb565"))
		var hip := _point(270+side*40,394,0)
		var knee := _point(270+side*67,574,1)
		var thigh := _limb(rig,prefix+"Thigh",hip,side,[
			[388,40,32,0,37],[427,48,35,0,39],[466,56,34,0,37],
			[500,60,31,-1,33],[551,66,26,-1,28],[581,68,24,1,26]])
		_limb(thigh,prefix+"Shin",knee,side,[
			[567,67,24,1,26],[597,70,27,-1,27],[632,77,32,-2,33],
			[660,81,34,-4,33],[690,85,21,-4,25],[707,88,25,-3,26],
			[728,88,23,-2,24],[754,91,22,0,24],[780,93,25,7,30],
			[800,96,28,15,43],[822,96,29,15,43]])
		_limb(thigh,"CargoPocket",hip,side,[[413,86,10,0,22],[427,89,12,0,24],[488,85,11,0,23],[495,84,9,0,19]])
	return rig

func _point(x: float, y: float, depth: float) -> Vector3:
	return Vector3(x-270,827-y,depth)/PIXELS_PER_METRE

func _limb(parent: Node3D, label: String, pivot: Vector3, side: int, rows: Array) -> MeshInstance3D:
	for row in rows: row[1] = 270+side*row[1]
	return _part(parent,label,pivot,rows)

func _uv(point: Vector3, facing: Vector3) -> Vector2:
	var p := point * PIXELS_PER_METRE
	var u := 270+p.x
	if facing.z < -0.40: u = 1074-p.x
	elif facing.z < 0.40: u = 668+p.z
	return Vector2(u,827-p.y)/SHEET

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, pivot: Vector3, direction: Vector3) -> void:
	var normal := (c-a).cross(b-a).normalized()
	for point: Vector3 in [a,b,c]:
		st.set_uv(_uv(point,direction))
		st.set_normal(normal)
		st.add_vertex(point-pivot)

func _part(parent: Node3D, label: String, pivot: Vector3, rows: Array, hair := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for row_index in rows.size():
		var row: Array = rows[row_index]
		var ring := PackedVector3Array()
		for i in SIDES:
			var angle := TAU*i/SIDES
			var y: float = row[0]
			if hair and row_index == rows.size()-1:
				y += 43 * (1-clampf(cos(angle),0,1)) - 16 * maxf(0,cos(angle)) + (5 if i%2 else -3)
			ring.append(_point(row[1]+row[2]*sin(angle),y,row[3]+row[4]*cos(angle)))
		for i in SIDES:
			var next := (i+1)%SIDES
			var mid := TAU*(i+0.5)/SIDES
			var direction := Vector3(sin(mid),0,cos(mid))
			if not previous.is_empty():
				_triangle(st,previous[i],previous[next],ring[next],pivot,direction)
				_triangle(st,previous[i],ring[next],ring[i],pivot,direction)
			if row_index == 0:
				_triangle(st,ring[next],ring[i],_point(row[1],row[0],row[3]),pivot,Vector3.BACK)
			elif row_index == rows.size()-1:
				_triangle(st,ring[i],ring[next],_point(row[1],row[0],row[3]),pivot,Vector3.BACK)
		previous = ring
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = st.commit()
	part.material_override = surface_material
	var parent_pivot: Vector3 = parent.get_meta("sheet_pivot",Vector3.ZERO)
	part.position = pivot-parent_pivot
	part.set_meta("sheet_pivot",pivot)
	parent.add_child(part,true)
	return part
