extends Node
## Comprehensive automated headless test suite running inside real Godot 4.3 with all Autoloads active.

var passed: int = 0
var failed: int = 0

func _check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		passed += 1
		print("[PASS] ", name)
	else:
		failed += 1
		printerr("[FAIL] ", name, " ", detail)

func _ready() -> void:
	call_deferred("_run_all")

func _run_all() -> void:
	print("=== FOUR LEGENDS: UNTIL DAWN — AUTOMATED TEST SUITE ===")

	# 1. Reset save to clean default for deterministic tests
	SaveManager.data = SaveManager.create_default_save()

	# 2. Clock & campaign config checks
	_check("Clock starts at 8:00 PM", GameData.format_clock(0.0) == "8:00 PM", GameData.format_clock(0.0))
	_check("Clock midnight at 0.4", GameData.format_clock(0.4) == "12:00 AM", GameData.format_clock(0.4))
	_check("Clock 5:30 AM frenzy", GameData.format_clock(0.95) == "5:30 AM", GameData.format_clock(0.95))
	_check("Clock sunrise at 6:00 AM", GameData.format_clock(1.0) == "6:00 AM", GameData.format_clock(1.0))
	_check("Campaign has 100 nights", int(GameData.get_night_config(100)["night"]) == 100)
	_check("Night 10 is Blood Moon Boss milestone", bool(GameData.get_night_config(10)["has_boss"]) and String(GameData.get_night_config(10)["weather"]) == "blood_moon")

	# 3. Warrior base attributes & weapons
	_check("MIKO HP = 90", float(GameData.WARRIORS["miko"]["max_hp"]) == 90.0)
	_check("KEN HP = 100", float(GameData.WARRIORS["ken"]["max_hp"]) == 100.0)
	_check("JIM HP = 250", float(GameData.WARRIORS["jim"]["max_hp"]) == 250.0)
	_check("DINO HP = 150", float(GameData.WARRIORS["dino"]["max_hp"]) == 150.0)
	_check("AK mag = 30", int(GameData.WEAPONS["ak"]["mag_size"]) == 30)
	_check("M4 mag = 30", int(GameData.WEAPONS["m4"]["mag_size"]) == 30)
	_check("Dual Pistols unlimited reserve", bool(GameData.WEAPONS["pistols"]["unlimited_reserve"]))

	# 4. Instantiate Battle scene in headless simulation mode
	var battle_scene: PackedScene = load("res://scenes/Battle.tscn") as PackedScene
	var b: Node2D = battle_scene.instantiate() as Node2D
	b.set("_is_headless_test", true)
	get_tree().root.add_child(b)
	await get_tree().process_frame

	var warriors: Array = b.get("warriors")
	_check("All 4 warriors spawned", warriors.size() == 4)

	# 5. Instant character switching
	var sw_ok: bool = bool(b.call("switch_warrior", 0))
	_check("Switch to MIKO (0)", sw_ok and String(b.call("get_active_warrior").get("wid")) == "miko")
	b.call("switch_warrior", 1)
	_check("Switch to KEN (1)", String(b.call("get_active_warrior").get("wid")) == "ken")
	b.call("switch_warrior", 2)
	_check("Switch to JIM (2)", String(b.call("get_active_warrior").get("wid")) == "jim")
	b.call("switch_warrior", 3)
	_check("Switch to DINO (3)", String(b.call("get_active_warrior").get("wid")) == "dino")

	# 6. Ammo depletion auto-switches AK -> Dual Pistols
	var dino: WarriorEntity = b.call("get_active_warrior") as WarriorEntity
	dino.select_weapon("ak")
	dino.mag["ak"] = 0
	dino.reserve["ak"] = 0
	var z_test: ZombieEntity = b.call("_spawn_zombie", "walker", dino.position.x + 120.0) as ZombieEntity
	dino.call("_fire_weapon", "ak", [z_test])
	_check("Empty AK auto-switches to Dual Pistols", dino.get_current_weapon() == "pistols", dino.get_current_weapon())
	dino.mag["pistols"] = 0
	dino.call("_fire_weapon", "pistols", [z_test])
	_check("Dual Pistols auto-reload with unlimited reserve", dino.is_reloading and int(dino.reserve["pistols"]) == -1)
	dino.is_reloading = false

	# 7. Pickups (Health & AK Ammo)
	dino.hp = 50.0
	var p_hp := SupplyPickup.new()
	p_hp.setup("health", dino.position, dino.ground_y, 40.0)
	b.call("_apply_pickup", dino, p_hp)
	_check("Health pickup heals warrior", dino.hp == 90.0, str(dino.hp))
	p_hp.queue_free()
	var p_am := SupplyPickup.new()
	p_am.setup("ak_ammo", dino.position, dino.ground_y, 30.0)
	b.call("_apply_pickup", dino, p_am)
	_check("AK ammo pickup refills reserve", int(dino.reserve["ak"]) == 30)
	p_am.queue_free()

	# 8. Revival system
	var miko: WarriorEntity = warriors[0] as WarriorEntity
	miko.take_damage(9999.0)
	_check("Warrior enters downed state at 0 HP", miko.is_downed and miko.downed_timer == 20.0)
	dino.call("_advance_revive", miko, 3.0)
	_check("Revival restores downed warrior with partial HP", not miko.is_downed and miko.hp > 0.0, str(miko.hp))

	# 9. All 9 zombie types spawn cleanly
	var all_z_ok: bool = true
	for zt in GameData.ZOMBIES.keys():
		var zz: ZombieEntity = b.call("_spawn_zombie", String(zt), 320.0) as ZombieEntity
		if zz == null or zz.ztype != String(zt):
			all_z_ok = false
	_check("All 9 zombie types spawn cleanly", all_z_ok)

	# 10. Active AI combat & extended horde stress test (600 ticks = 10s real-time @ 60 FPS)
	var t0: int = Time.get_ticks_msec()
	b.call("apply_command", "attack")
	for step_i in range(600):
		b.call("step_simulation", 1.0 / 60.0)
	var elapsed_ms: int = Time.get_ticks_msec() - t0
	var kills_after: int = int(b.get("total_kills"))
	_check("AI actively fights and defeats zombies in horde", kills_after >= 1, "kills=%d" % kills_after)
	_check("600-tick horde simulation fast (<2500ms)", elapsed_ms < 2500, "ms=%d" % elapsed_ms)

	# 11. Sunrise Victory test
	b.set("battle_ended", false)
	b.set("elapsed_sec", 600.0)
	b.call("step_simulation", 0.016)
	_check("Sunrise at 6:00 AM triggers Victory", bool(b.get("battle_ended")) and bool(b.get("victory_triggered")))

	# 12. Defeat test (fresh scene, all 4 fall)
	var b2: Node2D = battle_scene.instantiate() as Node2D
	b2.set("_is_headless_test", true)
	get_tree().root.add_child(b2)
	await get_tree().process_frame
	for w in b2.get("warriors"):
		(w as WarriorEntity).shield_timer = 0.0
		(w as WarriorEntity).dodge_timer = 0.0
		(w as WarriorEntity).take_damage(9999.0)
	_check("All 4 warriors falling triggers Defeat", bool(b2.get("battle_ended")) and not bool(b2.get("victory_triggered")))

	# 13. Upgrades, Save/Load Persistence & Achievements
	var old_hp: float = float(SaveManager.get_warrior_computed_stats("dino")["max_hp"])
	SaveManager.data["coins"] = 5000
	var bought: bool = SaveManager.buy_warrior_upgrade("dino", "max_hp")
	var new_hp: float = float(SaveManager.get_warrior_computed_stats("dino")["max_hp"])
	_check("Upgrade purchase increases warrior HP", bought and new_hp > old_hp, "%.1f -> %.1f" % [old_hp, new_hp])

	var unlocked: Array[String] = SaveManager.record_battle_results({
		"mode": "campaign", "night": 10, "victory": true, "elapsed_sec": 600.0,
		"total_kills": 45, "survivors": 4, "headshots": 12, "melee_kills": 15,
		"revivals": 1, "boss_kills": 1, "coins_earned": 250, "xp_earned": 200,
		"weapon_kills": {"spear": 15, "sniper": 30},
		"warrior_stats": {
			"miko": {"kills": 20, "alive": true, "was_downed": false},
			"ken": {"kills": 10, "alive": true, "was_downed": false},
			"jim": {"kills": 5, "alive": true, "was_downed": false},
			"dino": {"kills": 10, "alive": true, "was_downed": false},
		},
	})
	_check("Achievements unlock (first_blood, brotherhood, unbreakable, dawn_survivor)",
		("first_blood" in unlocked) and ("brotherhood" in unlocked) and ("unbreakable" in unlocked) and ("dawn_survivor" in unlocked),
		str(unlocked))

	var test_save_path: String = "user://test_verify_save.json"
	SaveManager.save_game(test_save_path)
	SaveManager.data = SaveManager.create_default_save()
	SaveManager.load_game(test_save_path)
	_check("Save/Load persistence restores progress & upgrades",
		int(SaveManager.data["highest_night_completed"]) == 10 and SaveManager.get_warrior_upgrade_level("dino", "max_hp") == 1)

	var exported_json: String = SaveManager.export_save_string()
	SaveManager.data = SaveManager.create_default_save()
	_check("Save export/import roundtrip succeeds", SaveManager.import_save_string(exported_json) and int(SaveManager.data["total_kills"]) == 45)

	# 14. Load MainMenu and ResultScreen cleanly with zero script errors
	var mm: Control = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as Control
	get_tree().root.add_child(mm)
	await get_tree().process_frame
	_check("MainMenu scene instantiates cleanly", mm != null)
	mm.queue_free()

	SceneFlow.last_result = {"mode": "campaign", "night": 1, "victory": true, "survivors": 4, "total_kills": 12, "accuracy": 75.0, "coins_earned": 150, "xp_earned": 120, "warrior_stats": {}, "new_achievements": []}
	var rs: Control = (load("res://scenes/ResultScreen.tscn") as PackedScene).instantiate() as Control
	get_tree().root.add_child(rs)
	await get_tree().process_frame
	_check("ResultScreen scene instantiates cleanly", rs != null)
	rs.queue_free()

	# 15. Endless Right-Side 100-Zombie Wave Siege & 4 Unique Tanks
	SceneFlow.mode = "endless"
	var be: Node2D = battle_scene.instantiate() as Node2D
	be.set("_is_headless_test", true)
	get_tree().root.add_child(be)
	await get_tree().process_frame
	_check("Endless mode enables right_side_siege & Wave 1 = 100 zombies", bool(be.get("right_side_siege")) and int(be.get("wave_number")) == 1 and int(be.get("wave_total")) == 100)
	var all_right: bool = true
	for zz in be.get("zombies"):
		if (zz as Node2D).position.x < 400.0:
			all_right = false
	_check("Endless wave zombies spawn on right side only", all_right and (be.get("zombies") as Array).size() >= 20)

	var all_tanks: Array = be.get("tanks")
	var tank_types: Array[String] = []
	for ti in all_tanks:
		tank_types.append(String((ti as AbramsTank).tank_type))
	_check("All 4 unique tanks spawned (tiger, bradley, leopard2, abrams)",
		all_tanks.size() == 4 and ("abrams" in tank_types) and ("bradley" in tank_types) and ("leopard2" in tank_types) and ("tiger" in tank_types),
		str(tank_types))

	var tk: AbramsTank = null
	for ti in all_tanks:
		if (ti as AbramsTank).tank_type == "abrams":
			tk = ti as AbramsTank
	_check("M1 Abrams tank starts at LV.1 with exactly 10 cannon shots", tk != null and tk.tank_level == 1 and tk.cannon_shots == 10)

	var p_end: WarriorEntity = be.call("get_active_warrior") as WarriorEntity
	p_end.position = tk.position + Vector2(20, 0)
	_check("Warrior enters M1 Abrams tank", bool(be.call("toggle_tank")) and tk.is_occupied() and p_end.in_tank)
	var fired_count: int = 0
	for s in range(13):
		tk.cannon_cd = 0.0
		if tk.fire_cannon(be.get("zombies")):
			fired_count += 1
	_check("120mm cannon fires EXACTLY 10 shots and stops", fired_count == 10 and tk.cannon_shots == 0, "fired=%d left=%d" % [fired_count, tk.cannon_shots])
	tk.mg_cd = 0.0
	var mg_ok: bool = tk.fire_mg(be.get("zombies"))
	tk.mg_cd = 0.0
	var mg_ok2: bool = tk.fire_mg(be.get("zombies"))
	_check("Roof machine gun has unlimited ammo even when cannon empty", mg_ok and mg_ok2)

	# 16. ALL TANKS command, AI crew switching, unlimited right driving, and wave leveling
	be.call("toggle_tank") # exit tank first
	_check("ALL TANKS command mounts all 4 warriors into all 4 unique tanks",
		bool(be.call("board_all_tanks")) and bool(be.call("all_alive_in_tanks")))

	# Switching warriors jumps control cleanly to MIKO's Bradley while DINO keeps riding Abrams under AI!
	be.call("switch_warrior", 0)
	var miko_t: AbramsTank = be.call("get_player_tank") as AbramsTank
	_check("Switching to MIKO controls her M2 Bradley while DINO stays in M1 Abrams",
		miko_t != null and miko_t.tank_type == "bradley" and tk.is_occupied())

	# Drive unlimited distance to the right past x=3000!
	miko_t.position.x = 2950.0
	miko_t.tick(0.5, 1.0, false, false, be.get("zombies"), be.call("get_active_warrior"))
	_check("Tanks drive freely past x=3000 with no right-side invisible wall", miko_t.position.x > 3000.0, "x=%.1f" % miko_t.position.x)

	# Wave 2 levels up BOTH zombies AND all 4 tanks!
	be.call("_setup_endless_wave", 2)
	var z_w2: ZombieEntity = be.call("_spawn_zombie", "walker", miko_t.position.x + 400.0) as ZombieEntity
	_check("Wave 2 escalates to 115 LV.2 zombies with higher HP", int(be.get("wave_total")) == 115 and z_w2.level == 2 and float(be.get("hp_scale")) > 1.15)
	_check("Wave 2 levels up M1 Abrams to LV.2 (+2 cannon shells reloaded 12/12, +DMG)",
		tk.tank_level == 2 and tk.max_cannon_shots == 12 and tk.cannon_shots == 12 and tk.cannon_dmg_mult > 1.15,
		"lv=%d shots=%d/%d dmg=%.2f" % [tk.tank_level, tk.cannon_shots, tk.max_cannon_shots, tk.cannon_dmg_mult])
	_check("Wave 2 levels up ALL 4 tanks together", miko_t.tank_level == 2 and miko_t.max_cannon_shots == 20)

	# Test HUD ALL TANKS button + Android touch-emulation dedup + dedicated 3-button deck
	var test_hud: CanvasLayer = CanvasLayer.new()
	test_hud.set_script(load("res://scripts/battle/battle_hud.gd"))
	be.add_child(test_hud)
	test_hud.call("bind_battle", be)
	be.set("hud", test_hud)
	test_hud.call("refresh_hud")
	var all_btn: Button = test_hud.get("btn_all_tanks") as Button
	_check("HUD shows ALL TANKS / EXIT ALL toggle button", all_btn != null and all_btn.text == "EXIT ALL", all_btn.text if all_btn != null else "null")

	# Exit all, then test tapping tank_enter on foot via ScreenTouch + ignoring emulated mouse!
	be.call("board_all_tanks") # exits all
	test_hud.call("refresh_hud")
	_check("EXIT ALL dismounts everyone and resets button to ALL TANKS", not bool(be.call("all_alive_in_tanks")) and all_btn.text == "ALL TANKS")
	var cur_p: WarriorEntity = be.call("get_active_warrior") as WarriorEntity
	cur_p.position = miko_t.position + Vector2(60, 0)
	test_hud.call("_compute_touch_layout")
	var onfoot_rects: Dictionary = test_hud.get("btn_rects")
	var enter_center: Vector2 = (onfoot_rects["tank_enter"] as Rect2).get_center()
	var touch_enter := InputEventScreenTouch.new()
	touch_enter.index = 0
	touch_enter.position = enter_center
	touch_enter.pressed = true
	test_hud.call("_input", touch_enter)
	var emu_mouse := InputEventMouseButton.new()
	emu_mouse.device = InputEvent.DEVICE_ID_EMULATION
	emu_mouse.button_index = MOUSE_BUTTON_LEFT
	emu_mouse.position = enter_center
	emu_mouse.pressed = true
	test_hud.call("_input", emu_mouse)
	_check("ScreenTouch enters tank and emulated mouse click is ignored", miko_t.is_occupied() and cur_p.in_tank)

	var tank_rects: Dictionary = test_hud.get("btn_rects")
	_check("Tank HUD swaps to dedicated 3-button deck (tank_mg, tank_cannon, tank_exit)",
		tank_rects.has("tank_mg") and tank_rects.has("tank_cannon") and tank_rects.has("tank_exit") and not tank_rects.has("fire"))

	# 1-frame taps fire MG and Cannon cleanly
	miko_t.mg_cd = 0.0
	miko_t.cannon_cd = 0.0
	var pre_shells: int = miko_t.cannon_shots
	var mg_pt: Vector2 = (tank_rects["tank_mg"] as Rect2).get_center()
	var can_pt: Vector2 = (tank_rects["tank_cannon"] as Rect2).get_center()
	for pair in [[1, mg_pt], [2, can_pt]]:
		var dn := InputEventScreenTouch.new()
		dn.index = int(pair[0]); dn.position = pair[1]; dn.pressed = true
		var up := InputEventScreenTouch.new()
		up.index = int(pair[0]); up.position = pair[1]; up.pressed = false
		test_hud.call("_input", dn)
		test_hud.call("_input", up)
	be.call("step_simulation", 1.0 / 60.0)
	_check("1-frame taps fire roof MG and tank cannon reliably", miko_t.mg_cd > 0.0 and miko_t.cannon_shots == pre_shells - 1)

	# Reverse-kiting turret tracking
	var right_z: ZombieEntity = be.call("_spawn_zombie", "walker", miko_t.position.x + 300.0) as ZombieEntity
	miko_t.tick(1.0 / 60.0, -1.0, false, false, [right_z], cur_p)
	_check("Tank keeps turret aimed right toward zombies while reversing left", miko_t.facing == 1.0)

	# 17. v1.4.0 Transformer Merge Mech, SUPER MG ∞, F-35B & Apache Air Support
	var f35: AirSupportUnit = be.get("f35b") as AirSupportUnit
	var ap: AirSupportUnit = be.get("apache") as AirSupportUnit
	_check("F-35B Lightning II and AH-64 Apache spawned overhead", f35 != null and ap != null and f35.unit_type == "f35b" and ap.unit_type == "apache")
	_check("AIRSTRIKE launches F-35B Havoc missiles & Apache Hydra rockets",
		bool(be.call("trigger_airstrike")) and f35.rockets.size() >= 4 and ap.rockets.size() >= 4,
		"f35=%d ap=%d" % [f35.rockets.size(), ap.rockets.size()])

	_check("MERGE MECH button & AIRSTRIKE button exist on HUD",
		test_hud.get("btn_merge_mech") != null and test_hud.get("btn_airstrike") != null)
	_check("MERGE MECH transforms all 4 tanks into Omega Titan Mech",
		bool(be.call("merge_tanks")) and bool(be.get("mech_merged")) and be.get("mech") != null)
	var om: OmegaMech = be.get("mech") as OmegaMech
	var before_mega: int = om.mega_shots
	_check("Omega Mech SUPER MG ∞ fires unlimited quad-stream storm", om.fire_super_mg(be.get("zombies")))
	_check("Omega Mech Mega Cannon fires plasma beam", om.fire_mega_cannon(be.get("zombies")) and om.mega_shots == before_mega - 1)

	# Level up to Wave 3 -> Mech, F-35B, and Apache all level up to LV.3!
	be.call("_setup_endless_wave", 3)
	_check("Wave 3 levels up Omega Mech, F-35B & Apache to LV.3",
		om.mech_level == 3 and f35.unit_level == 3 and ap.unit_level == 3,
		"mech=%d f35=%d ap=%d" % [om.mech_level, f35.unit_level, ap.unit_level])

	# Split cleanly back into all 4 visible tanks
	_check("SPLIT separates Omega Mech cleanly back into all 4 tanks",
		bool(be.call("split_tanks")) and not bool(be.get("mech_merged")) and (be.get("tanks")[0] as Node2D).visible)

	be.queue_free()

	print("=== RESULTS: %d PASSED, %d FAILED ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
