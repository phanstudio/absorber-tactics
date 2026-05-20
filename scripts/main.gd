extends Control
## Main game controller. Manages game state, UI, and turn flow.
## Builds the entire UI programmatically for MVP simplicity.

enum GamePhase { INTRO, SELECTION, RESOLUTION, RESULT, GAME_OVER }

# --- State ---
var phase: GamePhase = GamePhase.INTRO
var turn_number: int = 0
var player: FighterState
var enemy: FighterState
var ai: AIController
var player_selected_move: MoveData = null
var resolution_timer: float = 0.0
var result_timer: float = 0.0

# --- UI Nodes ---
var bg: ColorRect
var p1_health_bar: ProgressBar
var p2_health_bar: ProgressBar
var p1_health_label: Label
var p2_health_label: Label
var p1_name_label: Label
var p2_name_label: Label
var p1_school_label: Label
var p2_school_label: Label
var p1_frame_label: Label
var p2_frame_label: Label
var p1_status_label: Label
var p2_status_label: Label
var p1_sprite: ColorRect
var p2_sprite: ColorRect
var phase_label: Label
var turn_label: Label
var move_container: VBoxContainer
var move_buttons_row1: HBoxContainer
var move_buttons_row2: HBoxContainer
var combat_log: RichTextLabel
var move_tooltip: Label
var game_over_panel: PanelContainer
var game_over_label: Label
var restart_button: Button
var intro_panel: PanelContainer
var p1_combo_label: Label
var p2_combo_label: Label
var vs_label: Label
var resolution_label: Label

const BG_COLOR := Color(0.08, 0.08, 0.12)
const PANEL_COLOR := Color(0.12, 0.12, 0.18)
const ACCENT_COLOR := Color(0.3, 0.7, 1.0)
const DAMAGE_COLOR := Color(1.0, 0.3, 0.2)
const HEAL_COLOR := Color(0.3, 1.0, 0.4)
const GUARD_COLOR := Color(0.4, 0.6, 1.0)
const FEINT_COLOR := Color(0.9, 0.8, 0.2)
const STUN_COLOR := Color(1.0, 0.5, 0.0)

const RESOLUTION_DURATION := 1.5
const RESULT_DURATION := 1.0

func _ready() -> void:
	_build_ui()
	_init_game()

func _process(delta: float) -> void:
	match phase:
		GamePhase.RESOLUTION:
			resolution_timer -= delta
			if resolution_timer <= 0:
				_finish_resolution()
		GamePhase.RESULT:
			result_timer -= delta
			if result_timer <= 0:
				_next_turn()

# ==========================================================
# GAME INITIALIZATION
# ==========================================================

func _init_game() -> void:
	player = FighterState.new("Player", "iron_fist", true)
	enemy = FighterState.new("Rival", "swift_wind", false)
	ai = AIController.new()
	turn_number = 0
	_show_intro()

func _show_intro() -> void:
	phase = GamePhase.INTRO
	intro_panel.visible = true
	game_over_panel.visible = false
	move_container.visible = false
	_update_fighter_display()
	_clear_combat_log()
	_log_system("=== ABSORBER TACTICS ===")
	_log_system("A turn-based fighting game of reads, stances, and frame data.")
	_log_system("")
	_log_system("[color=white]RULES:[/color]")
	_log_system("  [color=red]Strike[/color] beats [color=blue]Grab[/color]")
	_log_system("  [color=blue]Grab[/color] beats [color=cyan]Guard[/color]")
	_log_system("  [color=cyan]Guard[/color] blocks [color=red]Strike[/color]")
	_log_system("  Speed (frame data) breaks ties")
	_log_system("  [color=yellow]Feints[/color] bait opponents for frame advantage")
	_log_system("  Switch stances to change your moveset (risky!)")
	_log_system("")
	_log_system("Press START to begin!")

func _start_game() -> void:
	intro_panel.visible = false
	phase = GamePhase.SELECTION
	turn_number = 1
	_begin_selection_phase()

func _restart_game() -> void:
	game_over_panel.visible = false
	_init_game()

# ==========================================================
# TURN FLOW
# ==========================================================

