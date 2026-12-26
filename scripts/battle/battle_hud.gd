extends CanvasLayer
## Responsive landscape HUD with touch joystick, action buttons, 4 instant-switch portraits, tactical commands, boss bar, and pause overlay.

var battle: Node = null
var root_ctrl: Control
var overlay_draw: Control

# Top bar labels
var lbl_clock: Label
var lbl_rem: Label
var lbl_night: Label
var lbl_kills: Label
var lbl_coins: Label
var lbl_weapon: Label
var lbl_ammo: Label
var lbl_toast: Label
var boss_bar_panel: PanelContainer
var boss_name_lbl: Label
var boss_hp_bar: ProgressBar
var pause_overlay: PanelContainer
var btn_all_tanks: Button = null
var btn_merge_mech: Button = null
var btn_airstrike: Button = null

# Touch controls
var joy_center := Vector2(130, 560)
var joy_knob := Vector2(130, 560)
var joy_radius: float = 68.0
var joy_touch_id: int = -1
var fire_touch_id: int = -1
var melee_touch_id: int = -1
var tank_mg_touch_id: int = -1
var tank_cannon_touch_id: int = -1
var move_x: float = 0.0
var fire_held: bool = false
var melee_held: bool = false
var btn_rects: Dictionary = {}
var portrait_rects: Array[Rect2] = []
var cmd_rects: Dictionary = {}
var left_handed: bool = false
var btn_scale: float = 1.0
var sensitivity: float = 1.0

func _get_active_tank() -> AbramsTank:
	if battle == null:
		return null
	return battle.call("get_player_tank") as AbramsTank

func _is_in_mech() -> bool:
	return battle != null and bool(battle.get("mech_merged")) and battle.get("mech") != null

func _is_player_in_tank() -> bool:
	return _is_in_mech() or _get_active_tank() != null

func bind_battle(b: Node) -> void:
	battle = b
	left_handed = bool(SaveManager.get_setting("left_handed", false))
	btn_scale = clampf(float(SaveManager.get_setting("button_scale", 1.0)), 0.75, 1.35)
	sensitivity = clampf(float(SaveManager.get_setting("sensitivity", 1.0)), 0.5, 2.0)

	root_ctrl = Control.new()
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	overlay_draw = Control.new()
	overlay_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_draw.draw.connect(_draw_touch_hud)
	root_ctrl.add_child(overlay_draw)

	_build_top_bar()
	_build_boss_bar()
	_build_pause_menu()
	_compute_touch_layout()

