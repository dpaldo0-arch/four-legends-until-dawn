extends SceneTree
## Comprehensive automated headless test suite for Four Legends: Until Dawn.

var passed: int = 0
var failed: int = 0

func _check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		passed += 1
		print("[PASS] ", name)
	else:
		failed += 1
		printerr("[FAIL] ", name, " ", detail)

func _initialize() -> void:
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
	root.add_child(b)
	await process_frame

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
	root.add_child(b2)
	await process_frame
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

	print("=== RESULTS: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