func _begin_selection_phase() -> void:
	phase = GamePhase.SELECTION
	phase_label.text = "SELECT YOUR MOVE"
	turn_label.text = "Turn %d" % turn_number
	resolution_label.text = ""
	_update_fighter_display()
	_populate_move_buttons()
	move_container.visible = true

func _on_move_selected(move: MoveData) -> void:
	if phase != GamePhase.SELECTION:
		return
	player_selected_move = move
	move_container.visible = false
	_begin_resolution()

func _begin_resolution() -> void:
	phase = GamePhase.RESOLUTION
	resolution_timer = RESOLUTION_DURATION

	# AI picks its move
	var ai_move := ai.pick_move(enemy, player)

	# Show what was picked
	phase_label.text = "RESOLVING..."
	resolution_label.text = "%s chose: %s\n%s chose: ???" % [
		player.fighter_name, player_selected_move.move_name,
		enemy.fighter_name
	]

	# Resolve combat
	var result := CombatResolver.resolve(player_selected_move, ai_move, player, enemy)

	# Store for application in _finish_resolution
	set_meta("pending_result", result)
	set_meta("pending_ai_move", ai_move)

func _finish_resolution() -> void:
	var result: Dictionary = get_meta("pending_result")
	var ai_move: MoveData = get_meta("pending_ai_move")

	# Reveal AI move
	resolution_label.text = "%s chose: %s\n%s chose: %s" % [
		player.fighter_name, player_selected_move.move_name,
		enemy.fighter_name, ai_move.move_name
	]

	# Apply damage
	if result.p1_damage_taken > 0:
		player.take_damage(result.p1_damage_taken)
		enemy.record_damage_dealt(result.p1_damage_taken)
	if result.p2_damage_taken > 0:
		enemy.take_damage(result.p2_damage_taken)
		player.record_damage_dealt(result.p2_damage_taken)

	# Apply frame advantage
	player.apply_frame_advantage(result.p1_frame_advantage)
	enemy.apply_frame_advantage(result.p2_frame_advantage)

	# Apply stun
	player.is_stunned = result.p1_stunned
	enemy.is_stunned = result.p2_stunned

	# Apply combos
	if result.p1_combo_continues:
		player.combo_count += 1
	else:
		player.combo_count = 0
	if result.p2_combo_continues:
		enemy.combo_count += 1
	else:
		enemy.combo_count = 0

	# Apply stance switches
	if result.p1_school_switch != "":
		player.switch_school(result.p1_school_switch)
	if result.p2_school_switch != "":
		enemy.switch_school(result.p2_school_switch)

	# Record last moves
	player.last_move = player_selected_move
	enemy.last_move = ai_move

	# Log the result
	_log_turn(result)

	# Update display
	_update_fighter_display()

	# Check for KO
	if not player.is_alive() or not enemy.is_alive():
		_game_over()
		return

	# Move to result phase (brief pause before next turn)
	phase = GamePhase.RESULT
	phase_label.text = "RESULT"
	result_timer = RESULT_DURATION

func _next_turn() -> void:
	turn_number += 1
	_begin_selection_phase()

func _game_over() -> void:
	phase = GamePhase.GAME_OVER
	game_over_panel.visible = true
	move_container.visible = false

	if not player.is_alive() and not enemy.is_alive():
		game_over_label.text = "DOUBLE KO!\nBoth fighters fall!"
		_log_system("[color=orange]DOUBLE KO! Both fighters are down![/color]")
	elif not player.is_alive():
		game_over_label.text = "DEFEAT!\n%s wins!" % enemy.fighter_name
		_log_system("[color=red]DEFEAT! %s has fallen![/color]" % player.fighter_name)
	else:
		game_over_label.text = "VICTORY!\n%s wins!" % player.fighter_name
		_log_system("[color=green]VICTORY! %s is triumphant![/color]" % player.fighter_name)

	var stats := "\n--- Final Stats ---\n"
	stats += "%s: %d damage dealt, %d damage taken\n" % [
		player.fighter_name, player.total_damage_dealt, player.total_damage_taken]
	stats += "%s: %d damage dealt, %d damage taken\n" % [
		enemy.fighter_name, enemy.total_damage_dealt, enemy.total_damage_taken]
	stats += "Total turns: %d" % turn_number
	game_over_label.text += stats

