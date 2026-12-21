class_name TouchControls
extends CanvasLayer

## Procedural on-screen touch controls for mobile testing (thumbstick + P, K, SP).

const BUTTON_RADIUS := 62.0
## Center of the button triangle, measured from the bottom-right corner.
const CLUSTER_MARGIN := Vector2(230.0, 210.0)
## Offsets from the cluster center: SP at the top, P bottom-left, K bottom-right.
const SP_OFFSET := Vector2(0.0, -78.0)
const P_OFFSET := Vector2(-82.0, 65.0)
const K_OFFSET := Vector2(82.0, 65.0)

var thumbstick: VirtualThumbstick
var punch_button: VirtualButton
var kick_button: VirtualButton
var special_button: VirtualButton


func _ready() -> void:
	layer = 10
	var view_size := get_viewport().get_visible_rect().size
	var center := view_size - CLUSTER_MARGIN

	# Right-side 3-button cluster in a triangle
	punch_button = _create_button("P", "p1_punch", center + P_OFFSET, Color(0.2, 0.55, 0.9))
	kick_button = _create_button("K", "p1_kick", center + K_OFFSET, Color(0.2, 0.75, 0.45))
	special_button = _create_button("SP", "p1_special", center + SP_OFFSET, Color(0.9, 0.3, 0.25))

	# Floating thumbstick: hidden until the left half is touched, then centered on the touch.
	# Added last so it gets touches first and its finger never presses a button.
	thumbstick = VirtualThumbstick.new()
	thumbstick.action_prefix = "p1_"
	thumbstick.floating = true
	add_child(thumbstick)


func _create_button(
	label_text: String, action_name: String, pos: Vector2, pressed_color: Color
) -> VirtualButton:
	var btn := VirtualButton.new()
	btn.label = label_text
	btn.action = action_name
	btn.radius = BUTTON_RADIUS
	btn.pressed_color = pressed_color
	btn.position = pos
	add_child(btn)
	return btn