func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 10
	bar.offset_right = -10
	bar.offset_top = 8
	bar.offset_bottom = 52
	bar.add_theme_constant_override("separation", 6)
	root_ctrl.add_child(bar)

	var left_box := _make_pill()
	bar.add_child(left_box)
	var l_row := HBoxContainer.new()
	l_row.add_theme_constant_override("separation", 8)
	left_box.add_child(l_row)
	lbl_night = _make_lbl("NIGHT 1", Color(1.0, 0.85, 0.34), 12)
	lbl_clock = _make_lbl("8:00 PM", Color.WHITE, 13)
	lbl_rem = _make_lbl("10:00 LEFT", Color(0.65, 0.86, 1.0), 11)
	l_row.add_child(lbl_night)
	l_row.add_child(lbl_clock)
	l_row.add_child(lbl_rem)

	# Tactical Command Buttons + ALL TANKS + MERGE MECH + AIRSTRIKE!
	var cmd_box := HBoxContainer.new()
	cmd_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd_box.alignment = BoxContainer.ALIGNMENT_CENTER
	cmd_box.add_theme_constant_override("separation", 4)
	bar.add_child(cmd_box)
	for entry in [["follow", "FOLLOW"], ["hold", "HOLD"], ["attack", "ATTACK"], ["regroup", "REGROUP"]]:
		var btn := Button.new()
		btn.text = entry[1]
		btn.custom_minimum_size = Vector2(56, 34)
		btn.add_theme_font_size_override("font_size", 10)
		var c_id: String = entry[0]
		btn.pressed.connect(func(): battle.call("apply_command", c_id))
		cmd_box.add_child(btn)

	var ts_arr: Variant = battle.get("tanks") if battle != null else []
	if ts_arr is Array and not (ts_arr as Array).is_empty():
		btn_all_tanks = Button.new()
		btn_all_tanks.text = "ALL TANKS"
		btn_all_tanks.custom_minimum_size = Vector2(76, 34)
		btn_all_tanks.add_theme_font_size_override("font_size", 10)
		var tb_sb := StyleBoxFlat.new()
		tb_sb.bg_color = Color(0.32, 0.24, 0.08, 0.94)
		tb_sb.border_color = Color(1.0, 0.82, 0.24)
		tb_sb.set_border_width_all(2)
		tb_sb.set_corner_radius_all(6)
		btn_all_tanks.add_theme_stylebox_override("normal", tb_sb)
		btn_all_tanks.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
		btn_all_tanks.pressed.connect(func():
			battle.call("board_all_tanks")
			_compute_touch_layout()
			overlay_draw.queue_redraw()
		)
		cmd_box.add_child(btn_all_tanks)

		btn_merge_mech = Button.new()
		btn_merge_mech.text = "MERGE MECH"
		btn_merge_mech.custom_minimum_size = Vector2(92, 34)
		btn_merge_mech.add_theme_font_size_override("font_size", 10)
		var mm_sb := StyleBoxFlat.new()
		mm_sb.bg_color = Color(0.08, 0.26, 0.34, 0.96)
		mm_sb.border_color = Color(0.28, 0.96, 1.0)
		mm_sb.set_border_width_all(2)
		mm_sb.set_corner_radius_all(6)
		btn_merge_mech.add_theme_stylebox_override("normal", mm_sb)
		btn_merge_mech.add_theme_color_override("font_color", Color(0.62, 0.98, 1.0))
		btn_merge_mech.pressed.connect(func():
			battle.call("toggle_merge_mech")
			_compute_touch_layout()
			overlay_draw.queue_redraw()
		)
		cmd_box.add_child(btn_merge_mech)

		btn_airstrike = Button.new()
		btn_airstrike.text = "AIRSTRIKE"
		btn_airstrike.custom_minimum_size = Vector2(78, 34)
		btn_airstrike.add_theme_font_size_override("font_size", 10)
		var air_sb := StyleBoxFlat.new()
		air_sb.bg_color = Color(0.38, 0.14, 0.08, 0.95)
		air_sb.border_color = Color(1.0, 0.45, 0.22)
		air_sb.set_border_width_all(2)
		air_sb.set_corner_radius_all(6)
		btn_airstrike.add_theme_stylebox_override("normal", air_sb)
		btn_airstrike.add_theme_color_override("font_color", Color(1.0, 0.86, 0.56))
		btn_airstrike.pressed.connect(func(): battle.call("trigger_airstrike"))
		cmd_box.add_child(btn_airstrike)

	var right_box := _make_pill()
	bar.add_child(right_box)
	var r_row := HBoxContainer.new()
	r_row.add_theme_constant_override("separation", 8)
	right_box.add_child(r_row)
	lbl_kills = _make_lbl("KILLS 0", Color(0.98, 0.42, 0.38), 12)
	lbl_coins = _make_lbl("$0", Color(1.0, 0.86, 0.22), 14)
	lbl_weapon = _make_lbl("SPEAR", Color(0.75, 0.90, 1.0), 13)
	lbl_ammo = _make_lbl("∞", Color.WHITE, 13)
	r_row.add_child(lbl_kills)
	r_row.add_child(lbl_coins)
	r_row.add_child(lbl_weapon)
	r_row.add_child(lbl_ammo)

	var pause_btn := Button.new()
	pause_btn.text = "||"
	pause_btn.custom_minimum_size = Vector2(44, 38)
	pause_btn.pressed.connect(func(): battle.call("toggle_pause"))
	bar.add_child(pause_btn)

	lbl_toast = Label.new()
	lbl_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lbl_toast.offset_top = 118
	lbl_toast.offset_left = -360
	lbl_toast.offset_right = 360
	lbl_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_toast.add_theme_font_size_override("font_size", 20)
	lbl_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl_toast.add_theme_constant_override("outline_size", 5)
	root_ctrl.add_child(lbl_toast)

