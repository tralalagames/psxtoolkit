class_name PSXSideInput
extends PSXAdventureModule
@export var profile: PSXSideControls
func setup(owner_actor: Node) -> void:
	super.setup(owner_actor)
	if profile != null: profile.install()
func hint(action: StringName) -> String:
	return profile.hint(action) if profile != null else str(action)
func sample() -> Dictionary:
	return {"move": Input.get_axis("pf_left", "pf_right"), "vertical": Input.get_axis("pf_up", "pf_down"),
		"jump": Input.is_action_just_pressed("pf_jump"), "jump_up": Input.is_action_just_released("pf_jump"),
		"run": Input.is_action_pressed("pf_run"), "attack": Input.is_action_just_pressed("pf_attack"),
		"shoot": Input.is_action_pressed("pf_attack"), "ability": Input.is_action_just_pressed("pf_ability"), "dash": Input.is_action_just_pressed("pf_dash"),
		"item": Input.is_action_just_pressed("pf_item"), "previous": Input.is_action_just_pressed("pf_previous"),
		"next": Input.is_action_just_pressed("pf_next")}

