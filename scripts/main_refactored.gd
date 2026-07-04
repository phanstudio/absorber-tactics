extends Control
## Main game controller - manages screen transitions and game state
## Scenes are now modular and located in res://screens/

enum Screen { TITLE, CAMPAIGN, DECK_BUILDER, COMBAT, VICTORY, DEFEAT }
enum CombatPhase { SELECTION, RESOLUTION, RESULT }

# --- Scene References ---
@onready var title_screen = $TitleScreen
@onready var campaign_screen = $CampaignScreen
@onready var deck_builder_screen = $DeckBuilderScreen
@onready var combat_screen = $CombatScreen
@onready var victory_screen = $VictoryScreen
@onready var defeat_screen = $DefeatScreen

# --- Persistent State ---
var profile: PlayerProfile
var current_screen: Screen = Screen.TITLE

# --- Combat State ---
var combat_phase: CombatPhase = CombatPhase.SELECTION
var turn_number: int = 0
var player_fighter: FighterState
var enemy_fighter: FighterState
var ai: AIController
var player_selected_move: MoveData = null
var resolution_timer: float = 0.0
var result_timer: float = 0.0
var current_encounter: Dictionary = {}

# --- Combat UI Node References (from combat_screen) ---
var combat_root: Control
var p1_health_bar: ProgressBar
var p2_health_bar: ProgressBar
var p1_health_label: Label
var p2_health_label: Label
var p1_name_label: Label
var p2_name_label: Label
var p1_frame_label: Label
var p2_frame_label: Label
var p1_status_label: Label
var p2_status_label: Label
var p1_sprite: ColorRect
var p2_sprite: ColorRect
var p1_combo_label: Label
var p2_combo_label: Label
var phase_label: Label
var turn_label: Label
var hand_container: HBoxContainer
var combat_log: RichTextLabel
var move_tooltip: Label
var resolution_label: Label
var deck_info_label: Label
var particles_layer: Control

# --- Campaign UI Node References ---
var campaign_list_container: VBoxContainer
var campaign_stats_label: Label

# --- Deck Builder UI Node References ---
var collection_container: GridContainer
var deck_display_container: HBoxContainer
var deck_count_label: Label

# --- Victory/Defeat UI Node References ---
var victory_results_label: Label
var victory_rewards_text: Label
var victory_unlocked_moves_container: VBoxContainer
var victory_continue_button: Button
var defeat_results_label: Label
var defeat_retry_button: Button
var defeat_campaign_button: Button

# --- Screen shake ---
var shake_offset: Vector2 = Vector2.ZERO
var shake_intensity: float = 0.0
var shake_decay: float = 8.0

# --- Audio ---
var hit_sound: AudioStreamPlayer
var block_sound: AudioStreamPlayer
var victory_sound: AudioStreamPlayer
var defeat_sound: AudioStreamPlayer

# --- Colors ---
const BG_COLOR := Color(0.06, 0.06, 0.10)
const PANEL_COLOR := Color(0.10, 0.10, 0.16)
const ACCENT := Color(0.3, 0.7, 1.0)
const RED := Color(1.0, 0.3, 0.2)
const GREEN := Color(0.3, 1.0, 0.4)
const YELLOW := Color(1.0, 0.85, 0.2)
const ORANGE := Color(1.0, 0.5, 0.0)
const BLUE := Color(0.4, 0.6, 1.0)
const PURPLE := Color(0.7, 0.3, 0.8)

const RESOLUTION_DURATION := 1.2
const RESULT_DURATION := 0.8

# --- Particle Scene References ---
var hit_particles_scene = preload("res://effects/hit_particles.tscn")
var block_particles_scene = preload("res://effects/block_particles.tscn")

func _ready() -> void:
	profile = PlayerProfile.new()
	_setup_ui_references()
	_connect_signals()
	_show_screen(Screen.TITLE)

func _process(delta: float) -> void:
	if current_screen == Screen.COMBAT:
		# Screen shake
		if shake_intensity > 0.01:
			shake_intensity *= exp(-shake_decay * delta)
			shake_offset = Vector2(
				randf_range(-shake_intensity, shake_intensity),
				randf_range(-shake_intensity, shake_intensity)
			)
			combat_root.position = shake_offset
		elif shake_offset != Vector2.ZERO:
			shake_offset = Vector2.ZERO
			combat_root.position = Vector2.ZERO

		match combat_phase:
			CombatPhase.RESOLUTION:
				resolution_timer -= delta
				if resolution_timer <= 0:
					_finish_resolution()
			CombatPhase.RESULT:
				result_timer -= delta
				if result_timer <= 0:
					_next_turn()

