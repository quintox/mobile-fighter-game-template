extends FighterTestCase

const PATH := "res://fighters/dummy_striker/dummy_striker.tres"
const MOVE_IDS := [
	&"jab_1",
	&"jab_2",
	&"roundhouse_kick",
	&"sweep",
	&"dash_upper",
	&"air_punch",
	&"air_kick",
	&"air_special",
]


func test_file_holds_the_reference_fighter() -> void:
	var data := load(PATH) as FighterData
	assert_not_null(data, "dummy_striker.tres loads as FighterData")
	assert_eq(data.fighter_id, &"dummy_striker")
	assert_eq(data.max_health, 1000)
	assert_eq(data.standing_hurtbox_size, Vector2(48.0, 110.0))


func test_file_hurtboxes_match_the_base_figure() -> void:
	var data := load(PATH) as FighterData
	assert_eq(data.standing_hurtbox_size.y, StickFigure.STANDING_HEIGHT, "Standing height")
	assert_eq(data.crouching_hurtbox_size.y, StickFigure.CROUCH_HEIGHT, "Crouching height")


func test_fighter_hurtboxes_match_its_drawn_figure() -> void:
	var standing := StickFigure.STANDING_HEIGHT * p1.figure.size_scale
	var crouching := StickFigure.CROUCH_HEIGHT * p1.figure.size_scale
	assert_almost_eq(p1.data.standing_hurtbox_size.y, standing, 0.01, "Standing height")
	assert_almost_eq(p1.data.crouching_hurtbox_size.y, crouching, 0.01, "Crouching height")


func test_file_holds_every_move_with_frame_and_hitbox_data() -> void:
	var data := load(PATH) as FighterData
	var ids := []
	for move in data.moves:
		ids.append(move.move_id)
	assert_eq(ids, MOVE_IDS)

	var sweep := data.get_move_by_id(&"sweep")
	assert_eq(sweep.startup_frames, 8)
	assert_eq(sweep.hit_level, MoveData.HitLevel.LOW)
	assert_true(sweep.causes_knockdown)
	assert_eq(sweep.hitbox_size, Vector2(80.0, 24.0))


func test_fighter_without_data_uses_dummy_striker() -> void:
	assert_eq(p1.data.fighter_id, &"dummy_striker")
	assert_eq(p1.data.moves.size(), MOVE_IDS.size())


func test_each_fighter_gets_its_own_copy() -> void:
	var p1_jab := p1.data.get_move_by_id(&"jab_1")
	p1_jab.damage = 999
	p1.data.max_health = 1

	assert_eq(p2.data.get_move_by_id(&"jab_1").damage, 40, "P2's move is unchanged")
	assert_eq(p2.data.max_health, 1000, "P2's stats are unchanged")
	var file := load(PATH) as FighterData
	assert_eq(file.get_move_by_id(&"jab_1").damage, 40, "The loaded file is unchanged")
	assert_eq(file.max_health, 1000)


func test_training_stage_uses_dummy_striker() -> void:
	var stage: TrainingStage = load("res://scenes/training_stage.tscn").instantiate()
	add_child_autofree(stage)
	await advance_frames(1)

	assert_eq(stage.p1.data.fighter_id, &"dummy_striker")
	assert_eq(stage.p2.data.fighter_id, &"dummy_striker")
	assert_ne(stage.p1.data, stage.p2.data, "Each fighter has its own copy")
