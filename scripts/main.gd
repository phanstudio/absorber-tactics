extends Control
## Main game controller with campaign, deck builder, combat, and victory screens.
## Includes particle effects, screen shake, and card-based hand display.

enum Screen { TITLE, CAMPAIGN, DECK_BUILDER, COMBAT, VICTORY, DEFEAT }
enum CombatPhase { SELECTION, RESOLUTION, RESULT }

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

# --- Screen Containers ---
var bg: ColorRect
var title_container: Control
var campaign_container: Control
var deck_builder_container: Control
var combat_container: Control
var victory_container: Control
var defeat_container: Control

# --- Combat UI ---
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

# --- Particle containers ---
var p1_particle_pos: Vector2
var p2_particle_pos: Vector2
var particles_layer: Control
var shake_offset: Vector2 = Vector2.ZERO
var shake_intensity: float = 0.0
var shake_decay: float = 8.0
var combat_root: Control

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

func _ready() -> void:
	profile = PlayerProfile.new()
	_build_all_screens()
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
# SCREEN MANAGEMENT
# ==========================================================

func _show_screen(scr: Screen) -> void:
	current_screen = scr
	title_container.visible = scr == Screen.TITLE
	campaign_container.visible = scr == Screen.CAMPAIGN
	deck_builder_container.visible = scr == Screen.DECK_BUILDER
	combat_container.visible = scr == Screen.COMBAT
	victory_container.visible = scr == Screen.VICTORY
	defeat_container.visible = scr == Screen.DEFEAT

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
# TITLE SCREEN
# ==========================================================

func _build_title_screen() -> void:
	title_container = Control.new()
	title_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_container)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.custom_minimum_size = Vector2(500, 350)
	center.position = Vector2(-250, -175)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.set("theme_override_constants/separation", 16)
	title_container.add_child(center)

	var title := Label.new()
	title.text = "ABSORBER TACTICS"
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	var sub := Label.new()
	sub.text = "Deck-Building Turn-Based Combat"
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(sub)

	var rules := Label.new()
	rules.text = "Strike > Grab > Guard > Strike\nBuild your deck. Read your opponent. Win."
	rules.add_theme_font_size_override("font_size", 14)
	rules.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(rules)

	_add_spacer(center, 20)

	var start_btn := _make_button("START CAMPAIGN", ACCENT, 220, 50)
	start_btn.pressed.connect(func(): _show_screen(Screen.CAMPAIGN))
	center.add_child(start_btn)

# ==========================================================
# CAMPAIGN SCREEN
# ==========================================================

var campaign_list_container: VBoxContainer
var campaign_stats_label: Label

func _build_campaign_screen() -> void:
	campaign_container = Control.new()
	campaign_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(campaign_container)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	campaign_container.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.set("theme_override_constants/separation", 12)
	margin.add_child(vbox)

	var header := Label.new()
	header.text = "CAMPAIGN — Victory Road"
	header.add_theme_font_size_override("font_size", 28)
	header.add_theme_color_override("font_color", ACCENT)
	vbox.add_child(header)

	campaign_stats_label = Label.new()
	campaign_stats_label.add_theme_font_size_override("font_size", 14)
	campaign_stats_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	vbox.add_child(campaign_stats_label)

	_add_spacer(vbox, 8)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	campaign_list_container = VBoxContainer.new()
	campaign_list_container.set("theme_override_constants/separation", 8)
	campaign_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(campaign_list_container)

	_add_spacer(vbox, 8)

	var btn_row := HBoxContainer.new()
	btn_row.set("theme_override_constants/separation", 12)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	var deck_btn := _make_button("BUILD DECK", BLUE, 180, 44)
	deck_btn.pressed.connect(func(): _show_screen(Screen.DECK_BUILDER))
	btn_row.add_child(deck_btn)

	var fight_btn := _make_button("FIGHT!", RED, 180, 44)
	fight_btn.pressed.connect(_start_combat)
	btn_row.add_child(fight_btn)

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