# ==========================================================
# INITIALIZATION
# ==========================================================

func _setup_ui_references() -> void:
	"""Get references to all UI nodes from the scene tree"""
	# Combat screen nodes
	if combat_screen:
		combat_root = combat_screen.get_node("CombatRoot")
		var vbox = combat_root.get_node("MarginContainer/VBoxContainer")
		
		phase_label = vbox.get_node("TopBar/PhaseLabel")
		turn_label = vbox.get_node("TopBar/TurnLabel")
		deck_info_label = vbox.get_node("TopBar/DeckInfoLabel")
		
		var fighter_area = vbox.get_node("FighterArea")
		var p1_panel = fighter_area.get_node("Player1Panel")
		var p2_panel = fighter_area.get_node("Player2Panel")
		
		p1_name_label = p1_panel.get_node("P1NameLabel")
		p1_sprite = p1_panel.get_node("P1Sprite")
		p1_health_bar = p1_panel.get_node("P1HealthBar")
		p1_health_label = p1_panel.get_node("P1HealthLabel")
		p1_frame_label = p1_panel.get_node("P1FrameLabel")
		p1_combo_label = p1_panel.get_node("P1ComboLabel")
		p1_status_label = p1_panel.get_node("P1StatusLabel")
		
		p2_name_label = p2_panel.get_node("P2NameLabel")
		p2_sprite = p2_panel.get_node("P2Sprite")
		p2_health_bar = p2_panel.get_node("P2HealthBar")
		p2_health_label = p2_panel.get_node("P2HealthLabel")
		p2_frame_label = p2_panel.get_node("P2FrameLabel")
		p2_combo_label = p2_panel.get_node("P2ComboLabel")
		p2_status_label = p2_panel.get_node("P2StatusLabel")
		
		resolution_label = vbox.get_node("ResolutionLabel")
		
		var hand_area = vbox.get_node("HandArea")
		move_tooltip = hand_area.get_node("MoveTooltip")
		hand_container = hand_area.get_node("HandContainer")
		
		var log_area = vbox.get_node("LogArea")
		combat_log = log_area.get_node("CombatLog")
		
		particles_layer = combat_screen.get_node("ParticlesLayer")
		
		# Audio players
		var audio = combat_screen.get_node("AudioPlayers")
		hit_sound = audio.get_node("HitSound")
		block_sound = audio.get_node("BlockSound")
		victory_sound = audio.get_node("VictorySound")
		defeat_sound = audio.get_node("DefeatSound")
	
	# Campaign screen nodes
	if campaign_screen:
		var vbox = campaign_screen.get_node("MarginContainer/VBoxContainer")
		campaign_stats_label = vbox.get_node("StatsLabel")
		campaign_list_container = vbox.get_node("ScrollContainer/EncounterList")
	
	# Deck builder nodes
	if deck_builder_screen:
		var vbox = deck_builder_screen.get_node("MarginContainer/VBoxContainer")
		deck_count_label = vbox.get_node("DeckCountLabel")
		deck_display_container = vbox.get_node("DeckDisplay")
		collection_container = vbox.get_node("ScrollContainer/CollectionGrid")
	
	# Victory screen nodes
	if victory_screen:
		var center = victory_screen.get_node("CenterContainer")
		victory_results_label = center.get_node("ResultsLabel")
		victory_rewards_text = center.get_node("RewardsPanel/MarginContainer/VBoxContainer/RewardsText")
		victory_unlocked_moves_container = center.get_node("UnlockedMovesContainer")
		victory_continue_button = center.get_node("ButtonRow/ContinueButton")
	
	# Defeat screen nodes
	if defeat_screen:
		var center = defeat_screen.get_node("CenterContainer")
		defeat_results_label = center.get_node("ResultsLabel")
		defeat_retry_button = center.get_node("ButtonRow/RetryButton")
		defeat_campaign_button = center.get_node("ButtonRow/CampaignButton")

