class_name FighterAttackState
extends State

var current_move: MoveData
var has_connected: bool = false


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	has_connected = false
	current_move = msg.get("move") as MoveData
	var fighter := actor as Fighter
	if not fighter or not current_move:
		transition_to(&"Idle")
		return

	# Air attacks keep the jump arc
	if not current_move.is_air_move:
		fighter.velocity.x = 0.0
	fighter.current_move_id = current_move.move_id
	fighter.set_body_color(Color(0.95, 0.75, 0.2))
	fighter.set_pose(Fighter.pose_for_move(current_move))


func exit() -> void:
	var fighter := actor as Fighter
	if fighter:
		fighter.hitbox.deactivate()
		fighter.current_move_id = &""


func physics_update(delta: float) -> void:
	var fighter := actor as Fighter
	if not fighter or not current_move:
		transition_to(&"Idle")
		return

	# Landing ends an air attack
	if current_move.is_air_move and elapsed_frames > 0 and fighter.is_on_floor():
		fighter.velocity.x = 0.0
		fighter.return_to_neutral()
		return

	# Toggle active hitbox frames
	if current_move.is_active_on_frame(elapsed_frames):
		if not fighter.hitbox.monitoring:
			fighter.hitbox.activate(current_move, fighter.facing_direction)
	elif fighter.hitbox.monitoring:
		fighter.hitbox.deactivate()

	# Allow auto-combo or special cancel after a hit connects
	if has_connected and fighter.try_consume_buffered_attack(current_move):
		return

	if elapsed_frames >= current_move.get_total_frames():
		fighter.return_to_neutral()
		return

	super.physics_update(delta)