var collection_container: GridContainer
var deck_display_container: HBoxContainer
var deck_count_label: Label

func _build_deck_builder_screen() -> void:
	deck_builder_container = Control.new()
	deck_builder_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(deck_builder_container)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	deck_builder_container.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.set("theme_override_constants/separation", 10)
	margin.add_child(vbox)

	var header := Label.new()
	header.text = "DECK BUILDER"
	header.add_theme_font_size_override("font_size", 24)
	header.add_theme_color_override("font_color", ACCENT)
	vbox.add_child(header)

	# Current deck display
	deck_count_label = Label.new()
	deck_count_label.add_theme_font_size_override("font_size", 14)
	deck_count_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	vbox.add_child(deck_count_label)

	deck_display_container = HBoxContainer.new()
	deck_display_container.set("theme_override_constants/separation", 6)
	deck_display_container.custom_minimum_size.y = 80
	vbox.add_child(deck_display_container)

	_add_spacer(vbox, 4)

	var coll_label := Label.new()
	coll_label.text = "YOUR COLLECTION (click to add/remove)"
	coll_label.add_theme_font_size_override("font_size", 16)
	coll_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	vbox.add_child(coll_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	collection_container = GridContainer.new()
	collection_container.columns = 6
	collection_container.set("theme_override_constants/h_separation", 8)
	collection_container.set("theme_override_constants/v_separation", 8)
	collection_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(collection_container)

	_add_spacer(vbox, 4)

	var btn_row := HBoxContainer.new()
	btn_row.set("theme_override_constants/separation", 12)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_row)

	var back_btn := _make_button("BACK", Color(0.4, 0.4, 0.5), 140, 40)
	back_btn.pressed.connect(func(): _show_screen(Screen.CAMPAIGN))
	btn_row.add_child(back_btn)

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
		btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		btn.position = Vector2(-18, 0)
		btn.custom_minimum_size = Vector2(18, 18)
		btn.add_theme_font_size_override("font_size", 10)
		var move_id := m.id
		btn.pressed.connect(func():
			profile.remove_from_deck(move_id)
			_refresh_deck_builder_ui()
		)
		panel.add_child(btn)

	return panel

func _make_collection_card(m: MoveData, in_deck: bool) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(160, 80)

	var type_label := ""
	match m.move_type:
		"strike": type_label = "ATK"
		"grab": type_label = "GRB"
		"guard": type_label = "DEF"
		"feint": type_label = "FNT"

	var rarity_str := m.get_rarity_label()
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
	s.content_margin_top = 6
	s.content_margin_bottom = 6

	if in_deck:
		s.bg_color = m.get_school_color().darkened(0.4)
		s.border_width_top = 2
		s.border_width_bottom = 2
		s.border_width_left = 2
		s.border_width_right = 2
		s.border_color = GREEN
		btn.add_theme_color_override("font_color", GREEN.lightened(0.2))
	else:
		s.bg_color = Color(0.12, 0.12, 0.18)
		btn.add_theme_color_override("font_color", m.get_school_color().lightened(0.3))

	btn.add_theme_stylebox_override("normal", s)
	var hover := s.duplicate()
	hover.bg_color = s.bg_color.lightened(0.15)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_font_size_override("font_size", 11)

	var move_id := m.id
	btn.pressed.connect(func():
		if profile.is_move_in_deck(move_id):
			profile.remove_from_deck(move_id)
		else:
			profile.add_to_deck(move_id)
		_refresh_deck_builder_ui()
	)

	return btn

# ==========================================================
# COMBAT SCREEN
# ==========================================================