func _connect_signals() -> void:
	"""Connect all button signals"""
	# Title screen
	if title_screen:
		var start_btn = title_screen.get_node("CenterContainer/StartButton")
		start_btn.pressed.connect(func(): _show_screen(Screen.CAMPAIGN))
	
	# Campaign screen
	if campaign_screen:
		var vbox = campaign_screen.get_node("MarginContainer/VBoxContainer")
		var btn_row = vbox.get_node("ButtonRow")
		btn_row.get_node("BuildDeckButton").pressed.connect(func(): _show_screen(Screen.DECK_BUILDER))
		btn_row.get_node("FightButton").pressed.connect(_start_combat)
	
	# Deck builder screen
	if deck_builder_screen:
		var back_btn = deck_builder_screen.get_node("MarginContainer/VBoxContainer/ButtonRow/BackButton")
		back_btn.pressed.connect(func(): _show_screen(Screen.CAMPAIGN))
	
	# Victory screen
	if victory_continue_button:
		victory_continue_button.pressed.connect(_on_victory_continue)
	
	# Defeat screen
	if defeat_retry_button:
		defeat_retry_button.pressed.connect(_on_defeat_retry)
	if defeat_campaign_button:
		defeat_campaign_button.pressed.connect(func(): _show_screen(Screen.CAMPAIGN))

# ==========================================================
# SCREEN MANAGEMENT
# ==========================================================

func _show_screen(scr: Screen) -> void:
	current_screen = scr
	title_screen.visible = scr == Screen.TITLE
	campaign_screen.visible = scr == Screen.CAMPAIGN
	deck_builder_screen.visible = scr == Screen.DECK_BUILDER
	combat_screen.visible = scr == Screen.COMBAT
	victory_screen.visible = scr == Screen.VICTORY
	defeat_screen.visible = scr == Screen.DEFEAT

	match scr:
		Screen.CAMPAIGN:
			_refresh_campaign_ui()
		Screen.DECK_BUILDER:
			_refresh_deck_builder_ui()
		Screen.VICTORY:
			_refresh_victory_ui()
		Screen.DEFEAT:
			_refresh_defeat_ui()

# ==========================================================
# CAMPAIGN SCREEN
# ==========================================================

func _refresh_campaign_ui() -> void:
	# Stats
	campaign_stats_label.text = "Level %d | HP: %d/%d | Power: %d | Speed: %d | Tough: %d | Wins: %d | Stat Points: %d" % [
		profile.level, profile.player_hp, profile.max_hp,
		profile.stat_power, profile.stat_speed, profile.stat_toughness,
		profile.wins, profile.stat_points
	]

	# Encounter list
	for c in campaign_list_container.get_children():
		c.queue_free()

	var encounters := CampaignData.get_encounters()
	for i in range(encounters.size()):
		var enc: Dictionary = encounters[i]
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.content_margin_left = 16
		style.content_margin_right = 16
		style.content_margin_top = 10
		style.content_margin_bottom = 10
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6

		if i < profile.campaign_index:
			style.bg_color = Color(0.1, 0.2, 0.1)
			style.border_color = GREEN.darkened(0.5)
		elif i == profile.campaign_index:
			style.bg_color = PANEL_COLOR.lightened(0.1)
			style.border_color = ACCENT
			style.border_width_left = 3
		else:
			style.bg_color = Color(0.08, 0.08, 0.12)
			style.border_color = Color(0.2, 0.2, 0.3)

		panel.add_theme_stylebox_override("panel", style)

		var hbox := HBoxContainer.new()
		hbox.set("theme_override_constants/separation", 16)

		var status_lbl := Label.new()
		if i < profile.campaign_index:
			status_lbl.text = "DONE"
			status_lbl.add_theme_color_override("font_color", GREEN)
		elif i == profile.campaign_index:
			status_lbl.text = " >> "
			status_lbl.add_theme_color_override("font_color", ACCENT)
		else:
			status_lbl.text = "LOCKED"
			status_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.4))
		status_lbl.add_theme_font_size_override("font_size", 12)
		status_lbl.custom_minimum_size.x = 60
		hbox.add_child(status_lbl)

		var name_lbl := Label.new()
		name_lbl.text = "%d. %s — %s" % [i + 1, enc.name, enc.title]
		name_lbl.add_theme_font_size_override("font_size", 16)
		var enc_color: Color = enc.get("color", Color.WHITE)
		name_lbl.add_theme_color_override("font_color", enc_color if i <= profile.campaign_index else Color(0.4, 0.4, 0.4))
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = enc.description if i <= profile.campaign_index else "???"
		desc_lbl.add_theme_font_size_override("font_size", 12)
		desc_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
		desc_lbl.custom_minimum_size.x = 300
		hbox.add_child(desc_lbl)

		panel.add_child(hbox)
		campaign_list_container.add_child(panel)

	# Stat point allocation buttons
	if profile.stat_points > 0:
		_add_spacer(campaign_list_container, 8)
		var stat_header := Label.new()
		stat_header.text = "ALLOCATE STAT POINTS (%d available)" % profile.stat_points
		stat_header.add_theme_font_size_override("font_size", 16)
		stat_header.add_theme_color_override("font_color", YELLOW)
		campaign_list_container.add_child(stat_header)

		var stat_row := HBoxContainer.new()
		stat_row.set("theme_override_constants/separation", 10)
		campaign_list_container.add_child(stat_row)

		for stat_name in ["power", "speed", "toughness"]:
			var val: int
			match stat_name:
				"power": val = profile.stat_power
				"speed": val = profile.stat_speed
				"toughness": val = profile.stat_toughness
				_: val = 0
			var btn := _make_button("+%s (%d/%d)" % [stat_name.to_upper(), val, PlayerProfile.MAX_STAT],
				YELLOW.darkened(0.4), 160, 36)
			if val >= PlayerProfile.MAX_STAT:
				btn.disabled = true
			else:
				var sn: String = stat_name
				btn.pressed.connect(func():
					profile.spend_stat_point(sn)
					_refresh_campaign_ui()
				)
			stat_row.add_child(btn)

