class_name CombatResolver
extends RefCounted
## Resolves simultaneous combat between two fighters.
## Core mechanic: type advantage (Strike > Grab > Guard > Strike) + frame data.

const STUN_THRESHOLD := 8       # hit_stun >= this causes stun state
const FEINT_ADVANTAGE := 3      # frame advantage gained from feinting
const GUARD_ADVANTAGE := 4      # frame advantage gained from blocking
const STANCE_SWITCH_MULT := 0.5 # damage multiplier when hit during stance switch
const COMBO_BONUS := 2          # extra damage per combo hit
const TRADE_DAMAGE_MULT := 0.5  # damage multiplier when both trade

static func resolve(p1_move: MoveData, p2_move: MoveData,
		p1: FighterState, p2: FighterState) -> Dictionary:
	var result := {
		"p1_damage_taken": 0,
		"p2_damage_taken": 0,
		"p1_frame_advantage": 0,
		"p2_frame_advantage": 0,
		"p1_stunned": false,
		"p2_stunned": false,
		"p1_combo_continues": false,
		"p2_combo_continues": false,
		"description": "",
		"p1_school_switch": "",
		"p2_school_switch": "",
	}

	# Handle stance switches first
	var p1_switching := p1_move.move_type == "stance_switch"
	var p2_switching := p2_move.move_type == "stance_switch"

	if p1_switching and p2_switching:
		result.p1_school_switch = p1_move.switch_target
		result.p2_school_switch = p2_move.switch_target
		result.description = "Both fighters switch stances! %s -> %s, %s -> %s" % [
			p1.fighter_name, SchoolDatabase.get_school_name(p1_move.switch_target),
			p2.fighter_name, SchoolDatabase.get_school_name(p2_move.switch_target),
		]
		return result

	if p1_switching:
		result.p1_school_switch = p1_move.switch_target
		result = _resolve_switch_vs_action(result, p1, p2, p2_move, true)
		return result

	if p2_switching:
		result.p2_school_switch = p2_move.switch_target
		result = _resolve_switch_vs_action(result, p2, p1, p1_move, false)
		return result

	# Handle feints
	if p1_move.move_type == "feint" and p2_move.move_type == "feint":
		result.p1_frame_advantage = 2
		result.p2_frame_advantage = 2
		result.description = "Both fighters feint! A tense standoff."
		return result

	if p1_move.move_type == "feint":
		return _resolve_feint(result, p1, p2, p1_move, p2_move, true)

	if p2_move.move_type == "feint":
		return _resolve_feint(result, p2, p1, p2_move, p1_move, false)

	# Main combat resolution
	var interaction := _get_type_interaction(p1_move.move_type, p2_move.move_type)
	match interaction:
		"p1_type_wins":
			result = _apply_type_winner(result, p1, p2, p1_move, p2_move, true)
		"p2_type_wins":
			result = _apply_type_winner(result, p2, p1, p2_move, p1_move, false)
		"p1_guards":
			result = _apply_guard(result, p1, p2, p1_move, p2_move, true)
		"p2_guards":
			result = _apply_guard(result, p2, p1, p2_move, p1_move, false)
		"neutral":
			result = _resolve_by_speed(result, p1, p2, p1_move, p2_move)
		"both_guard":
			result.description = "Both fighters guard! Nothing happens."
			result.p1_frame_advantage = 1
			result.p2_frame_advantage = 1

	return result