func _build_combat_screen() -> void:
	combat_container = Control.new()
	combat_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(combat_container)

	combat_root = Control.new()
	combat_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	combat_container.add_child(combat_root)

	var main_vbox := VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.set("theme_override_constants/separation", 4)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.add_child(main_vbox)
	combat_root.add_child(margin)

	# Top bar: health
	var top := _build_health_bars()
	main_vbox.add_child(top)

	# Arena: fighter sprites
	var arena := _build_arena()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(arena)

	# Info bar
	var info := HBoxContainer.new()
	info.set("theme_override_constants/separation", 20)
	turn_label = Label.new()
	turn_label.add_theme_font_size_override("font_size", 16)
	turn_label.add_theme_color_override("font_color", ACCENT)
	info.add_child(turn_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(spacer)
	deck_info_label = Label.new()
	deck_info_label.add_theme_font_size_override("font_size", 12)
	deck_info_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.6))
	info.add_child(deck_info_label)
	var spacer2 := Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(spacer2)
	phase_label = Label.new()
	phase_label.add_theme_font_size_override("font_size", 16)
	phase_label.add_theme_color_override("font_color", Color.WHITE)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.add_child(phase_label)
	main_vbox.add_child(info)

	# Bottom: hand + log
	var bottom := _build_bottom()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.custom_minimum_size.y = 220
	main_vbox.add_child(bottom)

	# Particles layer (on top)
	particles_layer = Control.new()
	particles_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	particles_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	combat_root.add_child(particles_layer)

func _build_health_bars() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.set("theme_override_constants/separation", 16)

	var p1_box := VBoxContainer.new()
	p1_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_name_label = Label.new()
	p1_name_label.add_theme_font_size_override("font_size", 15)
	p1_name_label.add_theme_color_override("font_color", Color.WHITE)
	p1_box.add_child(p1_name_label)
	p1_health_bar = ProgressBar.new()
	p1_health_bar.max_value = 100
	p1_health_bar.value = 100
	p1_health_bar.custom_minimum_size.y = 22
	p1_health_bar.show_percentage = false
	p1_box.add_child(p1_health_bar)
	p1_health_label = Label.new()
	p1_health_label.add_theme_font_size_override("font_size", 12)
	p1_health_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	p1_box.add_child(p1_health_label)
	hbox.add_child(p1_box)

	var vs := Label.new()
	vs.text = "VS"
	vs.add_theme_font_size_override("font_size", 20)
	vs.add_theme_color_override("font_color", ACCENT)
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(vs)

	var p2_box := VBoxContainer.new()
	p2_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_name_label = Label.new()
	p2_name_label.add_theme_font_size_override("font_size", 15)
	p2_name_label.add_theme_color_override("font_color", Color.WHITE)
	p2_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_box.add_child(p2_name_label)
	p2_health_bar = ProgressBar.new()
	p2_health_bar.max_value = 100
	p2_health_bar.value = 100
	p2_health_bar.custom_minimum_size.y = 22
	p2_health_bar.show_percentage = false
	p2_health_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	p2_box.add_child(p2_health_bar)
	p2_health_label = Label.new()
	p2_health_label.add_theme_font_size_override("font_size", 12)
	p2_health_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	p2_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_box.add_child(p2_health_label)
	hbox.add_child(p2_box)
	return hbox

func _build_arena() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.set("theme_override_constants/separation", 30)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	# P1
	var p1_vbox := VBoxContainer.new()
	p1_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p1_frame_label = Label.new()
	p1_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_frame_label.add_theme_font_size_override("font_size", 12)
	p1_vbox.add_child(p1_frame_label)
	p1_sprite = ColorRect.new()
	p1_sprite.custom_minimum_size = Vector2(90, 130)
	p1_vbox.add_child(p1_sprite)
	p1_combo_label = Label.new()
	p1_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_combo_label.add_theme_font_size_override("font_size", 14)
	p1_combo_label.add_theme_color_override("font_color", ORANGE)
	p1_vbox.add_child(p1_combo_label)
	p1_status_label = Label.new()
	p1_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_status_label.add_theme_font_size_override("font_size", 13)
	p1_status_label.add_theme_color_override("font_color", ORANGE)
	p1_vbox.add_child(p1_status_label)
	hbox.add_child(p1_vbox)

	# Center
	var center := VBoxContainer.new()
	center.custom_minimum_size.x = 220
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	resolution_label = Label.new()
	resolution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resolution_label.add_theme_font_size_override("font_size", 13)
	resolution_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	resolution_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(resolution_label)
	hbox.add_child(center)

	# P2
	var p2_vbox := VBoxContainer.new()
	p2_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	p2_frame_label = Label.new()
	p2_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_frame_label.add_theme_font_size_override("font_size", 12)
	p2_vbox.add_child(p2_frame_label)
	p2_sprite = ColorRect.new()
	p2_sprite.custom_minimum_size = Vector2(90, 130)
	p2_vbox.add_child(p2_sprite)
	p2_combo_label = Label.new()
	p2_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_combo_label.add_theme_font_size_override("font_size", 14)
	p2_combo_label.add_theme_color_override("font_color", ORANGE)
	p2_vbox.add_child(p2_combo_label)
	p2_status_label = Label.new()
	p2_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_status_label.add_theme_font_size_override("font_size", 13)
	p2_status_label.add_theme_color_override("font_color", ORANGE)
	p2_vbox.add_child(p2_status_label)
	hbox.add_child(p2_vbox)

	return hbox