# ==========================================================
# DECK BUILDER SCREEN
# ==========================================================

func _refresh_deck_builder_ui() -> void:
	deck_count_label.text = "DECK: %d / %d moves (need at least 1 guard)" % [
		profile.current_deck_ids.size(), PlayerProfile.DECK_SIZE]

	# Deck display
	for c in deck_display_container.get_children():
		c.queue_free()
	for mid in profile.current_deck_ids:
		var m := SchoolDatabase.get_move_by_id(mid)
		if m:
			var card := _make_mini_card(m, true)
			deck_display_container.add_child(card)

	# Empty slots
	for i in range(PlayerProfile.DECK_SIZE - profile.current_deck_ids.size()):
		var empty := Panel.new()
		empty.custom_minimum_size = Vector2(90, 70)
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.15, 0.15, 0.2)
		s.corner_radius_top_left = 4
		s.corner_radius_top_right = 4
		s.corner_radius_bottom_left = 4
		s.corner_radius_bottom_right = 4
		s.border_width_top = 1
		s.border_width_bottom = 1
		s.border_width_left = 1
		s.border_width_right = 1
		s.border_color = Color(0.25, 0.25, 0.3)
		empty.add_theme_stylebox_override("panel", s)
		deck_display_container.add_child(empty)

	# Collection
	for c in collection_container.get_children():
		c.queue_free()

	var all_moves := SchoolDatabase.get_all_moves()
	for m in all_moves:
		if not profile.is_move_unlocked(m.id):
			continue
		var in_deck := profile.is_move_in_deck(m.id)
		var card := _make_collection_card(m, in_deck)
		collection_container.add_child(card)

