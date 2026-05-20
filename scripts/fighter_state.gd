class_name FighterState
extends RefCounted
## Runtime state for a fighter during combat.

var fighter_name: String = ""
var max_hp: int = 100
var hp: int = 100
var current_school: String = "iron_fist"
var frame_advantage: int = 0
var is_stunned: bool = false
var combo_count: int = 0
var last_move: MoveData = null
var total_damage_dealt: int = 0
var total_damage_taken: int = 0
var is_player: bool = false

func _init(p_name: String = "Fighter", p_school: String = "iron_fist", p_is_player: bool = false) -> void:
	fighter_name = p_name
	current_school = p_school
	is_player = p_is_player

func is_alive() -> bool:
	return hp > 0

func take_damage(amount: int) -> void:
	hp = max(0, hp - amount)
	total_damage_taken += amount

func record_damage_dealt(amount: int) -> void:
	total_damage_dealt += amount

func apply_frame_advantage(adv: int) -> void:
	frame_advantage = adv

func get_available_moves() -> Array[MoveData]:
	var moves: Array[MoveData] = SchoolDatabase.get_moves_for_school(current_school)
	if is_stunned:
		# When stunned, can only guard (at reduced effectiveness)
		var guard_moves: Array[MoveData] = []
		for m in moves:
			if m.move_type == "guard":
				guard_moves.append(m)
		return guard_moves
	# Add stance switch options
	var switch_moves := SchoolDatabase.get_stance_switch_moves(current_school)
	for sm in switch_moves:
		moves.append(sm)
	return moves

func switch_school(new_school: String) -> void:
	current_school = new_school

func reset_turn_state() -> void:
	# Called at end of turn resolution
	is_stunned = false

func get_hp_percent() -> float:
	return float(hp) / float(max_hp)

func get_school_display_name() -> String:
	return SchoolDatabase.get_school_name(current_school)

func get_school_color() -> Color:
	return SchoolDatabase.get_school_color(current_school)

func get_status_text() -> String:
	var status := "%s | HP: %d/%d | School: %s" % [
		fighter_name, hp, max_hp, get_school_display_name()
	]
	if frame_advantage > 0:
		status += " | +%d Frame Adv" % frame_advantage
	elif frame_advantage < 0:
		status += " | %d Frame Adv" % frame_advantage
	if is_stunned:
		status += " | STUNNED!"
	if combo_count > 0:
		status += " | Combo x%d" % combo_count
	return status
