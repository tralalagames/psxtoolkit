@tool
class_name PSXInventoryLayout
extends Resource
## Saved design consumed by both the editor preview and runtime inventory view.
enum Preset { CATEGORIZED, GRID, EQUIPMENT }
@export var title := "INVENTORY"
@export var canvas_size := Vector2i(426, 240)
@export var background := Color("101b27")
@export var panel_color := Color("233442")
@export var border_color := Color("8c987e")
@export var slot_color := Color("172733")
@export var accent_color := Color("e7cb83")
@export var text_color := Color("e9e4cf")
@export var background_texture: Texture2D
## Optional StyleBoxTexture/StyleBoxFlat resources for game-specific artwork.
@export var panel_style: StyleBox
@export var slot_style: StyleBox
@export var sections: Array[PSXInventorySection] = []
func validate() -> PackedStringArray:
	var issues := PackedStringArray()
	if canvas_size.x < 160 or canvas_size.y < 120: issues.append("Canvas must be at least 160 x 120")
	for index in sections.size():
		var section := sections[index]
		if section == null:
			issues.append("Empty section %d" % (index + 1))
			continue
		if section.slot_count < 1 or section.columns < 1 or section.cell_size < 12 or section.gap < 0:
			issues.append("Invalid slot dimensions: " + section.title)
		var rect := Rect2i(section.position, section.extent())
		if not Rect2i(Vector2i.ZERO, canvas_size).encloses(rect): issues.append("Outside canvas: " + section.title)
	return issues
static func create(preset: Preset = Preset.CATEGORIZED) -> PSXInventoryLayout:
	var layout := PSXInventoryLayout.new()
	if preset == Preset.CATEGORIZED:
		layout.sections.append(_grid("WEAPONS / ARMOR", Vector2i(8, 22), 8, 8, 24, PSXInventorySection.Filter.GEAR))
		layout.sections.append(_grid("ITEMS", Vector2i(8, 84), 16, 8, 24, PSXInventorySection.Filter.ITEMS))
		layout.sections.append(_grid("ABILITIES", Vector2i(8, 173), 8, 8, 24, PSXInventorySection.Filter.ABILITIES))
		layout.sections.append(_panel("SELECTED", PSXInventorySection.Kind.DETAILS, Vector2i(236, 22), Vector2i(182, 108)))
		layout.sections.append(_panel("COINS", PSXInventorySection.Kind.COUNTER, Vector2i(236, 135), Vector2i(182, 19)))
		var gear := _grid("EQUIPPED", Vector2i(258, 175), 4, 4, 30, PSXInventorySection.Filter.ALL)
		gear.kind = PSXInventorySection.Kind.EQUIPMENT
		layout.sections.append(gear)
	elif preset == Preset.GRID:
		layout.sections.append(_grid("BAG", Vector2i(8, 24), 32, 8, 26, PSXInventorySection.Filter.ALL))
		layout.sections.append(_panel("SELECTED", PSXInventorySection.Kind.DETAILS, Vector2i(252, 24), Vector2i(166, 155)))
		var gear := _grid("EQUIPPED", Vector2i(8, 175), 4, 4, 26, PSXInventorySection.Filter.ALL)
		gear.kind = PSXInventorySection.Kind.EQUIPMENT
		layout.sections.append(gear)
		layout.sections.append(_panel("COINS", PSXInventorySection.Kind.COUNTER, Vector2i(252, 190), Vector2i(166, 22)))
	else:
		var gear := _grid("EQUIPMENT", Vector2i(8, 24), 4, 4, 34, PSXInventorySection.Filter.ALL)
		gear.kind = PSXInventorySection.Kind.EQUIPMENT
		layout.sections.append(gear)
		layout.sections.append(_grid("COLLECTION", Vector2i(8, 88), 24, 8, 24, PSXInventorySection.Filter.ALL))
		layout.sections.append(_panel("SELECTED", PSXInventorySection.Kind.DETAILS, Vector2i(236, 24), Vector2i(182, 176)))
		layout.sections.append(_panel("COINS", PSXInventorySection.Kind.COUNTER, Vector2i(236, 205), Vector2i(182, 20)))
	return layout
static func _grid(title: String, position: Vector2i, count: int, cols: int, pixels: int, filter: PSXInventorySection.Filter) -> PSXInventorySection:
	var section := PSXInventorySection.new()
	section.title = title
	section.position = position
	section.slot_count = count
	section.columns = cols
	section.cell_size = pixels
	section.filter = filter
	return section
static func _panel(title: String, kind: PSXInventorySection.Kind, position: Vector2i, size: Vector2i) -> PSXInventorySection:
	var section := PSXInventorySection.new()
	section.title = title
	section.kind = kind
	section.position = position
	section.panel_size = size
	return section
