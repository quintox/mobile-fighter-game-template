class_name StickFigure
extends Node2D

## Fighter drawn as a stick figure: head circle, body, arms and legs. One fixed pose per name,
## no animation. Joints face right with the feet at y 0; scale.x = -1 mirrors it.

const HEAD_RADIUS: float = 12.0
const LINE_WIDTH: float = 5.0
const DEFAULT_POSE: StringName = &"idle"
## Base pose heights, before size_scale.
const STANDING_HEIGHT: float = 110.0
const CROUCH_HEIGHT: float = 70.0
## Poses at crouch height (70 px). All others fit the standing height (110 px).
const LOW_POSES: Array[StringName] = [
	&"crouch", &"crouch_block", &"sweep", &"getup", &"knockdown", &"ko"
]
## Airborne poses may reach below the feet.
const AIR_POSES: Array[StringName] = [
	&"jump", &"backdash", &"air_punch", &"air_kick", &"air_special"
]
const JOINTS: Array[StringName] = [
	&"head",
	&"neck",
	&"hip",
	&"front_elbow",
	&"front_hand",
	&"back_elbow",
	&"back_hand",
	&"front_knee",
	&"front_foot",
	&"back_knee",
	&"back_foot",
]
## Order: head, neck, hip, front elbow, front hand, back elbow, back hand,
## front knee, front foot, back knee, back foot.
const POSES: Dictionary = {
	&"idle":
	[
		Vector2(2, -98),
		Vector2(0, -84),
		Vector2(0, -50),
		Vector2(14, -70),
		Vector2(22, -82),
		Vector2(-4, -68),
		Vector2(10, -78),
		Vector2(10, -26),
		Vector2(14, 0),
		Vector2(-8, -26),
		Vector2(-14, 0),
	],
	&"walk":
	[
		Vector2(4, -98),
		Vector2(2, -84),
		Vector2(0, -50),
		Vector2(16, -70),
		Vector2(24, -82),
		Vector2(-2, -68),
		Vector2(12, -78),
		Vector2(14, -26),
		Vector2(22, 0),
		Vector2(-10, -25),
		Vector2(-22, 0),
	],
	&"crouch":
	[
		Vector2(6, -58),
		Vector2(4, -46),
		Vector2(-4, -22),
		Vector2(16, -38),
		Vector2(22, -50),
		Vector2(6, -34),
		Vector2(14, -44),
		Vector2(16, -22),
		Vector2(14, 0),
		Vector2(-14, -14),
		Vector2(-16, 0),
	],
	&"jump":
	[
		Vector2(2, -98),
		Vector2(0, -84),
		Vector2(0, -52),
		Vector2(14, -74),
		Vector2(20, -88),
		Vector2(-10, -72),
		Vector2(-6, -86),
		Vector2(14, -40),
		Vector2(6, -24),
		Vector2(6, -34),
		Vector2(-6, -22),
	],
	&"dash":
	[
		Vector2(16, -94),
		Vector2(12, -80),
		Vector2(0, -48),
		Vector2(22, -66),
		Vector2(32, -74),
		Vector2(-6, -64),
		Vector2(-16, -56),
		Vector2(16, -28),
		Vector2(26, -6),
		Vector2(-10, -24),
		Vector2(-26, -4),
	],
	&"backdash":
	[
		Vector2(-8, -96),
		Vector2(-6, -82),
		Vector2(0, -48),
		Vector2(12, -68),
		Vector2(18, -80),
		Vector2(-14, -66),
		Vector2(-22, -74),
		Vector2(8, -24),
		Vector2(12, -4),
		Vector2(-6, -24),
		Vector2(-12, -2),
	],
	&"block":
	[
		Vector2(-2, -98),
		Vector2(-2, -84),
		Vector2(0, -50),
		Vector2(14, -74),
		Vector2(10, -94),
		Vector2(10, -70),
		Vector2(14, -90),
		Vector2(10, -26),
		Vector2(14, 0),
		Vector2(-8, -26),
		Vector2(-14, 0),
	],
	&"crouch_block":
	[
		Vector2(2, -58),
		Vector2(2, -46),
		Vector2(-4, -22),
		Vector2(14, -42),
		Vector2(10, -58),
		Vector2(10, -38),
		Vector2(16, -54),
		Vector2(16, -22),
		Vector2(14, 0),
		Vector2(-14, -14),
		Vector2(-16, 0),
	],
	&"hitstun":
	[
		Vector2(-14, -94),
		Vector2(-10, -80),
		Vector2(0, -48),
		Vector2(6, -66),
		Vector2(14, -58),
		Vector2(-24, -74),
		Vector2(-32, -64),
		Vector2(8, -24),
		Vector2(12, 0),
		Vector2(-8, -26),
		Vector2(-14, 0),
	],
	&"knockdown":
	[
		Vector2(-46, -12),
		Vector2(-32, -12),
		Vector2(2, -10),
		Vector2(-20, -20),
		Vector2(-8, -14),
		Vector2(-30, -4),
		Vector2(-18, -2),
		Vector2(20, -18),
		Vector2(40, -4),
		Vector2(22, -8),
		Vector2(44, -2),
	],
	&"getup":
	[
		Vector2(2, -58),
		Vector2(0, -44),
		Vector2(-4, -20),
		Vector2(10, -34),
		Vector2(18, -22),
		Vector2(-8, -32),
		Vector2(-6, -18),
		Vector2(14, -22),
		Vector2(16, 0),
		Vector2(-10, -2),
		Vector2(-26, 0),
	],
	&"ko":
	[
		Vector2(-46, -12),
		Vector2(-32, -12),
		Vector2(2, -10),
		Vector2(-24, -4),
		Vector2(-14, -2),
		Vector2(-30, -2),
		Vector2(-40, -2),
		Vector2(20, -10),
		Vector2(40, -2),
		Vector2(18, -4),
		Vector2(38, -2),
	],
	&"punch":
	[
		Vector2(6, -98),
		Vector2(4, -84),
		Vector2(0, -50),
		Vector2(22, -70),
		Vector2(42, -62),
		Vector2(-6, -68),
		Vector2(4, -76),
		Vector2(12, -26),
		Vector2(18, 0),
		Vector2(-10, -26),
		Vector2(-18, 0),
	],
	&"kick":
	[
		Vector2(-8, -98),
		Vector2(-6, -84),
		Vector2(0, -50),
		Vector2(8, -72),
		Vector2(16, -84),
		Vector2(-18, -70),
		Vector2(-24, -60),
		Vector2(26, -50),
		Vector2(54, -48),
		Vector2(-4, -26),
		Vector2(-8, 0),
	],
	&"sweep":
	[
		Vector2(-4, -58),
		Vector2(-4, -44),
		Vector2(-6, -20),
		Vector2(6, -24),
		Vector2(10, -6),
		Vector2(-16, -36),
		Vector2(-24, -28),
		Vector2(22, -10),
		Vector2(54, -6),
		Vector2(-16, -14),
		Vector2(-10, 0),
	],
	&"special":
	[
		Vector2(8, -96),
		Vector2(6, -82),
		Vector2(0, -50),
		Vector2(22, -88),
		Vector2(30, -106),
		Vector2(-8, -66),
		Vector2(2, -58),
		Vector2(20, -36),
		Vector2(16, -14),
		Vector2(-6, -26),
		Vector2(-10, 0),
	],
	&"air_punch":
	[
		Vector2(4, -98),
		Vector2(2, -84),
		Vector2(0, -52),
		Vector2(20, -62),
		Vector2(36, -46),
		Vector2(-10, -72),
		Vector2(-6, -86),
		Vector2(14, -40),
		Vector2(6, -24),
		Vector2(6, -34),
		Vector2(-6, -22),
	],
	&"air_kick":
	[
		Vector2(-4, -98),
		Vector2(-4, -84),
		Vector2(0, -52),
		Vector2(10, -74),
		Vector2(16, -86),
		Vector2(-16, -72),
		Vector2(-24, -82),
		Vector2(18, -28),
		Vector2(38, 4),
		Vector2(4, -34),
		Vector2(-8, -24),
	],
	&"air_special":
	[
		Vector2(26, -64),
		Vector2(16, -56),
		Vector2(-4, -44),
		Vector2(30, -34),
		Vector2(42, -8),
		Vector2(24, -38),
		Vector2(34, -14),
		Vector2(-20, -52),
		Vector2(-36, -66),
		Vector2(-22, -42),
		Vector2(-40, -52),
	],
}

