#class_name SchoolDatabase
#extends RefCounted
### Static database of all fighting schools and their moves.
### Includes base moves (starters) and advanced moves (unlockable).
#
#const SCHOOL_COLORS := {
	#"iron_fist": Color(0.9, 0.3, 0.2),
	#"swift_wind": Color(0.2, 0.8, 0.4),
	#"stone_wall": Color(0.4, 0.5, 0.9),
#}
#
#const SCHOOL_NAMES := {
	#"iron_fist": "Iron Fist",
	#"swift_wind": "Swift Wind",
	#"stone_wall": "Stone Wall",
#}
#
#static func get_all_school_ids() -> Array:
	#return ["iron_fist", "swift_wind", "stone_wall"]
#
#static func get_school_name(school_id: String) -> String:
	#return SCHOOL_NAMES.get(school_id, school_id)
#
#static func get_school_color(school_id: String) -> Color:
	#return SCHOOL_COLORS.get(school_id, Color.WHITE)
#
### Returns ALL moves in the entire game
#static func get_all_moves() -> Array[MoveData]:
	#var all: Array[MoveData] = []
	#for sid in get_all_school_ids():
		#var moves := get_moves_for_school(sid)
		#for m in moves:
			#all.append(m)
	#return all
#
### Returns a move by its unique ID
#static func get_move_by_id(move_id: String) -> MoveData:
	#for m in get_all_moves():
		#if m.id == move_id:
			#return m.duplicate_move()
	#return null
#
### Returns all starter move IDs (for initial player collection)
#static func get_starter_move_ids() -> Array[String]:
	#var ids: Array[String] = []
	#for m in get_all_moves():
		#if m.is_starter:
			#ids.append(m.id)
	#return ids
#
#static func get_moves_for_school(school_id: String) -> Array[MoveData]:
	#match school_id:
		#"iron_fist": return _iron_fist_moves()
		#"swift_wind": return _swift_wind_moves()
		#"stone_wall": return _stone_wall_moves()
		#_: return []
#
## ============================================================
## IRON FIST — Strike School
## ============================================================
#static func _iron_fist_moves() -> Array[MoveData]:
	#var m: Array[MoveData] = []
	## Starters
	#m.append(MoveData.new("if_jab", "Jab", "iron_fist", "strike",
		#3, 2, 3, 8, 4, 2, "Quick straight punch. Fast and reliable.", true, 0))
	#m.append(MoveData.new("if_cross", "Cross", "iron_fist", "strike",
		#5, 3, 5, 15, 6, 3, "Powerful cross punch. Good damage.", true, 0))
	#m.append(MoveData.new("if_guard", "Iron Guard", "iron_fist", "guard",
		#2, 6, 2, 0, 0, 0, "Solid defensive stance.", true, 0))
	#m.append(MoveData.new("if_feint", "Feint Jab", "iron_fist", "feint",
		#3, 0, 2, 0, 0, 0, "Fake a jab to bait the opponent.", true, 0))
	## Unlockable
	#m.append(MoveData.new("if_uppercut", "Uppercut", "iron_fist", "strike",
		#7, 4, 7, 22, 9, 4, "Devastating rising punch. High stun potential.", false, 1))
	#m.append(MoveData.new("if_haymaker", "Haymaker", "iron_fist", "strike",
		#8, 3, 8, 28, 10, 5, "All-in power punch. Massive damage, very slow.", false, 2))
	#m.append(MoveData.new("if_counter", "Counter Punch", "iron_fist", "strike",
		#4, 2, 4, 14, 5, 2, "Fast reactive strike. Great after blocking.", false, 1))
	#m.append(MoveData.new("if_flurry", "Combo Flurry", "iron_fist", "strike",
		#5, 5, 3, 10, 4, 2, "Rapid multi-hit. Low damage but great for combos.", false, 1))
	#return m