func _build_bottom() -> HSplitContainer:
	var split := HSplitContainer.new()
	split.split_offset = 620

	# Left: hand
	var left := PanelContainer.new()
	var ls := StyleBoxFlat.new()
	ls.bg_color = PANEL_COLOR
	ls.corner_radius_top_left = 8
	ls.corner_radius_bottom_left = 8
	ls.content_margin_left = 10
	ls.content_margin_right = 10
	ls.content_margin_top = 8
	ls.content_margin_bottom = 8
	left.add_theme_stylebox_override("panel", ls)

	var left_vbox := VBoxContainer.new()
	left_vbox.set("theme_override_constants/separation", 6)

	var hand_label := Label.new()
	hand_label.text = "YOUR HAND"
	hand_label.add_theme_font_size_override("font_size", 14)
	hand_label.add_theme_color_override("font_color", ACCENT)
	left_vbox.add_child(hand_label)

	hand_container = HBoxContainer.new()
	hand_container.set("theme_override_constants/separation", 8)
	hand_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(hand_container)

	move_tooltip = Label.new()
	move_tooltip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	move_tooltip.add_theme_font_size_override("font_size", 11)
	move_tooltip.add_theme_color_override("font_color", Color(0.6, 0.6, 0.7))
	move_tooltip.custom_minimum_size.y = 32
	left_vbox.add_child(move_tooltip)

	left.add_child(left_vbox)
	split.add_child(left)

	# Right: combat log
	var right := PanelContainer.new()
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.05, 0.05, 0.08)
	rs.corner_radius_top_right = 8
	rs.corner_radius_bottom_right = 8
	rs.content_margin_left = 10
	rs.content_margin_right = 10
	rs.content_margin_top = 8
	rs.content_margin_bottom = 8
	right.add_theme_stylebox_override("panel", rs)

	var right_vbox := VBoxContainer.new()
	right_vbox.set("theme_override_constants/separation", 4)

	var log_label := Label.new()
	log_label.text = "COMBAT LOG"
	log_label.add_theme_font_size_override("font_size", 14)
	log_label.add_theme_color_override("font_color", ACCENT)
	right_vbox.add_child(log_label)

	combat_log = RichTextLabel.new()
	combat_log.bbcode_enabled = true
	combat_log.scroll_following = true
	combat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	combat_log.add_theme_font_size_override("normal_font_size", 12)
	right_vbox.add_child(combat_log)

	right.add_child(right_vbox)
	split.add_child(right)
	return split

# ==========================================================
# COMBAT LOGIC
# ==========================================================