func _make_mini_card(m: MoveData, removable: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(90, 70)
	var s := StyleBoxFlat.new()
	s.bg_color = m.get_school_color().darkened(0.6)
	s.corner_radius_top_left = 4
	s.corner_radius_top_right = 4
	s.corner_radius_bottom_left = 4
	s.corner_radius_bottom_right = 4
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_width_left = 2
	s.border_width_right = 2
	s.border_color = m.get_school_color()
	s.content_margin_left = 4
	s.content_margin_right = 4
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", s)

	var lbl := Label.new()
	lbl.text = m.get_card_text()
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", m.get_school_color().lightened(0.4))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(lbl)

	if removable:
		var btn := Button.new()
		btn.text = "X"
		btn.custom_minimum_size = Vector2(20, 20)
		btn.position = Vector2(65, 2)
		var bound_id := m.id
		btn.pressed.connect(func():
			profile.remove_from_deck(bound_id)
			_refresh_deck_builder_ui()
		)
		panel.add_child(btn)

	return panel

func _make_collection_card(m: MoveData, in_deck: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(140, 100)
	
	var rarity_str := ""
	match m.rarity:
		"uncommon": rarity_str = " ★"
		"rare": rarity_str = " ★★"
		"legendary": rarity_str = " ★★★"
	
	var type_label := ""
	match m.move_type:
		"strike": type_label = "ATK"
		"grab": type_label = "GRB"
		"guard": type_label = "DEF"
		"feint": type_label = "FNT"
	
	if m.move_type in ["strike", "grab"]:
		btn.text = "%s%s\n%s %ddmg %df\n%s" % [m.move_name, rarity_str, type_label, m.damage, m.startup_frames, SchoolDatabase.get_school_name(m.school)]
	elif m.move_type == "guard":
		btn.text = "%s%s\n%s %df\n%s" % [m.move_name, rarity_str, type_label, m.startup_frames, SchoolDatabase.get_school_name(m.school)]
	else:
		btn.text = "%s%s\n%s\n%s" % [m.move_name, rarity_str, type_label, SchoolDatabase.get_school_name(m.school)]
	
	var s := StyleBoxFlat.new()
	s.corner_radius_top_left = 6
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_left = 6
	s.corner_radius_bottom_right = 6
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_width_left = 2
	s.border_width_right = 2
	
	if in_deck:
		s.bg_color = m.get_school_color().darkened(0.3)
		s.border_color = m.get_school_color()
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		s.bg_color = Color(0.12, 0.12, 0.16)
		s.border_color = m.get_school_color().darkened(0.4)
		btn.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	
	btn.add_theme_stylebox_override("normal", s)
	var hover := s.duplicate()
	hover.bg_color = s.bg_color.lightened(0.2)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_font_size_override("font_size", 11)
	
	var bound_id := m.id
	btn.pressed.connect(func():
		if in_deck:
			profile.remove_from_deck(bound_id)
		else:
			if profile.add_to_deck(bound_id):
				pass
		_refresh_deck_builder_ui()
	)
	
	return btn

# ==========================================================
# COMBAT
# ==========================================================

func _start_combat() -> void:
	if profile.current_deck_ids.is_empty():
		push_warning("Deck is empty!")
		return
	
	var has_guard := false
	for mid in profile.current_deck_ids:
		var m := SchoolDatabase.get_move_by_id(mid)
		if m and m.move_type == "guard":
			has_guard = true
			break
	
	if not has_guard:
		push_warning("Need at least one guard move!")
		return
	
	current_encounter = CampaignData.get_encounter(profile.campaign_index)
	var enc_name: String = current_encounter.get("name", "Unknown")
	var enc_hp: int = current_encounter.get("hp", 100)
	var enc_color: Color = current_encounter.get("color", RED)
	
	player_fighter = FighterState.new("Player", profile.player_hp, true)
	player_fighter.power = profile.stat_power
	player_fighter.speed = profile.stat_speed
	player_fighter.toughness = profile.stat_toughness
	player_fighter.setup_deck(profile.current_deck_ids)
	
	enemy_fighter = FighterState.new(enc_name, enc_hp, false)
	var enemy_deck: Array = current_encounter.get("deck", [])
	enemy_fighter.setup_deck(enemy_deck)
	
	ai = AIController.new()
	
	turn_number = 1
	combat_phase = CombatPhase.SELECTION
	player_selected_move = null
	
	_show_screen(Screen.COMBAT)
	_refresh_combat_ui()
	_display_hand()
	
	p2_sprite.color = enc_color
	combat_log.clear()
	combat_log.append_text("[color=yellow]Combat started![/color]")

func _refresh_combat_ui() -> void:
	p1_name_label.text = player_fighter.fighter_name
	p2_name_label.text = enemy_fighter.fighter_name
	
	var hp = player_fighter.hp
	var enemy_hp = enemy_fighter.hp
	
	p1_health_label.text = "%d / %d HP" % [hp, player_fighter.max_hp]
	p2_health_label.text = "%d / %d HP" % [enemy_hp, enemy_fighter.max_hp]
	
	p1_health_bar.max_value = player_fighter.max_hp
	p1_health_bar.value = hp
	p2_health_bar.max_value = enemy_fighter.max_hp
	p2_health_bar.value = enemy_hp
	
	_style_health_bar(p1_health_bar, float(hp) / player_fighter.max_hp)
	_style_health_bar(p2_health_bar, float(enemy_hp) / enemy_fighter.max_hp)
	
	p1_frame_label.text = "Frame Adv: %s" % _frame_adv_text(player_fighter.frame_advantage)
	p2_frame_label.text = "Frame Adv: %s" % _frame_adv_text(enemy_fighter.frame_advantage)
	
	if player_fighter.combo_count > 1:
		p1_combo_label.text = "%d HIT COMBO!" % player_fighter.combo_count
	else:
		p1_combo_label.text = ""
	
	if enemy_fighter.combo_count > 1:
		p2_combo_label.text = "%d HIT COMBO!" % enemy_fighter.combo_count
	else:
		p2_combo_label.text = ""
	
	if player_fighter.is_stunned:
		p1_status_label.text = "STUNNED!"
	else:
		p1_status_label.text = ""
	
	if enemy_fighter.is_stunned:
		p2_status_label.text = "STUNNED!"
	else:
		p2_status_label.text = ""
	
	turn_label.text = "Turn %d" % turn_number
	deck_info_label.text = "Deck: %d | Hand: %d" % [player_fighter.deck.size(), player_fighter.hand.size()]
	
	match combat_phase:
		CombatPhase.SELECTION:
			phase_label.text = "SELECTION PHASE"
		CombatPhase.RESOLUTION:
			phase_label.text = "RESOLUTION PHASE"
		CombatPhase.RESULT:
			phase_label.text = "RESULT"

func _display_hand() -> void:
	for c in hand_container.get_children():
		c.queue_free()
	
	var moves := player_fighter.hand
	if moves.is_empty():
		move_tooltip.text = "No cards in hand!"
		return
	
	move_tooltip.text = "Click a card to play it3."
	
	for m in moves:
		var card := _make_hand_card(m)
		hand_container.add_child(card)

func _make_hand_card(m: MoveData) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(110, 120)
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	
	var type_icon := ""
	match m.move_type:
		"strike": type_icon = "ATK"
		"grab": type_icon = "GRB"
		"guard": type_icon = "DEF"
		"feint": type_icon = "FNT"
	
	if m.move_type in ["strike", "grab"]:
		btn.text = "%s\n\n%s\n%d dmg\n%df %s" % [
			m.move_name, type_icon, m.damage, m.startup_frames, m.get_speed_label()]
	elif m.move_type == "guard":
		btn.text = "%s\n\n%s\n%df %s" % [
			m.move_name, type_icon, m.startup_frames, m.get_speed_label()]
	else:
		btn.text = "%s\n\n%s\nBait" % [m.move_name, type_icon]
	
	var s := StyleBoxFlat.new()
	s.corner_radius_top_left = 8
	s.corner_radius_top_right = 8
	s.corner_radius_bottom_left = 8
	s.corner_radius_bottom_right = 8
	s.content_margin_left = 6
	s.content_margin_right = 6
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_width_left = 2
	s.border_width_right = 2
	
	match m.move_type:
		"strike":
			s.bg_color = Color(0.5, 0.12, 0.08)
			s.border_color = RED.darkened(0.2)
			btn.add_theme_color_override("font_color", Color(1, 0.8, 0.7))
		"grab":
			s.bg_color = Color(0.1, 0.15, 0.45)
			s.border_color = BLUE.darkened(0.2)
			btn.add_theme_color_override("font_color", Color(0.7, 0.8, 1.0))
		"guard":
			s.bg_color = Color(0.08, 0.3, 0.3)
			s.border_color = Color(0.2, 0.6, 0.6)
			btn.add_theme_color_override("font_color", Color(0.7, 1.0, 1.0))
		"feint":
			s.bg_color = Color(0.4, 0.35, 0.08)
			s.border_color = YELLOW.darkened(0.3)
			btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
	
	btn.add_theme_stylebox_override("normal", s)
	var hover := s.duplicate()
	hover.bg_color = s.bg_color.lightened(0.2)
	hover.border_color = s.border_color.lightened(0.3)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := s.duplicate()
	pressed.bg_color = s.bg_color.lightened(0.4)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_font_size_override("font_size", 12)
	
	var bound_move := m
	btn.pressed.connect(_on_card_played.bind(bound_move))
	btn.mouse_entered.connect(_on_card_hovered.bind(bound_move))
	
	return btn

func _on_card_played(move: MoveData) -> void:
	if combat_phase != CombatPhase.SELECTION:
		return
	
	player_selected_move = move
	if move.id != "universal_guard":
		player_fighter.play_card(move)
	_execute_turn()

func _on_card_hovered(m: MoveData) -> void:
	var tip := "[%s] %s — %s" % [m.move_type.to_upper(), m.move_name, SchoolDatabase.get_school_name(m.school)]
	if m.move_type in ["strike", "grab"]:
		tip += "\n%d damage | %df startup | %df active | %df recovery | Hit stun: %d | FA on hit: %+d" % [
			m.damage, m.startup_frames, m.active_frames, m.recovery_frames, m.hit_stun, m.frame_advantage_on_hit()]
	elif m.move_type == "guard":
		tip += "\n%df startup | Blocks strikes. +4 frame advantage." % m.startup_frames
	elif m.move_type == "feint":
		tip += "\nBait opponent. +3 FA if they guard. Take full damage if they attack."
	tip += "\n" + m.description
	move_tooltip.text = tip

func _execute_turn() -> void:
	combat_phase = CombatPhase.RESOLUTION
	
	var ai_move = ai.pick_move(enemy_fighter, player_fighter)#, player_selected_move)
	if ai_move.id != "universal_guard":
		enemy_fighter.play_card(ai_move)
	
	var result := CombatResolver.resolve(player_selected_move, ai_move, player_fighter, enemy_fighter)
	
	# Apply results
	if result.p1_damage_taken > 0:
		player_fighter.take_damage(result.p1_damage_taken)
		enemy_fighter.total_damage_dealt += result.p1_damage_taken
	if result.p2_damage_taken > 0:
		enemy_fighter.take_damage(result.p2_damage_taken)
		player_fighter.total_damage_dealt += result.p2_damage_taken

	player_fighter.apply_frame_advantage(result.p1_frame_advantage)
	enemy_fighter.apply_frame_advantage(result.p2_frame_advantage)
	player_fighter.is_stunned = result.p1_stunned
	enemy_fighter.is_stunned = result.p2_stunned
	
	resolution_label.text = result.description
	_log_turn(result)
	
	var hit_type := ""
	if result.p2_damage_taken > 0 and result.p1_damage_taken == 0:
		hit_type = "p1_hit"
	elif result.p1_damage_taken > 0 and result.p2_damage_taken == 0:
		hit_type = "p2_hit"
	elif result.p1_damage_taken > 0 and result.p2_damage_taken > 0:
		hit_type = "trade"
	elif "block" in result.description.to_lower():
		hit_type = "block"
	
	_spawn_combat_effects(hit_type, result)
	
	_refresh_combat_ui()
	resolution_timer = RESOLUTION_DURATION
	for c in hand_container.get_children():
		c.visible = false

func _finish_resolution() -> void:
	combat_phase = CombatPhase.RESULT
	result_timer = RESULT_DURATION
	
	if not player_fighter.is_alive() or not enemy_fighter.is_alive():
		_combat_over()
		return

func _next_turn() -> void:
	# Check win/loss
	if player_fighter.hp <= 0:
		_log_system("[color=red]You have been defeated![/color]")
		_show_screen(Screen.DEFEAT)
		return
	
	if enemy_fighter.hp <= 0:
		_log_system("[color=green]Victory![/color]")
		_show_screen(Screen.VICTORY)
		return
	
	# Draw cards
	if player_fighter.hand.size() < 5:
		#var to_draw := 5 - player_fighter.hand.size()
		player_fighter.draw_hand()#to_draw)
	
	if enemy_fighter.hand.size() < 3:
		#var to_draw := 3 - enemy_fighter.hand.size()
		enemy_fighter.draw_hand()#to_draw)
	
	turn_number += 1
	combat_phase = CombatPhase.SELECTION
	resolution_label.text = ""
	_refresh_combat_ui()
	_display_hand()

# ==========================================================
# VICTORY / DEFEAT SCREENS
# ==========================================================

func _refresh_victory_ui() -> void:
	victory_results_label.text = "You defeated %s!" % enemy_fighter.fighter_name
	
	# Award stat point
	profile.stat_points += 1
	profile.wins += 1
	profile.campaign_index += 1
	profile.player_hp = player_fighter.hp
	
	# Unlock new moves
	var unlocked = current_encounter.get("unlocks", [])
	for move_id in unlocked:
		profile.unlock_move(move_id)
	
	var rewards := "+ 1 Stat Point\n+ %d HP restored" % profile.player_hp
	if not unlocked.is_empty():
		rewards += "\n+ %d New Move(s) Unlocked" % unlocked.size()
	victory_rewards_text.text = rewards
	
	# Display unlocked moves
	for c in victory_unlocked_moves_container.get_children():
		c.queue_free()
	
	for move_id in unlocked:
		var m := SchoolDatabase.get_move_by_id(move_id)
		if m:
			var card := _make_mini_card(m, false)
			victory_unlocked_moves_container.add_child(card)

func _refresh_defeat_ui() -> void:
	defeat_results_label.text = "You were defeated by %s" % enemy_fighter.fighter_name
	
	# Restore deck
	player_fighter._shuffle_deck()
	profile.player_hp = profile.max_hp

func _on_victory_continue() -> void:
	_show_screen(Screen.CAMPAIGN)

func _on_defeat_retry() -> void:
	_start_combat()

# ==========================================================
# VISUAL EFFECTS
# ==========================================================

func _spawn_combat_effects(hit_type: String, result: Dictionary) -> void:
	match hit_type:
		"p1_hit":
			_spawn_hit_particles(true)
			_apply_shake(8.0)
			_flash_sprite(p2_sprite)
			if hit_sound:
				hit_sound.play()
		"p2_hit":
			_spawn_hit_particles(false)
			_apply_shake(8.0)
			_flash_sprite(p1_sprite)
			if hit_sound:
				hit_sound.play()
		"trade":
			_spawn_hit_particles(true)
			_spawn_hit_particles(false)
			_apply_shake(12.0)
			_flash_sprite(p1_sprite)
			_flash_sprite(p2_sprite)
			if hit_sound:
				hit_sound.play()
		"block":
			_spawn_block_particles()
			_apply_shake(3.0)
			if block_sound:
				block_sound.play()
	
	if result.p1_stunned or result.p2_stunned:
		_apply_shake(15.0)

func _apply_shake(intensity: float) -> void:
	shake_intensity = intensity

func _flash_sprite(sprite: ColorRect) -> void:
	var original_color := sprite.color
	sprite.color = Color.WHITE
	var tw := create_tween()
	tw.tween_property(sprite, "color", original_color, 0.3)

func _spawn_hit_particles(target_is_p2: bool) -> void:
	var particles: CPUParticles2D = hit_particles_scene.instantiate()
	
	# Set direction based on target
	particles.direction = Vector2(-1 if target_is_p2 else 1, -0.5)
	particles.color = RED if target_is_p2 else ORANGE
	
	# Position near the target sprite
	if target_is_p2:
		particles.global_position = p2_sprite.global_position + p2_sprite.size / 2
	else:
		particles.global_position = p1_sprite.global_position + p1_sprite.size / 2
	
	particles_layer.add_child(particles)
	particles.emitting = true
	
	# Auto-cleanup
	var timer := get_tree().create_timer(1.5)
	timer.timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)

func _spawn_block_particles() -> void:
	var particles: CPUParticles2D = block_particles_scene.instantiate()
	particles.global_position = Vector2(size.x / 2, size.y / 2 - 50)
	particles_layer.add_child(particles)
	particles.emitting = true
	
	var timer := get_tree().create_timer(1.0)
	timer.timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)

