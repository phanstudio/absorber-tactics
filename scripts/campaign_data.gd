class_name CampaignData
extends RefCounted
## Defines the campaign encounter chain.

static func get_encounters() -> Array[Dictionary]:
	return [
		{
			"name": "Training Dummy",
			"title": "The Basics",
			"hp": 60,
			"difficulty": 0.25,
			"school_bias": "iron_fist",
			"deck": ["if_jab", "if_jab", "if_cross", "if_guard", "if_guard", "if_feint"],
			"rewards": ["if_uppercut"],
			"xp": 30,
			"description": "A simple sparring partner. Learn the fundamentals.",
			"color": Color(0.5, 0.5, 0.5),
		},
		{
			"name": "Wind Dancer",
			"title": "Speed Kills",
			"hp": 75,
			"difficulty": 0.4,
			"school_bias": "swift_wind",
			"deck": ["sw_slash", "sw_slash", "sw_gale", "sw_gale", "sw_parry", "sw_feint", "sw_tornado"],
			"rewards": ["sw_tornado", "if_counter"],
			"xp": 45,
			"description": "A swift wind adept. Fast strikes will overwhelm the unprepared.",
			"color": Color(0.2, 0.8, 0.4),
		},
		{
			"name": "Stone Guardian",
			"title": "Unbreakable",
			"hp": 90,
			"difficulty": 0.5,
			"school_bias": "stone_wall",
			"deck": ["stw_grip", "stw_grip", "stw_throw", "stw_fortress", "stw_fortress", "stw_feint", "stw_slam"],
			"rewards": ["stw_slam", "sw_dance"],
			"xp": 55,
			"description": "A stone wall master. Heavy grabs and impenetrable defense.",
			"color": Color(0.4, 0.5, 0.9),
		},
		{
			"name": "Crimson Fist",
			"title": "Power Overwhelming",
			"hp": 85,
			"difficulty": 0.6,
			"school_bias": "iron_fist",
			"deck": ["if_jab", "if_cross", "if_cross", "if_uppercut", "if_haymaker", "if_guard", "if_feint", "if_flurry"],
			"rewards": ["if_haymaker", "stw_crush"],
			"xp": 65,
			"description": "An iron fist elite. Devastating combos and raw power.",
			"color": Color(0.9, 0.2, 0.1),
		},
		{
			"name": "Shadow Mixer",
			"title": "Unpredictable",
			"hp": 95,
			"difficulty": 0.7,
			"school_bias": "",
			"deck": ["if_jab", "if_counter", "sw_slash", "sw_gale", "stw_grip", "stw_throw", "sw_parry", "if_feint"],
			"rewards": ["sw_lightning", "if_flurry"],
			"xp": 80,
			"description": "A multi-school fighter. Mixes all styles unpredictably.",
			"color": Color(0.7, 0.3, 0.8),
		},
		{
			"name": "Grand Master",
			"title": "The Final Test",
			"hp": 110,
			"difficulty": 0.85,
			"school_bias": "",
			"deck": ["if_cross", "if_haymaker", "sw_lightning", "sw_tornado", "stw_titan", "stw_slam", "sw_parry", "if_feint", "stw_fortress", "sw_dance"],
			"rewards": ["stw_titan", "sw_phantom", "stw_iron_fort"],
			"xp": 120,
			"description": "The ultimate challenge. Master of all schools.",
			"color": Color(1.0, 0.85, 0.2),
		},
	]

static func get_encounter(index: int) -> Dictionary:
	var encounters := get_encounters()
	if index >= 0 and index < encounters.size():
		return encounters[index]
	return {}

static func get_total_encounters() -> int:
	return get_encounters().size()
