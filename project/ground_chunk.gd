extends Node2D
# One 512px square of the overworld's still ground (turf, roads, cliffs, forest floor, the mountain),
# drawn once into its own SubViewport and then shown as a single texture until something on it changes.
# See world_core.gd "ground chunks".

var w: Node = null
var rect := Rect2()

func _draw() -> void:
	if w != null: w.draw_chunk(self, rect)
