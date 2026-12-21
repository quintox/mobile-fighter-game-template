extends GutTest

const STANDING_HEIGHT := StickFigure.STANDING_HEIGHT
const CROUCH_HEIGHT := StickFigure.CROUCH_HEIGHT


func test_every_pose_has_all_joints() -> void:
	for pose_name in StickFigure.POSES:
		assert_eq(
			StickFigure.POSES[pose_name].size(),
			StickFigure.JOINTS.size(),
			"%s has every joint" % pose_name
		)


func test_poses_fit_the_hurtbox_height() -> void:
	for pose_name in StickFigure.POSES:
		var limit := CROUCH_HEIGHT if pose_name in StickFigure.LOW_POSES else STANDING_HEIGHT
		assert_gte(_top(pose_name), -limit - 0.01, "%s fits %d px" % [pose_name, limit])


func test_ground_poses_stay_above_the_floor() -> void:
	for pose_name in StickFigure.POSES:
		if pose_name in StickFigure.AIR_POSES:
			continue
		for point in StickFigure.joints_of(pose_name).values():
			assert_lte(point.y, 0.0, "%s is above the floor" % pose_name)


func test_unknown_pose_falls_back_to_idle() -> void:
	var figure := StickFigure.new()
	figure.pose = &"no_such_pose"
	assert_eq(figure.pose, StickFigure.DEFAULT_POSE)
	figure.free()


func test_every_dummy_striker_move_has_a_known_pose() -> void:
	var data := load(Fighter.DEFAULT_DATA_PATH) as FighterData
	for move in data.moves:
		assert_true(
			StickFigure.POSES.has(Fighter.pose_for_move(move)), "%s pose exists" % move.move_id
		)


func test_move_without_pose_uses_its_button() -> void:
	var move := MoveData.new()
	move.button = MoveData.ButtonType.KICK
	assert_eq(Fighter.pose_for_move(move), &"kick")
	move.is_air_move = true
	assert_eq(Fighter.pose_for_move(move), &"air_kick")


## Highest point: the head's top edge, or the highest other joint.
func _top(pose_name: StringName) -> float:
	var top := 0.0
	var joints := StickFigure.joints_of(pose_name)
	for joint in joints:
		var y: float = joints[joint].y
		if joint == &"head":
			y -= StickFigure.HEAD_RADIUS
		top = minf(top, y)
	return top
