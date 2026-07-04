class_name MoveData
extends RefCounted
## Data class representing a single combat move with frame data and deck-building costs.

var id: String
var move_name: String
var school: String          # "iron_fist", "swift_wind", "stone_wall", etc.
var move_type: String       # "strike", "guard", "grab", "feint"
var startup_frames: int
var active_frames: int
var recovery_frames: int
var damage: int
var hit_stun: int
var guard_damage: int       # Deals damage to the Guard Meter
var description: String
var is_starter: bool
var rarity: int             # 0=common, 1=uncommon, 2=rare

# --- New Design Document Features ---
var slot_cost: int          # How many slots it takes in an 8-slot deck
var school_points: int      # Points contributed toward unlocking school passives

# Setup/Buff and Dodge/Positioning Data properties
var next_turn_damage_buff: int = 0
var next_turn_guard_regen: int = 0
var dodge_active: bool = false # Immune to strikes during active frames

func _init(p_id: String = "", p_name: String = "", p_school: String = "", p_type: String = "",
		p_startup: int = 0, p_active: int = 0, p_recovery: int = 0,
		p_damage: int = 0, p_hit_stun: int = 0, p_guard_damage: int = 0,
		p_description: String = "", p_starter: bool = false, p_rarity: int = 0) -> void:
	id = p_id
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
	is_starter = p_starter
	rarity = p_rarity

	# Rarity Loophole Balancing & Cost Calculation
	match rarity:
		1: # Uncommon
			slot_cost = 2
			school_points = 2
			# High Commitment Balance: Slight recovery weight
			recovery_frames = int(p_recovery * 1.2)
		2: # Rare (High-commitment powerhouses)
			slot_cost = 3
			school_points = 3
			# High-Commitment Balance Penalties (Bypasses the "instant 3 points passive" loophole)
			startup_frames = int(p_startup * 1.3)
			recovery_frames = int(p_recovery * 1.5)
		_: # Common
			slot_cost = 1
			school_points = 1

func total_frames() -> int:
	return startup_frames + active_frames + recovery_frames

func frame_advantage_on_hit() -> int:
	return hit_stun - recovery_frames

func get_speed_label() -> String:
	if startup_frames <= 3: return "FAST"
	elif startup_frames <= 6: return "MED"
	else: return "SLOW"

func get_rarity_label() -> String:
	match rarity:
		1: return "+"
		2: return "++"
		_: return ""

func get_button_text() -> String:
	match move_type:
		"strike", "grab":
			return "%s [%ddmg %df %s]" % [move_name, damage, startup_frames, get_speed_label()]
		"guard":
			return "%s [%df %s]" % [move_name, startup_frames, get_speed_label()]
		"feint":
			return "%s [Feint]" % move_name
		_:
			return move_name

func get_card_text() -> String:
	var type_icon := ""
	match move_type:
		"strike": type_icon = "ATK"
		"grab": type_icon = "GRB"
		"guard": type_icon = "DEF"
		"feint": type_icon = "FNT"
	if move_type in ["strike", "grab"]:
		return "%s\n%s %ddmg %df (Cost:%d)" % [move_name, type_icon, damage, startup_frames, slot_cost]
	elif move_type == "guard":
		return "%s\n%s %df" % [move_name, type_icon, startup_frames]
	else:
		return "%s\n%s" % [move_name, type_icon]

func get_school_color() -> Color:
	return SchoolDatabase.get_school_color(school)

func duplicate_move() -> MoveData:
	var m := MoveData.new(id, move_name, school, move_type,
		startup_frames, active_frames, recovery_frames,
		damage, hit_stun, guard_damage, description, is_starter, rarity)
	return m
