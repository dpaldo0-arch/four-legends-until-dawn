extends Control
## Cinematic animated Main Menu featuring all four legends poised against approaching zombie silhouettes.

var anim_time: float = 0.0
var bg_canvas: Control
var modal_host: PanelContainer
var modal_body: VBoxContainer
var modal_title: Label
var lbl_coins: Label
var zombies_bg: Array[Dictionary] = []

func _ready() -> void:
	AudioManager.play_music("menu")
	AudioManager.set_rain_ambience(false)
	for i in range(12):
		zombies_bg.append({
			"x": randf_range(20.0, 1260.0),
			"spd": randf_range(12.0, 26.0) * (1.0 if i % 2 == 0 else -1.0),
			"type": ["walker", "runner", "brute"][i % 3],
		})

	bg_canvas = Control.new()
	bg_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_canvas.draw.connect(_draw_backdrop)
	add_child(bg_canvas)

	_build_menu_ui()
	_build_modal_shell()

	if SceneFlow.open_panel_on_menu != "":
		var p: String = SceneFlow.open_panel_on_menu
		SceneFlow.open_panel_on_menu = ""
		_open_panel(p)

func _process(delta: float) -> void:
	anim_time += delta
	for z in zombies_bg:
		z["x"] = float(z["x"]) + float(z["spd"]) * delta
		if float(z["x"]) < -40.0:
			z["x"] = 1320.0
		elif float(z["x"]) > 1320.0:
			z["x"] = -40.0
	if bg_canvas != null:
		bg_canvas.queue_redraw()

func _draw_backdrop() -> void:
	var vp: Vector2 = bg_canvas.get_viewport_rect().size
	var ground_y: float = vp.y - 108.0
	# Smooth twilight sky gradient
	for i in range(64):
		var t: float = float(i) / 64.0
		var c: Color = Color(0.05, 0.08, 0.16).lerp(Color(0.56, 0.20, 0.18), t)
		bg_canvas.draw_rect(Rect2(0, t * ground_y, vp.x, ground_y / 64.0 + 2.0), c)

	# Rising horizon sun/moon glow
	bg_canvas.draw_circle(Vector2(vp.x * 0.66, ground_y - 40.0), 220.0, Color(1.0, 0.58, 0.22, 0.16))
	bg_canvas.draw_circle(Vector2(vp.x * 0.66, ground_y - 30.0), 102.0, Color(1.0, 0.72, 0.30, 0.40))

	# Distant ruined skyline silhouette
	var skyline_col := Color(0.07, 0.07, 0.11, 0.85)
	for i in range(22):
		var bx: float = float(i) * (vp.x / 20.0) - 20.0
		var bh: float = 70.0 + float((i * 53) % 150)
		bg_canvas.draw_rect(Rect2(bx, ground_y - bh, 56.0, bh), skyline_col)

	# Ground plane
	bg_canvas.draw_rect(Rect2(0, ground_y, vp.x, vp.y - ground_y), Color(0.08, 0.09, 0.12))
	bg_canvas.draw_line(Vector2(0, ground_y), Vector2(vp.x, ground_y), Color(0.38, 0.24, 0.18), 3.0)

	# Distant zombie silhouettes approaching
	for z in zombies_bg:
		var zx: float = float(z["x"])
		if absf(zx - vp.x * 0.66) < 250.0:
			continue
		StickmanRenderer.draw_zombie(bg_canvas, Vector2(zx, ground_y + 2.0), String(z["type"]), 1.0 if float(z["spd"]) > 0 else -1.0, anim_time, false, 0.0, 0.0)

	# All 4 legends standing together heroically in the right foreground
	var base_x: float = vp.x * 0.68
	var positions: Array = [
		["miko", base_x - 165.0, "sniper", 1.0],
		["dino", base_x - 55.0, "spear", 1.0],
		["ken", base_x + 55.0, "katana", -1.0],
		["jim", base_x + 170.0, "greatsword", -1.0],
	]
	for entry in positions:
		var wid: String = String(entry[0])
		var cosm: Dictionary = SaveManager.get_selected_cosmetic_colors(wid)
		StickmanRenderer.draw_warrior(
			bg_canvas, Vector2(float(entry[1]), ground_y + 8.0), wid, float(entry[3]),
			"idle", anim_time + float(entry[1]) * 0.01, String(entry[2]),
			cosm["band"] as Color, cosm["armor"] as Color, false, 0.0, false
		)