# ==========================================================
# UI CONSTRUCTION
# ==========================================================

func _build_ui() -> void:
	# Root background
	bg = ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Main vertical layout
	var main_vbox := VBoxContainer.new()
	main_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_vbox.set("theme_override_constants/separation", 4)
	var margin := _wrap_in_margin(main_vbox, 16)
	add_child(margin)

	# --- Top: Health Bars ---
	var top_bar := _build_top_bar()
	main_vbox.add_child(top_bar)

	# --- Middle: Fighter Display ---
	var arena := _build_arena()
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(arena)

	# --- Info bar ---
	var info_bar := _build_info_bar()
	main_vbox.add_child(info_bar)

	# --- Bottom: Move Selection + Combat Log ---
	var bottom := _build_bottom_panel()
	bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom.custom_minimum_size.y = 260
	main_vbox.add_child(bottom)

	# --- Overlay panels ---
	_build_intro_panel()
	_build_game_over_panel()

func _build_top_bar() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.set("theme_override_constants/separation", 20)
	hbox.custom_minimum_size.y = 80

	# P1 side
	var p1_box := VBoxContainer.new()
	p1_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	p1_name_label = Label.new()
	p1_name_label.text = "Player"
	p1_name_label.add_theme_font_size_override("font_size", 16)
	p1_name_label.add_theme_color_override("font_color", Color.WHITE)
	p1_box.add_child(p1_name_label)

	p1_health_bar = ProgressBar.new()
	p1_health_bar.max_value = 100
	p1_health_bar.value = 100
	p1_health_bar.custom_minimum_size.y = 24
	p1_health_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p1_health_bar.show_percentage = false
	p1_box.add_child(p1_health_bar)

	p1_health_label = Label.new()
	p1_health_label.text = "100 / 100"
	p1_health_label.add_theme_font_size_override("font_size", 14)
	p1_health_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	p1_box.add_child(p1_health_label)

	hbox.add_child(p1_box)

	# VS label
	vs_label = Label.new()
	vs_label.text = "VS"
	vs_label.add_theme_font_size_override("font_size", 24)
	vs_label.add_theme_color_override("font_color", ACCENT_COLOR)
	vs_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vs_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hbox.add_child(vs_label)

	# P2 side
	var p2_box := VBoxContainer.new()
	p2_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	p2_name_label = Label.new()
	p2_name_label.text = "Rival"
	p2_name_label.add_theme_font_size_override("font_size", 16)
	p2_name_label.add_theme_color_override("font_color", Color.WHITE)
	p2_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_box.add_child(p2_name_label)

	p2_health_bar = ProgressBar.new()
	p2_health_bar.max_value = 100
	p2_health_bar.value = 100
	p2_health_bar.custom_minimum_size.y = 24
	p2_health_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p2_health_bar.show_percentage = false
	p2_health_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	p2_box.add_child(p2_health_bar)

	p2_health_label = Label.new()
	p2_health_label.text = "100 / 100"
	p2_health_label.add_theme_font_size_override("font_size", 14)
	p2_health_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	p2_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p2_box.add_child(p2_health_label)

	hbox.add_child(p2_box)
	return hbox

