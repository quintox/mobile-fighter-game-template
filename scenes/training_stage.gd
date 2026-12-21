class_name TrainingStage
extends Node2D

## Playable 1v1 training arena with stage walls, HUD, and touch controls.
## Fighters turn to face each other on their own (Fighter.can_turn_around()).

const FIGHTER_DATA: FighterData = preload("res://fighters/dummy_striker/dummy_striker.tres")
## Near-white Idle for P2, so the two fighters can be told apart.
const P2_IDLE_COLOR: Color = Color(0.92, 0.92, 0.92)
const FLOOR_Y: float = 540.0
## Inner wall edges. A fighter's center stops half a body width (24 px) inside them.
const LEFT_WALL_X: float = 56.0
const RIGHT_WALL_X: float = 1224.0

var p1: Fighter
var p2: Fighter
var hud: MatchHUD
var _round_over: bool = false


func _ready() -> void:
	_build_arena_geometry()

	p1 = Fighter.new()
	p1.name = "Player1"
	p1.data = FIGHTER_DATA
	p1.player_prefix = "p1_"
	p1.position = Vector2(420.0, FLOOR_Y)
	p1.facing_direction = 1
	add_child(p1)

	p2 = Fighter.new()
	p2.name = "TrainingDummy"
	p2.data = FIGHTER_DATA
	p2.idle_color = P2_IDLE_COLOR
	p2.is_ai_controlled = true
	p2.player_prefix = "p2_"
	p2.position = Vector2(860.0, FLOOR_Y)
	p2.facing_direction = -1
	add_child(p2)
	p2.set_facing(-1)

	hud = MatchHUD.new()
	add_child(hud)
	hud.bind_fighters(p1, p2)

	var touch_ui := TouchControls.new()
	add_child(touch_ui)

	p1.defeated.connect(_on_fighter_defeated)
	p2.defeated.connect(_on_fighter_defeated)


func _build_arena_geometry() -> void:
	var bg := ColorRect.new()
	bg.position = Vector2(-1000.0, -400.0)
	bg.size = Vector2(3280.0, 1520.0)
	bg.color = Color(0.11, 0.13, 0.17)
	add_child(bg)

	var floor_visual := ColorRect.new()
	floor_visual.position = Vector2(-1000.0, FLOOR_Y)
	floor_visual.size = Vector2(3280.0, 600.0)
	floor_visual.color = Color(0.18, 0.21, 0.26)
	add_child(floor_visual)

	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(640.0, FLOOR_Y + 25.0)
	var floor_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(1400.0, 50.0)
	floor_shape.shape = rect
	floor_body.add_child(floor_shape)
	add_child(floor_body)

	add_child(StageWall.create(LEFT_WALL_X, -1))
	add_child(StageWall.create(RIGHT_WALL_X, 1))


func _on_fighter_defeated(loser: Fighter) -> void:
	if _round_over:
		return
	_round_over = true

	var winner_name := "Player 1" if loser == p2 else "Training Dummy"
	hud.set_status("K.O.! %s Wins — Resetting..." % winner_name)
	await get_tree().create_timer(1.5).timeout
	get_tree().reload_current_scene()
