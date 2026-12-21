class_name FighterDashState
extends State

## Run forward while forward is held after a double-tap. Attacks come out from the run,
## and up gives a super jump. Releasing forward stops the run over run_stop_frames.

var is_stopping: bool = false
var _stop_frames: int = 0


func enter(_msg: Dictionary = {}) -> void:
	super.enter(_msg)
	is_stopping = false
	_stop_frames = 0
	var fighter := actor as Fighter
	if fighter:
		fighter.set_crouching(false)
		fighter.velocity.x = fighter.facing_direction * fighter.data.run_speed
		fighter.set_body_color(Color(0.3, 0.9, 0.45))
		fighter.set_pose(&"dash")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	if is_stopping:
		_stop_frames += 1
		var decel := fighter.data.run_speed / maxf(fighter.data.run_stop_frames, 1.0)
		fighter.velocity.x = move_toward(fighter.velocity.x, 0.0, decel)
		if _stop_frames >= fighter.data.run_stop_frames:
			fighter.velocity.x = 0.0
			fighter.return_to_neutral()
		return

	if fighter.try_consume_buffered_attack():
		return

	if fighter.wants_to_jump():
		transition_to(&"Jump", {"super": true})
		return

	var dir := fighter.input_buffer.get_relative_direction()
	if dir != MoveData.DirectionModifier.FORWARD:
		is_stopping = true
		return

	fighter.velocity.x = fighter.facing_direction * fighter.data.run_speed
