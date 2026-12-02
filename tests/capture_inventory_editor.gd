@tool
extends Node
var host: EditorPlugin
func _ready() -> void: _run.call_deferred()
func _run() -> void:
	for frame in 120: await get_tree().process_frame
	var design := preload("res://addons/psx_toolkit/editor/inventory_editor.gd").new()
	design.undo = host.get_undo_redo()
	host.add_control_to_bottom_panel(design, "PSX Inventory")
	design.edit(load("res://examples/adventure/inventory_layout.tres"))
	EditorInterface.open_scene_from_path("res://examples/adventure/courtyard.tscn")
	EditorInterface.set_main_screen_editor("2D")
	EditorInterface.get_base_control().get_window().size = Vector2i(1560, 1000)
	host.make_bottom_panel_item_visible(design)
	await get_tree().create_timer(2.0).timeout
	while EditorInterface.get_resource_filesystem().is_scanning(): await get_tree().process_frame
	RenderingServer.force_draw(true)
	var result := EditorInterface.get_base_control().get_viewport().get_texture().get_image().save_png("res://inventory-designer.png")
	print("Inventory designer capture: ", error_string(result))
	host.remove_control_from_bottom_panel(design)
	design.free()
	get_tree().quit(0 if result == OK else 1)
