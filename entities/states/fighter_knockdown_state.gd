class_name FighterKnockdownState
extends State

## Knocked off the feet: fall, lie down for knockdown_frames, then get up for wakeup_frames.
## The fighter cannot be hit or act in any phase.

enum Phase { FALLING, DOWN, GETTING_UP }

var phase: Phase = Phase.FALLING
var _phase_frames: int = 0


func enter(msg: Dictionary = {}) -> void:
	super.enter(msg)
	phase = Phase.FALLING
	_phase_frames = 0
	var fighter := actor as Fighter
	if not fighter:
		return

	fighter.hitbox.deactivate()
	fighter.hurtbox.set_deferred("monitorable", false)
	fighter.velocity = msg.get("knockback", Vector2.ZERO)
	fighter.set_crouching(false)
	fighter.set_body_color(Color(0.9, 0.25, 0.35))
	fighter.set_pose(&"hitstun")


func exit() -> void:
	var fighter := actor as Fighter
	if fighter:
		fighter.hurtbox.set_deferred("monitorable", true)


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	_phase_frames += 1
	match phase:
		Phase.FALLING:
			# Skip the first frame, when is_on_floor() still reports the ground
			if _phase_frames > 1 and fighter.is_on_floor():
				_set_phase(Phase.DOWN, fighter)
		Phase.DOWN:
			if _phase_frames >= fighter.data.knockdown_frames:
				_set_phase(Phase.GETTING_UP, fighter)
		Phase.GETTING_UP:
			if _phase_frames >= fighter.data.wakeup_frames:
				fighter.return_to_neutral()


func _set_phase(next: Phase, fighter: Fighter) -> void:
	phase = next
	_phase_frames = 0
	if next == Phase.DOWN:
		fighter.velocity.x = 0.0
		fighter.set_crouching(true)
		fighter.set_body_color(Color(0.5, 0.2, 0.25))
		fighter.set_pose(&"knockdown")
	else:
		fighter.set_crouching(false)
		fighter.set_body_color(Color(0.8, 0.6, 0.65))
		fighter.set_pose(&"getup")