func _build_arena() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.set("theme_override_constants/separation", 40)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER

	# P1 fighter display
	var p1_box := VBoxContainer.new()
	p1_box.alignment = BoxContainer.ALIGNMENT_CENTER

	p1_school_label = Label.new()
	p1_school_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_school_label.add_theme_font_size_override("font_size", 14)
	p1_box.add_child(p1_school_label)

	p1_sprite = ColorRect.new()
	p1_sprite.custom_minimum_size = Vector2(100, 140)
	p1_sprite.color = Color(0.9, 0.3, 0.2)
	p1_box.add_child(p1_sprite)

	p1_frame_label = Label.new()
	p1_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_frame_label.add_theme_font_size_override("font_size", 12)
	p1_box.add_child(p1_frame_label)

	p1_combo_label = Label.new()
	p1_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_combo_label.add_theme_font_size_override("font_size", 14)
	p1_combo_label.add_theme_color_override("font_color", STUN_COLOR)
	p1_box.add_child(p1_combo_label)

	p1_status_label = Label.new()
	p1_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p1_status_label.add_theme_font_size_override("font_size", 12)
	p1_status_label.add_theme_color_override("font_color", STUN_COLOR)
	p1_box.add_child(p1_status_label)

	hbox.add_child(p1_box)

	# Center spacer with resolution text
	var center := VBoxContainer.new()
	center.custom_minimum_size.x = 200
	center.alignment = BoxContainer.ALIGNMENT_CENTER

	resolution_label = Label.new()
	resolution_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resolution_label.add_theme_font_size_override("font_size", 14)
	resolution_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	resolution_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(resolution_label)

	hbox.add_child(center)

	# P2 fighter display
	var p2_box := VBoxContainer.new()
	p2_box.alignment = BoxContainer.ALIGNMENT_CENTER

	p2_school_label = Label.new()
	p2_school_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_school_label.add_theme_font_size_override("font_size", 14)
	p2_box.add_child(p2_school_label)

	p2_sprite = ColorRect.new()
	p2_sprite.custom_minimum_size = Vector2(100, 140)
	p2_sprite.color = Color(0.2, 0.8, 0.4)
	p2_box.add_child(p2_sprite)

	p2_frame_label = Label.new()
	p2_frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_frame_label.add_theme_font_size_override("font_size", 12)
	p2_box.add_child(p2_frame_label)

	p2_combo_label = Label.new()
	p2_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_combo_label.add_theme_font_size_override("font_size", 14)
	p2_combo_label.add_theme_color_override("font_color", STUN_COLOR)
	p2_box.add_child(p2_combo_label)

	p2_status_label = Label.new()
	p2_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p2_status_label.add_theme_font_size_override("font_size", 12)
	p2_status_label.add_theme_color_override("font_color", STUN_COLOR)
	p2_box.add_child(p2_status_label)

	hbox.add_child(p2_box)
	return hbox

