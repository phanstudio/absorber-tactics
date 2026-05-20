class_name FighterState
extends RefCounted
## Runtime state for a fighter during combat, with deck/hand system.

var fighter_name: String = ""
var max_hp: int = 100
var hp: int = 100
var frame_advantage: int = 0
var is_stunned: bool = false
var combo_count: int = 0
var last_move: MoveData = null
var total_damage_dealt: int = 0
var total_damage_taken: int = 0
var is_player: bool = false

# Character stats
var power: int = 0        # +10% damage per point
var speed: int = 0        # -1 startup per point
var toughness: int = 0    # -8% damage taken per point

# Deck/hand system
var deck: Array[MoveData] = []      # draw pile
var hand: Array[MoveData] = []      # current hand (visible cards)
var discard: Array[MoveData] = []   # used moves
var hand_size: int = 4

# Universal guard (always available, not from deck)
var universal_guard: MoveData

func _init(p_name: String = "Fighter", p_hp: int = 100, p_is_player: bool = false) -> void:
	fighter_name = p_name
	max_hp = p_hp
	hp = p_hp
	is_player = p_is_player
	universal_guard = MoveData.new("universal_guard", "Basic Guard", "neutral", "guard",
		3, 4, 3, 0, 0, 0, "Universal guard. Always available.", true, 0)

func setup_deck(move_ids: Array) -> void:
	deck.clear()
	hand.clear()
	discard.clear()
	for mid in move_ids:
		var m := SchoolDatabase.get_move_by_id(mid)
		if m:
			deck.append(m)
	_shuffle_deck()
	draw_hand()

func _shuffle_deck() -> void:
	for i in range(deck.size() - 1, 0, -1):
		var j := randi() % (i + 1)
		var temp := deck[i]
		deck[i] = deck[j]
		deck[j] = temp

func draw_hand() -> void:
	while hand.size() < hand_size and (deck.size() > 0 or discard.size() > 0):
		if deck.is_empty():
			_reshuffle_discard()
		if not deck.is_empty():
			hand.append(deck.pop_back())

func _reshuffle_discard() -> void:
	for m in discard:
		deck.append(m)
	discard.clear()
	_shuffle_deck()

func play_card(move: MoveData) -> void:
	var idx := -1
	for i in range(hand.size()):
		if hand[i].id == move.id:
			idx = i
			break
	if idx >= 0:
		discard.append(hand[idx])
		hand.remove_at(idx)
	draw_hand()

func get_hand_moves() -> Array[MoveData]:
	if is_stunned:
		return [universal_guard]
	var moves: Array[MoveData] = []
	for m in hand:
		moves.append(m)
	moves.append(universal_guard)
	return moves

func is_alive() -> bool:
	return hp > 0

func take_damage(amount: int) -> void:
	var reduced := int(amount * get_damage_reduction())
	hp = max(0, hp - reduced)
	total_damage_taken += reduced

func deal_damage(base_amount: int) -> int:
	var boosted := int(base_amount * get_damage_multiplier())
	return boosted

func get_damage_multiplier() -> float:
	return 1.0 + power * 0.1

func get_damage_reduction() -> float:
	return maxf(0.5, 1.0 - toughness * 0.08)

func get_startup_modifier() -> int:
	return speed

func apply_frame_advantage(adv: int) -> void:
	frame_advantage = adv

func get_hp_percent() -> float:
	if max_hp <= 0:
		return 0.0
	return float(hp) / float(max_hp)

func get_status_text() -> String:
	var status := "%s | HP: %d/%d" % [fighter_name, hp, max_hp]
	if frame_advantage > 0:
		status += " | +%d FA" % frame_advantage
	elif frame_advantage < 0:
		status += " | %d FA" % frame_advantage
	if is_stunned:
		status += " | STUNNED!"
	if combo_count > 0:
		status += " | Combo x%d" % combo_count
	return status