func _build_boss_bar() -> void:
	boss_bar_panel = _make_pill()
	boss_bar_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_bar_panel.offset_top = 56
	boss_bar_panel.offset_left = -220
	boss_bar_panel.offset_right = 220
	boss_bar_panel.visible = false
	root_ctrl.add_child(boss_bar_panel)
	var vb := VBoxContainer.new()
	boss_bar_panel.add_child(vb)
	boss_name_lbl = _make_lbl("BOSS", Color(1.0, 0.35, 0.25), 13)
	boss_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.custom_minimum_size = Vector2(400, 14)
	boss_hp_bar.show_percentage = false
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.14, 0.08, 0.10)
	bg_sb.set_corner_radius_all(4)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.92, 0.22, 0.18)
	fill_sb.set_corner_radius_all(4)
	boss_hp_bar.add_theme_stylebox_override("background", bg_sb)
	boss_hp_bar.add_theme_stylebox_override("fill", fill_sb)
	vb.add_child(boss_name_lbl)
	vb.add_child(boss_hp_bar)

func _build_pause_menu() -> void:
	pause_overlay = PanelContainer.new()
	pause_overlay.set_anchors_preset(Control.PRESET_CENTER)
	pause_overlay.offset_left = -190
	pause_overlay.offset_right = 190
	pause_overlay.offset_top = -150
	pause_overlay.offset_bottom = 150
	pause_overlay.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.94)
	sb.border_color = Color(0.95, 0.76, 0.24)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(20)
	pause_overlay.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(pause_overlay)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	pause_overlay.add_child(vb)
	var title := _make_lbl("PAUSED", Color(1.0, 0.85, 0.32), 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var b_resume := Button.new()
	b_resume.text = "Resume Battle"
	b_resume.custom_minimum_size = Vector2(0, 44)
	b_resume.pressed.connect(func(): battle.call("toggle_pause"))
	vb.add_child(b_resume)

	var b_restart := Button.new()
	b_restart.text = "Restart"
	b_restart.custom_minimum_size = Vector2(0, 44)
	b_restart.pressed.connect(func(): get_tree().reload_current_scene())
	vb.add_child(b_restart)

	var b_menu := Button.new()
	b_menu.text = "Return to Main Menu"
	b_menu.custom_minimum_size = Vector2(0, 44)
	b_menu.pressed.connect(func(): SceneFlow.go_to_menu())
	vb.add_child(b_menu)

func set_paused_ui(paused: bool) -> void:
	pause_overlay.visible = paused

func _make_pill() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.78)
	sb.border_color = Color(0.28, 0.36, 0.48, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(7)
	pc.add_theme_stylebox_override("panel", sb)
	return pc

func _make_lbl(txt: String, col: Color, sz: int) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", sz)
	return l

func _compute_touch_layout() -> void:
	var vp: Vector2 = root_ctrl.get_viewport_rect().size
	if vp.x < 100:
		vp = Vector2(1280, 720)
	var sc: float = btn_scale
	joy_center = Vector2(vp.x - 130.0 if left_handed else 130.0, vp.y - 125.0)
	if joy_touch_id == -1:
		joy_knob = joy_center

	var ax: float = 120.0 if left_handed else vp.x - 105.0
	var dir: float = 1.0 if left_handed else -1.0
	var in_tank: bool = _is_player_in_tank()

	if in_tank:
		# DEDICATED M1 ABRAMS TANK CONTROL DECK (clean, large, unmistakable!)
		btn_rects = {
			"tank_mg": Rect2(ax - 54 * sc, vp.y - 148 * sc, 108 * sc, 108 * sc),
			"tank_cannon": Rect2(ax + dir * 138 * sc - 48 * sc, vp.y - 142 * sc, 96 * sc, 96 * sc),
			"tank_exit": Rect2(ax + dir * 68 * sc - 36 * sc, vp.y - 252 * sc, 72 * sc, 72 * sc),
		}
	else:
		# On-foot warrior action controls
		btn_rects = {
			"fire": Rect2(ax - 44 * sc, vp.y - 140 * sc, 88 * sc, 88 * sc),
			"melee": Rect2(ax + dir * 98 * sc - 36 * sc, vp.y - 128 * sc, 72 * sc, 72 * sc),
			"jump": Rect2(ax + dir * 18 * sc - 31 * sc, vp.y - 226 * sc, 62 * sc, 62 * sc),
			"dodge": Rect2(ax + dir * 98 * sc - 29 * sc, vp.y - 216 * sc, 58 * sc, 58 * sc),
			"reload": Rect2(ax + dir * 182 * sc - 28 * sc, vp.y - 122 * sc, 56 * sc, 56 * sc),
			"special": Rect2(ax + dir * 176 * sc - 31 * sc, vp.y - 208 * sc, 62 * sc, 62 * sc),
			"ultimate": Rect2(ax + dir * 252 * sc - 32 * sc, vp.y - 188 * sc, 64 * sc, 64 * sc),
			"weapon": Rect2(ax + dir * 252 * sc - 29 * sc, vp.y - 108 * sc, 58 * sc, 58 * sc),
		}
		if battle != null and battle.get("tank") != null:
			btn_rects["tank_enter"] = Rect2(ax + dir * 182 * sc - 38 * sc, vp.y - 294 * sc, 76 * sc, 68 * sc)

	# Bottom-center 4 warrior switch portraits
	portrait_rects.clear()
	var pw: float = 104.0
	var ph: float = 72.0
	var gap: float = 10.0
	var total_w: float = pw * 4.0 + gap * 3.0
	var start_x: float = (vp.x - total_w) * 0.5
	for i in range(4):
		portrait_rects.append(Rect2(start_x + i * (pw + gap), vp.y - ph - 12.0, pw, ph))

func _input(event: InputEvent) -> void:
	if battle == null or bool(battle.get("is_paused")):
		return
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		_handle_pointer(ev.index, ev.position, ev.pressed, false)
	elif event is InputEventScreenDrag:
		var ev := event as InputEventScreenDrag
		_handle_pointer(ev.index, ev.position, true, true)
	elif event is InputEventMouseButton:
		var ev := event as InputEventMouseButton
		# CRITICAL ANDROID FIX: ignore touch-emulated mouse events so buttons never double-fire (ENTER then instant EXIT!)
		if ev.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_handle_pointer(99, ev.position, ev.pressed, false)
	elif event is InputEventMouseMotion:
		var ev := event as InputEventMouseMotion
		if ev.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if joy_touch_id == 99 or tank_mg_touch_id == 99 or fire_touch_id == 99:
			_handle_pointer(99, ev.position, true, true)

func _handle_pointer(id: int, pos: Vector2, pressed: bool, is_drag: bool) -> void:
	# Release handling (true multi-touch safe!)
	if not pressed:
		if id == joy_touch_id:
			joy_touch_id = -1
			joy_knob = joy_center
			move_x = 0.0
		if id == fire_touch_id:
			fire_touch_id = -1
			fire_held = false
		if id == melee_touch_id:
			melee_touch_id = -1
			melee_held = false
		if id == tank_mg_touch_id:
			tank_mg_touch_id = -1
			battle.set("tank_mg_held", false)
		if id == tank_cannon_touch_id:
			tank_cannon_touch_id = -1
			battle.set("tank_cannon_held", false)
		return

	# Portrait taps
	if not is_drag:
		for i in range(portrait_rects.size()):
			if portrait_rects[i].has_point(pos):
				battle.call("switch_warrior", i)
				_compute_touch_layout()
				overlay_draw.queue_redraw()
				return

	# Joystick handling
	if not is_drag and pos.distance_to(joy_center) <= joy_radius * 1.48 and joy_touch_id == -1:
		joy_touch_id = id
	if id == joy_touch_id:
		var delta: Vector2 = pos - joy_center
		if delta.length() > joy_radius:
			delta = delta.normalized() * joy_radius
		joy_knob = joy_center + delta
		move_x = clampf((delta.x / joy_radius) * sensitivity, -1.0, 1.0)
		return

	# Action buttons (generous +12px touch slop around each circle!)
	var p: WarriorEntity = battle.call("get_active_warrior")
	if p == null:
		return
	var slop: float = 12.0
	for key in btn_rects.keys():
		var r: Rect2 = (btn_rects[key] as Rect2).grow(slop)
		if r.has_point(pos):
			match key:
				"tank_mg":
					tank_mg_touch_id = id
					battle.set("tank_mg_held", true)
					if not is_drag:
						battle.set("want_tank_mg_tap", true)
				"tank_cannon":
					tank_cannon_touch_id = id
					battle.set("tank_cannon_held", true)
					if not is_drag:
						battle.set("want_tank_cannon", true)
				"tank_exit", "tank_enter":
					if not is_drag:
						if _is_in_mech():
							battle.call("split_tanks")
						else:
							battle.call("toggle_tank")
						fire_held = false
						melee_held = false
						fire_touch_id = -1
						melee_touch_id = -1
						tank_mg_touch_id = -1
						tank_cannon_touch_id = -1
						_compute_touch_layout()
						overlay_draw.queue_redraw()
				"fire":
					fire_touch_id = id
					fire_held = true
				"melee":
					melee_touch_id = id
					melee_held = true
				"jump":
					if not is_drag: p.input_jump = true
				"dodge":
					if not is_drag: p.input_dodge = true
				"reload":
					if not is_drag: p.input_reload = true
				"special":
					if not is_drag: p.input_special = true
				"ultimate":
					if not is_drag: p.input_ultimate = true
				"weapon":
					if not is_drag: p.cycle_weapon(1)
			return

	# Also allow tapping directly on ANY free tank in world space to enter it!
	if not is_drag and not _is_player_in_tank():
		var el: Node2D = battle.get("entities_layer") as Node2D
		var ts_var: Variant = battle.get("tanks")
		if el != null and ts_var is Array:
			for tk_item in (ts_var as Array):
				var tk: AbramsTank = tk_item as AbramsTank
				if tk == null or tk.is_occupied():
					continue
				var tank_screen_pos := Vector2(tk.position.x + el.position.x, tk.position.y - 45.0)
				if pos.distance_to(tank_screen_pos) <= 95.0:
					if tk.try_enter(p, true):
						battle.set("tank", tk)
						fire_held = false
						melee_held = false
						fire_touch_id = -1
						melee_touch_id = -1
						_compute_touch_layout()
						overlay_draw.queue_redraw()
					break

func get_touch_move_x() -> float:
	return move_x

func is_touch_fire_held() -> bool:
	return fire_held

func is_touch_melee_held() -> bool:
	return melee_held

func refresh_hud() -> void:
	if battle == null:
		return
	var elapsed: float = float(battle.get("elapsed_sec"))
	var dur: float = float(battle.get("night_duration"))
	var mode_s: String = String(battle.get("mode"))
	var prog: float = clampf(elapsed / dur, 0.0, 1.0) if mode_s == "campaign" else clampf(fmod(elapsed, 600.0) / 600.0, 0.0, 1.0)

	if mode_s == "campaign":
		lbl_night.text = "NIGHT %d" % int(battle.get("night_number"))
		lbl_clock.text = GameData.format_clock(prog)
		lbl_rem.text = "%s TO DAWN" % GameData.format_remaining(dur - elapsed)
	elif mode_s == "endless":
		var w_num: int = int(battle.get("wave_number"))
		var w_tot: int = int(battle.get("wave_total"))
		var w_kill: int = int(battle.get("wave_killed"))
		var left_n: int = maxi(0, w_tot - w_kill)
		var dist_m: int = maxi(0, int(round(float(battle.call("get_front_x")) / 10.0)))
		lbl_night.text = "W%d LV.%d" % [w_num, w_num]
		lbl_clock.text = "%d LEFT" % left_n
		lbl_rem.text = "%dm →" % dist_m
	elif mode_s == "boss":
		lbl_night.text = "BOSS ARENA"
		lbl_clock.text = GameData.format_remaining(elapsed)
		lbl_rem.text = "FIGHT!"
	else:
		lbl_night.text = "TRAINING"
		lbl_clock.text = "4 TANKS"
		lbl_rem.text = ""

	if btn_all_tanks != null:
		var all_in: bool = bool(battle.call("all_alive_in_tanks"))
		btn_all_tanks.text = "EXIT ALL" if all_in else "ALL TANKS"
	if btn_merge_mech != null:
		btn_merge_mech.text = "SPLIT" if _is_in_mech() else "MERGE MECH"
	if btn_airstrike != null:
		var acd: float = float(battle.get("airstrike_cd"))
		btn_airstrike.text = "AIR %.0fs" % ceil(acd) if acd > 0.05 else "AIRSTRIKE"

	lbl_kills.text = "KILLS %d" % int(battle.get("total_kills"))
	lbl_coins.text = "$%d" % int(battle.get("coins_collected"))

	var p: WarriorEntity = battle.call("get_active_warrior")
	var in_mech: bool = _is_in_mech()
	var tank_obj: AbramsTank = _get_active_tank()
	if in_mech:
		var m_obj: OmegaMech = battle.get("mech") as OmegaMech
		lbl_weapon.text = "OMEGA LV.%d" % m_obj.mech_level
		lbl_ammo.text = "SMG ∞ | %d/%d" % [m_obj.mega_shots, m_obj.max_mega_shots]
	elif tank_obj != null:
		lbl_weapon.text = "%s LV.%d" % [tank_obj.short_name, tank_obj.tank_level]
		lbl_ammo.text = "MG ∞ | %d/%d" % [tank_obj.cannon_shots, tank_obj.max_cannon_shots]
	elif p != null:
		lbl_weapon.text = String(GameData.WEAPONS[p.get_current_weapon()]["name"]).to_upper()
		lbl_ammo.text = "RELOAD..." if p.is_reloading else p.get_ammo_display()

	var t_timer: float = float(battle.get("toast_timer"))
	if t_timer > 0.0:
		lbl_toast.text = String(battle.get("toast_text"))
		var tc: Color = battle.get("toast_color") as Color
		tc.a = clampf(t_timer, 0.0, 1.0)
		lbl_toast.add_theme_color_override("font_color", tc)
	else:
		lbl_toast.text = ""

	var boss: ZombieEntity = battle.call("get_active_boss")
	if boss != null:
		boss_bar_panel.visible = true
		boss_name_lbl.text = "%s  (%d / %d)" % [boss.boss_name.to_upper(), int(ceil(boss.hp)), int(round(boss.max_hp))]
		boss_hp_bar.max_value = boss.max_hp
		boss_hp_bar.value = boss.hp
	else:
		boss_bar_panel.visible = false

	_compute_touch_layout()
	overlay_draw.queue_redraw()

func _draw_touch_hud() -> void:
	if battle == null:
		return
	var font: Font = ThemeDB.fallback_font
	var p: WarriorEntity = battle.call("get_active_warrior")
	var in_mech: bool = _is_in_mech()
	var m_obj: OmegaMech = battle.get("mech") as OmegaMech if in_mech else null
	var tank_obj: AbramsTank = _get_active_tank() if not in_mech else null
	var in_tank: bool = in_mech or tank_obj != null
	if in_tank != btn_rects.has("tank_mg"):
		_compute_touch_layout()
	var c_left: int = m_obj.mega_shots if in_mech else (tank_obj.cannon_shots if tank_obj != null else 0)
	var c_max: int = m_obj.max_mega_shots if in_mech else (tank_obj.max_cannon_shots if tank_obj != null else 10)
	var cyan := Color(0.28, 0.96, 1.0)

	# Draw virtual joystick
	overlay_draw.draw_circle(joy_center, joy_radius, Color(0.06, 0.09, 0.14, 0.48))
	var j_ring: Color = cyan if in_mech else (Color(0.95, 0.78, 0.30, 0.80) if in_tank else Color(0.68, 0.78, 0.90, 0.55))
	var j_knob: Color = Color(0.55, 0.98, 1.0, 0.82) if in_mech else (Color(0.95, 0.82, 0.42, 0.75) if in_tank else Color(0.88, 0.92, 0.98, 0.65))
	overlay_draw.draw_arc(joy_center, joy_radius, 0.0, TAU, 24, j_ring, 3.2 if in_tank else 2.5)
	overlay_draw.draw_circle(joy_knob, 26.0, j_knob)
	if in_tank:
		var drive_lbl: String = "◄ OMEGA MECH LV.%d ►" % m_obj.mech_level if in_mech else "◄ %s LV.%d ►" % [tank_obj.display_name, tank_obj.tank_level]
		overlay_draw.draw_string(font, Vector2(joy_center.x - joy_radius - 28.0, joy_center.y - joy_radius - 10), drive_lbl, HORIZONTAL_ALIGNMENT_CENTER, (joy_radius + 28.0) * 2.0, 12, cyan if in_mech else Color(1.0, 0.86, 0.34))

	if in_tank:
		var r_mg: Rect2 = btn_rects["tank_mg"]
		var r_can: Rect2 = btn_rects["tank_cannon"]
		var r_exit: Rect2 = btn_rects["tank_exit"]

		# Primary giant MG / SUPER MG ∞ button
		var mg_held: bool = bool(battle.get("tank_mg_held"))
		overlay_draw.draw_circle(r_mg.get_center(), r_mg.size.x * 0.5, (Color(0.08, 0.34, 0.42, 0.88) if in_mech else Color(0.45, 0.14, 0.10, 0.82)) if mg_held else Color(0.06, 0.09, 0.14, 0.72))
		overlay_draw.draw_arc(r_mg.get_center(), r_mg.size.x * 0.5 - 2.0, 0.0, TAU, 28, cyan if in_mech else Color(1.0, 0.45, 0.25), 4.5 if in_mech else 4.0)
		overlay_draw.draw_string(font, Vector2(r_mg.position.x, r_mg.get_center().y - 3), "SUPER MG ∞" if in_mech else "MG ∞", HORIZONTAL_ALIGNMENT_CENTER, r_mg.size.x, 12 if in_mech else 16, Color.WHITE)
		overlay_draw.draw_string(font, Vector2(r_mg.position.x, r_mg.get_center().y + 15), "QUAD STORM" if in_mech else "HOLD FIRE", HORIZONTAL_ALIGNMENT_CENTER, r_mg.size.x, 9, cyan if in_mech else Color(1.0, 0.86, 0.55))

		# Secondary giant Cannon / MEGA BEAM button
		var has_shells: bool = c_left > 0
		var can_held: bool = bool(battle.get("tank_cannon_held"))
		var can_col: Color = cyan if in_mech else (tank_obj.get_spec()["cannon_color"] as Color)
		overlay_draw.draw_circle(r_can.get_center(), r_can.size.x * 0.5, Color(0.48, 0.32, 0.08, 0.82) if (can_held and has_shells) else Color(0.06, 0.09, 0.14, 0.72))
		overlay_draw.draw_arc(r_can.get_center(), r_can.size.x * 0.5 - 2.0, 0.0, TAU, 28, can_col if has_shells else Color(0.55, 0.25, 0.25, 0.6), 4.0)
		overlay_draw.draw_string(font, Vector2(r_can.position.x, r_can.get_center().y - 3), ("OMEGA" if in_mech else "CANNON") if has_shells else "EMPTY", HORIZONTAL_ALIGNMENT_CENTER, r_can.size.x, 13, Color.WHITE if has_shells else Color(0.95, 0.48, 0.42))
		overlay_draw.draw_string(font, Vector2(r_can.position.x, r_can.get_center().y + 15), "%d / %d" % [c_left, c_max], HORIZONTAL_ALIGNMENT_CENTER, r_can.size.x, 11, can_col if has_shells else Color(0.75, 0.55, 0.55))

		# EXIT / SPLIT button
		overlay_draw.draw_circle(r_exit.get_center(), r_exit.size.x * 0.5, Color(0.10, 0.22, 0.28, 0.84) if in_mech else Color(0.14, 0.18, 0.26, 0.78))
		overlay_draw.draw_arc(r_exit.get_center(), r_exit.size.x * 0.5 - 2.0, 0.0, TAU, 24, cyan if in_mech else Color(0.85, 0.88, 0.94), 3.0)
		overlay_draw.draw_string(font, Vector2(r_exit.position.x, r_exit.get_center().y + 4), "SPLIT" if in_mech else "EXIT", HORIZONTAL_ALIGNMENT_CENTER, r_exit.size.x, 12, Color.WHITE)
	else:
		# On-foot action buttons
		var labels: Dictionary = {
			"fire": "FIRE", "melee": "MELEE", "jump": "JUMP", "dodge": "DODGE",
			"reload": "RLD", "special": "SPEC", "ultimate": "ULT", "weapon": "SWAP",
			"tank_enter": "TANK",
		}
		var colors: Dictionary = {
			"fire": Color(0.95, 0.34, 0.24), "melee": Color(0.96, 0.68, 0.20),
			"jump": Color(0.32, 0.76, 0.96), "dodge": Color(0.35, 0.90, 0.74),
			"reload": Color(0.65, 0.72, 0.82), "special": Color(0.45, 0.62, 1.0),
			"ultimate": Color(0.96, 0.42, 0.92), "weapon": Color(0.82, 0.86, 0.90),
			"tank_enter": Color(1.0, 0.82, 0.24),
		}
		for k in btn_rects.keys():
			var r: Rect2 = btn_rects[k]
			var c := r.get_center()
			var rad: float = minf(r.size.x, r.size.y) * 0.5
			var col: Color = colors[k] as Color
			var cd_frac: float = 0.0
			if p != null:
				if k == "special":
					cd_frac = clampf(p.special_cd_timer / maxf(0.1, float(GameData.WARRIORS[p.wid]["special_cd"])), 0.0, 1.0)
				elif k == "ultimate":
					cd_frac = clampf(p.ultimate_cd_timer / maxf(0.1, float(GameData.WARRIORS[p.wid]["ultimate_cd"])), 0.0, 1.0)
			if k == "tank_enter":
				overlay_draw.draw_rect(r, Color(0.24, 0.20, 0.10, 0.88))
				overlay_draw.draw_rect(r, col, false, 3.0)
				overlay_draw.draw_string(font, Vector2(r.position.x, c.y - 3), "TANK", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, col)
				overlay_draw.draw_string(font, Vector2(r.position.x, c.y + 13), "ENTER", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 10, Color.WHITE)
			else:
				overlay_draw.draw_circle(c, rad, Color(0.06, 0.09, 0.14, 0.58))
				overlay_draw.draw_arc(c, rad - 2.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.90 if cd_frac <= 0.0 else 0.30), 3.0)
				if cd_frac > 0.0 and cd_frac < 0.99:
					overlay_draw.draw_arc(c, rad - 5.0, -PI * 0.5, -PI * 0.5 + TAU * cd_frac, 20, Color(1, 1, 1, 0.5), 4.0)
				var txt: String = String(labels[k])
				overlay_draw.draw_string(font, Vector2(c.x - rad, c.y + 4), txt, HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, 11, Color.WHITE)

	# Draw 4 character switch portraits at bottom center (shows MECH or tank badge!)
	var ws: Array = battle.get("warriors")
	for i in range(mini(4, ws.size())):
		var w: WarriorEntity = ws[i] as WarriorEntity
		var pr: Rect2 = portrait_rects[i]
		var meta: Dictionary = GameData.WARRIORS[w.wid]
		var wt: AbramsTank = battle.call("get_tank_for_warrior", w) as AbramsTank
		var bg := Color(0.08, 0.12, 0.20, 0.88) if w.is_player else Color(0.05, 0.08, 0.14, 0.78)
		var border: Color = cyan if (in_mech and not w.is_dead) else (w.band_color if w.is_player else (Color(0.95, 0.78, 0.28, 0.85) if wt != null else Color(0.32, 0.38, 0.48, 0.85)))
		if w.is_downed:
			border = Color(1.0, 0.68, 0.18)
		elif w.is_dead:
			bg = Color(0.12, 0.06, 0.06, 0.72)
			border = Color(0.55, 0.18, 0.18)
		overlay_draw.draw_rect(pr, bg)
		overlay_draw.draw_rect(pr, border, false, 3.0 if (w.is_player or in_mech) else 1.5)

		# Name & Status / MECH / Tank badge
		var status: String = "DEAD" if w.is_dead else ("DOWN %ds" % int(ceil(w.downed_timer)) if w.is_downed else ("MECH L%d" % m_obj.mech_level if in_mech else (wt.short_name + " L%d" % wt.tank_level if wt != null else ("LOW" if w.hp < w.max_hp * 0.35 else "OK"))))
		var status_col: Color = Color(0.95, 0.30, 0.25) if (w.is_dead or status == "LOW") else (Color(1.0, 0.75, 0.2) if w.is_downed else (cyan if in_mech else (Color(1.0, 0.88, 0.36) if wt != null else Color(0.35, 0.92, 0.52))))
		overlay_draw.draw_string(font, pr.position + Vector2(8, 17), "%d %s" % [i + 1, String(meta["name"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, w.band_color)
		overlay_draw.draw_string(font, pr.position + Vector2(8, 32), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, status_col)

		# HP Bar
		var hb := Rect2(pr.position + Vector2(8, 40), Vector2(pr.size.x - 16, 8))
		overlay_draw.draw_rect(hb, Color(0.16, 0.18, 0.22))
		if not w.is_dead:
			var frac: float = clampf(w.hp / w.max_hp, 0.0, 1.0)
			overlay_draw.draw_rect(Rect2(hb.position, Vector2(hb.size.x * frac, hb.size.y)), Color(0.28, 0.88, 0.45) if frac > 0.35 else Color(0.95, 0.30, 0.24))

		# Ability cooldown bar
		var cd_max: float = float(meta["special_cd"])
		var ready_frac: float = 1.0 - clampf(w.special_cd_timer / maxf(0.1, cd_max), 0.0, 1.0)
		var cb := Rect2(pr.position + Vector2(8, 53), Vector2(pr.size.x - 16, 6))
		overlay_draw.draw_rect(cb, Color(0.14, 0.16, 0.20))
		overlay_draw.draw_rect(Rect2(cb.position, Vector2(cb.size.x * ready_frac, cb.size.y)), cyan if in_mech else (Color(0.45, 0.72, 1.0) if ready_frac >= 0.99 else Color(0.35, 0.45, 0.65)))
