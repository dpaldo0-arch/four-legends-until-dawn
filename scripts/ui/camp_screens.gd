class_name CampScreens
extends RefCounted
## Builds all camp sub-screens inside the main menu modal: Campaign (100 nights), Bosses, Warriors/Cosmetics, Upgrades, Stats, Achievements, Settings, Credits.

static func populate(panel_id: String, title_lbl: Label, body: VBoxContainer, on_change: Callable) -> void:
	match panel_id:
		"campaign":
			title_lbl.text = "CAMPAIGN — 100 NIGHTS"
			_build_campaign(body)
		"boss":
			title_lbl.text = "BOSS ARENA"
			_build_boss(body)
		"warriors":
			title_lbl.text = "WARRIORS & COSMETICS"
			_build_warriors(body, on_change)
		"upgrades":
			title_lbl.text = "UPGRADES & PROGRESSION CAMP"
			_build_upgrades(body, on_change)
		"stats":
			title_lbl.text = "STATISTICS & RECORDS"
			_build_stats(body)
		"achievements":
			title_lbl.text = "ACHIEVEMENTS"
			_build_achievements(body)
		"settings":
			title_lbl.text = "SETTINGS"
			_build_settings(body, on_change)
		"credits":
			title_lbl.text = "CREDITS"
			_build_credits(body)

static func _label(txt: String, col: Color = Color.WHITE, sz: int = 14) -> Label:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", sz)
	return l

static func _build_campaign(body: VBoxContainer) -> void:
	var highest: int = int(SaveManager.data.get("highest_night_completed", 0))
	body.add_child(_label("Select any unlocked night. Every 5th night features a Boss encounter. Every 10th night is a Blood Moon milestone!", Color(0.82, 0.88, 0.96), 14))
	var grid := GridContainer.new()
	grid.columns = 10
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	body.add_child(grid)
	for n in range(1, 101):
		var btn := Button.new()
		btn.text = "%d%s" % [n, "★" if n % 10 == 0 else ("!" if n % 5 == 0 else "")]
		btn.custom_minimum_size = Vector2(96, 46)
		var unlocked: bool = (n <= highest + 1)
		btn.disabled = not unlocked
		var night_n: int = n
		btn.pressed.connect(func(): SceneFlow.start_campaign(night_n))
		grid.add_child(btn)

static func _build_boss(body: VBoxContainer) -> void:
	var highest: int = int(SaveManager.data.get("highest_night_completed", 0))
	body.add_child(_label("Challenge giant zombie bosses in dedicated Blood Moon arenas. Unlock more through Campaign nights.", Color(0.95, 0.80, 0.78), 14))
	for bm in GameData.BOSS_ROSTER:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		body.add_child(row)
		var unlock_n: int = int(bm["unlock_night"])
		var unlocked: bool = highest + 1 >= unlock_n
		row.add_child(_label("%s  —  Arena: %s  (Unlocks Night %d)" % [String(bm["name"]), String(GameData.ENVIRONMENTS[String(bm["env"])]["name"]), unlock_n], Color.WHITE if unlocked else Color(0.55, 0.58, 0.62), 15))
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
		var btn := Button.new()
		btn.text = "FIGHT" if unlocked else "LOCKED"
		btn.disabled = not unlocked
		btn.custom_minimum_size = Vector2(110, 38)
		var bid: int = int(bm["id"])
		btn.pressed.connect(func(): SceneFlow.start_boss(bid))
		row.add_child(btn)

static func _build_warriors(body: VBoxContainer, on_change: Callable) -> void:
	var coins_lbl := _label("Available Coins: $%d" % int(SaveManager.data.get("coins", 0)), Color(1.0, 0.86, 0.25), 16)
	body.add_child(coins_lbl)
	for wid in GameData.WARRIOR_IDS:
		var m: Dictionary = GameData.WARRIORS[wid]
		var wp: Dictionary = SaveManager.data["warriors"][wid]
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 5)
		body.add_child(box)
		box.add_child(_label("%s — %s  (Lv.%d  |  HP: %d  |  Kills: %d)" % [String(m["name"]), String(m["title"]), int(wp["level"]), int(m["max_hp"]), int(wp["kills"])], m["color"] as Color, 17))
		box.add_child(_label("Signature: %s  |  Special: %s — %s  |  Ultimate: %s — %s" % [String(m["sig_name"]), String(m["special_name"]), String(m["special_desc"]), String(m["ultimate_name"]), String(m["ultimate_desc"])], Color(0.84, 0.88, 0.94), 13))

		var c_row := HBoxContainer.new()
		c_row.add_theme_constant_override("separation", 8)
		box.add_child(c_row)
		var unlocked: Array = wp.get("unlocked_cosmetics", ["default"])
		var selected: String = String(wp.get("selected_cosmetic", "default"))
		for c in m["cosmetics"]:
			var cid: String = String(c["id"])
			var btn := Button.new()
			if cid == selected:
				btn.text = "✓ " + String(c["name"])
				btn.disabled = true
			elif cid in unlocked:
				btn.text = "Equip " + String(c["name"])
			else:
				btn.text = "%s ($%d)" % [String(c["name"]), int(c["cost"])]
			btn.custom_minimum_size = Vector2(180, 34)
			btn.pressed.connect(func():
				if SaveManager.buy_or_select_cosmetic(wid, cid):
					AudioManager.play_sfx("pickup")
					on_change.call()
					for ch in body.get_children():
						ch.queue_free()
					_build_warriors(body, on_change)
			)
			c_row.add_child(btn)
		body.add_child(HSeparator.new())

