class_name CubeHUD
extends CanvasLayer

signal start_pressed
signal end_turn_pressed
signal power_pressed(kind: String)
signal axis_pressed(axis: int)
signal slice_changed(index: int)
signal dir_pressed(cw: bool)
signal confirm_power
signal cancel_power
signal wave_pressed
signal menu_pressed

var title_root: Control
var play_root: Control
var help_root: Control
var status_label: Label
var log_label: Label
var fleet_box: VBoxContainer
var ship_label: Label
var power_hint: Label
var slice_slider: HSlider
var slice_value: Label
var confirm_btn: Button
var cancel_btn: Button
var axis_row: HBoxContainer
var dir_row: HBoxContainer
var banner: Label


func _ready() -> void:
	layer = 10
	_build_play()
	_build_title()
	_build_help()
	show_title()


func _panel_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(8)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s


func _btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_stylebox_override("normal", _panel_style(Color(0.07, 0.12, 0.2, 0.95), Color("3ee0ff")))
	b.add_theme_stylebox_override("hover", _panel_style(Color(0.12, 0.22, 0.34, 0.98), Color("9af0ff")))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(0.16, 0.3, 0.42, 1.0), Color("ffe66d")))
	b.add_theme_color_override("font_color", Color("e8f7ff"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.pressed.connect(cb)
	return b


func _build_title() -> void:
	title_root = Control.new()
	title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(title_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_root.add_child(dim)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -280
	box.offset_right = 280
	box.offset_top = -210
	box.offset_bottom = 210
	box.add_theme_constant_override("separation", 14)
	title_root.add_child(box)
	var title := Label.new()
	title.text = "CUBE ARMADA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	title.add_theme_color_override("font_color", Color("9af0ff"))
	box.add_child(title)
	var sub := Label.new()
	sub.text = "Turn-based fleet war inside a 10×10×10 Rubik cube"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", Color("d0d7e8"))
	box.add_child(sub)
	box.add_child(_btn("Start Battle", func(): start_pressed.emit()))
	box.add_child(_btn("How to Play", func(): show_help()))


func _build_help() -> void:
	help_root = Control.new()
	help_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	help_root.visible = false
	add_child(help_root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.07, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	help_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -420
	panel.offset_right = 420
	panel.offset_top = -280
	panel.offset_bottom = 280
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.08, 0.14, 0.95), Color("3ee0ff")))
	help_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var h := Label.new()
	h.text = "HOW TO PLAY"
	h.add_theme_font_size_override("font_size", 26)
	h.add_theme_color_override("font_color", Color("9af0ff"))
	v.add_child(h)
	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = (
		"You command five ships inside a giant Rubik cube.\n"
		+ "Click a cyan ship, then a highlighted cell to move. Click a red ship in range to fire.\n"
		+ "Each ship acts once per turn. End Turn when the fleet is done.\n\n"
		+ "Power-ups (limited charges, refill from glowing orbs):\n"
		+ "• Slice Spin — rotate a whole 10×10 layer 90°, Rubik-style. Ships ride the slice.\n"
		+ "• Mirror Reversal — reverse a slice along one axis.\n"
		+ "• Portals — place a linked pair. Ships and shots hop between them.\n"
		+ "• Wave Cannon — flagship fires a plane of fire that sweeps the whole cube.\n\n"
		+ "Orbit: right-drag. Zoom: wheel. Select: left-click. Space: end turn.\n"
		+ "Destroy the enemy flagship, or wipe their fleet."
	)
	body.add_theme_font_size_override("font_size", 16)
	v.add_child(body)
	v.add_child(_btn("Back", func():
		help_root.visible = false
		if play_root.visible:
			return
		title_root.visible = true
	))


func _build_play() -> void:
	play_root = Control.new()
	play_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	play_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(play_root)

	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 64
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.11, 0.82), Color("3ee0ff")))
	play_root.add_child(top)
	status_label = Label.new()
	status_label.text = "CUBE ARMADA"
	status_label.add_theme_font_size_override("font_size", 20)
	top.add_child(status_label)

	var left := PanelContainer.new()
	left.position = Vector2(16, 80)
	left.custom_minimum_size = Vector2(250, 360)
	left.mouse_filter = Control.MOUSE_FILTER_STOP
	left.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.11, 0.82), Color("3ee0ff")))
	play_root.add_child(left)
	fleet_box = VBoxContainer.new()
	fleet_box.add_theme_constant_override("separation", 4)
	left.add_child(fleet_box)

	var right := PanelContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.offset_left = -300
	right.offset_right = -16
	right.offset_top = 80
	right.offset_bottom = 280
	right.mouse_filter = Control.MOUSE_FILTER_STOP
	right.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.11, 0.82), Color("ff4d6d")))
	play_root.add_child(right)
	ship_label = Label.new()
	ship_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ship_label.text = "Select a ship"
	right.add_child(ship_label)

	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -168
	bottom.mouse_filter = Control.MOUSE_FILTER_STOP
	bottom.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.06, 0.11, 0.88), Color("3ee0ff")))
	play_root.add_child(bottom)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	bottom.add_child(bv)
	power_hint = Label.new()
	power_hint.text = "Powers ready."
	bv.add_child(power_hint)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bv.add_child(row)
	row.add_child(_btn("Slice Spin", func(): power_pressed.emit("spin")))
	row.add_child(_btn("Mirror", func(): power_pressed.emit("mirror")))
	row.add_child(_btn("Portals", func(): power_pressed.emit("portal")))
	row.add_child(_btn("Wave Cannon", func(): wave_pressed.emit()))
	row.add_child(_btn("End Turn", func(): end_turn_pressed.emit()))
	row.add_child(_btn("Menu", func(): menu_pressed.emit()))

	axis_row = HBoxContainer.new()
	axis_row.visible = false
	bv.add_child(axis_row)
	axis_row.add_child(_btn("Axis X", func(): axis_pressed.emit(0)))
	axis_row.add_child(_btn("Axis Y", func(): axis_pressed.emit(1)))
	axis_row.add_child(_btn("Axis Z", func(): axis_pressed.emit(2)))
	slice_slider = HSlider.new()
	slice_slider.min_value = 0
	slice_slider.max_value = 9
	slice_slider.step = 1
	slice_slider.custom_minimum_size = Vector2(180, 24)
	slice_slider.value_changed.connect(func(v): 
		slice_value.text = "Slice %d" % int(v)
		slice_changed.emit(int(v))
	)
	axis_row.add_child(slice_slider)
	slice_value = Label.new()
	slice_value.text = "Slice 0"
	axis_row.add_child(slice_value)
	dir_row = HBoxContainer.new()
	axis_row.add_child(dir_row)
	dir_row.add_child(_btn("Clockwise", func(): dir_pressed.emit(true)))
	dir_row.add_child(_btn("Counter", func(): dir_pressed.emit(false)))
	confirm_btn = _btn("Confirm", func(): confirm_power.emit())
	cancel_btn = _btn("Cancel", func(): cancel_power.emit())
	axis_row.add_child(confirm_btn)
	axis_row.add_child(cancel_btn)

	log_label = Label.new()
	log_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	log_label.offset_left = 16
	log_label.offset_top = -210
	log_label.offset_right = 520
	log_label.offset_bottom = -176
	log_label.add_theme_color_override("font_color", Color("d7e3ff"))
	play_root.add_child(log_label)

	banner = Label.new()
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.offset_left = -280
	banner.offset_right = 280
	banner.offset_top = -40
	banner.offset_bottom = 40
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_font_size_override("font_size", 36)
	banner.visible = false
	play_root.add_child(banner)


