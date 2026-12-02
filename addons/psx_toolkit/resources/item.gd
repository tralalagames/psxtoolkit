@tool
class_name PSXItem
extends Resource
@export var id: StringName = &""
@export var display_name: String = "New item"
@export_multiline var description: String = ""
@export var icon: Texture2D

## Item identity/category is shared by cutscene rewards and genre primers.
enum Category { KEY_ITEM, CONSUMABLE, CURRENCY, EQUIPMENT }
enum EquipmentKind { NONE, WEAPON, ARMOR, ABILITY }
@export var category: Category = Category.KEY_ITEM
@export var equipment_kind: EquipmentKind = EquipmentKind.NONE
## A primer-specific action/stat resource. Custom systems can supply another resource.
@export var behavior: Resource
