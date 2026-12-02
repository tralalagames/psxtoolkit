@tool
class_name PSXFPSWeapon
extends PSXHorrorWeapon
## Zero magazine size uses the shared inventory directly, one round per shot.
@export_range(0, 200) var magazine_size := 12
@export_range(0.1, 10, 0.05) var reload_seconds := 1.2