func show_title() -> void:
	title_root.visible = true
	play_root.visible = false
	help_root.visible = false
	banner.visible = false


func show_play() -> void:
	title_root.visible = false
	play_root.visible = true
	help_root.visible = false


func show_help() -> void:
	help_root.visible = true
	title_root.visible = false


func set_status(text: String) -> void:
	status_label.text = text


func set_log(text: String) -> void:
	log_label.text = text


func set_ship(text: String) -> void:
	ship_label.text = text


func set_power_hint(text: String) -> void:
	power_hint.text = text


func set_power_ui(visible_controls: bool, wave_only: bool = false) -> void:
	axis_row.visible = visible_controls
	slice_slider.visible = visible_controls and not wave_only
	slice_value.visible = visible_controls and not wave_only
	dir_row.visible = visible_controls and not wave_only


func refresh_fleet(grid: CubeGrid) -> void:
	for c in fleet_box.get_children():
		c.queue_free()
	var head := Label.new()
	head.text = "FLEETS"
	head.add_theme_color_override("font_color", Color("9af0ff"))
	fleet_box.add_child(head)
	for team in [CubeDefs.TEAM_PLAYER, CubeDefs.TEAM_ENEMY]:
		var tag := Label.new()
		tag.text = "You" if team == CubeDefs.TEAM_PLAYER else "Enemy"
		tag.add_theme_color_override("font_color", Color("3ee0ff") if team == 0 else Color("ff4d6d"))
		fleet_box.add_child(tag)
		for s in grid.living(team):
			var line := Label.new()
			var acted := " · done" if bool(s["acted"]) and team == 0 else ""
			line.text = "%s  %d/%d%s" % [CubeDefs.SHIPS[s["kind"]]["name"], int(s["hp"]), int(s["max_hp"]), acted]
			fleet_box.add_child(line)


func show_banner(text: String, color: Color) -> void:
	banner.text = text
	banner.add_theme_color_override("font_color", color)
	banner.visible = true
