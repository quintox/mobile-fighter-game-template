class_name FighterBlockstunState
extends State

## Held after a blocked hit: no damage, slight pushback, cannot act until it ends.
## The defender can switch between standing and crouching block during it.

var stun_duration: int = 10


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	stun_duration = msg.get("stun_frames", 10)
	var fighter := actor as Fighter
	if fighter:
		fighter.hitbox.deactivate()
		fighter.velocity.x = msg.get("pushback", 0.0)
		fighter.set_crouching(msg.get("crouching", false))
		fighter.set_body_color(Color(0.55, 0.6, 0.7))
		fighter.set_pose(&"crouch_block" if fighter.is_crouching else &"block")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	fighter.velocity.x = move_toward(fighter.velocity.x, 0.0, Fighter.PUSHBACK_DECEL)
	fighter.set_crouching(fighter.input_buffer.is_holding_down())
	fighter.set_pose(&"crouch_block" if fighter.is_crouching else &"block")
	if elapsed_frames >= stun_duration:
		fighter.return_to_neutral()
