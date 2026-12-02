@tool
class_name PSXRPGRules
extends Resource
@export_range(2, 99) var maximum_level := 20
@export_range(1, 999) var xp_step := 18
@export_range(0.1, 1) var guard_multiplier := 0.5
@export_range(1, 3) var weakness_multiplier := 1.5
@export_range(0, 1) var escape_chance := 1.0
@export var heal_on_level := true
func threshold(level: int) -> int: return xp_step * level * (level - 1) / 2
func amount(source: Dictionary, target_stats: Dictionary, skill: PSXRPGSkill, guarded: bool, weakness: StringName) -> int:
	if skill.effect != PSXRPGSkill.Effect.DAMAGE: return skill.power + (int(source.magic) / 2 if skill.magic else 0)
	var damage := maxf(1, skill.power + float(source.magic if skill.magic else source.attack) - float(target_stats.defense) * (0.4 if skill.magic else 0.75))
	if weakness != &"" and weakness == skill.element: damage *= weakness_multiplier
	if guarded: damage *= guard_multiplier
	return maxi(1, roundi(damage))
func turn_order(commands: Array[Dictionary]) -> Array[Dictionary]:
	var ordered := commands.duplicate()
	ordered.sort_custom(func(a, b): return a.speed > b.speed if a.speed != b.speed else a.unit < b.unit)
	return ordered
