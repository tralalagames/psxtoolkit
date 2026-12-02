class_name PSXItemPresentation
extends Control
## A custom presentation scene can extend this class and supply these nodes.
## Animate the card with an AnimationPlayer or override present()/dismiss().
@export var name_label: Label
@export var description_label: Label
@export var icon_rect: TextureRect
@export var animation_player: AnimationPlayer
@export var intro_animation: StringName = &""
@export var outro_animation: StringName = &""
var accepted := false
var accepting := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if name_label != null:
		return
	var shade := ColorRect.new()
	shade.color = Color(0.01, 0.015, 0.03, 0.7)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(260, 140)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101c30")
	style.border_color = Color("dfbd71")
	style.set_border_width_all(1)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var heading := Label.new()
	heading.text = "ITEM ACQUIRED"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 10)
	heading.modulate = Color("dfbd71")
	column.add_child(heading)
	icon_rect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(32, 32)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	column.add_child(icon_rect)
	name_label = Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 14)
	column.add_child(name_label)
	description_label = Label.new()
	description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description_label.add_theme_font_size_override("font_size", 10)
	column.add_child(description_label)
	var prompt := Label.new()
	prompt.text = "[Enter / Space] Continue"
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 10)
	column.add_child(prompt)

func present(item: PSXItem, quantity: int) -> void:
	name_label.text = item.display_name + ("  x%d" % quantity if quantity > 1 else "")
	if description_label != null: description_label.text = item.description
	if icon_rect != null:
		icon_rect.texture = item.icon
		icon_rect.visible = item.icon != null
	accepted = false
	accepting = false
	await _animate(intro_animation, true)
	accepting = true

func accept() -> void:
	if accepting: accepted = true

func dismiss() -> void:
	accepting = false
	await _animate(outro_animation, false)

func _animate(animation: StringName, entering: bool) -> void:
	if animation_player != null and animation_player.has_animation(animation):
		var clip := animation_player.get_animation(animation)
		if clip.loop_mode == Animation.LOOP_NONE:
			animation_player.play(animation)
			animation_player.advance(0)
			# Bound the wait even if a custom animation stops itself.
			var elapsed := 0.0
			while animation_player.is_playing() and elapsed < minf(clip.length + 1, 30):
				await get_tree().process_frame
				elapsed += get_process_delta_time()
			# Preserve the final pose while the card waits for acknowledgement.
			animation_player.stop(true)
			return
	var tween := create_tween()
	modulate.a = 0.0 if entering else 1.0
	tween.tween_property(self, "modulate:a", 1.0 if entering else 0.0, 0.18)
	await tween.finished
