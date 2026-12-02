extends PSXHorrorInteraction
func activate(actor: Node) -> bool:
	if get_node("/root/PSX").player_locked: return false
	return get_parent().remember(actor)

