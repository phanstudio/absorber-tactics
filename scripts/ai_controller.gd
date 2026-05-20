class_name AIController
extends RefCounted
## Simple AI opponent that picks moves based on game state.
## Uses weighted random selection influenced by the current situation.

var difficulty: float = 0.6  # 0.0 = random, 1.0 = optimal

func pick_move(ai_state: FighterState, player_state: FighterState) -> MoveData:
	var moves := ai_state.get_available_moves()
	if moves.is_empty():
		return null

	var weights: Array[float] = []
	for m in moves:
		weights.append(_evaluate_move(m, ai_state, player_state))

	# Apply difficulty: blend between uniform and weighted
	var total_weight := 0.0
	var uniform := 1.0 / float(moves.size())
	for i in range(weights.size()):
		weights[i] = lerpf(uniform, weights[i], difficulty)
		total_weight += weights[i]

	# Normalize
	for i in range(weights.size()):
		weights[i] /= total_weight

	# Weighted random selection
	var roll := randf()
	var cumulative := 0.0
	for i in range(weights.size()):
		cumulative += weights[i]
		if roll <= cumulative:
			return moves[i]

	return moves[moves.size() - 1]

func _evaluate_move(move: MoveData, ai: FighterState, player: FighterState) -> float:
	var score := 1.0

	# If we're stunned, only guards are available - just pick any
	if ai.is_stunned:
		return 1.0

	match move.move_type:
		"strike":
			# Strikes are good when opponent might grab or when we have frame advantage
			if ai.frame_advantage > 0:
				score += 2.0  # Press the advantage with strikes
			if player.last_move and player.last_move.move_type == "grab":
				score += 3.0  # Opponent likes grabs, strike them
			if player.last_move and player.last_move.move_type == "guard":
				score -= 1.0  # They might guard again
			# Prefer faster moves when at disadvantage
			if ai.frame_advantage < 0:
				score += (10.0 - move.startup_frames) * 0.3
			# Prefer heavy moves when opponent is stunned
			if player.is_stunned:
				score += move.damage * 0.2

		"grab":
			# Grabs are good when opponent guards a lot
			if player.last_move and player.last_move.move_type == "guard":
				score += 3.0  # Punish guard habits
			if player.last_move and player.last_move.move_type == "strike":
				score -= 2.0  # Risky against strikers
			# Grabs are risky when at frame disadvantage
			if ai.frame_advantage < 0:
				score -= 1.0

		"guard":
			# Guard is good when at frame disadvantage or opponent is aggressive
			if ai.frame_advantage < -2:
				score += 3.0  # Defensive when behind
			if player.last_move and player.last_move.move_type == "strike":
				score += 2.0  # Block incoming strikes
			if player.combo_count > 0:
				score += 2.0  # Try to break their combo
			if ai.hp < ai.max_hp * 0.3:
				score += 2.0  # Play safe when low HP

		"feint":
			# Feint is good against defensive opponents
			if player.last_move and player.last_move.move_type == "guard":
				score += 2.5
			# Don't feint when low HP
			if ai.hp < ai.max_hp * 0.3:
				score -= 2.0
			# Don't feint when opponent has big advantage
			if player.frame_advantage > 3:
				score -= 1.0

		"stance_switch":
			# Switch when current school is predictable or disadvantaged
			score = 0.3  # Base low probability
			if ai.last_move and ai.last_move.school == ai.current_school:
				score += 0.2  # Slight incentive to mix up after staying in same school
			# More likely to switch if HP is comfortable
			if ai.hp > ai.max_hp * 0.6:
				score += 0.3

	return maxf(score, 0.1)  # Minimum weight to keep all options possible
