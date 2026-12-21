class_name FighterWalkState
extends State


func enter(_msg: Dictionary = {}) -> void:
	super.enter(_msg)
	var fighter := actor as Fighter
	if fighter:
		fighter.set_crouching(false)
		fighter.set_body_color(Color(0.2, 0.8, 0.7))
		fighter.set_pose(&"walk")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	if fighter.try_consume_buffered_attack():
		return

	if fighter.wants_to_jump():
		transition_to(&"Jump")
		return

	if fighter.try_dash():
		return

	if fighter.input_buffer.is_holding_down():
		transition_to(&"Crouch")
		return

	var axis := fighter.input_buffer.get_horizontal_axis()
	if absf(axis) <= 0.1:
		transition_to(&"Idle")
		return

	var is_forward := (axis * fighter.facing_direction) > 0.0
	var speed := fighter.data.walk_forward_speed if is_forward else fighter.data.walk_backward_speed
	fighter.velocity.x = axis * speed
