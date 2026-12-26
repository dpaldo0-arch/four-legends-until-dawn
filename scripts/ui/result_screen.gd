extends Control
## Sunrise Victory & Defeat results screen with per-warrior breakdown, rating, achievements, and navigation.

var anim_time: float = 0.0
var is_victory: bool = false
var bg: Control

func _ready() -> void:
	var res: Dictionary = SceneFlow.last_result
	is_victory = bool(res.get("victory", false))
	AudioManager.set_rain_ambience(false)
	AudioManager.play_music("menu")

	bg = Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.draw.connect(_draw_bg)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -380
	panel.offset_right = 380
	panel.offset_top = -255
	panel.offset_bottom = 175
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.90)
	sb.border_color = Color(1.0, 0.82, 0.28) if is_victory else Color(0.92, 0.26, 0.24)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "SUNRISE — VICTORY!" if is_victory else "OVERRUN — DEFEAT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34) if is_victory else Color(0.98, 0.34, 0.28))
	vb.add_child(title)

	var survivors: int = int(res.get("survivors", 0))
	var rating: String = "S" if (is_victory and survivors == 4) else ("A" if (is_victory and survivors >= 3) else ("B" if is_victory else "C"))
	var sub := Label.new()
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	if is_victory:
		sub.text = "Night %d Completed  |  Rating: %s  |  Kills: %d  |  Accuracy: %.0f%%  |  Coins: +$%d  |  XP: +%d" % [
			int(res.get("night", 1)), rating, int(res.get("total_kills", 0)), float(res.get("accuracy", 0.0)), int(res.get("coins_earned", 0)), int(res.get("xp_earned", 0))
		]
	else:
		sub.text = "Survived: %s  |  Kills: %d  |  Last Standing: %s  |  Rewards: +$%d  |  XP: +%d" % [
			GameData.format_remaining(float(res.get("elapsed_sec", 0.0))), int(res.get("total_kills", 0)), String(res.get("last_survivor", "DINO")), int(res.get("coins_earned", 0)), int(res.get("xp_earned", 0))
		]
	vb.add_child(sub)

	vb.add_child(HSeparator.new())
	var ws: Dictionary = res.get("warrior_stats", {})
	for wid in GameData.WARRIOR_IDS:
		var st: Dictionary = ws.get(wid, {})
		var l := Label.new()
		l.add_theme_color_override("font_color", GameData.WARRIORS[wid]["color"] as Color)
		l.add_theme_font_size_override("font_size", 14)
		l.text = "%s (%s)  —  Kills: %d  |  Dmg Dealt: %d  |  Dmg Taken: %d  |  Revivals: %d" % [
			String(GameData.WARRIORS[wid]["name"]), "SURVIVED" if bool(st.get("alive", false)) else "FALLEN",
			int(st.get("kills", 0)), int(st.get("damage_dealt", 0)), int(st.get("damage_taken", 0)), int(st.get("revivals", 0))
		]
		vb.add_child(l)

	var new_ach: Array = res.get("new_achievements", [])
	if not new_ach.is_empty():
		var al := Label.new()
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		al.add_theme_color_override("font_color", Color(0.38, 0.96, 0.56))
		al.text = "Achievements Unlocked: " + ", ".join(new_ach)
		vb.add_child(al)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(spacer)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	if is_victory and String(res.get("mode", "campaign")) == "campaign":
		var b_next := Button.new()
		b_next.text = "Next Night"
		b_next.custom_minimum_size = Vector2(180, 46)
		b_next.pressed.connect(func(): SceneFlow.start_campaign(mini(100, int(res.get("night", 1)) + 1)))
		btn_row.add_child(b_next)
	else:
		var b_retry := Button.new()
		b_retry.text = "Restart"
		b_retry.custom_minimum_size = Vector2(180, 46)
		b_retry.pressed.connect(func():
			var m: String = String(res.get("mode", "campaign"))
			if m == "endless": SceneFlow.start_endless()
			elif m == "boss": SceneFlow.start_boss(SceneFlow.boss_index)
			else: SceneFlow.start_campaign(int(res.get("night", 1)))
		)
		btn_row.add_child(b_retry)

	var b_up := Button.new()
	b_up.text = "Upgrades"
	b_up.custom_minimum_size = Vector2(160, 46)
	b_up.pressed.connect(func(): SceneFlow.go_to_menu("upgrades"))
	btn_row.add_child(b_up)

	var b_menu := Button.new()
	b_menu.text = "Main Menu"
	b_menu.custom_minimum_size = Vector2(160, 46)
	b_menu.pressed.connect(func(): SceneFlow.go_to_menu())
	btn_row.add_child(b_menu)

func _process(delta: float) -> void:
	anim_time += delta
	bg.queue_redraw()

func _draw_bg() -> void:
	var vp: Vector2 = bg.get_viewport_rect().size
	var top: Color = Color(0.24, 0.42, 0.68) if is_victory else Color(0.14, 0.05, 0.07)
	var bot: Color = Color(1.0, 0.72, 0.30) if is_victory else Color(0.32, 0.10, 0.12)
	for i in range(64):
		var t: float = float(i) / 64.0
		bg.draw_rect(Rect2(0, t * vp.y, vp.x, vp.y / 64.0 + 2.0), top.lerp(bot, t))
	if is_victory:
		bg.draw_circle(Vector2(vp.x * 0.5, vp.y - 40.0), 210.0, Color(1.0, 0.90, 0.48, 0.50))
		bg.draw_rect(Rect2(0, vp.y - 34.0, vp.x, 40.0), Color(0.24, 0.16, 0.08))
		var xs: Array[float] = [105.0, 215.0, vp.x - 215.0, vp.x - 105.0]
		for i in range(4):
			var wid: String = GameData.WARRIOR_IDS[i]
			var cosm: Dictionary = SaveManager.get_selected_cosmetic_colors(wid)
			StickmanRenderer.draw_warrior(bg, Vector2(xs[i], vp.y - 32.0), wid, 1.0 if i < 2 else -1.0, "victory", anim_time + float(i), String(GameData.WARRIORS[wid]["sig_weapon"]), cosm["band"] as Color, cosm["armor"] as Color)