func _build_info_bar() -> HBoxContainer:
	var hbox := HBoxContainer.new()
	hbox.set("theme_override_constants/separation", 20)

	turn_label = Label.new()
	turn_label.text = "Turn 0"
	turn_label.add_theme_font_size_override("font_size", 18)
	turn_label.add_theme_color_override("font_color", ACCENT_COLOR)
	hbox.add_child(turn_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	phase_label = Label.new()
	phase_label.text = ""
	phase_label.add_theme_font_size_override("font_size", 18)
	phase_label.add_theme_color_override("font_color", Color.WHITE)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hbox.add_child(phase_label)

	return hbox

func _build_bottom_panel() -> HSplitContainer:
	var split := HSplitContainer.new()
	split.split_offset = 600

	# Left: Move selection
	var left_panel := PanelContainer.new()
	var left_style := StyleBoxFlat.new()
	left_style.bg_color = PANEL_COLOR
	left_style.corner_radius_top_left = 8
	left_style.corner_radius_bottom_left = 8
	left_style.content_margin_left = 12
	left_style.content_margin_right = 12
	left_style.content_margin_top = 8
	left_style.content_margin_bottom = 8
	left_panel.add_theme_stylebox_override("panel", left_style)

	var left_vbox := VBoxContainer.new()
	left_vbox.set("theme_override_constants/separation", 6)

	var moves_title := Label.new()
	moves_title.text = "MOVES"
	moves_title.add_theme_font_size_override("font_size", 16)
	moves_title.add_theme_color_override("font_color", ACCENT_COLOR)
	left_vbox.add_child(moves_title)

	move_container = VBoxContainer.new()
	move_container.set("theme_override_constants/separation", 4)

	move_buttons_row1 = HBoxContainer.new()
	move_buttons_row1.set("theme_override_constants/separation", 6)
	move_container.add_child(move_buttons_row1)

	move_buttons_row2 = HBoxContainer.new()
	move_buttons_row2.set("theme_override_constants/separation", 6)
	move_container.add_child(move_buttons_row2)

	left_vbox.add_child(move_container)

	move_tooltip = Label.new()
	move_tooltip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	move_tooltip.add_theme_font_size_override("font_size", 12)
	move_tooltip.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	move_tooltip.custom_minimum_size.y = 40
	left_vbox.add_child(move_tooltip)

	left_panel.add_child(left_vbox)
	split.add_child(left_panel)

	# Right: Combat log
	var right_panel := PanelContainer.new()
	var right_style := StyleBoxFlat.new()
	right_style.bg_color = Color(0.06, 0.06, 0.1)
	right_style.corner_radius_top_right = 8
	right_style.corner_radius_bottom_right = 8
	right_style.content_margin_left = 12
	right_style.content_margin_right = 12
	right_style.content_margin_top = 8
	right_style.content_margin_bottom = 8
	right_panel.add_theme_stylebox_override("panel", right_style)

	var right_vbox := VBoxContainer.new()
	right_vbox.set("theme_override_constants/separation", 4)

	var log_title := Label.new()
	log_title.text = "COMBAT LOG"
	log_title.add_theme_font_size_override("font_size", 16)
	log_title.add_theme_color_override("font_color", ACCENT_COLOR)
	right_vbox.add_child(log_title)

	combat_log = RichTextLabel.new()
	combat_log.bbcode_enabled = true
	combat_log.scroll_following = true
	combat_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	combat_log.add_theme_font_size_override("normal_font_size", 13)
	right_vbox.add_child(combat_log)

	right_panel.add_child(right_vbox)
	split.add_child(right_panel)

	return split

func _build_intro_panel() -> void:
	intro_panel = PanelContainer.new()
	intro_panel.set_anchors_preset(Control.PRESET_CENTER)
	intro_panel.custom_minimum_size = Vector2(400, 200)
	intro_panel.position = Vector2(-200, -100)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.1, 0.2, 0.95)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = ACCENT_COLOR
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	intro_panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.set("theme_override_constants/separation", 12)

	var title := Label.new()
	title.text = "ABSORBER TACTICS"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", ACCENT_COLOR)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Turn-Based Combat with Stances & Frame Data"
	subtitle.add_theme_font_size_override("font_size", 14)
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.7, 0.8))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 10
	vbox.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "START FIGHT"
	start_btn.custom_minimum_size = Vector2(200, 44)
	start_btn.pressed.connect(_start_game)
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = ACCENT_COLOR
	btn_style.corner_radius_top_left = 6
	btn_style.corner_radius_top_right = 6
	btn_style.corner_radius_bottom_left = 6
	btn_style.corner_radius_bottom_right = 6
	start_btn.add_theme_stylebox_override("normal", btn_style)
	var btn_hover := StyleBoxFlat.new()
	btn_hover.bg_color = ACCENT_COLOR.lightened(0.2)
	btn_hover.corner_radius_top_left = 6
	btn_hover.corner_radius_top_right = 6
	btn_hover.corner_radius_bottom_left = 6
	btn_hover.corner_radius_bottom_right = 6
	start_btn.add_theme_stylebox_override("hover", btn_hover)
	start_btn.add_theme_color_override("font_color", Color.BLACK)
	start_btn.add_theme_font_size_override("font_size", 18)
	vbox.add_child(start_btn)

	intro_panel.add_child(vbox)
	add_child(intro_panel)

func _build_game_over_panel() -> void:
	game_over_panel = PanelContainer.new()
	game_over_panel.set_anchors_preset(Control.PRESET_CENTER)
	game_over_panel.custom_minimum_size = Vector2(450, 280)
	game_over_panel.position = Vector2(-225, -140)
	game_over_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.05, 0.05, 0.95)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_color = DAMAGE_COLOR
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	game_over_panel.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.set("theme_override_constants/separation", 16)

	game_over_label = Label.new()
	game_over_label.add_theme_font_size_override("font_size", 18)
	game_over_label.add_theme_color_override("font_color", Color.WHITE)
	game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	game_over_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(game_over_label)

	restart_button = Button.new()
	restart_button.text = "REMATCH"
	restart_button.custom_minimum_size = Vector2(200, 44)
	restart_button.pressed.connect(_restart_game)
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = ACCENT_COLOR
	btn_style.corner_radius_top_left = 6
	btn_style.corner_radius_top_right = 6
	btn_style.corner_radius_bottom_left = 6
	btn_style.corner_radius_bottom_right = 6
	restart_button.add_theme_stylebox_override("normal", btn_style)
	restart_button.add_theme_color_override("font_color", Color.BLACK)
	restart_button.add_theme_font_size_override("font_size", 18)
	vbox.add_child(restart_button)

	game_over_panel.add_child(vbox)
	add_child(game_over_panel)

