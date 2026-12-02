class_name PSXAdventureHealth
extends PSXAdventureModule
signal changed(current: int, maximum: int)
signal damaged(amount: int, source: Node)
signal depleted()
@export_range(1, 999) var maximum := 8
@export_range(0, 3, 0.05) var invulnerability_seconds := 0.65
var current := 0
var invulnerability := 0.0
var vulnerable := true
func setup(owner_actor: Node) -> void:
	super.setup(owner_actor)
	current = maximum
func tick(delta: float, _frame: Dictionary) -> void:
	invulnerability = maxf(0, invulnerability - delta)
func receive(amount: int, source: Node = null) -> bool:
	if not enabled or not vulnerable or current <= 0 or invulnerability > 0 or amount <= 0: return false
	current = maxi(0, current - amount)
	invulnerability = invulnerability_seconds
	changed.emit(current, maximum)
	damaged.emit(amount, source)
	if current == 0: depleted.emit()
	return true
func heal(amount: int) -> bool:
	if current <= 0 or current >= maximum or amount <= 0: return false
	current = mini(maximum, current + amount)
	changed.emit(current, maximum)
	return true