#
## ============================================================
## SWIFT WIND — Speed School
## ============================================================
#static func _swift_wind_moves() -> Array[MoveData]:
	#var m: Array[MoveData] = []
	## Starters
	#m.append(MoveData.new("sw_slash", "Quick Slash", "swift_wind", "strike",
		#2, 2, 2, 6, 3, 1, "Lightning-fast blade cut. Fastest attack.", true, 0))
	#m.append(MoveData.new("sw_gale", "Gale Strike", "swift_wind", "strike",
		#4, 2, 3, 12, 5, 2, "Wind-empowered slash. Good speed with decent damage.", true, 0))
	#m.append(MoveData.new("sw_parry", "Wind Parry", "swift_wind", "guard",
		#1, 4, 3, 0, 0, 0, "Swift deflection. Fastest guard.", true, 0))
	#m.append(MoveData.new("sw_feint", "Feint Slash", "swift_wind", "feint",
		#2, 0, 1, 0, 0, 0, "Fake slash motion. Quick recovery.", true, 0))
	## Unlockable
	#m.append(MoveData.new("sw_tornado", "Tornado Kick", "swift_wind", "strike",
		#6, 5, 4, 18, 7, 3, "Spinning aerial kick. Wide active frames.", false, 1))
	#m.append(MoveData.new("sw_lightning", "Lightning Step", "swift_wind", "strike",
		#1, 1, 3, 4, 2, 1, "Ultra fast poke. Almost impossible to react to.", false, 2))
	#m.append(MoveData.new("sw_dance", "Blade Dance", "swift_wind", "strike",
		#5, 4, 3, 16, 6, 3, "Elegant multi-cut. Great active frames.", false, 1))
	#m.append(MoveData.new("sw_phantom", "Phantom Feint", "swift_wind", "feint",
		#1, 0, 1, 0, 0, 0, "Master-level feint. Faster than any other fake.", false, 2))
	#return m
#
## ============================================================
## STONE WALL — Grapple/Defense School
## ============================================================
#static func _stone_wall_moves() -> Array[MoveData]:
	#var m: Array[MoveData] = []
	## Starters
	#m.append(MoveData.new("stw_grip", "Stone Grip", "stone_wall", "grab",
		#5, 4, 4, 10, 5, 0, "Quick grapple. Beats guards.", true, 0))
	#m.append(MoveData.new("stw_throw", "Mountain Throw", "stone_wall", "grab",
		#7, 3, 6, 20, 8, 0, "Powerful throw. High damage and stun.", true, 0))
	#m.append(MoveData.new("stw_fortress", "Fortress Stance", "stone_wall", "guard",
		#1, 8, 2, 0, 0, 0, "Immovable defense. Longest active guard.", true, 0))
	#m.append(MoveData.new("stw_feint", "Feint Grab", "stone_wall", "feint",
		#5, 0, 2, 0, 0, 0, "Fake grapple attempt. Bait opponents.", true, 0))
	## Unlockable
	#m.append(MoveData.new("stw_slam", "Earthquake Slam", "stone_wall", "grab",
		#9, 5, 7, 28, 10, 0, "Devastating ground slam. Guarantees stun.", false, 1))
	#m.append(MoveData.new("stw_titan", "Titan's Embrace", "stone_wall", "grab",
		#10, 4, 8, 35, 12, 0, "Ultimate grab. Highest damage in the game.", false, 2))
	#m.append(MoveData.new("stw_crush", "Crushing Grip", "stone_wall", "grab",
		#6, 3, 5, 15, 7, 0, "Fast grab. Quick for a grapple move.", false, 1))
	#m.append(MoveData.new("stw_iron_fort", "Iron Fortress", "stone_wall", "guard",
		#2, 10, 1, 0, 0, 0, "Perfect block. Zero chip damage taken.", false, 2))
	#return m



class_name SchoolDatabase
extends RefCounted
## Static database of all fighting schools and their moves.
## Includes base moves (starters) and advanced moves (unlockable).

const SCHOOL_COLORS := {
	"iron_fist": Color(0.9, 0.3, 0.2),
	"swift_wind": Color(0.2, 0.8, 0.4),
	"stone_wall": Color(0.4, 0.5, 0.9),
}

const SCHOOL_NAMES := {
	"iron_fist": "Iron Fist",
	"swift_wind": "Swift Wind",
	"stone_wall": "Stone Wall",
}

static func get_all_school_ids() -> Array:
	return ["iron_fist", "swift_wind", "stone_wall"]

static func get_school_name(school_id: String) -> String:
	return SCHOOL_NAMES.get(school_id, school_id)

