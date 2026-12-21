class_name FighterIdleState
extends State


func enter(_msg: Dictionary = {}) -> void:
	super.enter(_msg)
	var fighter := actor as Fighter
	if fighter:
		fighter.velocity.x = 0.0
		fighter.set_crouching(false)
		fighter.set_body_color(fighter.idle_color)
		fighter.set_pose(&"idle")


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
	if absf(axis) > 0.1:
		transition_to(&"Walk")
