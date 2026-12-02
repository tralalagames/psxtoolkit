extends SceneTree
func _initialize() -> void:
 var result := preload("res://addons/psx_toolkit/editor/tactics_builder.gd").generate("res://examples/tactics",true)
 print("Tactics builder: ",result)
 for use_3d in [false,true]:
  result = preload("res://addons/psx_toolkit/editor/rail_shooter_builder.gd").generate("res://examples/rail_shooter_3d" if use_3d else "res://examples/rail_shooter_2d",use_3d,true)
  print("Rail shooter builder: ",result)
 result = preload("res://addons/psx_toolkit/editor/rhythm_builder.gd").generate("res://examples/rhythm",true)
 print("Rhythm builder: ",result)
 quit(result.error)

