class_name PlayerProfile
extends RefCounted
## Persistent player data: unlocked moves, stats, campaign progress.

var unlocked_move_ids: Array[String] = []
var current_deck_ids: Array[String] = []
var stat_power: int = 0       # +10% damage per point
var stat_speed: int = 0       # -1 startup per point (min 1)
var stat_toughness: int = 0   # -10% damage taken per point
var stat_points: int = 0      # unspent stat points
var level: int = 1
var xp: int = 0
var xp_to_next: int = 50
var campaign_index: int = 0   # current encounter
var player_hp: int = 100      # HP carries between encounters
var max_hp: int = 100
var wins: int = 0
var losses: int = 0

const DECK_SIZE := 8
const MAX_STAT := 5
const HAND_SIZE := 4

func _init() -> void:
	unlocked_move_ids = SchoolDatabase.get_starter_move_ids()
	_auto_build_deck()

func _auto_build_deck() -> void:
	current_deck_ids.clear()
	# Pick first DECK_SIZE unlocked moves
	for i in range(mini(DECK_SIZE, unlocked_move_ids.size())):
		current_deck_ids.append(unlocked_move_ids[i])

func unlock_move(move_id: String) -> bool:
	if move_id in unlocked_move_ids:
		return false
	unlocked_move_ids.append(move_id)
	return true

func is_move_unlocked(move_id: String) -> bool:
	return move_id in unlocked_move_ids

func is_move_in_deck(move_id: String) -> bool:
	return move_id in current_deck_ids

func add_to_deck(move_id: String) -> bool:
	if current_deck_ids.size() >= DECK_SIZE:
		return false
	if move_id in current_deck_ids:
		return false
	if move_id not in unlocked_move_ids:
		return false
	current_deck_ids.append(move_id)
	return true

func remove_from_deck(move_id: String) -> bool:
	var idx := current_deck_ids.find(move_id)
	if idx < 0:
		return false
	current_deck_ids.remove_at(idx)
	return true

func deck_has_guard() -> bool:
	for mid in current_deck_ids:
		var m := SchoolDatabase.get_move_by_id(mid)
		if m and m.move_type == "guard":
			return true
	return false

func get_deck_moves() -> Array[MoveData]:
	var moves: Array[MoveData] = []
	for mid in current_deck_ids:
		var m := SchoolDatabase.get_move_by_id(mid)
		if m:
			moves.append(m)
	return moves

func add_xp(amount: int) -> bool:
	xp += amount
	if xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = 50 + level * 25
		stat_points += 1
		return true  # leveled up
	return false

func spend_stat_point(stat_name: String) -> bool:
	if stat_points <= 0:
		return false
	match stat_name:
		"power":
			if stat_power >= MAX_STAT: return false
			stat_power += 1
		"speed":
			if stat_speed >= MAX_STAT: return false
			stat_speed += 1
		"toughness":
			if stat_toughness >= MAX_STAT: return false
			stat_toughness += 1
		_:
			return false
	stat_points -= 1
	return true

func get_damage_multiplier() -> float:
	return 1.0 + stat_power * 0.1

func get_startup_reduction() -> int:
	return stat_speed

func get_damage_reduction() -> float:
	return 1.0 - stat_toughness * 0.08

func heal(amount: int) -> void:
	player_hp = mini(player_hp + amount, max_hp)

func reset_for_new_run() -> void:
	campaign_index = 0
	player_hp = max_hp
	wins = 0
	losses = 0
