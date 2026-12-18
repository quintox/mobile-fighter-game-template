class_name MatchHUD
extends CanvasLayer

## Top-screen HUD displaying Health bars, Super meters, and active fighter states.

var _p1_hp_bar: ProgressBar
var _p2_hp_bar: ProgressBar
var _p1_super_bar: ProgressBar
var _p2_super_bar: ProgressBar
var _status_label: Label


func _ready() -> void:
	layer = 5
	var w := get_viewport().get_visible_rect().size.x
	var bar_width := clampf((w - 240.0) * 0.45, 360.0, 560.0)

	_p1_hp_bar = _make_bar(Vector2(48.0, 28.0), Vector2(bar_width, 28.0), Color(0.2, 0.8, 0.35))
	_p1_super_bar = _make_bar(
		Vector2(48.0, 62.0), Vector2(bar_width * 0.66, 14.0), Color(0.25, 0.65, 1.0)
	)

	_p2_hp_bar = _make_bar(
		Vector2(w - 48.0 - bar_width, 28.0), Vector2(bar_width, 28.0), Color(0.2, 0.8, 0.35)
	)
	_p2_hp_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	_p2_super_bar = _make_bar(
		Vector2(w - 48.0 - (bar_width * 0.66), 62.0),
		Vector2(bar_width * 0.66, 14.0),
		Color(0.25, 0.65, 1.0)
	)
	_p2_super_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN

	_status_label = Label.new()
	_status_label.position = Vector2((w - 400.0) * 0.5, 96.0)
	_status_label.size = Vector2(400.0, 32.0)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.text = "TRAINING ARENA — [WASD + J/K/L or Touch]"
	add_child(_status_label)


func bind_fighters(p1: Fighter, p2: Fighter) -> void:
	_p1_hp_bar.max_value = p1.data.max_health
	_p1_hp_bar.value = p1.current_health
	_p1_super_bar.max_value = p1.data.max_super
	_p1_super_bar.value = p1.current_super

	_p2_hp_bar.max_value = p2.data.max_health
	_p2_hp_bar.value = p2.current_health
	_p2_super_bar.max_value = p2.data.max_super
	_p2_super_bar.value = p2.current_super

	p1.health_changed.connect(func(cur: int, _max: int) -> void: _p1_hp_bar.value = cur)
	p1.super_changed.connect(func(cur: int, _max: int) -> void: _p1_super_bar.value = cur)
	p2.health_changed.connect(func(cur: int, _max: int) -> void: _p2_hp_bar.value = cur)
	p2.super_changed.connect(func(cur: int, _max: int) -> void: _p2_super_bar.value = cur)


func set_status(text: String) -> void:
	if _status_label:
		_status_label.text = text


func _make_bar(pos: Vector2, bar_size: Vector2, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = bar_size
	bar.show_percentage = false

	var style := StyleBoxFlat.new()
	style.bg_color = fill_color
	bar.add_theme_stylebox_override("fill", style)
	add_child(bar)
	return bar
