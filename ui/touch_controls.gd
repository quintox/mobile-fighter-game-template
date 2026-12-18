class_name TouchControls
extends CanvasLayer

## Procedural on-screen touch controls for mobile testing (Left/Right + P, K, SP).


func _ready() -> void:
	layer = 10
	var view_size := get_viewport().get_visible_rect().size
	var w := view_size.x
	var h := view_size.y

	# Left-side directional buttons anchored to bottom-left
	_create_touch_button(
		"LEFT",
		"p1_left",
		Vector2(56.0, h - 160.0),
		Vector2(110.0, 110.0),
		Color(0.2, 0.25, 0.3, 0.65)
	)
	_create_touch_button(
		"RIGHT",
		"p1_right",
		Vector2(186.0, h - 160.0),
		Vector2(110.0, 110.0),
		Color(0.2, 0.25, 0.3, 0.65)
	)

	# Right-side 3-button arcade cluster anchored to bottom-right
	_create_touch_button(
		"P",
		"p1_punch",
		Vector2(w - 370.0, h - 160.0),
		Vector2(105.0, 105.0),
		Color(0.2, 0.55, 0.9, 0.75)
	)
	_create_touch_button(
		"K",
		"p1_kick",
		Vector2(w - 250.0, h - 205.0),
		Vector2(105.0, 105.0),
		Color(0.2, 0.75, 0.45, 0.75)
	)
	_create_touch_button(
		"SP",
		"p1_special",
		Vector2(w - 135.0, h - 255.0),
		Vector2(105.0, 105.0),
		Color(0.9, 0.3, 0.25, 0.8)
	)


func _create_touch_button(
	label_text: String, action_name: String, pos: Vector2, btn_size: Vector2, tint: Color
) -> void:
	var btn := TouchScreenButton.new()
	btn.position = pos
	btn.action = action_name
	btn.passby_press = true

	var img := Image.create(int(btn_size.x), int(btn_size.y), false, Image.FORMAT_RGBA8)
	img.fill(tint)
	btn.texture_normal = ImageTexture.create_from_image(img)

	var shape := RectangleShape2D.new()
	shape.size = btn_size
	btn.shape = shape

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size = btn_size
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 24)
	btn.add_child(lbl)

	add_child(btn)
