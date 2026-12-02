class_name PSXAdventureItemAction
extends Resource
## Custom equipped items extend this resource and implement use(actor).
@export var item_id: StringName = &"herb"
@export var title := "Healing herb"
func use(_actor: Node) -> bool:
	return false

