class_name StageWall
extends StaticBody2D

## Invisible stage boundary. Fighters stop against it, and pushback into it moves the attacker.

const THICKNESS: float = 100.0
const HEIGHT: float = 4000.0


## inner_edge_x: x of the side that faces the stage. side: -1 for the left wall, 1 for the right.
static func create(inner_edge_x: float, side: int) -> StageWall:
	var wall := StageWall.new()
	wall.position = Vector2(inner_edge_x + side * THICKNESS * 0.5, 0.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(THICKNESS, HEIGHT)
	shape.shape = rect
	wall.add_child(shape)
	return wall