# ==========================================================
# UI UPDATES
# ==========================================================

func _update_fighter_display() -> void:
	if not player or not enemy:
		return

	# Health bars
	p1_health_bar.value = player.hp
	p2_health_bar.value = enemy.hp
	p1_health_label.text = "%d / %d" % [player.hp, player.max_hp]
	p2_health_label.text = "%d / %d" % [enemy.hp, enemy.max_hp]

	# Color health bars by HP level
	_style_health_bar(p1_health_bar, player.get_hp_percent())
	_style_health_bar(p2_health_bar, enemy.get_hp_percent())

	# Names
	p1_name_label.text = player.fighter_name
	p2_name_label.text = enemy.fighter_name

	# School indicators
	p1_school_label.text = player.get_school_display_name()
	p1_school_label.add_theme_color_override("font_color", player.get_school_color())
	p2_school_label.text = enemy.get_school_display_name()
	p2_school_label.add_theme_color_override("font_color", enemy.get_school_color())

	# Fighter sprites colored by school
	p1_sprite.color = player.get_school_color()
	p2_sprite.color = enemy.get_school_color()

	# Frame advantage
	p1_frame_label.text = _frame_adv_text(player.frame_advantage)
	p1_frame_label.add_theme_color_override("font_color",
		HEAL_COLOR if player.frame_advantage > 0 else
		DAMAGE_COLOR if player.frame_advantage < 0 else
		Color(0.6, 0.6, 0.6))
	p2_frame_label.text = _frame_adv_text(enemy.frame_advantage)
	p2_frame_label.add_theme_color_override("font_color",
		HEAL_COLOR if enemy.frame_advantage > 0 else
		DAMAGE_COLOR if enemy.frame_advantage < 0 else
		Color(0.6, 0.6, 0.6))

	# Combo labels
	p1_combo_label.text = "COMBO x%d" % player.combo_count if player.combo_count > 1 else ""
	p2_combo_label.text = "COMBO x%d" % enemy.combo_count if enemy.combo_count > 1 else ""

	# Status
	p1_status_label.text = "STUNNED!" if player.is_stunned else ""
	p2_status_label.text = "STUNNED!" if enemy.is_stunned else ""

func _style_health_bar(bar: ProgressBar, pct: float) -> void:
	var style := StyleBoxFlat.new()
	if pct > 0.5:
		style.bg_color = HEAL_COLOR
	elif pct > 0.25:
		style.bg_color = Color(1.0, 0.7, 0.2)
	else:
		style.bg_color = DAMAGE_COLOR
	bar.add_theme_stylebox_override("fill", style)

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = Color(0.15, 0.15, 0.2)
	bar.add_theme_stylebox_override("background", bg_style)

func _frame_adv_text(adv: int) -> String:
	if adv > 0:
		return "+%d Frame Advantage" % adv
	elif adv < 0:
		return "%d Frame Disadvantage" % adv
	return "Neutral"

