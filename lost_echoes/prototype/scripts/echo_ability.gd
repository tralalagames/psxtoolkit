extends PSXAdventureItemAction
func use(actor: Node) -> bool:
	var room := actor.get_parent()
	if room.has_method("reveal_echo"): return room.reveal_echo(actor)
	return false