# --- Stance Switch Resolution ---
static func _resolve_switch_vs_action(result: Dictionary,
		switcher: FighterState, attacker: FighterState,
		attack_move: MoveData, switcher_is_p1: bool) -> Dictionary:
	var switch_school_name: String
	if switcher_is_p1:
		switch_school_name = SchoolDatabase.get_school_name(result.p1_school_switch)
	else:
		switch_school_name = SchoolDatabase.get_school_name(result.p2_school_switch)

	if attack_move.move_type == "guard" or attack_move.move_type == "feint":
		result.description = "%s switches to %s while %s %s. Safe switch!" % [
			switcher.fighter_name, switch_school_name,
			attacker.fighter_name,
			"guards" if attack_move.move_type == "guard" else "feints"
		]
		return result

	# Attacker hits the switcher at reduced damage
	var dmg := int(attack_move.damage * STANCE_SWITCH_MULT)
	if switcher_is_p1:
		result.p1_damage_taken = dmg
		result.p2_frame_advantage = attack_move.frame_advantage_on_hit()
		if attack_move.hit_stun >= STUN_THRESHOLD:
			result.p1_stunned = true
	else:
		result.p2_damage_taken = dmg
		result.p1_frame_advantage = attack_move.frame_advantage_on_hit()
		if attack_move.hit_stun >= STUN_THRESHOLD:
			result.p2_stunned = true

	result.description = "%s switches to %s but gets hit by %s's %s! (%d damage, reduced by stance transition)" % [
		switcher.fighter_name, switch_school_name,
		attacker.fighter_name, attack_move.move_name, dmg
	]
	return result

# --- Feint Resolution ---
static func _resolve_feint(result: Dictionary,
		feinter: FighterState, opponent: FighterState,
		feint_move: MoveData, opp_move: MoveData,
		feinter_is_p1: bool) -> Dictionary:

	if opp_move.move_type == "guard":
		if feinter_is_p1:
			result.p1_frame_advantage = FEINT_ADVANTAGE
		else:
			result.p2_frame_advantage = FEINT_ADVANTAGE
		result.description = "%s feints with %s! %s guarded for nothing. +%d frame advantage!" % [
			feinter.fighter_name, feint_move.move_name,
			opponent.fighter_name, FEINT_ADVANTAGE
		]
		return result

	# Opponent attacks into the feint - feinter gets hit but recovers faster
	var dmg := opp_move.damage
	if feinter_is_p1:
		result.p1_damage_taken = dmg
		result.p1_frame_advantage = 1  # Still some recovery advantage from feint
		if opp_move.hit_stun >= STUN_THRESHOLD:
			result.p1_stunned = true
	else:
		result.p2_damage_taken = dmg
		result.p2_frame_advantage = 1
		if opp_move.hit_stun >= STUN_THRESHOLD:
			result.p2_stunned = true

	result.description = "%s feints with %s but %s's %s connects! (%d damage)" % [
		feinter.fighter_name, feint_move.move_name,
		opponent.fighter_name, opp_move.move_name, dmg
	]
	return result

# --- Type Interaction ---
static func _get_type_interaction(p1_type: String, p2_type: String) -> String:
	# Strike > Grab > Guard > Strike
	if p1_type == "strike" and p2_type == "grab":
		return "p1_type_wins"
	if p2_type == "strike" and p1_type == "grab":
		return "p2_type_wins"
	if p1_type == "grab" and p2_type == "guard":
		return "p1_type_wins"
	if p2_type == "grab" and p1_type == "guard":
		return "p2_type_wins"
	if p1_type == "guard" and p2_type == "strike":
		return "p1_guards"
	if p2_type == "guard" and p1_type == "strike":
		return "p2_guards"
	if p1_type == "guard" and p2_type == "guard":
		return "both_guard"
	return "neutral"

# --- Type Advantage Winner ---
static func _apply_type_winner(result: Dictionary,
		winner: FighterState, loser: FighterState,
		w_move: MoveData, l_move: MoveData,
		winner_is_p1: bool) -> Dictionary:
	var dmg := w_move.damage
	var combo_bonus := 0
	if winner.combo_count > 0:
		combo_bonus = winner.combo_count * COMBO_BONUS
		dmg += combo_bonus

	var adv := w_move.frame_advantage_on_hit()
	var stunned := w_move.hit_stun >= STUN_THRESHOLD

	if winner_is_p1:
		result.p2_damage_taken = dmg
		result.p1_frame_advantage = adv
		result.p2_stunned = stunned
		result.p1_combo_continues = true
	else:
		result.p1_damage_taken = dmg
		result.p2_frame_advantage = adv
		result.p1_stunned = stunned
		result.p2_combo_continues = true

	var type_desc := ""
	if w_move.move_type == "strike" and l_move.move_type == "grab":
		type_desc = "Strikes beat grabs!"
	elif w_move.move_type == "grab" and l_move.move_type == "guard":
		type_desc = "Grabs beat guards!"

	result.description = "%s's %s beats %s's %s! %s (%d damage%s)" % [
		winner.fighter_name, w_move.move_name,
		loser.fighter_name, l_move.move_name,
		type_desc, dmg,
		" +%d combo bonus" % combo_bonus if combo_bonus > 0 else ""
	]
	if stunned:
		result.description += " STUNNED!"
	return result

