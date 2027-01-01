class_name ChartMinimapHUD
extends Control

## 2D Nautical Chart Minimap & Telemetry HUD for Sailing Sim.
## Visualizes WorldMapData, vessel position, live telemetry, and dynamic Controls Overlay.

@export var streamer_path: NodePath = ^"/root/Main/WorldStreamer"
@export var vessel_path: NodePath = ^"/root/Main/Ericson28Vessel"

var _streamer: WorldStreamer
var _vessel: RigidBody3D
var _hydro: HullHydrodynamics
var _map_texture: ImageTexture
var _map_rect: TextureRect
var _vessel_marker: ColorRect
var _telemetry_label: RichTextLabel
var _controls_label: RichTextLabel
var _seed_popup: Window
var _seed_input: LineEdit

# Dynamic control hints registry
var _control_hints: Array[Dictionary] = []

func _ready() -> void:
	_streamer = get_node_or_null(streamer_path)
	_vessel = get_node_or_null(vessel_path)
	if _vessel:
		_hydro = _vessel.get_node_or_null("HullHydrodynamics")

	# Layout
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Minimap Container
	var map_container = PanelContainer.new()
	map_container.custom_minimum_size = Vector2(256, 256)
	map_container.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	map_container.add_theme_stylebox_override("panel", _create_stylebox(Color(0, 0, 0, 0.5)))
	add_child(map_container)

	_map_rect = TextureRect.new()
	_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_container.add_child(_map_rect)

	# Vessel Marker (Red Boat)
	_vessel_marker = ColorRect.new()
	_vessel_marker.custom_minimum_size = Vector2(8, 12)
	_vessel_marker.color = Color.RED
	_vessel_marker.pivot_offset = Vector2(4, 6)
	_map_rect.add_child(_vessel_marker)

	# Telemetry Label (Top-Left)
	_telemetry_label = RichTextLabel.new()
	_telemetry_label.custom_minimum_size = Vector2(300, 260)
	_telemetry_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_telemetry_label.add_theme_color_override("default_color", Color.WHITE)
	_telemetry_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_telemetry_label.add_theme_constant_override("outline_size", 4)
	_telemetry_label.bbcode_enabled = true
	_telemetry_label.scroll_active = false
	add_child(_telemetry_label)

	# Controls Overlay Label (Top-Right, visible when holding K)
	_controls_label = RichTextLabel.new()
	_controls_label.custom_minimum_size = Vector2(320, 300)
	_controls_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_controls_label.add_theme_color_override("default_color", Color.WHITE)
	_controls_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_controls_label.add_theme_constant_override("outline_size", 4)
	_controls_label.bbcode_enabled = true
	_controls_label.scroll_active = false
	_controls_label.visible = false
	add_child(_controls_label)

	# Seed Input Popup (U)
	_seed_popup = Window.new()
	_seed_popup.title = "Enter World Seed"
	_seed_popup.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_MAIN_WINDOW_SCREEN
	_seed_popup.size = Vector2i(300, 100)
	_seed_popup.visible = false
	_seed_popup.exclusive = true
	_seed_popup.close_requested.connect(func(): _seed_popup.hide())
	add_child(_seed_popup)

	var vb = VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_seed_popup.add_child(vb)

	_seed_input = LineEdit.new()
	_seed_input.placeholder_text = "Numeric Seed..."
	_seed_input.text_submitted.connect(_on_seed_submitted)
	vb.add_child(_seed_input)

	# Register default script-level control hints
	register_control_hint("Space", "Neutral Throttle / Stop")
	register_control_hint("Y", "New Random Seed")
	register_control_hint("U", "Enter Seed ID Popup")
	register_control_hint("K", "Hold for Controls Overlay")
	register_control_hint("P", "Toggle Orbit / Photo Cam")

	# Discover InputMap actions
	_discover_input_map_actions()

	if _streamer and _streamer.map_data:
		_generate_chart_texture()


func register_control_hint(key_label: String, description: String) -> void:
	for hint in _control_hints:
		if hint["key"] == key_label and hint["desc"] == description:
			return
	_control_hints.append({ "key": key_label, "desc": description })


