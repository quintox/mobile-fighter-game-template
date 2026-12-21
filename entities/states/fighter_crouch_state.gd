class_name FighterCrouchState
extends State

## Held while down is pressed: no movement, crouching hurtbox. Attacks resolve with DOWN.


func enter(_msg: Dictionary = {}) -> void:
	super.enter(_msg)
	var fighter := actor as Fighter
	if fighter:
		fighter.velocity.x = 0.0
		fighter.set_crouching(true)
		fighter.set_body_color(Color(0.35, 0.5, 0.95))
		fighter.set_pose(&"crouch")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	fighter.velocity.x = 0.0

	if fighter.try_consume_buffered_attack():
		return

	if fighter.input_buffer.is_holding_down():
		return

	if fighter.wants_to_jump():
		transition_to(&"Jump")
		return

	var axis := fighter.input_buffer.get_horizontal_axis()
	transition_to(&"Walk" if absf(axis) > 0.1 else &"Idle")
