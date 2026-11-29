class_name Climbable
extends Area2D
## Vertical climb zone (ladder, hanging roots). Myu mounts it with W/S + Space while his
## body overlaps it, then W/S climbs; topping out places him on the ledge at top_exit_x.

@export var top_y: float = 0.0  ## world y of the ledge surface he steps onto
@export var top_exit_x: float = 0.0  ## world x he steps onto when reaching the top