func _populate_move_buttons() -> void:
	# Clear existing buttons
	for child in move_buttons_row1.get_children():
		child.queue_free()
	for child in move_buttons_row2.get_children():
		child.queue_free()

	var moves := player.get_available_moves()
	move_tooltip.text = "Hover over a move to see details."

	for i in range(moves.size()):
		var move := moves[i]
		var btn := Button.new()
		btn.text = move.get_button_text()
		btn.custom_minimum_size = Vector2(0, 38)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		# Style based on move type
		var btn_style := StyleBoxFlat.new()
		btn_style.corner_radius_top_left = 4
		btn_style.corner_radius_top_right = 4
		btn_style.corner_radius_bottom_left = 4
		btn_style.corner_radius_bottom_right = 4
		btn_style.content_margin_left = 8
		btn_style.content_margin_right = 8

		match move.move_type:
			"strike":
				btn_style.bg_color = Color(0.6, 0.15, 0.1)
				btn.add_theme_color_override("font_color", Color(1, 0.8, 0.7))
			"grab":
				btn_style.bg_color = Color(0.15, 0.2, 0.5)
				btn.add_theme_color_override("font_color", Color(0.7, 0.8, 1.0))
			"guard":
				btn_style.bg_color = Color(0.1, 0.35, 0.35)
				btn.add_theme_color_override("font_color", Color(0.7, 1.0, 1.0))
			"feint":
				btn_style.bg_color = Color(0.45, 0.4, 0.1)
				btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.7))
			"stance_switch":
				var target_color := SchoolDatabase.get_school_color(move.switch_target)
				btn_style.bg_color = target_color.darkened(0.6)
				btn.add_theme_color_override("font_color", target_color.lightened(0.3))

		btn.add_theme_stylebox_override("normal", btn_style)

		var hover_style := btn_style.duplicate()
		hover_style.bg_color = btn_style.bg_color.lightened(0.2)
		btn.add_theme_stylebox_override("hover", hover_style)

		var pressed_style := btn_style.duplicate()
		pressed_style.bg_color = btn_style.bg_color.lightened(0.4)
		btn.add_theme_stylebox_override("pressed", pressed_style)

		btn.add_theme_font_size_override("font_size", 13)

		# Connect signals
		var bound_move := move
		btn.pressed.connect(_on_move_selected.bind(bound_move))
		btn.mouse_entered.connect(_on_move_hovered.bind(bound_move))

		# First 3 moves (offensive) go in row 1, rest in row 2
		if i < 3:
			move_buttons_row1.add_child(btn)
		else:
			move_buttons_row2.add_child(btn)

func _on_move_hovered(move: MoveData) -> void:
	var tip := "[%s] %s" % [move.move_type.to_upper(), move.move_name]
	if move.move_type in ["strike", "grab"]:
		tip += "\nDamage: %d | Startup: %df | Active: %df | Recovery: %df" % [
			move.damage, move.startup_frames, move.active_frames, move.recovery_frames
		]
		tip += "\nHit Stun: %d | Frame Adv on Hit: %+d" % [
			move.hit_stun, move.frame_advantage_on_hit()
		]
		if move.guard_damage > 0:
			tip += " | Chip: %d" % move.guard_damage
	elif move.move_type == "guard":
		tip += "\nStartup: %df | Active: %df | Recovery: %df" % [
			move.startup_frames, move.active_frames, move.recovery_frames
		]
		tip += "\nBlocks strikes for chip damage. +%d frame advantage." % CombatResolver.GUARD_ADVANTAGE
	elif move.move_type == "feint":
		tip += "\nBait opponents. +%d frame advantage if they guard." % CombatResolver.FEINT_ADVANTAGE
		tip += "\nRisky if opponent attacks!"
	elif move.move_type == "stance_switch":
		tip += "\nSwitch stance. Costs your turn."
		tip += "\nTake 50%% damage if hit during switch."
	tip += "\n" + move.description
	move_tooltip.text = tip

# ==========================================================
# COMBAT LOG
# ==========================================================

func _clear_combat_log() -> void:
	combat_log.clear()

func _log_turn(result: Dictionary) -> void:
	var color := "white"
	if result.p2_damage_taken > 0 and result.p1_damage_taken == 0:
		color = "green"
	elif result.p1_damage_taken > 0 and result.p2_damage_taken == 0:
		color = "red"
	elif result.p1_damage_taken > 0 and result.p2_damage_taken > 0:
		color = "orange"

	combat_log.append_text("\n[color=%s]Turn %d:[/color] %s" % [color, turn_number, result.description])

func _log_system(text: String) -> void:
	combat_log.append_text("\n" + text)

# ==========================================================
# UTILITY
# ==========================================================

func _wrap_in_margin(node: Control, margin_px: int) -> MarginContainer:
	var mc := MarginContainer.new()
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_left", margin_px)
	mc.add_theme_constant_override("margin_right", margin_px)
	mc.add_theme_constant_override("margin_top", margin_px)
	mc.add_theme_constant_override("margin_bottom", margin_px)
	mc.add_child(node)
	return mc