static func get_school_color(school_id: String) -> Color:
	return SCHOOL_COLORS.get(school_id, Color.WHITE)

## Returns ALL moves in the entire game
static func get_all_moves() -> Array[MoveData]:
	var all: Array[MoveData] = []
	for sid in get_all_school_ids():
		var moves := get_moves_for_school(sid)
		for m in moves:
			all.append(m)
	return all

## Returns a move by its unique ID
static func get_move_by_id(move_id: String) -> MoveData:
	for m in get_all_moves():
		if m.id == move_id:
			return m.duplicate_move()
	return null

## Returns all starter move IDs (for initial player collection)
static func get_starter_move_ids() -> Array[String]:
	var ids: Array[String] = []
	for m in get_all_moves():
		if m.is_starter:
			ids.append(m.id)
	return ids

static func get_moves_for_school(school_id: String) -> Array[MoveData]:
	match school_id:
		"iron_fist": return _iron_fist_moves()
		"swift_wind": return _swift_wind_moves()
		"stone_wall": return _stone_wall_moves()
		_: return []

# ============================================================
# IRON FIST — Strike School (Pressure & Counter)
# Passive: Strikes deal +1 guard damage.
# ============================================================
static func _iron_fist_moves() -> Array[MoveData]:
	var m: Array[MoveData] = []
	# Starters
	m.append(MoveData.new("if_jab", "Jab", "iron_fist", "strike",
		3, 2, 3, 8, 4, 2, "Quick straight punch. Fast and reliable.", true, 0))
	m.append(MoveData.new("if_cross", "Cross", "iron_fist", "strike",
		5, 3, 5, 15, 6, 3, "Powerful cross punch. Good damage.", true, 0))
	m.append(MoveData.new("if_guard", "Iron Guard", "iron_fist", "guard",
		2, 6, 2, 0, 0, 0, "Solid defensive stance.", true, 0))
	m.append(MoveData.new("if_feint", "Feint Jab", "iron_fist", "feint",
		3, 0, 2, 0, 0, 0, "Fake a jab to bait the opponent.", true, 0))
	# Unlockable (Common = 0, Uncommon = 1, Rare = 2)
	m.append(MoveData.new("if_counter", "Counter Punch", "iron_fist", "strike",
		4, 2, 4, 14, 5, 2, "Fast reactive strike. Great after blocking.", false, 1))
	m.append(MoveData.new("if_uppercut", "Uppercut", "iron_fist", "strike",
		7, 4, 6, 22, 9, 4, "Devastating rising punch. High stun potential. Combo starter (+3).", false, 1))
	m.append(MoveData.new("if_haymaker", "Haymaker", "iron_fist", "strike",
		8, 3, 7, 28, 10, 5, "All-in power punch. Massive damage, very slow. Stuns.", false, 2))
	m.append(MoveData.new("if_flurry", "Combo Flurry", "iron_fist", "strike",
		4, 5, 3, 12, 4, 2, "Rapid multi-hit. Faster startup, long active frames – wins trades.", false, 1))
	m.append(MoveData.new("if_gutpunch", "Gut Punch", "iron_fist", "strike",
		6, 2, 5, 18, 7, 3, "Medium body blow. Resets opponent's frame advantage to 0 on hit.", false, 1))
	m.append(MoveData.new("if_will", "Iron Will", "iron_fist", "guard",
		1, 4, 3, 0, 0, 0, "Parry guard: on successful block, your next strike deals +1 guard damage (stacks).", false, 2))
	return m