# ==========================================================
# UTILITY
# ==========================================================

func _style_health_bar(bar: ProgressBar, pct: float) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = GREEN if pct > 0.5 else YELLOW if pct > 0.25 else RED
	bar.add_theme_stylebox_override("fill", fill)
	var bg_s := StyleBoxFlat.new()
	bg_s.bg_color = Color(0.12, 0.12, 0.18)
	bar.add_theme_stylebox_override("background", bg_s)

func _frame_adv_text(adv: int) -> String:
	if adv > 0: return "+%d FA" % adv
	elif adv < 0: return "%d FA" % adv
	return "Neutral"

func _log_turn(result: Dictionary) -> void:
	var color := "white"
	if result.p2_damage_taken > 0 and result.p1_damage_taken == 0:
		color = "green"
	elif result.p1_damage_taken > 0 and result.p2_damage_taken == 0:
		color = "red"
	elif result.p1_damage_taken > 0 and result.p2_damage_taken > 0:
		color = "orange"
	combat_log.append_text("\n[color=%s]T%d:[/color] %s" % [color, turn_number, result.description])

func _log_system(text: String) -> void:
	combat_log.append_text("\n" + text)

func _make_button(text: String, color: Color, w: int, h: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(w, h)
	var s := StyleBoxFlat.new()
	s.bg_color = color.darkened(0.3)
	s.corner_radius_top_left = 6
	s.corner_radius_top_right = 6
	s.corner_radius_bottom_left = 6
	s.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("normal", s)
	var hover := s.duplicate()
	hover.bg_color = color.darkened(0.1)
	btn.add_theme_stylebox_override("hover", hover)
	var pressed := s.duplicate()
	pressed.bg_color = color
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", 16)
	return btn

func _add_spacer(parent: Control, height: int) -> void:
	var s := Control.new()
	s.custom_minimum_size.y = height
	parent.add_child(s)

func _combat_over() -> void:
	if not player_fighter.is_alive() and not enemy_fighter.is_alive():
		_log_system("[color=orange]DOUBLE KO![/color]")
		profile.losses += 1
		_show_screen(Screen.DEFEAT)
	elif not player_fighter.is_alive():
		_log_system("[color=red]DEFEAT![/color]")
		profile.losses += 1
		profile.player_hp = profile.max_hp
		_show_screen(Screen.DEFEAT)
	else:
		_log_system("[color=green]VICTORY![/color]")
		profile.wins += 1
		profile.player_hp = player_fighter.hp
		_show_screen(Screen.VICTORY)
