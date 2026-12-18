extends GutTest

var fighter_data: FighterData


func before_each() -> void:
	var jab1 := _move(&"jab_1", MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL)
	jab1.next_combo_move_id = &"jab_2"
	var jab2 := _move(&"jab_2", MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL)
	var forward_sp := _move(
		&"forward_sp", MoveData.ButtonType.SPECIAL, MoveData.DirectionModifier.FORWARD
	)

	fighter_data = FighterData.new()
	fighter_data.moves = [jab1, jab2, forward_sp]


func test_neutral_punch_resolves_to_jab_1() -> void:
	var move := fighter_data.find_move(
		MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL
	)
	assert_not_null(move)
	assert_eq(move.move_id, &"jab_1")


func test_punch_during_jab_1_resolves_auto_combo_to_jab_2() -> void:
	var move := fighter_data.find_move(
		MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL, &"jab_1"
	)
	assert_not_null(move)
	assert_eq(move.move_id, &"jab_2")


func test_forward_special_resolves_to_forward_sp() -> void:
	var move := fighter_data.find_move(
		MoveData.ButtonType.SPECIAL, MoveData.DirectionModifier.FORWARD
	)
	assert_not_null(move)
	assert_eq(move.move_id, &"forward_sp")


func _move(
	id: StringName, button: MoveData.ButtonType, direction: MoveData.DirectionModifier
) -> MoveData:
	var move := MoveData.new()
	move.move_id = id
	move.button = button
	move.direction = direction
	return move