func _start_combat() -> void:
	if profile.current_deck_ids.size() < 4:
		return

	current_encounter = CampaignData.get_encounter(profile.campaign_index)
	if current_encounter.is_empty():
		return

	# Setup player fighter
	player_fighter = FighterState.new("Player", profile.player_hp, true)
	player_fighter.power = profile.stat_power
	player_fighter.speed = profile.stat_speed
	player_fighter.toughness = profile.stat_toughness
	player_fighter.setup_deck(profile.current_deck_ids)

	# Setup enemy fighter
	var enc_hp: int = current_encounter.hp
	var enc_name: String = current_encounter.name
	enemy_fighter = FighterState.new(enc_name, enc_hp, false)
	var enc_deck: Array = current_encounter.deck
	enemy_fighter.setup_deck(enc_deck)

	# Setup AI
	ai = AIController.new()
	var enc_diff: float = current_encounter.difficulty
	ai.difficulty = enc_diff

	turn_number = 1
	combat_log.clear()
	_log_system("[color=cyan]Fight %d: %s — %s[/color]" % [
		profile.campaign_index + 1, enc_name, current_encounter.title])
	_log_system("Strike > Grab > Guard > Strike | Speed breaks ties")
	_log_system("")

	_show_screen(Screen.COMBAT)
	_begin_selection()

func _begin_selection() -> void:
	combat_phase = CombatPhase.SELECTION
	phase_label.text = "SELECT YOUR MOVE"
	turn_label.text = "Turn %d" % turn_number
	resolution_label.text = ""
	_update_combat_display()
	_populate_hand()

func _on_card_played(move: MoveData) -> void:
	if combat_phase != CombatPhase.SELECTION:
		return
	player_selected_move = move
	# Remove from hand (unless universal guard)
	if move.id != "universal_guard":
		player_fighter.play_card(move)
	_begin_resolution()

func _begin_resolution() -> void:
	combat_phase = CombatPhase.RESOLUTION
	resolution_timer = RESOLUTION_DURATION

	var ai_move := ai.pick_move(enemy_fighter, player_fighter)
	if ai_move.id != "universal_guard":
		enemy_fighter.play_card(ai_move)

	phase_label.text = "RESOLVING..."
	resolution_label.text = "You: %s\n%s: ???" % [
		player_selected_move.move_name, enemy_fighter.fighter_name]

	var result := CombatResolver.resolve(player_selected_move, ai_move, player_fighter, enemy_fighter)
	set_meta("pending_result", result)
	set_meta("pending_ai_move", ai_move)

	# Hide hand during resolution
	for c in hand_container.get_children():
		c.visible = false

func _finish_resolution() -> void:
	var result: Dictionary = get_meta("pending_result")
	var ai_move: MoveData = get_meta("pending_ai_move")

	resolution_label.text = "You: %s\n%s: %s" % [
		player_selected_move.move_name,
		enemy_fighter.fighter_name, ai_move.move_name]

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

	if result.p1_combo_continues:
		player_fighter.combo_count += 1
	else:
		player_fighter.combo_count = 0
	if result.p2_combo_continues:
		enemy_fighter.combo_count += 1
	else:
		enemy_fighter.combo_count = 0

	player_fighter.last_move = player_selected_move
	enemy_fighter.last_move = ai_move

	# Visual effects based on hit type
	var hit_type: String = result.hit_type
	_spawn_combat_effects(hit_type, result)

	_log_turn(result)
	_update_combat_display()

	if not player_fighter.is_alive() or not enemy_fighter.is_alive():
		_combat_over()
		return

	combat_phase = CombatPhase.RESULT
	phase_label.text = "RESULT"
	result_timer = RESULT_DURATION

func _next_turn() -> void:
	turn_number += 1
	_begin_selection()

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

# ==========================================================
# VICTORY / DEFEAT SCREENS
# ==========================================================

var victory_text: Label
var victory_rewards_container: VBoxContainer
var defeat_text: Label

