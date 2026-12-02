@tool
class_name PSXVectorShmupProfile
extends PSXSessionProfile

@export_range(1, 30, 0.1) var handling := 9.0
@export_range(1, 30, 0.1) var scroll_speed := 9.0
@export_range(0.07, 1, 0.01) var shot_interval := 0.17
@export_range(1, 20, 0.1) var pulse_recharge := 5.5
@export_range(1, 120) var carrier_health := 26
## Extra reach beyond a target's projected hit area, in native viewport pixels.
@export_range(0, 12, 0.5) var chase_snap_pixels := 5.0