func _discover_input_map_actions() -> void:
	var actions = InputMap.get_actions()
	for action in actions:
		var action_str: String = String(action)
		if action_str.begins_with("ui_") and action_str not in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			continue
			
		var events = InputMap.action_get_events(action)
		if events.is_empty():
			continue
			
		var key_name = ""
		for ev in events:
			if ev is InputEventKey:
				key_name = OS.get_keycode_string(ev.keycode).capitalize()
				break
			elif ev is InputEventMouseButton:
				key_name = "Mouse Btn %d" % ev.button_index
				break
				
		if key_name != "":
			var pretty_name = action_str.capitalize()
			register_control_hint(key_name, pretty_name)


func _generate_chart_texture() -> void:
	var data = _streamer.map_data
	var img = Image.create_empty(data.grid_size, data.grid_size, false, Image.FORMAT_RGBA8)
	
	for y in range(data.grid_size):
		for x in range(data.grid_size):
			var height = data.height_map[y * data.grid_size + x]
			var color = Color(0.05, 0.15, 0.4) # Deep Water
			
			if height > -1.8288: # Shoal < 6ft
				color = Color(0.4, 0.7, 0.9)
			if height > 0.0: # Land
				color = Color(0.2, 0.5, 0.1)
			
			img.set_pixel(x, y, color)
	
	_map_texture = ImageTexture.create_from_image(img)
	_map_rect.texture = _map_texture


func _process(_delta: float) -> void:
	if not _vessel or not _streamer: return

	# Update Vessel Marker
	var chart_pos = _streamer.vessel_chart_pos
	var map_size = _streamer.map_data.map_size_km * 1000.0
	var nx = (chart_pos.x + map_size * 0.5) / map_size
	var ny = (chart_pos.y + map_size * 0.5) / map_size
	
	_vessel_marker.position = Vector2(nx * _map_rect.size.x, ny * _map_rect.size.y) - _vessel_marker.pivot_offset
	
	# Rotate minimap marker to match Compass (North = 000 = -Z)
	if _hydro:
		_vessel_marker.rotation = deg_to_rad(_hydro.compass_deg)
	else:
		_vessel_marker.rotation = _vessel.global_transform.basis.get_euler().y + PI

	# Update Telemetry
	var text = "[font_size=18][b]TELEMETRY[/b][/font_size]\n"
	if _hydro:
		var c_pos = _streamer.vessel_chart_pos / 1000.0
		text += "Seed: [color=cyan]%d[/color]\n" % _streamer.map_data.seed_value
		text += "Pos: %.2f, %.2f km\n" % [c_pos.x, c_pos.y]
		text += "Compass: %03d°\n" % int(_hydro.compass_deg)
		text += "HOG: %03d°\n" % int(_hydro.hog_deg)
		text += "Speed: %.2f kts\n" % _hydro.stw_kts
		text += "SOG: %.2f kts\n" % _hydro.sog_kts
		text += "Depth: %.1f ft\n" % (_hydro.keel_depth_m * 3.28084)
		text += "Rudder: %.1f°\n" % _hydro.rudder_angle_deg
		text += "Throttle: %.0f%%\n" % (_hydro.throttle * 100.0)
	_telemetry_label.text = text

	# Update Controls Overlay Visibility (Hold K)
	var holding_k = Input.is_key_pressed(KEY_K)
	if holding_k:
		if not _controls_label.visible:
			_update_controls_overlay_text()
			_controls_label.show()
	else:
		if _controls_label.visible:
			_controls_label.hide()


func _update_controls_overlay_text() -> void:
	var text = "[font_size=18][b]CONTROLS OVERLAY[/b][/font_size]\n"
	for hint in _control_hints:
		text += "[color=yellow]%s[/color]: %s\n" % [hint["key"], hint["desc"]]
	_controls_label.text = text


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if _seed_popup.visible:
			return
			
		if event.keycode == KEY_Y:
			var new_seed = randi() % 1000000
			if _streamer:
				_streamer.regenerate_world(new_seed)
		elif event.keycode == KEY_U:
			_seed_popup.show()
			_seed_input.text = ""
			_seed_input.grab_focus()


func _on_seed_submitted(new_text: String) -> void:
	if new_text.is_valid_int():
		var new_seed = new_text.to_int()
		if _streamer:
			_streamer.regenerate_world(new_seed)
	_seed_popup.hide()


func _create_stylebox(color: Color) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(4)
	return sb
