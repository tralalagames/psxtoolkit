@tool
class_name PSXRPGEnemyAI
extends Resource
## Override choose() to replace enemy targeting and skill selection.
@export var prefer_weakest := true
func choose(battle: Node, index: int) -> Dictionary:
	var skill: PSXRPGSkill = battle.profile.attack
	for candidate in battle.units[index].definition.skills:
		if candidate.effect == PSXRPGSkill.Effect.DAMAGE and candidate.mp_cost <= battle.units[index].state.mp:
			skill = candidate
			break
	var choices: Array[int] = battle.targets(index, skill)
	if choices.is_empty(): return {}
	if prefer_weakest: choices.sort_custom(func(a, b): return battle.units[a].state.hp < battle.units[b].state.hp)
	return {"unit": index, "skill": skill, "target": choices[0], "item": &"", "speed": battle.units[index].stats.speed}
