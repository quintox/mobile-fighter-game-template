extends SceneTree

## Renders every StickFigure pose with its state color, hurtbox (green) and hitbox (red)
## to build/stick_figure_poses.png. Needs a display: run with `make poses`.

const OUT := "res://build/stick_figure_poses.png"
const COLS := 5
const CELL_W := 214.0
const CELL_H := 220.0
const SIZE := Vector2i(1090, 900)
const BG := Color(0.11, 0.13, 0.17)
## [pose, label, color]. Colors match the ones the states set (entities/states/).
const CELLS := [
	[&"idle", "Idle (P1)", Color(0.25, 0.65, 0.95)],
	[&"idle", "Idle (P2)", Color(0.92, 0.92, 0.92)],
	[&"walk", "Walk", Color(0.2, 0.8, 0.7)],
	[&"crouch", "Crouch / pre-jump", Color(0.35, 0.5, 0.95)],
	[&"jump", "Jump", Color(0.65, 0.45, 0.95)],
	[&"dash", "Dash (run)", Color(0.3, 0.9, 0.45)],
	[&"backdash", "Backdash", Color(0.95, 0.95, 0.55)],
	[&"block", "Blockstun (standing)", Color(0.55, 0.6, 0.7)],
	[&"crouch_block", "Blockstun (crouching)", Color(0.55, 0.6, 0.7)],
	[&"hitstun", "Hitstun", Color(0.9, 0.25, 0.35)],
	[&"knockdown", "Knockdown (down)", Color(0.5, 0.2, 0.25)],
	[&"getup", "Knockdown (get up)", Color(0.8, 0.6, 0.65)],
	[&"ko", "KO", Color(0.45, 0.45, 0.5)],
	[&"punch", "Attack: Light Punch", Color(0.95, 0.75, 0.2)],
	[&"kick", "Attack: Roundhouse", Color(0.95, 0.75, 0.2)],
	[&"sweep", "Attack: Sweep", Color(0.95, 0.75, 0.2)],
	[&"special", "Attack: Rising Special", Color(0.95, 0.75, 0.2)],
	[&"air_punch", "Air: Jumping Punch", Color(0.95, 0.75, 0.2)],
	[&"air_kick", "Air: Jumping Kick", Color(0.95, 0.75, 0.2)],
	[&"air_special", "Air: Diving Special", Color(0.95, 0.75, 0.2)],
]

var _frames: int = 0


func _initialize() -> void:
	# Draw at 1:1, without the project's stretch settings
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DisplayServer.window_set_size(SIZE)
	root.size = SIZE

	var bg := ColorRect.new()
	bg.color = BG
	bg.size = Vector2(SIZE)
	root.add_child(bg)

	var title := Label.new()
	title.text = "Stick figure poses — green: hurtbox, red: hitbox"
	title.position = Vector2(24, 14)
	title.add_theme_font_size_override("font_size", 22)
	root.add_child(title)

	var data := load(Fighter.DEFAULT_DATA_PATH) as FighterData
	for i in CELLS.size():
		_add_cell(i, data)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < 6:
		return false
	var path := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := root.get_texture().get_image().save_png(path)
	print("Saved %s" % path if err == OK else "Could not save %s (%d)" % [path, err])
	return true


func _add_cell(i: int, data: FighterData) -> void:
	var pose: StringName = CELLS[i][0]
	var top := 190.0 + floorf(i / float(COLS)) * CELL_H
	var feet := Vector2(70.0 + (i % COLS) * CELL_W, top)
	var floor_y := feet.y
	# Air poses are drawn 40 px above their floor line
	if pose in StickFigure.AIR_POSES:
		feet.y -= 40.0
	_line(Vector2(feet.x - 60.0, floor_y), Vector2(feet.x + 120.0, floor_y))

	var height := 70.0 if pose in StickFigure.LOW_POSES else 110.0
	_rect(Rect2(feet + Vector2(-24.0, -height), Vector2(48.0, height)), Color(0.3, 0.85, 0.4, 0.7))
	for move in data.moves:
		if Fighter.pose_for_move(move) == pose:
			var box := Rect2(feet + move.hitbox_offset - move.hitbox_size * 0.5, move.hitbox_size)
			_rect(box, Color(1.0, 0.25, 0.25, 0.9))
			break

	var figure := StickFigure.new()
	figure.position = feet
	figure.pose = pose
	figure.color = CELLS[i][2]
	root.add_child(figure)

	var label := Label.new()
	label.text = CELLS[i][1]
	label.position = Vector2(feet.x - 60.0, top + 10.0)
	root.add_child(label)


func _line(a: Vector2, b: Vector2) -> void:
	var line := Line2D.new()
	line.points = [a, b]
	line.width = 1.0
	line.default_color = Color(0.4, 0.45, 0.5)
	root.add_child(line)


func _rect(r: Rect2, color: Color) -> void:
	var box := ReferenceRect.new()
	box.editor_only = false
	box.border_color = color
	box.border_width = 1.5
	box.position = r.position
	box.size = r.size
	root.add_child(box)
