class_name MoveData
extends RefCounted
## Data class representing a single combat move with frame data.

var move_name: String
var school: String          # "iron_fist", "swift_wind", "stone_wall"
var move_type: String       # "strike", "guard", "grab", "feint", "stance_switch"
var startup_frames: int     # frames before move becomes active (lower = faster)
var active_frames: int      # frames the move's hitbox is out
var recovery_frames: int    # frames of vulnerability after the move
var damage: int             # base damage on hit
var hit_stun: int           # stun frames inflicted on opponent
var guard_damage: int       # chip damage when blocked
var description: String
var switch_target: String   # only for stance_switch type: target school id

func _init(p_name: String = "", p_school: String = "", p_type: String = "",
		p_startup: int = 0, p_active: int = 0, p_recovery: int = 0,
		p_damage: int = 0, p_hit_stun: int = 0, p_guard_damage: int = 0,
		p_description: String = "", p_switch_target: String = "") -> void:
	move_name = p_name
	school = p_school
	move_type = p_type
	startup_frames = p_startup
	active_frames = p_active
	recovery_frames = p_recovery
	damage = p_damage
	hit_stun = p_hit_stun
	guard_damage = p_guard_damage
	description = p_description
	switch_target = p_switch_target

func total_frames() -> int:
	return startup_frames + active_frames + recovery_frames

func frame_advantage_on_hit() -> int:
	return hit_stun - recovery_frames

func get_speed_label() -> String:
	if startup_frames <= 3:
		return "FAST"
	elif startup_frames <= 6:
		return "MED"
	else:
		return "SLOW"

func get_button_text() -> String:
	match move_type:
		"strike", "grab":
			return "%s [%ddmg %df %s]" % [move_name, damage, startup_frames, get_speed_label()]
		"guard":
			return "%s [%df %s]" % [move_name, startup_frames, get_speed_label()]
		"feint":
			return "%s [Feint]" % move_name
		"stance_switch":
			return "-> %s" % move_name
		_:
			return move_name
