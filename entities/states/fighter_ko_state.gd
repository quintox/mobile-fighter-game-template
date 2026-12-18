class_name FighterKOState
extends State

## Terminal state at 0 HP: ignores input and hits until the round resets.


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	var fighter := actor as Fighter
	if not fighter:
		return

	fighter.hitbox.deactivate()
	fighter.hurtbox.set_deferred("monitorable", false)
	fighter.input_buffer.clear()
	fighter.velocity = msg.get("knockback", Vector2.ZERO)
	fighter.set_body_color(Color(0.45, 0.45, 0.5))
	fighter.set_pose(&"ko")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if fighter:
		fighter.velocity.x = move_toward(fighter.velocity.x, 0.0, Fighter.PUSHBACK_DECEL)
