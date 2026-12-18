class_name MoveData
extends Resource

## Declarative frame data and hitbox configuration for a single attack or special move.

enum ButtonType { PUNCH, KICK, SPECIAL }
enum DirectionModifier { NEUTRAL, FORWARD, BACK, DOWN, UP }
## HIGH: standing block only. MID: any block. LOW: crouching block only.
enum HitLevel { HIGH, MID, LOW }

@export var move_id: StringName = &""
@export var display_name: String = ""
@export var button: ButtonType = ButtonType.PUNCH
@export var direction: DirectionModifier = DirectionModifier.NEUTRAL

@export_group("Frame Data (at 60 FPS)")
@export var startup_frames: int = 5
@export var active_frames: int = 3
@export var recovery_frames: int = 10
@export var hitstop_frames: int = 6
@export var hitstun_frames: int = 14
@export var blockstun_frames: int = 10

@export_group("Combat Properties")
@export var hit_level: HitLevel = HitLevel.MID
## On hit (not on block), the defender goes to Knockdown instead of Hitstun.
@export var causes_knockdown: bool = false
## Air moves resolve only while airborne; ground moves only on the ground.
@export var is_air_move: bool = false
@export var damage: int = 50
@export var knockback_velocity: Vector2 = Vector2(180.0, 0.0)
@export var super_gain_on_hit: int = 10
@export var super_cost: int = 0
@export var hitbox_offset: Vector2 = Vector2(48.0, -40.0)
@export var hitbox_size: Vector2 = Vector2(56.0, 32.0)
## StickFigure pose while the move runs. Empty: picked from the button.
@export var pose: StringName = &""

@export_group("Chain / Cancel Windows")
@export var next_combo_move_id: StringName = &""
@export var can_cancel_into_special: bool = true


func get_total_frames() -> int:
	return startup_frames + active_frames + recovery_frames


func is_active_on_frame(frame: int) -> bool:
	return frame >= startup_frames and frame < (startup_frames + active_frames)