func _build_victory_screen() -> void:
	victory_container = Control.new()
	victory_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(victory_container)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.custom_minimum_size = Vector2(500, 400)
	center.position = Vector2(-250, -200)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.set("theme_override_constants/separation", 14)
	victory_container.add_child(center)

	var title := Label.new()
	title.text = "VICTORY!"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", GREEN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	victory_text = Label.new()
	victory_text.add_theme_font_size_override("font_size", 14)
	victory_text.add_theme_color_override("font_color", Color(0.8, 0.8, 0.9))
	victory_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	victory_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(victory_text)

	var rewards_header := Label.new()
	rewards_header.text = "REWARDS:"
	rewards_header.add_theme_font_size_override("font_size", 18)
	rewards_header.add_theme_color_override("font_color", YELLOW)
	rewards_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(rewards_header)

	victory_rewards_container = VBoxContainer.new()
	victory_rewards_container.set("theme_override_constants/separation", 6)
	victory_rewards_container.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(victory_rewards_container)

	_add_spacer(center, 10)

	var next_btn := _make_button("CONTINUE", ACCENT, 200, 48)
	next_btn.pressed.connect(func():
		profile.heal(30)
		_show_screen(Screen.CAMPAIGN)
	)
	center.add_child(next_btn)

func _refresh_victory_ui() -> void:
	if current_encounter.is_empty():
		return

	var enc_xp: int = current_encounter.xp
	var leveled := profile.add_xp(enc_xp)

	var text := "Defeated %s in %d turns!\n+%d XP" % [
		current_encounter.name, turn_number, enc_xp]
	if leveled:
		text += "\nLEVEL UP! Now level %d (+1 stat point)" % profile.level
	victory_text.text = text

	# Grant rewards
	for c in victory_rewards_container.get_children():
		c.queue_free()

	var rewards: Array = current_encounter.get("rewards", [])
	for rid in rewards:
		var move_id: String = rid
		var unlocked := profile.unlock_move(move_id)
		var m := SchoolDatabase.get_move_by_id(move_id)
		if m:
			var lbl := Label.new()
			if unlocked:
				lbl.text = "NEW MOVE: %s (%s) — %s" % [m.move_name, SchoolDatabase.get_school_name(m.school), m.description]
				lbl.add_theme_color_override("font_color", YELLOW)
			else:
				lbl.text = "%s (already unlocked)" % m.move_name
				lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			victory_rewards_container.add_child(lbl)

	# Advance campaign
	profile.campaign_index = mini(profile.campaign_index + 1, CampaignData.get_total_encounters())

func _build_defeat_screen() -> void:
	defeat_container = Control.new()
	defeat_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(defeat_container)

	var center := VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.custom_minimum_size = Vector2(400, 250)
	center.position = Vector2(-200, -125)
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.set("theme_override_constants/separation", 16)
	defeat_container.add_child(center)

	var title := Label.new()
	title.text = "DEFEAT"
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", RED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	defeat_text = Label.new()
	defeat_text.add_theme_font_size_override("font_size", 14)
	defeat_text.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	defeat_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	defeat_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(defeat_text)

	_add_spacer(center, 8)

	var retry_btn := _make_button("RETRY", RED, 180, 44)
	retry_btn.pressed.connect(func():
		profile.player_hp = profile.max_hp
		_show_screen(Screen.CAMPAIGN)
	)
	center.add_child(retry_btn)

func _refresh_defeat_ui() -> void:
	if current_encounter.is_empty():
		return
	defeat_text.text = "%s defeated you.\nHP restored. Try adjusting your deck!" % current_encounter.name

# ==========================================================
# COMBAT DISPLAY & HAND
# ==========================================================