static func _build_upgrades(body: VBoxContainer, on_change: Callable) -> void:
	body.add_child(_label("Available Coins: $%d  —  All upgrades are earned purely through gameplay." % int(SaveManager.data.get("coins", 0)), Color(1.0, 0.86, 0.25), 16))
	body.add_child(_label("SHARED TEAM UPGRADES", Color(0.55, 0.86, 1.0), 17))
	var t_grid := GridContainer.new()
	t_grid.columns = 2
	t_grid.add_theme_constant_override("h_separation", 12)
	t_grid.add_theme_constant_override("v_separation", 8)
	body.add_child(t_grid)
	for u in GameData.TEAM_UPGRADES:
		var sid: String = String(u["id"])
		var cur: int = SaveManager.get_team_upgrade_level(sid)
		var mx: int = int(u["max_lvl"])
		var cost: int = GameData.get_upgrade_cost(int(u["base_cost"]), cur)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(440, 42)
		btn.text = "%s  (Lv.%d/%d)  —  %s" % [String(u["name"]), cur, mx, ("MAX" if cur >= mx else "$%d" % cost)]
		btn.disabled = cur >= mx or int(SaveManager.data.get("coins", 0)) < cost
		btn.pressed.connect(func():
			if SaveManager.buy_team_upgrade(sid):
				AudioManager.play_sfx("pickup")
				on_change.call()
				for ch in body.get_children():
					ch.queue_free()
				_build_upgrades(body, on_change)
		)
		t_grid.add_child(btn)

	for wid in GameData.WARRIOR_IDS:
		body.add_child(HSeparator.new())
		var m: Dictionary = GameData.WARRIORS[wid]
		body.add_child(_label("%s — %s" % [String(m["name"]), String(m["title"])], m["color"] as Color, 17))
		var wg := GridContainer.new()
		wg.columns = 2
		wg.add_theme_constant_override("h_separation", 12)
		wg.add_theme_constant_override("v_separation", 6)
		body.add_child(wg)
		for u in GameData.WARRIOR_UPGRADES:
			var sid: String = String(u["id"])
			var cur: int = SaveManager.get_warrior_upgrade_level(wid, sid)
			var mx: int = int(u["max_lvl"])
			var cost: int = GameData.get_upgrade_cost(int(u["base_cost"]), cur)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(440, 38)
			btn.text = "%s  (Lv.%d/%d)  —  %s" % [String(u["name"]), cur, mx, ("MAX" if cur >= mx else "$%d" % cost)]
			btn.disabled = cur >= mx or int(SaveManager.data.get("coins", 0)) < cost
			btn.pressed.connect(func():
				if SaveManager.buy_warrior_upgrade(wid, sid):
					AudioManager.play_sfx("pickup")
					on_change.call()
					for ch in body.get_children():
						ch.queue_free()
					_build_upgrades(body, on_change)
			)
			wg.add_child(btn)

static func _build_stats(body: VBoxContainer) -> void:
	var d: Dictionary = SaveManager.data
	var fav_w: String = "DINO"
	var fav_k: int = -1
	for wid in GameData.WARRIOR_IDS:
		var k: int = int(d["warriors"][wid]["kills"])
		if k > fav_k:
			fav_k = k
			fav_w = String(GameData.WARRIORS[wid]["name"])
	var lines: Array[String] = [
		"Total Zombies Defeated: %d" % int(d.get("total_kills", 0)),
		"Total Nights Survived: %d" % int(d.get("total_nights_survived", 0)),
		"Highest Campaign Night Completed: %d / 100" % int(d.get("highest_night_completed", 0)),
		"Longest Endless Survival: %s (%d kills)" % [GameData.format_remaining(float(d.get("endless_best_seconds", 0.0))), int(d.get("endless_best_kills", 0))],
		"Total Boss Kills: %d" % int(d.get("boss_kills", 0)),
		"Total Headshots: %d" % int(d.get("total_headshots", 0)),
		"Total Melee Kills: %d" % int(d.get("total_melee_kills", 0)),
		"Total Revivals: %d" % int(d.get("total_revivals", 0)),
		"Total Coins Earned: $%d" % int(d.get("total_coins_earned", 0)),
		"Total Playtime: %.1f min" % (float(d.get("total_playtime_sec", 0.0)) / 60.0),
		"Favorite Warrior: %s" % fav_w,
	]
	for line in lines:
		body.add_child(_label(line, Color.WHITE, 15))
	body.add_child(HSeparator.new())
	body.add_child(_label("INDIVIDUAL WARRIOR STATS", Color(0.55, 0.86, 1.0), 16))
	for wid in GameData.WARRIOR_IDS:
		var wp: Dictionary = d["warriors"][wid]
		var col: Color = GameData.WARRIORS[wid]["color"] as Color
		body.add_child(_label("%s (Lv.%d) — Kills: %d | Headshots: %d | Melee: %d | Damage: %d | Revivals: %d | Nights: %d" % [
			String(GameData.WARRIORS[wid]["name"]), int(wp["level"]), int(wp["kills"]),
			int(wp["headshots"]), int(wp["melee_kills"]), int(wp["damage_dealt"]), int(wp["revivals"]), int(wp["nights_survived"])
		], col, 14))

