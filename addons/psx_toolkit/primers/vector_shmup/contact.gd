extends Node3D

var hp := 2
var radius := 0.77
var age := 0.0
var origin := Vector3.ZERO
var view := PSXFlightLeg.View.SIDE
var battery := false
var boss := false
var cooldown := 1.9
var stagger := 0.0
var exposed := true
var flash := 0.0

func position_at(time: float) -> Vector3:
	if boss:
		return Vector3(sin(time * 0.49) * 3.8, cos(time * 0.68) * 1.45, -18 + 2.0 * sin(time * 0.27))
	var point := origin + Vector3.BACK * time * (3.7 if view == PSXFlightLeg.View.CHASE else 2.3)
	if not battery:
		var sway := sin(time * 1.7 + stagger) * 0.65
		if view == PSXFlightLeg.View.SIDE: point.y += sway
		else: point.x += sway
	return point

func fly(delta: float) -> void:
	age += delta
	cooldown -= delta
	flash = maxf(0, flash - delta)
	position = position_at(age)
	if boss:
		exposed = fmod(age, 5.0) >= 1.55
		var core := get_child(0).get_node_or_null("Core") as MeshInstance3D
		if core != null: core.visible = exposed
	rotation.z = 0.08 * sin(age * 2 + stagger) if not battery else 0.0
	get_child(0).visible = flash <= 0 or fmod(flash, 0.07) > 0.027
