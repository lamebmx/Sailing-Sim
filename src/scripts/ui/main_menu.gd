class_name MainMenuUI
extends Control

## Startup Main Menu Script for Sailing Sim.
## Manages persistence in user://last_seed.cfg and scene transitions.

const SEED_CONFIG_PATH = "user://last_seed.cfg"

var seed_line_edit: LineEdit
var labs_submenu_panel: PanelContainer


func _ready() -> void:
	# Ensure starter seed exists on first run
	_ensure_default_seed_persisted()

	# Layout setup
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	var bg = ColorRect.new()
	bg.color = Color(0.08, 0.12, 0.18, 1.0)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vb = VBoxContainer.new()
	vb.custom_minimum_size = Vector2(360, 300)
	vb.add_theme_constant_override("separation", 20)
	center.add_child(vb)

	var title = Label.new()
	title.text = "SAILING SIMULATOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vb.add_child(title)

	# 1. Subsystem Labs Button
	var labs_btn = Button.new()
	labs_btn.text = "Subsystem Labs"
	labs_btn.custom_minimum_size = Vector2(0, 45)
	labs_btn.pressed.connect(_on_labs_pressed)
	vb.add_child(labs_btn)

	# 2. Play (Last Seed) Button
	var play_btn = Button.new()
	play_btn.text = "Play (Last Seed)"
	play_btn.custom_minimum_size = Vector2(0, 45)
	play_btn.pressed.connect(_on_play_last_seed_pressed)
	vb.add_child(play_btn)

	# 3. Seed Input + Launch Seed
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)

	seed_line_edit = LineEdit.new()
	seed_line_edit.placeholder_text = "Enter Seed ID..."
	seed_line_edit.custom_minimum_size = Vector2(230, 40)
	seed_line_edit.text = str(_load_last_seed())
	hb.add_child(seed_line_edit)

	var launch_seed_btn = Button.new()
	launch_seed_btn.text = "Launch Seed"
	launch_seed_btn.custom_minimum_size = Vector2(120, 40)
	launch_seed_btn.pressed.connect(_on_launch_seed_pressed)
	hb.add_child(launch_seed_btn)

	# Subsystem Labs Submenu (Initially Hidden)
	labs_submenu_panel = PanelContainer.new()
	labs_submenu_panel.visible = false
	labs_submenu_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	labs_submenu_panel.custom_minimum_size = Vector2(320, 220)
	add_child(labs_submenu_panel)

	var sub_vb = VBoxContainer.new()
	sub_vb.add_theme_constant_override("separation", 12)
	labs_submenu_panel.add_child(sub_vb)

	var sub_title = Label.new()
	sub_title.text = "SUBSYSTEM LABS"
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_title.add_theme_font_size_override("font_size", 20)
	sub_vb.add_child(sub_title)

	var lab1_btn = Button.new()
	lab1_btn.text = "Lab 1 — Cockpit Controls & Hardware"
	lab1_btn.custom_minimum_size = Vector2(0, 40)
	lab1_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://src/scenes/labs/cockpit_hardware_lab.tscn"))
	sub_vb.add_child(lab1_btn)

	var lab2_btn = Button.new()
	lab2_btn.text = "Lab 2 — Mast, Rigging & Sails (Soon)"
	lab2_btn.custom_minimum_size = Vector2(0, 40)
	lab2_btn.disabled = true
	sub_vb.add_child(lab2_btn)

	var lab3_btn = Button.new()
	lab3_btn.text = "Lab 3 — Hatches & Companionway (Soon)"
	lab3_btn.custom_minimum_size = Vector2(0, 40)
	lab3_btn.disabled = true
	sub_vb.add_child(lab3_btn)

	var close_sub_btn = Button.new()
	close_sub_btn.text = "Back"
	close_sub_btn.custom_minimum_size = Vector2(0, 35)
	close_sub_btn.pressed.connect(func(): labs_submenu_panel.hide())
	sub_vb.add_child(close_sub_btn)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_Q:
			if labs_submenu_panel.visible:
				labs_submenu_panel.hide()


func _ensure_default_seed_persisted() -> void:
	if not FileAccess.file_exists(SEED_CONFIG_PATH):
		_save_seed(42) # Default starter seed for repeated identical testing


func _save_seed(seed_val: int) -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("world", "last_seed", seed_val)
	cfg.save(SEED_CONFIG_PATH)


func _load_last_seed() -> int:
	var cfg = ConfigFile.new()
	if cfg.load(SEED_CONFIG_PATH) == OK:
		return cfg.get_value("world", "last_seed", 42)
	return 42


func _on_labs_pressed() -> void:
	labs_submenu_panel.show()


func _on_play_last_seed_pressed() -> void:
	get_tree().change_scene_to_file("res://src/scenes/main.tscn")


func _on_launch_seed_pressed() -> void:
	var text = seed_line_edit.text.strip_edges()
	if text.is_valid_int():
		_save_seed(text.to_int())
	get_tree().change_scene_to_file("res://src/scenes/main.tscn")