static func _build_achievements(body: VBoxContainer) -> void:
	var ach: Dictionary = SaveManager.data.get("achievements", {})
	for a in GameData.ACHIEVEMENTS:
		var aid: String = String(a["id"])
		var done: bool = bool(ach.get(aid, false))
		var row := HBoxContainer.new()
		body.add_child(row)
		row.add_child(_label("%s %s — %s" % ["[UNLOCKED]" if done else "[LOCKED]", String(a["name"]), String(a["desc"])], Color(0.38, 0.94, 0.54) if done else Color(0.68, 0.72, 0.78), 15))

static func _build_settings(body: VBoxContainer, on_change: Callable) -> void:
	for s_info in [["music_vol", "Music Volume"], ["sfx_vol", "SFX Volume"], ["ambience_vol", "Ambience Volume"], ["sensitivity", "Joystick Sensitivity"], ["button_scale", "Touch Button Size"]]:
		var key: String = String(s_info[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		body.add_child(row)
		var l := _label(String(s_info[1]), Color.WHITE, 14)
		l.custom_minimum_size = Vector2(220, 0)
		row.add_child(l)
		var sl := HSlider.new()
		sl.min_value = 0.75 if key == "button_scale" else (0.5 if key == "sensitivity" else 0.0)
		sl.max_value = 1.35 if key == "button_scale" else (2.0 if key == "sensitivity" else 1.0)
		sl.step = 0.05
		sl.value = float(SaveManager.get_setting(key, 0.8))
		sl.custom_minimum_size = Vector2(320, 26)
		sl.value_changed.connect(func(v: float): SaveManager.set_setting(key, v))
		row.add_child(sl)

	for t_info in [["screen_shake", "Screen Shake"], ["slow_mo_finish", "Slow-Mo Boss Finishers"], ["auto_aim", "Automatic Aiming"], ["left_handed", "Left-Handed Controls"], ["vibration", "Vibration"]]:
		var key: String = String(t_info[0])
		var cb := CheckBox.new()
		cb.text = String(t_info[1])
		cb.button_pressed = bool(SaveManager.get_setting(key, true))
		cb.toggled.connect(func(v: bool): SaveManager.set_setting(key, v))
		body.add_child(cb)

	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 10)
	body.add_child(g_row)
	g_row.add_child(_label("Graphics Quality:", Color.WHITE, 14))
	for q in ["low", "medium", "high"]:
		var btn := Button.new()
		btn.text = q.to_upper()
		btn.custom_minimum_size = Vector2(96, 36)
		btn.pressed.connect(func(): SaveManager.set_setting("graphics_quality", q))
		g_row.add_child(btn)

	body.add_child(HSeparator.new())
	body.add_child(_label("Keyboard Controls (Windows): A/D or Arrows = Move | Space/W = Jump | Shift = Dodge | J = Fire | K = Melee | R = Reload | E = Special | F = Ultimate | Tab = Swap Weapon | 1-4/Q = Switch Warrior | Z/X/C/V = Commands | Esc = Pause", Color(0.75, 0.84, 0.94), 12))
	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 10)
	body.add_child(save_row)
	var b_exp := Button.new()
	b_exp.text = "Copy Save JSON to Clipboard"
	b_exp.pressed.connect(func(): DisplayServer.clipboard_set(SaveManager.export_save_string()))
	save_row.add_child(b_exp)
	var b_imp := Button.new()
	b_imp.text = "Import Save from Clipboard"
	b_imp.pressed.connect(func():
		if SaveManager.import_save_string(DisplayServer.clipboard_get()):
			AudioManager.play_sfx("pickup")
			on_change.call()
	)
	save_row.add_child(b_imp)

static func _build_credits(body: VBoxContainer) -> void:
	body.add_child(_label("FOUR LEGENDS: UNTIL DAWN — Version 1.0.0", Color(1.0, 0.86, 0.34), 20))
	body.add_child(_label("Original 2D stickman zombie survival game built with Godot 4.3 (GDScript).", Color.WHITE, 15))
	body.add_child(_label("All character art, procedural animations, audio synthesizer, sound effects, music loops, environments, and game code are 100% original and created specifically for this project.", Color(0.84, 0.88, 0.94), 14))
	body.add_child(_label("Engine License: Godot Engine (MIT License). Zero ads, zero subscriptions, zero microtransactions, 100% offline.", Color(0.72, 0.82, 0.92), 13))