var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()

## Draws the poses this many times their base size.
var size_scale: float = 1.0:
	set(value):
		size_scale = value
		queue_redraw()

var pose: StringName = DEFAULT_POSE:
	set(value):
		pose = value if POSES.has(value) else DEFAULT_POSE
		queue_redraw()


## Joint positions of the current pose, by joint name.
func get_joints() -> Dictionary:
	return joints_of(pose)


static func joints_of(pose_name: StringName) -> Dictionary:
	var points: Array = POSES.get(pose_name, POSES[DEFAULT_POSE])
	var joints := {}
	for i in JOINTS.size():
		joints[JOINTS[i]] = points[i]
	return joints


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * size_scale)
	var j := get_joints()
	_limb(j, [&"neck", &"hip"])
	_limb(j, [&"neck", &"back_elbow", &"back_hand"])
	_limb(j, [&"hip", &"back_knee", &"back_foot"])
	_limb(j, [&"hip", &"front_knee", &"front_foot"])
	_limb(j, [&"neck", &"front_elbow", &"front_hand"])
	draw_circle(j[&"head"], HEAD_RADIUS, color)


func _limb(joints: Dictionary, names: Array) -> void:
	for i in names.size() - 1:
		draw_line(joints[names[i]], joints[names[i + 1]], color, LINE_WIDTH, true)