# ============================================================
# SWIFT WIND — Speed School (Feints & Rushdown)
# Passive: Feints recover 1 frame faster (reduce recovery by 1, min 1).
# ============================================================
static func _swift_wind_moves() -> Array[MoveData]:
	var m: Array[MoveData] = []
	# Starters
	m.append(MoveData.new("sw_slash", "Quick Slash", "swift_wind", "strike",
		2, 2, 2, 6, 3, 1, "Lightning-fast blade cut. Fastest attack.", true, 0))
	m.append(MoveData.new("sw_gale", "Gale Strike", "swift_wind", "strike",
		4, 2, 3, 12, 5, 2, "Wind-empowered slash. Good speed with decent damage.", true, 0))
	m.append(MoveData.new("sw_parry", "Wind Parry", "swift_wind", "guard",
		1, 4, 3, 0, 0, 0, "Swift deflection. Fastest guard.", true, 0))
	m.append(MoveData.new("sw_feint", "Feint Slash", "swift_wind", "feint",
		2, 0, 2, 0, 0, 0, "Fake slash motion. Quick recovery (reduced by passive).", true, 0))
	# Unlockable
	m.append(MoveData.new("sw_zephyr", "Zephyr Kick", "swift_wind", "strike",
		3, 3, 2, 9, 4, 1, "Flowing kick with long active frames. Wins trades.", false, 1))
	m.append(MoveData.new("sw_tornado", "Tornado Kick", "swift_wind", "strike",
		6, 5, 4, 18, 7, 3, "Spinning aerial kick. Wide active frames, combo starter (+3).", false, 1))
	m.append(MoveData.new("sw_lightning", "Lightning Step", "swift_wind", "strike",
		1, 1, 3, 4, 2, 0, "Ultra fast poke. Negative advantage (-1) but nearly unreactable.", false, 2))
	m.append(MoveData.new("sw_dance", "Blade Dance", "swift_wind", "strike",
		5, 4, 3, 16, 6, 2, "Elegant multi-cut. Great active frames.", false, 1))
	m.append(MoveData.new("sw_phantom", "Phantom Feint", "swift_wind", "feint",
		1, 0, 1, 0, 0, 0, "Master-level feint. On success vs guard gives +4 advantage; on fail take +50% damage.", false, 2))
	m.append(MoveData.new("sw_silent", "Silent Foot", "swift_wind", "guard",
		2, 6, 1, 0, 0, 0, "On block, reduces opponent's frame advantage by 1 (max -2).", false, 1))
	return m

# ============================================================
# STONE WALL — Grapple/Defense School
# Passive: Guards reduce incoming chip damage by 1.
# ============================================================
static func _stone_wall_moves() -> Array[MoveData]:
	var m: Array[MoveData] = []
	# Starters
	m.append(MoveData.new("stw_grip", "Stone Grip", "stone_wall", "grab",
		5, 4, 4, 10, 5, 0, "Quick grapple. Beats guards.", true, 0))
	m.append(MoveData.new("stw_throw", "Mountain Throw", "stone_wall", "grab",
		7, 3, 6, 20, 8, 0, "Powerful throw. High damage and stun.", true, 0))
	m.append(MoveData.new("stw_fortress", "Fortress Stance", "stone_wall", "guard",
		1, 8, 2, 0, 0, 0, "Immovable defense. Longest active guard.", true, 0))
	m.append(MoveData.new("stw_feint", "Feint Grab", "stone_wall", "feint",
		5, 0, 2, 0, 0, 0, "Fake grapple attempt. Bait opponents.", true, 0))
	# Unlockable
	m.append(MoveData.new("stw_crush", "Crushing Grip", "stone_wall", "grab",
		6, 3, 5, 15, 7, 0, "Fast grab. Good frame advantage (+2).", false, 1))
	m.append(MoveData.new("stw_slam", "Earthquake Slam", "stone_wall", "grab",
		9, 5, 7, 28, 10, 0, "Devastating ground slam. Stuns, combo starter (+3).", false, 1))
	m.append(MoveData.new("stw_titan", "Titan's Embrace", "stone_wall", "grab",
		10, 4, 8, 35, 12, 0, "Ultimate grab. Highest damage in the game, +4 advantage.", false, 2))
	m.append(MoveData.new("stw_iron_fort", "Iron Fortress", "stone_wall", "guard",
		2, 6, 1, 0, 0, 0, "Perfect block. Reduces incoming chip damage to 0. Fast recovery.", false, 2))
	m.append(MoveData.new("stw_shield", "Stone Shield", "stone_wall", "guard",
		3, 5, 3, 0, 0, 0, "On block, reflects 2 chip damage back to the attacker.", false, 1))
	m.append(MoveData.new("stw_avalanche", "Avalanche", "stone_wall", "grab",
		8, 2, 6, 25, 9, 0, "On hit, resets both fighters' frame advantage to 0.", false, 1))
	return m
