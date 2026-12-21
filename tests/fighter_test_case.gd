class_name FighterTestCase
extends GutTest

## Base for fighter tests. Fixtures are lazy: each is built on first use and freed after each test.
## Both fighters use virtual input only, so tests drive them through their InputBuffer.
## Layouts are given in base-size pixels (a 48 px wide, 110 px tall body) and passed through px(),
## so the tests hold for any FighterData.body_scale.

## Body scale of the default fighter.
var body_scale: float = (load(Fighter.DEFAULT_DATA_PATH) as FighterData).body_scale

var p1: Fighter:
	get:
		if _p1 == null:
			_p1 = spawn_fighter("p1_", Vector2(px(200.0), 300.0), 1)
		return _p1

var p2: Fighter:
	get:
		if _p2 == null:
			_p2 = spawn_fighter("p2_", Vector2(px(250.0), 300.0), -1)
		return _p2

var arena_floor: StaticBody2D:
	get:
		if _arena_floor == null:
			_arena_floor = _spawn_floor()
		return _arena_floor

var _p1: Fighter
var _p2: Fighter
var _arena_floor: StaticBody2D


func before_each() -> void:
	_p1 = null
	_p2 = null
	_arena_floor = null


func spawn_fighter(prefix: String, pos: Vector2, facing: int) -> Fighter:
	var fighter := Fighter.new()
	fighter.is_ai_controlled = true
	fighter.player_prefix = prefix
	fighter.position = pos
	fighter.facing_direction = facing
	add_child_autofree(fighter)
	return fighter


## Adds a StageWall whose stage-facing edge is at inner_edge_x. side: -1 left wall, 1 right wall.
func spawn_wall(inner_edge_x: float, side: int) -> StageWall:
	var wall := StageWall.create(inner_edge_x, side)
	add_child_autofree(wall)
	return wall


## A base-size distance in pixels, scaled to the fighter's body.
func px(base: float) -> float:
	return base * body_scale


## Runs exactly n physics frames. GUT's wait_physics_frames(n) runs n + 1.
func advance_frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame


func press(fighter: Fighter, button: MoveData.ButtonType) -> void:
	fighter.input_buffer.record_action(button, MoveData.DirectionModifier.NEUTRAL)


func state_of(fighter: Fighter) -> StringName:
	return fighter.state_machine.current_state.name


func _spawn_floor() -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = Vector2(px(400.0), 325.0)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(px(1000.0), 50.0)
	shape.shape = rect
	body.add_child(shape)
	add_child_autofree(body)
	return body
