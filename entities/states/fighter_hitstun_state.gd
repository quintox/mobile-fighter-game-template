class_name FighterHitstunState
extends State

var stun_duration: int = 12


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	stun_duration = msg.get("stun_frames", 12)
	var knockback: Vector2 = msg.get("knockback", Vector2.ZERO)

	var fighter := actor as Fighter
	if fighter:
		fighter.hitbox.deactivate()
		fighter.velocity = knockback
		fighter.set_body_color(Color(0.9, 0.25, 0.35))
		fighter.set_pose(&"hitstun")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	fighter.velocity.x = move_toward(fighter.velocity.x, 0.0, Fighter.PUSHBACK_DECEL)
	# Air reset: a fighter hit in the air stays in hitstun until it lands on its feet
	if elapsed_frames >= stun_duration and fighter.is_on_floor():
		fighter.return_to_neutral()
