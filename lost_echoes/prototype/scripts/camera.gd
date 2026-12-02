extends PSXAction3DCamera
## Authored orthographic shot; move the Camera3D in the scene to recompose it.
func snap() -> void:
	fixed = fallback
	if fixed != null: fixed.make_current()
func track(_delta: float) -> void: pass
func select_fixed(_force := false) -> void: snap()
func look(_delta_input: Vector2) -> void: pass