func _build_menu_ui() -> void:
	# Header title block (left-top)
	var header := VBoxContainer.new()
	header.position = Vector2(56, 40)
	header.add_theme_constant_override("separation", 6)
	add_child(header)

	var title := Label.new()
	title.text = "FOUR LEGENDS:\nUNTIL DAWN"
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04))
	title.add_theme_constant_override("outline_size", 7)
	header.add_child(title)

	var tag := Label.new()
	tag.text = "Four warriors. Endless zombies. One mission: survive until sunrise."
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	header.add_child(tag)

	# Coins & Progress pill (top-right)
	var stat_pill := PanelContainer.new()
	stat_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	stat_pill.offset_right = -28
	stat_pill.offset_left = -260
	stat_pill.offset_top = 24
	stat_pill.offset_bottom = 68
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.82)
	sb.border_color = Color(0.95, 0.78, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(10)
	stat_pill.add_theme_stylebox_override("panel", sb)
	add_child(stat_pill)

	lbl_coins = Label.new()
	lbl_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_coins.add_theme_font_size_override("font_size", 16)
	lbl_coins.add_theme_color_override("font_color", Color(1.0, 0.86, 0.26))
	stat_pill.add_child(lbl_coins)
	_refresh_coin_banner()

	# Menu buttons grid (left side so the 4 warriors stand clearly on the right!)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(56, 224)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)

	var items: Array = [
		["Continue", Color(0.94, 0.62, 0.14), func(): SceneFlow.start_campaign(int(SaveManager.data.get("current_night", 1)))],
		["New Campaign", Color(0.24, 0.56, 0.92), func(): _open_panel("campaign")],
		["Endless Tank Siege", Color(0.84, 0.24, 0.28), func(): SceneFlow.start_endless()],
		["Boss Mode", Color(0.62, 0.26, 0.78), func(): _open_panel("boss")],
		["Training", Color(0.20, 0.68, 0.64), func(): SceneFlow.start_training()],
		["Warriors", Color(0.26, 0.34, 0.46), func(): _open_panel("warriors")],
		["Upgrades", Color(0.26, 0.34, 0.46), func(): _open_panel("upgrades")],
		["Statistics", Color(0.26, 0.34, 0.46), func(): _open_panel("stats")],
		["Achievements", Color(0.26, 0.34, 0.46), func(): _open_panel("achievements")],
		["Settings", Color(0.26, 0.34, 0.46), func(): _open_panel("settings")],
		["Credits", Color(0.22, 0.26, 0.34), func(): _open_panel("credits")],
		["Exit", Color(0.32, 0.16, 0.18), func(): get_tree().quit()],
	]
	for it in items:
		var btn := Button.new()
		btn.text = String(it[0])
		btn.custom_minimum_size = Vector2(184, 48)
		btn.add_theme_font_size_override("font_size", 15)
		var bsb := StyleBoxFlat.new()
		var c: Color = it[1] as Color
		bsb.bg_color = c
		bsb.border_color = c.lightened(0.28)
		bsb.set_border_width_all(1)
		bsb.set_corner_radius_all(8)
		btn.add_theme_stylebox_override("normal", bsb)
		var bsb_h := bsb.duplicate() as StyleBoxFlat
		bsb_h.bg_color = c.lightened(0.14)
		btn.add_theme_stylebox_override("hover", bsb_h)
		btn.add_theme_color_override("font_color", Color.WHITE)
		var cb: Callable = it[2] as Callable
		btn.pressed.connect(cb)
		grid.add_child(btn)

func _refresh_coin_banner() -> void:
	if lbl_coins != null:
		lbl_coins.text = "COINS: $%d  |  NIGHT %d" % [int(SaveManager.data.get("coins", 0)), int(SaveManager.data.get("current_night", 1))]

func _build_modal_shell() -> void:
	modal_host = PanelContainer.new()
	modal_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_host.offset_left = 48
	modal_host.offset_right = -48
	modal_host.offset_top = 40
	modal_host.offset_bottom = -40
	modal_host.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.15, 0.96)
	sb.border_color = Color(0.95, 0.78, 0.28)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(18)
	modal_host.add_theme_stylebox_override("panel", sb)
	add_child(modal_host)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	modal_host.add_child(outer)

	var top := HBoxContainer.new()
	outer.add_child(top)
	modal_title = Label.new()
	modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_title.add_theme_font_size_override("font_size", 24)
	modal_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.34))
	top.add_child(modal_title)
	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(96, 38)
	close_btn.pressed.connect(func():
		modal_host.visible = false
		_refresh_coin_banner()
	)
	top.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	modal_body = VBoxContainer.new()
	modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	modal_body.add_theme_constant_override("separation", 10)
	scroll.add_child(modal_body)

func _clear_modal() -> void:
	for c in modal_body.get_children():
		c.queue_free()

func _open_panel(panel_id: String) -> void:
	_clear_modal()
	modal_host.visible = true
	CampScreens.populate(panel_id, modal_title, modal_body, func(): _refresh_coin_banner())
