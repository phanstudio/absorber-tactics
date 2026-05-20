class_name AIController
extends RefCounted
## AI opponent that picks moves from its hand based on game state.

var difficulty: float = 0.6

func pick_move(ai_state: FighterState, player_state: FighterState) -> MoveData:
	var moves := ai_state.get_hand_moves()
	if moves.is_empty():
		return ai_state.universal_guard

	var weights: Array[float] = []
	for m in moves:
		weights.append(_evaluate_move(m, ai_state, player_state))

	var total_weight := 0.0
	var uniform := 1.0 / float(moves.size())
	for i in range(weights.size()):
		weights[i] = lerpf(uniform, weights[i], difficulty)
		total_weight += weights[i]

	for i in range(weights.size()):
		weights[i] /= total_weight

	var roll := randf()
	var cumulative := 0.0
	for i in range(weights.size()):
		cumulative += weights[i]
		if roll <= cumulative:
			return moves[i]

	return moves[moves.size() - 1]

func _evaluate_move(move: MoveData, ai: FighterState, opp: FighterState) -> float:
	var score := 1.0

	if ai.is_stunned:
		return 1.0

	match move.move_type:
		"strike":
			if ai.frame_advantage > 0:
				score += 2.0
			if opp.last_move and opp.last_move.move_type == "grab":
				score += 3.0
			if opp.last_move and opp.last_move.move_type == "guard":
				score -= 1.0
			if ai.frame_advantage < 0:
				score += (10.0 - move.startup_frames) * 0.3
			if opp.is_stunned:
				score += move.damage * 0.2

		"grab":
			if opp.last_move and opp.last_move.move_type == "guard":
				score += 3.0
			if opp.last_move and opp.last_move.move_type == "strike":
				score -= 2.0
			if ai.frame_advantage < 0:
				score -= 1.0

		"guard":
			if ai.frame_advantage < -2:
				score += 3.0
			if opp.last_move and opp.last_move.move_type == "strike":
				score += 2.0
			if opp.combo_count > 0:
				score += 2.0
			if ai.hp < ai.max_hp * 0.3:
				score += 2.0

		"feint":
			if opp.last_move and opp.last_move.move_type == "guard":
				score += 2.5
			if ai.hp < ai.max_hp * 0.3:
				score -= 2.0

	return maxf(score, 0.1)