# --- Guard Resolution ---
static func _apply_guard(result: Dictionary,
		guarder: FighterState, striker: FighterState,
		guard_move: MoveData, strike_move: MoveData,
		guarder_is_p1: bool) -> Dictionary:
	var chip := strike_move.guard_damage

	if guarder_is_p1:
		result.p1_damage_taken = chip
		result.p1_frame_advantage = GUARD_ADVANTAGE
	else:
		result.p2_damage_taken = chip
		result.p2_frame_advantage = GUARD_ADVANTAGE

	result.description = "%s blocks %s's %s with %s! (%d chip damage, +%d frame advantage)" % [
		guarder.fighter_name, striker.fighter_name,
		strike_move.move_name, guard_move.move_name,
		chip, GUARD_ADVANTAGE
	]
	return result

# --- Speed-Based Resolution (same type matchup) ---
static func _resolve_by_speed(result: Dictionary,
		p1: FighterState, p2: FighterState,
		p1_move: MoveData, p2_move: MoveData) -> Dictionary:
	var p1_speed := p1_move.startup_frames - p1.frame_advantage
	var p2_speed := p2_move.startup_frames - p2.frame_advantage

	if p1_speed < p2_speed:
		return _apply_speed_winner(result, p1, p2, p1_move, p2_move, p1_speed, p2_speed, true)
	elif p2_speed < p1_speed:
		return _apply_speed_winner(result, p2, p1, p2_move, p1_move, p2_speed, p1_speed, false)
	else:
		# Trade
		var p1_dmg := int(p1_move.damage * TRADE_DAMAGE_MULT)
		var p2_dmg := int(p2_move.damage * TRADE_DAMAGE_MULT)
		result.p1_damage_taken = p2_dmg
		result.p2_damage_taken = p1_dmg
		result.description = "CLASH! %s's %s trades with %s's %s! (Speed tied at %d, both take reduced damage: %d/%d)" % [
			p1.fighter_name, p1_move.move_name,
			p2.fighter_name, p2_move.move_name,
			p1_speed, p2_dmg, p1_dmg
		]
		return result

static func _apply_speed_winner(result: Dictionary,
		winner: FighterState, loser: FighterState,
		w_move: MoveData, l_move: MoveData,
		w_speed: int, l_speed: int,
		winner_is_p1: bool) -> Dictionary:
	var dmg := w_move.damage
	var combo_bonus := 0
	if winner.combo_count > 0:
		combo_bonus = winner.combo_count * COMBO_BONUS
		dmg += combo_bonus

	var adv := w_move.frame_advantage_on_hit()
	var stunned := w_move.hit_stun >= STUN_THRESHOLD

	if winner_is_p1:
		result.p2_damage_taken = dmg
		result.p1_frame_advantage = adv
		result.p2_stunned = stunned
		result.p1_combo_continues = true
	else:
		result.p1_damage_taken = dmg
		result.p2_frame_advantage = adv
		result.p1_stunned = stunned
		result.p2_combo_continues = true

	result.description = "%s's %s outpaces %s's %s! (Speed: %d vs %d, %d damage%s)" % [
		winner.fighter_name, w_move.move_name,
		loser.fighter_name, l_move.move_name,
		w_speed, l_speed, dmg,
		" +%d combo bonus" % combo_bonus if combo_bonus > 0 else ""
	]
	if stunned:
		result.description += " STUNNED!"
	return result
