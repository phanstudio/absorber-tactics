class_name SchoolDatabase
extends RefCounted
## Static database of all fighting schools and their moves.
## Each school has: 3 offensive moves (light/medium/heavy), 1 guard, 1 feint.

const SCHOOL_COLORS := {
	"iron_fist": Color(0.9, 0.3, 0.2),     # Red
	"swift_wind": Color(0.2, 0.8, 0.4),     # Green
	"stone_wall": Color(0.4, 0.5, 0.9),     # Blue
}

const SCHOOL_NAMES := {
	"iron_fist": "Iron Fist",
	"swift_wind": "Swift Wind",
	"stone_wall": "Stone Wall",
}

const SCHOOL_DESCRIPTIONS := {
	"iron_fist": "Balanced striking school. Reliable damage with moderate speed.",
	"swift_wind": "Speed-focused school. Fast moves with lower damage but better frame advantage.",
	"stone_wall": "Grappling and defense school. Slow but devastating grabs with strong guard.",
}

static func get_all_school_ids() -> Array:
	return ["iron_fist", "swift_wind", "stone_wall"]

static func get_school_name(school_id: String) -> String:
	return SCHOOL_NAMES.get(school_id, school_id)

static func get_school_color(school_id: String) -> Color:
	return SCHOOL_COLORS.get(school_id, Color.WHITE)

static func get_moves_for_school(school_id: String) -> Array[MoveData]:
	match school_id:
		"iron_fist":
			return _iron_fist_moves()
		"swift_wind":
			return _swift_wind_moves()
		"stone_wall":
			return _stone_wall_moves()
		_:
			return []

static func get_stance_switch_moves(current_school: String) -> Array[MoveData]:
	var moves: Array[MoveData] = []
	for sid in get_all_school_ids():
		if sid != current_school:
			var m := MoveData.new(
				SchoolDatabase.get_school_name(sid), sid, "stance_switch",
				0, 0, 0, 0, 0, 0,
				"Switch to %s school. Costs your turn, take 50%% damage if hit." % get_school_name(sid),
				sid
			)
			moves.append(m)
	return moves

# --- Iron Fist: Strike School ---
static func _iron_fist_moves() -> Array[MoveData]:
	var moves: Array[MoveData] = []
	# Light: Jab
	moves.append(MoveData.new(
		"Jab", "iron_fist", "strike",
		3, 2, 3, 8, 4, 2,
		"Quick straight punch. Fast and reliable."
	))
	# Medium: Cross
	moves.append(MoveData.new(
		"Cross", "iron_fist", "strike",
		5, 3, 5, 15, 6, 3,
		"Powerful cross punch. Good damage and frame advantage on hit."
	))
	# Heavy: Uppercut
	moves.append(MoveData.new(
		"Uppercut", "iron_fist", "strike",
		7, 4, 7, 22, 9, 4,
		"Devastating rising punch. High damage and stun potential."
	))
	# Guard: Iron Guard
	moves.append(MoveData.new(
		"Iron Guard", "iron_fist", "guard",
		2, 6, 2, 0, 0, 0,
		"Solid defensive stance. Blocks strikes for chip damage."
	))
	# Feint: Feint Jab
	moves.append(MoveData.new(
		"Feint Jab", "iron_fist", "feint",
		3, 0, 2, 0, 0, 0,
		"Fake a jab to bait the opponent. Gain +3 frame advantage."
	))
	return moves

# --- Swift Wind: Speed School ---
static func _swift_wind_moves() -> Array[MoveData]:
	var moves: Array[MoveData] = []
	# Light: Quick Slash
	moves.append(MoveData.new(
		"Quick Slash", "swift_wind", "strike",
		2, 2, 2, 6, 3, 1,
		"Lightning-fast blade cut. Fastest attack in the game."
	))
	# Medium: Gale Strike
	moves.append(MoveData.new(
		"Gale Strike", "swift_wind", "strike",
		4, 2, 3, 12, 5, 2,
		"Wind-empowered slash. Good speed with decent damage."
	))
	# Heavy: Tornado Kick
	moves.append(MoveData.new(
		"Tornado Kick", "swift_wind", "strike",
		6, 5, 4, 18, 7, 3,
		"Spinning aerial kick. Wide active frames and combo potential."
	))
	# Guard: Wind Parry
	moves.append(MoveData.new(
		"Wind Parry", "swift_wind", "guard",
		1, 4, 3, 0, 0, 0,
		"Swift deflection. Fastest guard startup for quick reactions."
	))
	# Feint: Feint Slash
	moves.append(MoveData.new(
		"Feint Slash", "swift_wind", "feint",
		2, 0, 1, 0, 0, 0,
		"Fake slash motion. Quick recovery for safe baiting."
	))
	return moves

# --- Stone Wall: Grapple/Defense School ---
static func _stone_wall_moves() -> Array[MoveData]:
	var moves: Array[MoveData] = []
	# Light: Stone Grip
	moves.append(MoveData.new(
		"Stone Grip", "stone_wall", "grab",
		5, 4, 4, 10, 5, 0,
		"Quick grapple. Beats guards but loses to strikes."
	))
	# Medium: Mountain Throw
	moves.append(MoveData.new(
		"Mountain Throw", "stone_wall", "grab",
		7, 3, 6, 20, 8, 0,
		"Powerful throw. High damage and stun potential."
	))
	# Heavy: Earthquake Slam
	moves.append(MoveData.new(
		"Earthquake Slam", "stone_wall", "grab",
		9, 5, 7, 28, 10, 0,
		"Devastating ground slam. Highest damage move, guarantees stun."
	))
	# Guard: Fortress Stance
	moves.append(MoveData.new(
		"Fortress Stance", "stone_wall", "guard",
		1, 8, 2, 0, 0, 0,
		"Immovable defense. Longest active guard in the game."
	))
	# Feint: Feint Grab
	moves.append(MoveData.new(
		"Feint Grab", "stone_wall", "feint",
		5, 0, 2, 0, 0, 0,
		"Fake grapple attempt. Bait opponents into attacking."
	))
	return moves
