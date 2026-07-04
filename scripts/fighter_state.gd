class_name FighterState
extends RefCounted
## Runtime state for a fighter during combat with Guard Meter and School passive calculations.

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

# --- New Design Document Features ---
var guard_meter: int = 100
var max_guard: int = 100
var is_guard_crushed: bool = false
var active_passives: Dictionary = {} # Stores {"school_name": multiplier_float}

# Deck/hand system
var deck: Array[MoveData] = []
var hand: Array[MoveData] = []
var discard: Array[MoveData] = []
var hand_size: int = 4
var universal_guard: MoveData

func _init(p_name: String = "Fighter", p_hp: int = 100, p_is_player: bool = false) -> void:
	fighter_name = p_name
	max_hp = p_hp
	hp = p_hp
	is_player = p_is_player
	universal_guard = MoveData.new("universal_guard", "Basic Guard", "neutral", "guard",
		3, 4, 3, 0, 0, 0, "Universal guard. Always available.", true, 0)

## Validates duplicate rules and exact 8-slot capacities before shuffling
func setup_deck(move_ids: Array) -> void:
	deck.clear()
	hand.clear()
	discard.clear()
	active_passives.clear()
	
	var running_slots := 0
	var card_counts := {}
	var school_allocations := {}

	for mid in move_ids:
		var m := SchoolDatabase.get_move_by_id(mid)
		if not m: continue
		
		# Duplicate Limit Rule Assertions
		card_counts[mid] = card_counts.get(mid, 0) + 1
		if m.rarity == 0 and card_counts[mid] > 2: continue # Max 2 duplicate commons
		if m.rarity > 0 and card_counts[mid] > 1: continue  # Max 1 duplicate unique uncommon/rare
		
		# Hard 8-Slot Cap Verification
		if running_slots + m.slot_cost > 8:
			break # Block further additions over deck cost limit
			
		deck.append(m)
		running_slots += m.slot_cost
		school_allocations[m.school] = school_allocations.get(m.school, 0) + m.school_points

	_calculate_school_passives(school_allocations)
	_shuffle_deck()
	draw_hand()

## Derives precise proficiency scaling values from structural deck layout
func _calculate_school_passives(allocations: Dictionary) -> void:
	for school in allocations:
		var slots = allocations[school]
		var multiplier := 0.0
		match slots:
			3: multiplier = 1.0   # Beginner
			4: multiplier = 1.25  # Journeyman
			5: multiplier = 1.5   # Adept
			6: multiplier = 2.0   # Expert
			7: multiplier = 2.25  # Master
			8: multiplier = 2.5   # Grandmaster (Mono-deck)
			_: 
				if slots > 8: multiplier = 2.5
				else: multiplier = 0.0 # < 3 Slots is Inactive
		
		if multiplier > 0.0:
			active_passives[school] = multiplier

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
	# Guard Crush or Stun forces universal guard profile
	if is_stunned or is_guard_crushed:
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
	var base_mult := 1.0 + power * 0.1
	# Check if an offensive school passive boosts this further (e.g., 'iron_fist')
	if active_passives.has("iron_fist"):
		base_mult *= active_passives["iron_fist"]
	return base_mult

func get_damage_reduction() -> float:
	var base_red := maxf(0.5, 1.0 - toughness * 0.08)
	# Check if defensive passive boosts reduction (e.g., 'stone_wall')
	if active_passives.has("stone_wall"):
		base_red *= (1.0 / active_passives["stone_wall"])
	return maxf(0.3, base_red)

func get_startup_modifier() -> int:
	var bonus := speed
	if active_passives.has("swift_wind"):
		bonus += int(active_passives["swift_wind"]) # Add frame advantage shifts dynamically
	return bonus

## Manages continuous guard deterioration, breaks, and hit regeneration
func modify_guard_meter(amount: int) -> void:
	guard_meter = clampi(guard_meter + amount, 0, max_guard)
	if guard_meter <= 0:
		is_guard_crushed = true
	elif guard_meter >= 20 and is_guard_crushed:
		is_guard_crushed = false # Recovers from crush state after passing minimum threshold

func apply_frame_advantage(adv: int) -> void:
	frame_advantage = adv

func get_hp_percent() -> float:
	if max_hp <= 0: return 0.0
	return float(hp) / float(max_hp)

func get_status_text() -> String:
	var status := "%s | HP: %d/%d | GRD: %d/%d" % [fighter_name, hp, max_hp, guard_meter, max_guard]
	if frame_advantage > 0:
		status += " | +%d FA" % frame_advantage
	elif frame_advantage < 0:
		status += " | %d FA" % frame_advantage
	if is_stunned:
		status += " | STUNNED!"
	if is_guard_crushed:
		status += " | GUARD CRUSHED!"
	if combo_count > 0:
		status += " | Combo x%d" % combo_count
	return status
