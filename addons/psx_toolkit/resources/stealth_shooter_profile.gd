@tool
class_name PSXStealthShooterProfile
extends PSXAction3DProfile

@export_range(0.15, 1.0) var crouch_speed_multiplier := 0.6
## Radius around the unassisted crosshair, as a fraction of viewport height.
@export_range(0.0, 0.15) var focus_assist_radius := 0.065
@export var pulse_sound: AudioStream
@export var switch_sound: AudioStream
@export var alarm_sound: AudioStream
