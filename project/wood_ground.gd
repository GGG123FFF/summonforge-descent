extends Node2D
# Thornwood's still ground, drawn once into its own SubViewport (see world_wood.gd "thorn_ground_ready").

var w: Node = null

func _draw() -> void:
	if w != null: w.draw_thorn_ground(self)