func _update_combat_display() -> void:
	if not player_fighter or not enemy_fighter:
		return

	p1_health_bar.max_value = player_fighter.max_hp
	p1_health_bar.value = player_fighter.hp
	p2_health_bar.max_value = enemy_fighter.max_hp
	p2_health_bar.value = enemy_fighter.hp
	p1_health_label.text = "%d / %d" % [player_fighter.hp, player_fighter.max_hp]
	p2_health_label.text = "%d / %d" % [enemy_fighter.hp, enemy_fighter.max_hp]

	_style_health_bar(p1_health_bar, player_fighter.get_hp_percent())
	_style_health_bar(p2_health_bar, enemy_fighter.get_hp_percent())

	p1_name_label.text = player_fighter.fighter_name
	p2_name_label.text = enemy_fighter.fighter_name

	var enc_color: Color = current_encounter.get("color", Color.WHITE)
	p1_sprite.color = ACCENT
	p2_sprite.color = enc_color

	p1_frame_label.text = _frame_adv_text(player_fighter.frame_advantage)
	p1_frame_label.add_theme_color_override("font_color",
		GREEN if player_fighter.frame_advantage > 0 else
		RED if player_fighter.frame_advantage < 0 else Color(0.5, 0.5, 0.5))
	p2_frame_label.text = _frame_adv_text(enemy_fighter.frame_advantage)
	p2_frame_label.add_theme_color_override("font_color",
		GREEN if enemy_fighter.frame_advantage > 0 else
		RED if enemy_fighter.frame_advantage < 0 else Color(0.5, 0.5, 0.5))

	p1_combo_label.text = "COMBO x%d" % player_fighter.combo_count if player_fighter.combo_count > 1 else ""
	p2_combo_label.text = "COMBO x%d" % enemy_fighter.combo_count if enemy_fighter.combo_count > 1 else ""
	p1_status_label.text = "STUNNED!" if player_fighter.is_stunned else ""
	p2_status_label.text = "STUNNED!" if enemy_fighter.is_stunned else ""

	# Deck info
	deck_info_label.text = "Deck: %d | Discard: %d" % [
		player_fighter.deck.size(), player_fighter.discard.size()]

func _populate_hand() -> void:
	for c in hand_container.get_children():
		c.queue_free()

	var moves := player_fighter.get_hand_moves()
	move_tooltip.text = "Click a card to play it."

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

# ==========================================================
# VISUAL EFFECTS
# ==========================================================

func _spawn_combat_effects(hit_type: String, result: Dictionary) -> void:
	match hit_type:
		"p1_hit":
			_spawn_hit_particles(true)
			_apply_shake(8.0)
			_flash_sprite(p2_sprite)
		"p2_hit":
			_spawn_hit_particles(false)
			_apply_shake(8.0)
			_flash_sprite(p1_sprite)
		"trade":
			_spawn_hit_particles(true)
			_spawn_hit_particles(false)
			_apply_shake(12.0)
			_flash_sprite(p1_sprite)
			_flash_sprite(p2_sprite)
		"block":
			_spawn_block_particles()
			_apply_shake(3.0)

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
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 16
	particles.lifetime = 0.6
	particles.speed_scale = 1.5
	particles.explosiveness = 0.9
	particles.direction = Vector2(-1 if target_is_p2 else 1, -0.5)
	particles.spread = 45.0
	particles.initial_velocity_min = 80.0
	particles.initial_velocity_max = 200.0
	particles.gravity = Vector2(0, 300)
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 6.0
	particles.color = RED if target_is_p2 else ORANGE

	# Position near the target sprite
	if target_is_p2:
		particles.global_position = p2_sprite.global_position + p2_sprite.size / 2
	else:
		particles.global_position = p1_sprite.global_position + p1_sprite.size / 2

	particles_layer.add_child(particles)

	# Auto-cleanup
	var timer := get_tree().create_timer(1.5)
	timer.timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)

func _spawn_block_particles() -> void:
	var particles := CPUParticles2D.new()
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 8
	particles.lifetime = 0.4
	particles.explosiveness = 0.95
	particles.direction = Vector2(0, -1)
	particles.spread = 90.0
	particles.initial_velocity_min = 50.0
	particles.initial_velocity_max = 120.0
	particles.gravity = Vector2(0, 200)
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.color = BLUE

	particles.global_position = Vector2(size.x / 2, size.y / 2 - 50)
	particles_layer.add_child(particles)

	var timer := get_tree().create_timer(1.0)
	timer.timeout.connect(func():
		if is_instance_valid(particles):
			particles.queue_free()
	)

# ==========================================================
# UTILITY
# ==========================================================

func _build_all_screens() -> void:
	bg = ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_build_title_screen()
	_build_campaign_screen()
	_build_deck_builder_screen()
	_build_combat_screen()
	_build_victory_screen()
	_build_defeat_screen()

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
