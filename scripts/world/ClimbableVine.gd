class_name ClimbableVine
extends Area2D
## Climbable wooden ladder or woven root-vine zone detected by Myu's ClimbDetector.

@export var center_x_align: bool = true


func get_climb_x() -> float:
	return global_position.x
