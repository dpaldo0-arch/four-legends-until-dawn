extends Node2D
## Core 60 FPS side-scrolling battlefield controller for Four Legends: Until Dawn.
## Handles dynamic 8PM->6AM night cycle, 8 environments, weather, waves, bosses, pickups, VFX, camera, and results.

var mode: String = "campaign"
var night_number: int = 1
var env_id: String = "city"
var weather: String = "clear"
var hp_scale: float = 1.0
var dmg_scale: float = 1.0
var spawn_scale: float = 1.0
var night_duration: float = 600.0 # 10 real-time minutes (8:00 PM -> 6:00 AM)
var elapsed_sec: float = 0.0
var ground_y: float = 535.0
var camera_x: float = 0.0

var warriors: Array[WarriorEntity] = []
var zombies: Array[ZombieEntity] = []
var zombie_pool: Array[ZombieEntity] = []
var pickups: Array[SupplyPickup] = []
var tracers: Array[Dictionary] = []
var rings: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var float_texts: Array[Dictionary] = []
var toxic_zones: Array[Dictionary] = []
var weather_drops: Array[Dictionary] = []

var active_warrior_idx: int = 3 # Start controlling DINO (the team leader)
var current_command: String = "attack"
var spawn_timer: float = 1.4
var crate_timer: float = 28.0
var boss_spawned: bool = false
var has_boss_night: bool = false
var boss_id: int = 0
var frenzy_started: bool = false
var lightning_flash: float = 0.0
var lightning_timer: float = 8.0
var screen_shake: float = 0.0
var slow_mo_timer: float = 0.0

# Endless Right-Side Wave Siege & 4 Unique Armored Tanks
var tank: AbramsTank = null
var tanks: Array[AbramsTank] = []
var wave_number: int = 1
var wave_total: int = 100
var wave_to_spawn: int = 100
var wave_killed: int = 0
var wave_break_timer: float = 0.0
var wave_spawn_burst_timer: float = 0.0
var right_side_siege: bool = false
var want_tank_cannon: bool = false
var want_tank_mg_tap: bool = false
var tank_mg_held: bool = false
var tank_cannon_held: bool = false
var mech: OmegaMech = null
var mech_merged: bool = false
var f35b: AirSupportUnit = null
var apache: AirSupportUnit = null
var airstrike_cd: float = 0.0

var total_kills: int = 0
var coins_collected: int = 0
var headshots_run: int = 0
var melee_kills_run: int = 0
var revivals_run: int = 0
var boss_kills_run: int = 0
var weapon_kills_run: Dictionary = {}
var last_survivor_name: String = "DINO"

var battle_ended: bool = false
var victory_triggered: bool = false
var end_delay: float = 0.0
var is_paused: bool = false
var toast_text: String = ""
var toast_color: Color = Color.WHITE
var toast_timer: float = 0.0
var graphics_quality: String = "high"

var entities_layer: Node2D
var fx_layer: Node2D
var hud: CanvasLayer

var _bg_props: Array[Dictionary] = []
var _is_headless_test: bool = false

func _ready() -> void:
	mode = SceneFlow.mode
	night_number = SceneFlow.night_number
	boss_id = SceneFlow.boss_index
	graphics_quality = String(SaveManager.get_setting("graphics_quality", "high"))

	if mode == "campaign":
		var cfg: Dictionary = GameData.get_night_config(night_number)
		env_id = String(cfg["env_id"])
		weather = String(cfg["weather"])
		has_boss_night = bool(cfg["has_boss"])
		boss_id = int(cfg["boss_id"])
		hp_scale = float(cfg["hp_scale"])
		dmg_scale = float(cfg["dmg_scale"])
		spawn_scale = float(cfg["spawn_scale"])
		night_duration = float(cfg["duration_sec"])
	elif mode == "endless":
		env_id = "military"
		weather = GameData.WEATHER_TYPES[randi() % GameData.WEATHER_TYPES.size()]
		has_boss_night = true
		night_duration = 999999.0
		right_side_siege = true
		wave_number = 1
		_setup_endless_wave(1)
	elif mode == "boss":
		var bm: Dictionary = GameData.BOSS_ROSTER[boss_id]
		env_id = String(bm["env"])
		weather = "blood_moon"
		has_boss_night = true
		night_duration = 999999.0
	else: # training
		env_id = "city"
		weather = "clear"
		has_boss_night = false
		night_duration = 999999.0

	_build_bg_props()
	_init_weather()

	entities_layer = Node2D.new()
	add_child(entities_layer)
	fx_layer = Node2D.new()
	add_child(fx_layer)

	# Spawn all 4 legends aligned with their matching tanks in Endless Siege / Training
	var start_xs: Array[float] = [-170.0, -60.0, 55.0, 145.0]
	if mode == "endless" or mode == "training":
		# [miko -> bradley, ken -> leopard2, jim -> tiger, dino -> abrams]
		start_xs = [-390.0, -195.0, -585.0, 0.0]
	for i in range(GameData.WARRIOR_IDS.size()):
		var wid: String = GameData.WARRIOR_IDS[i]
		var w := WarriorEntity.new()
		w.setup(self, wid, Vector2(start_xs[i], ground_y), ground_y)
		entities_layer.add_child(w)
		warriors.append(w)

	# Spawn all 4 unique tanks: Tiger I, M2 Bradley, Leopard 2, M1 Abrams!
	tanks.clear()
	tank = null
	if mode == "endless" or mode == "training":
		var convoy: Array = [
			["tiger", -585.0],
			["bradley", -390.0],
			["leopard2", -195.0],
			["abrams", 0.0],
		]
		for entry in convoy:
			var t_obj := AbramsTank.new()
			t_obj.setup(self, Vector2(float(entry[1]), ground_y), ground_y, String(entry[0]))
			entities_layer.add_child(t_obj)
			tanks.append(t_obj)
			if String(entry[0]) == "abrams":
				tank = t_obj
		f35b = AirSupportUnit.new()
		f35b.setup(self, "f35b", ground_y)
		entities_layer.add_child(f35b)
		apache = AirSupportUnit.new()
		apache.setup(self, "apache", ground_y)
		entities_layer.add_child(apache)
		camera_x = -260.0

	switch_warrior(active_warrior_idx)
	apply_command("attack")

	if mode == "boss":
		_spawn_boss()
		show_toast("BOSS ARENA: " + String(GameData.BOSS_ROSTER[boss_id]["name"]), Color(1.0, 0.35, 0.25))
	elif mode == "endless":
		show_toast("WAVE 1 (100 ZOMBIES) • F-35B + APACHE ONLINE • TAP [MERGE MECH]!", Color(0.42, 0.96, 1.0))
		_spawn_endless_burst(30)
	elif mode == "training":
		show_toast("TRAINING: 4 TANKS READY (M1 ABRAMS, BRADLEY, LEOPARD 2, TIGER)!", Color(0.45, 0.88, 1.0))
		_spawn_zombie("walker", 420.0)
		_spawn_zombie("walker", 520.0)
	else:
		show_toast("NIGHT %d — SURVIVE UNTIL 6:00 AM!" % night_number, Color(1.0, 0.85, 0.35))

	if not _is_headless_test:
		hud = CanvasLayer.new()
		hud.set_script(load("res://scripts/battle/battle_hud.gd"))
		add_child(hud)
		hud.call("bind_battle", self)
		AudioManager.play_music("battle")
		AudioManager.set_rain_ambience(weather in ["rain", "thunderstorm"])

func _build_bg_props() -> void:
	_bg_props.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = env_id.hash() + night_number * 31
	for i in range(28):
		_bg_props.append({
			"x": -1100.0 + float(i) * 85.0 + rng.randf_range(-18.0, 18.0),
			"w": rng.randf_range(38.0, 88.0),
			"h": rng.randf_range(90.0, 260.0),
			"layer": i % 2,
			"kind": rng.randi() % 3,
		})

func _init_weather() -> void:
	weather_drops.clear()
	var count: int = 24 if graphics_quality == "low" else (55 if graphics_quality == "medium" else 90)
	if weather == "clear":
		count = 0
	elif weather == "fog":
		count = 16
	for i in range(count):
		weather_drops.append({
			"x": randf_range(-200.0, 1480.0),
			"y": randf_range(0.0, 720.0),
			"spd": randf_range(420.0, 680.0) if weather in ["rain", "thunderstorm"] else randf_range(120.0, 260.0),
			"len": randf_range(12.0, 22.0),
		})

func get_active_warrior() -> WarriorEntity:
	if active_warrior_idx >= 0 and active_warrior_idx < warriors.size():
		return warriors[active_warrior_idx]
	return warriors[0]

func get_player_tank() -> AbramsTank:
	var p: WarriorEntity = get_active_warrior()
	if p == null:
		return null
	for t in tanks:
		if t != null and t.is_occupied() and t.occupant == p:
			return t
	return null

func get_tank_for_warrior(w: WarriorEntity) -> AbramsTank:
	if w == null:
		return null
	for t in tanks:
		if t != null and t.is_occupied() and t.occupant == w:
			return t
	return null

func get_nearest_free_tank(w: WarriorEntity) -> AbramsTank:
	var best: AbramsTank = null
	var best_d: float = 999999.0
	for t in tanks:
		if t == null or t.is_occupied():
			continue
		var d: float = absf(t.position.x - w.position.x)
		if d < best_d:
			best_d = d
			best = t
	return best

func all_alive_in_tanks() -> bool:
	if tanks.is_empty():
		return false
	var alive_count: int = 0
	var mounted_count: int = 0
	for w in warriors:
		if not w.is_dead and not w.is_downed:
			alive_count += 1
			if w.in_tank:
				mounted_count += 1
	return alive_count > 0 and mounted_count == alive_count

func board_all_tanks() -> bool:
	if tanks.is_empty():
		return false
	# If every living warrior is already inside a tank (or merged Mech), split & exit all!
	if all_alive_in_tanks():
		if mech_merged:
			split_tanks()
		for t in tanks:
			if t != null and t.is_occupied():
				t.exit_tank()
		tank_mg_held = false
		tank_cannon_held = false
		want_tank_mg_tap = false
		want_tank_cannon = false
		show_toast("ALL SQUAD: DISMOUNTED!", Color(0.75, 0.88, 1.0))
		return true

	# Pair each warrior with their signature tank first, then any remaining free tank
	var mounted_now: int = 0
	for w in warriors:
		if w == null or w.is_dead or w.is_downed or w.in_tank:
			continue
		var target_t: AbramsTank = null
		for t in tanks:
			if t != null and not t.is_occupied() and String(t.get_spec().get("preferred_wid", "")) == w.wid:
				target_t = t
				break
		if target_t == null:
			target_t = get_nearest_free_tank(w)
		if target_t != null and target_t.try_enter(w, true):
			mounted_now += 1
	var pt: AbramsTank = get_player_tank()
	if pt != null:
		tank = pt
	tank_mg_held = false
	tank_cannon_held = false
	want_tank_mg_tap = false
	want_tank_cannon = false
	if mounted_now > 0:
		show_toast("ALL 4 TANKS MANNED! ROLL OUT!", Color(1.0, 0.86, 0.30))
	return mounted_now > 0

func merge_tanks() -> bool:
	if tanks.is_empty() or mech_merged:
		return false
	# Ensure all living warriors are safely mounted inside the merged Mech
	if not all_alive_in_tanks():
		board_all_tanks()
	var center_x: float = get_active_warrior().position.x if not warriors.is_empty() else 0.0
	var avg_x: float = 0.0
	var cnt: int = 0
	for t_obj in tanks:
		if t_obj != null:
			avg_x += t_obj.position.x
			cnt += 1
			t_obj.visible = false
	if cnt > 0:
		center_x = avg_x / float(cnt)

	if mech == null:
		mech = OmegaMech.new()
		entities_layer.add_child(mech)
	var cur_lv: int = wave_number if right_side_siege else 1
	mech.setup(self, Vector2(center_x, ground_y), ground_y, cur_lv, 20 + (cur_lv - 1) * 4)
	mech_merged = true
	for w in warriors:
		if w != null and not w.is_dead and not w.is_downed:
			w.in_tank = true
			w.visible = false
			w.position = mech.position
	tank_mg_held = false
	tank_cannon_held = false
	want_tank_mg_tap = false
	want_tank_cannon = false
	AudioManager.play_sfx("explosion", 0.08)
	AudioManager.play_sfx("boss_roar", 0.10)
	add_screen_shake(18.0)
	spawn_ring(Vector2(center_x, ground_y - 105.0), 260.0, Color(0.28, 0.96, 1.0))
	spawn_ring(Vector2(center_x, ground_y - 105.0), 190.0, Color(1.0, 0.84, 0.28))
	show_toast("TRANSFORM! OMEGA TITAN MECH LV.%d — SUPER MG ∞ ONLINE!" % mech.mech_level, Color(0.32, 0.96, 1.0))
	return true

func split_tanks() -> bool:
	if not mech_merged:
		return false
	var cx: float = mech.position.x if mech != null else 0.0
	mech_merged = false
	if mech != null:
		mech.visible = false
	for t_obj in tanks:
		if t_obj != null:
			var off_x: float = float(t_obj.get_spec().get("slot_offset_x", 0.0)) + 290.0
			t_obj.position.x = maxf(-700.0, cx + off_x)
			t_obj.visible = true
			if t_obj.is_occupied():
				t_obj.occupant.position = t_obj.position
	tank_mg_held = false
	tank_cannon_held = false
	want_tank_mg_tap = false
	want_tank_cannon = false
	AudioManager.play_sfx("switch", 0.05)
	spawn_ring(Vector2(cx, ground_y - 60.0), 180.0, Color(1.0, 0.84, 0.28))
	show_toast("SEPARATED: ALL 4 TANKS BACK IN FORMATION!", Color(1.0, 0.86, 0.34))
	return true

func toggle_merge_mech() -> bool:
	if mech_merged:
		return split_tanks()
	return merge_tanks()

func trigger_airstrike() -> bool:
	if f35b == null and apache == null:
		return false
	if airstrike_cd > 0.0:
		show_toast("AIRSTRIKE RELOADING (%.1fs)..." % airstrike_cd, Color(1.0, 0.78, 0.36))
		return false
	airstrike_cd = 6.0
	if f35b != null:
		f35b.launch_salvo(zombies, true)
	if apache != null:
		apache.launch_salvo(zombies, true)
	add_screen_shake(12.0)
	show_toast("AIRSTRIKE! F-35B HAVOC MISSILES + APACHE ROCKETS!", Color(1.0, 0.45, 0.22))
	return true

func get_front_x() -> float:
	var max_x: float = -700.0
	if mech_merged and mech != null:
		return mech.position.x
	for w in warriors:
		if w != null and not w.is_dead and w.position.x > max_x:
			max_x = w.position.x
	for t in tanks:
		if t != null and t.position.x > max_x:
			max_x = t.position.x
	return max_x

func switch_warrior(idx: int) -> bool:
	if idx < 0 or idx >= warriors.size():
		return false
	if warriors[idx].is_dead:
		return false
	# Smoothly switch control between warriors WITHOUT ejecting AI crew from their tanks!
	tank_mg_held = false
	tank_cannon_held = false
	want_tank_mg_tap = false
	want_tank_cannon = false
	for i in range(warriors.size()):
		warriors[i].is_player = (i == idx)
	active_warrior_idx = idx
	var pt: AbramsTank = get_player_tank()
	if pt != null:
		tank = pt
	elif not tanks.is_empty():
		tank = tanks[0]
	AudioManager.play_sfx("switch", 0.04)
	return true

func apply_command(cmd: String) -> void:
	current_command = cmd
	var anchor := get_active_warrior().position if not warriors.is_empty() else Vector2.ZERO
	for w in warriors:
		w.ai_command = cmd
		w.ai_command_anchor = anchor
		if cmd == "hold":
			w.ai_hold_x = w.position.x
	var labels: Dictionary = {"follow": "FOLLOW ME", "hold": "HOLD POSITION", "attack": "ATTACK!", "regroup": "REGROUP!"}
	show_toast("SQUAD: " + String(labels.get(cmd, cmd.to_upper())), Color(0.52, 0.88, 1.0))

func toggle_tank() -> bool:
	if tanks.is_empty():
		return false
	var p: WarriorEntity = get_active_warrior()
	var pt: AbramsTank = get_player_tank()
	if pt != null:
		pt.exit_tank()
		tank_mg_held = false
		tank_cannon_held = false
		want_tank_mg_tap = false
		want_tank_cannon = false
		return true
	if p != null:
		var near_t: AbramsTank = get_nearest_free_tank(p)
		if near_t != null and near_t.try_enter(p):
			tank = near_t
			return true
	show_toast("WALK CLOSER TO A TANK (OR TAP [ALL TANKS])!", Color(1.0, 0.78, 0.30))
	return false

func _setup_endless_wave(w_num: int) -> void:
	wave_number = w_num
	wave_total = 100 + (w_num - 1) * 15
	wave_to_spawn = wave_total
	wave_killed = 0
	wave_break_timer = 0.0
	wave_spawn_burst_timer = 0.65
	# Escalating zombie level & difficulty every single wave!
	hp_scale = 1.0 + float(w_num - 1) * 0.20
	dmg_scale = 1.0 + float(w_num - 1) * 0.12
	boss_id = (w_num - 1) % GameData.BOSS_ROSTER.size()
	# Level up all 4 tanks, Omega Mech, F-35B & Apache with each new wave!
	if w_num > 1:
		for t_obj in tanks:
			if t_obj != null:
				t_obj.level_up_to(w_num, true)
		if mech != null:
			mech.level_up_to(w_num, true)
		if f35b != null:
			f35b.level_up_to(w_num)
		if apache != null:
			apache.level_up_to(w_num)

func _pick_zombie_type_for_wave(w_num: int) -> String:
	var r: float = randf()
	if w_num == 1:
		if r < 0.55: return "walker"
		elif r < 0.82: return "runner"
		else: return "crawler"
	elif w_num == 2:
		if r < 0.34: return "walker"
		elif r < 0.62: return "runner"
		elif r < 0.78: return "crawler"
		elif r < 0.90: return "toxic"
		else: return "armored"
	elif w_num == 3:
		if r < 0.22: return "walker"
		elif r < 0.44: return "runner"
		elif r < 0.58: return "armored"
		elif r < 0.74: return "toxic"
		elif r < 0.88: return "screamer"
		else: return "brute"
	else:
		if r < 0.16: return "runner"
		elif r < 0.34: return "armored"
		elif r < 0.52: return "brute"
		elif r < 0.68: return "toxic"
		elif r < 0.80: return "screamer"
		else: return "mutant"

func _spawn_endless_burst(count: int) -> void:
	var spawned: int = 0
	var fx: float = maxf(0.0, get_front_x())
	while spawned < count and wave_to_spawn > 0:
		var sx: float = fx + randf_range(680.0, 1140.0) # Always spawn ahead on the RIGHT side!
		var zt: String = _pick_zombie_type_for_wave(wave_number)
		_spawn_zombie(zt, sx)
		wave_to_spawn -= 1
		spawned += 1

func toggle_pause() -> void:
	is_paused = not is_paused
	if hud != null and hud.has_method("set_paused_ui"):
		hud.call("set_paused_ui", is_paused)

func show_toast(msg: String, col: Color = Color.WHITE) -> void:
	toast_text = msg
	toast_color = col
	toast_timer = 2.6

func add_screen_shake(amt: float) -> void:
	if bool(SaveManager.get_setting("screen_shake", true)):
		screen_shake = minf(22.0, maxf(screen_shake, amt))

func spawn_tracer(p1: Vector2, p2: Vector2, col: Color, width: float = 2.0) -> void:
	tracers.append({"p1": p1, "p2": p2, "col": col, "w": width, "t": 0.11, "max_t": 0.11})

func spawn_ring(center: Vector2, max_r: float, col: Color) -> void:
	rings.append({"c": center, "r": max_r, "col": col, "t": 0.42, "max_t": 0.42})

func spawn_boss_shockwave(origin_x: float, dmg: float) -> void:
	spawn_ring(Vector2(origin_x, ground_y - 8.0), 220.0, Color(1.0, 0.35, 0.22))
	add_screen_shake(14.0)
	AudioManager.play_sfx("explosion")
	for w in warriors:
		if not w.is_dead and not w.is_downed and w.on_ground and absf(w.position.x - origin_x) < 210.0:
			w.take_damage(dmg, signf(w.position.x - origin_x))

func spawn_toxic_zone(x_pos: float, dur: float) -> void:
	var tx: float = maxf(-800.0, x_pos) if right_side_siege else clampf(x_pos, -800.0, 800.0)
	toxic_zones.append({"x": tx, "r": 58.0, "t": dur, "tick": 0.4})

func _spawn_particle_burst(pos: Vector2, col: Color, count: int = 8) -> void:
	var cap: int = 45 if graphics_quality == "low" else (90 if graphics_quality == "medium" else 160)
	if particles.size() > cap:
		return
	for i in range(count):
		var ang: float = randf_range(-PI, 0.0)
		var spd: float = randf_range(60.0, 260.0)
		particles.append({
			"p": pos, "v": Vector2(cos(ang) * spd, sin(ang) * spd - 40.0),
			"col": col, "r": randf_range(2.2, 4.8), "t": randf_range(0.25, 0.55),
		})

func _spawn_float_text(pos: Vector2, txt: String, col: Color, sz: int = 14) -> void:
	if float_texts.size() > 40:
		float_texts.pop_front()
	float_texts.append({"p": pos, "txt": txt, "col": col, "sz": sz, "t": 0.65})

func on_zombie_damaged(z: ZombieEntity, dmg: float, is_hs: bool, is_crit: bool, _attacker: Node) -> void:
	var txt: String = "%d%s" % [int(round(dmg)), "!" if is_crit else ""]
	var col: Color = Color(1.0, 0.85, 0.25) if is_hs else (Color(1.0, 0.55, 0.22) if is_crit else Color(0.95, 0.95, 0.95))
	_spawn_float_text(z.position + Vector2(randf_range(-14.0, 14.0), -z.get_body_height() - 8.0), txt, col, 16 if (is_hs or is_crit) else 13)
	_spawn_particle_burst(z.position + Vector2(0, -35.0), Color(0.55, 0.82, 0.35), 4)

func on_zombie_killed(z: ZombieEntity, attacker: Node, weapon_id: String, is_hs: bool) -> void:
	total_kills += 1
	if right_side_siege:
		wave_killed += 1
	AudioManager.play_sfx("zombie_die", 0.14)
	_spawn_particle_burst(z.position + Vector2(0, -35.0), Color(0.45, 0.78, 0.30), 10)
	weapon_kills_run[weapon_id] = int(weapon_kills_run.get(weapon_id, 0)) + 1
	if is_hs:
		headshots_run += 1
	if weapon_id in ["katana", "greatsword", "spear"]:
		melee_kills_run += 1
	if attacker is WarriorEntity:
		var w: WarriorEntity = attacker as WarriorEntity
		w.run_kills += 1
		if is_hs:
			w.run_headshots += 1
		if weapon_id in ["katana", "greatsword", "spear"]:
			w.run_melee_kills += 1

	var coin_mult: float = 1.0 + float(SaveManager.get_team_upgrade_level("coin_bonus")) * 0.10
	coins_collected += int(round(float(z.coin_reward) * coin_mult))

	if z.ztype == "toxic":
		spawn_toxic_zone(z.position.x, 4.5)
	elif z.ztype == "boss":
		boss_kills_run += 1
		add_screen_shake(20.0)
		if bool(SaveManager.get_setting("slow_mo_finish", true)):
			slow_mo_timer = 0.85
		show_toast("BOSS DEFEATED!", Color(1.0, 0.85, 0.25))
		if mode == "boss":
			_trigger_victory()

	# Balanced random supply drops
	var luck: float = 1.0 + float(SaveManager.get_team_upgrade_level("supply_luck")) * 0.08
	if z.ztype == "boss":
		for pt in ["health", "armor", "ak_ammo", "m4_ammo", "sniper_ammo", "coin", "xp"]:
			_spawn_pickup(pt, z.position + Vector2(randf_range(-70.0, 70.0), -25.0))
	elif randf() < 0.24 * luck:
		var pool: Array[String] = ["coin", "ak_ammo", "m4_ammo", "sniper_ammo", "health", "armor", "xp", "speed_boost", "damage_boost", "shield", "cd_boost"]
		var weights: Array[float] = [20, 14, 14, 10, 14, 9, 8, 3, 3, 2.5, 2.5]
		var total_w: float = 0.0
		for wt in weights:
			total_w += wt
		var r: float = randf() * total_w
		var acc: float = 0.0
		for i in range(pool.size()):
			acc += weights[i]
			if r <= acc:
				_spawn_pickup(pool[i], z.position + Vector2(0, -24.0))
				break

func on_screamer_alert(x_pos: float) -> void:
	AudioManager.play_sfx("scream")
	spawn_ring(Vector2(x_pos, ground_y - 46.0), 140.0, Color(1.0, 0.28, 0.78))
	var side_x: float = (maxf(0.0, get_front_x()) + 760.0) if right_side_siege else (-880.0 if randf() < 0.5 else 880.0)
	for i in range(2):
		_spawn_zombie("runner" if randf() < 0.5 else "walker", side_x + randf_range(-40.0, 40.0))

func on_boss_summon(x_pos: float) -> void:
	var dir: float = 1.0 if x_pos < 0 else -1.0
	_spawn_zombie("runner", x_pos + dir * 90.0)
	_spawn_zombie("walker", x_pos + dir * 130.0)

func on_warrior_downed(w: WarriorEntity) -> void:
	var wt: AbramsTank = get_tank_for_warrior(w)
	if wt != null:
		wt.exit_tank()
	show_toast("%s IS DOWN! REVIVE WITHIN 20s!" % GameData.WARRIORS[w.wid]["name"], Color(1.0, 0.45, 0.25))
	# Auto-switch if controlled warrior went down
	if w.is_player:
		for i in range(warriors.size()):
			if not warriors[i].is_dead and not warriors[i].is_downed:
				switch_warrior(i)
				break
	_check_defeat()

func on_warrior_defeated(w: WarriorEntity) -> void:
	var wt: AbramsTank = get_tank_for_warrior(w)
	if wt != null:
		wt.exit_tank()
	show_toast("%s HAS FALLEN" % GameData.WARRIORS[w.wid]["name"], Color(1.0, 0.22, 0.22))
	_check_defeat()

func on_warrior_revived(_reviver: WarriorEntity, ally: WarriorEntity) -> void:
	revivals_run += 1
	show_toast("%s REVIVED!" % GameData.WARRIORS[ally.wid]["name"], Color(0.32, 0.96, 0.58))

func _check_defeat() -> void:
	if battle_ended:
		return
	var any_active: bool = false
	for w in warriors:
		if not w.is_dead and not w.is_downed:
			any_active = true
			last_survivor_name = String(GameData.WARRIORS[w.wid]["name"])
	if not any_active:
		# All downed or dead -> defeat immediately
		var still_downed: bool = false
		for w in warriors:
			if w.is_downed:
				still_downed = true
		if not still_downed:
			battle_ended = true
			victory_triggered = false
			end_delay = 1.5
			AudioManager.play_sfx("defeat")
		else:
			# Nobody left standing to revive -> defeat!
			battle_ended = true
			victory_triggered = false
			end_delay = 1.5
			AudioManager.play_sfx("defeat")

func _trigger_victory() -> void:
	if battle_ended:
		return
	battle_ended = true
	victory_triggered = true
	end_delay = 2.0
	AudioManager.play_sfx("victory")
	for w in warriors:
		if not w.is_dead:
			w.is_downed = false
			w.victory_pose = true
	for z in zombies:
		if not z.dead:
			z.dead = true
			z.dead_timer = 0.0

func _spawn_zombie(ztype: String, x_pos: float) -> ZombieEntity:
	var z: ZombieEntity = null
	if not zombie_pool.is_empty():
		z = zombie_pool.pop_back()
	else:
		z = ZombieEntity.new()
		entities_layer.add_child(z)
	var b_meta: Dictionary = GameData.BOSS_ROSTER[boss_id] if ztype == "boss" else {}
	var mult_hp: float = hp_scale * (1.0 + elapsed_sec / 600.0 * 0.55 if mode == "endless" else 1.0)
	var mult_dmg: float = dmg_scale * (1.0 + elapsed_sec / 600.0 * 0.35 if mode == "endless" else 1.0)
	var z_level: int = wave_number if right_side_siege else 1
	z.setup(self, ztype, Vector2(x_pos, ground_y), ground_y, mult_hp, mult_dmg, b_meta, z_level)
	zombies.append(z)
	return z

func _spawn_boss() -> void:
	boss_spawned = true
	var side: float = -870.0 if randf() < 0.5 else 870.0
	_spawn_zombie("boss", side)
	AudioManager.play_sfx("boss_roar")
	show_toast("⚠ BOSS APPROACHING: %s!" % String(GameData.BOSS_ROSTER[boss_id]["name"]), Color(1.0, 0.25, 0.20))

func _spawn_pickup(pt: String, pos: Vector2) -> void:
	var p := SupplyPickup.new()
	p.setup(pt, pos, ground_y)
	entities_layer.add_child(p)
	pickups.append(p)

func _pick_zombie_type_for_progress(prog: float) -> String:
	var r: float = randf()
	if prog < 0.20: # 8:00 PM - 10:00 PM
		return "walker" if r < 0.80 else "crawler"
	elif prog < 0.40: # 10:00 PM - 12:00 AM
		if r < 0.45: return "walker"
		elif r < 0.78: return "runner"
		else: return "crawler"
	elif prog < 0.60: # 12:00 AM - 2:00 AM
		if r < 0.30: return "walker"
		elif r < 0.54: return "runner"
		elif r < 0.68: return "crawler"
		elif r < 0.84: return "toxic"
		else: return "screamer"
	elif prog < 0.80: # 2:00 AM - 4:00 AM
		if r < 0.20: return "walker"
		elif r < 0.38: return "runner"
		elif r < 0.56: return "armored"
		elif r < 0.70: return "toxic"
		elif r < 0.84: return "brute"
		else: return "mutant"
	else: # 4:00 AM - 6:00 AM
		if r < 0.16: return "runner"
		elif r < 0.34: return "armored"
		elif r < 0.52: return "brute"
		elif r < 0.68: return "toxic"
		elif r < 0.80: return "screamer"
		else: return "mutant"

func step_simulation(raw_dt: float) -> void:
	var dt: float = raw_dt
	if slow_mo_timer > 0.0:
		slow_mo_timer -= raw_dt
		dt *= 0.35

	if toast_timer > 0.0:
		toast_timer -= raw_dt
	screen_shake = maxf(0.0, screen_shake - raw_dt * 38.0)

	if battle_ended:
		end_delay -= raw_dt
		for w in warriors:
			w.tick(dt, zombies, warriors, pickups)
		_tick_fx(dt)
		if end_delay <= 0.0 and not _is_headless_test:
			_finish_and_go_results()
		return

	elapsed_sec += dt
	var progress: float = clampf(elapsed_sec / night_duration, 0.0, 1.0) if mode == "campaign" else clampf(fmod(elapsed_sec, 600.0) / 600.0, 0.0, 1.0)

	# Campaign milestones
	if mode == "campaign":
		if has_boss_night and not boss_spawned and progress >= 0.78:
			_spawn_boss()
		if progress >= 0.916 and not frenzy_started: # 5:30 AM final invasion!
			frenzy_started = true
			show_toast("5:30 AM — FINAL WAVE! HOLD UNTIL SUNRISE!", Color(1.0, 0.32, 0.22))
			if not _is_headless_test:
				AudioManager.play_music("frenzy")
		if progress >= 1.0:
			_trigger_victory()
			return

	# Spawn director
	var max_z: int = 100 if right_side_siege else (28 if graphics_quality == "low" else (42 if graphics_quality == "medium" else 56))
	var alive_z: int = 0
	for z in zombies:
		if not z.dead:
			alive_z += 1

	if right_side_siege:
		# Right-side 100+ zombie escalating wave siege!
		if wave_break_timer > 0.0:
			wave_break_timer -= dt
			if wave_break_timer <= 0.0:
				_setup_endless_wave(wave_number + 1)
				show_toast("WAVE %d (LV.%d) — %d ZOMBIES! TANKS LV.%d RELOADED!" % [wave_number, wave_number, wave_total, wave_number], Color(1.0, 0.78, 0.28))
				_spawn_endless_burst(mini(34, wave_total))
				if wave_number % 3 == 0:
					_spawn_zombie("boss", maxf(0.0, get_front_x()) + 880.0)
					AudioManager.play_sfx("boss_roar")
		else:
			if wave_to_spawn > 0 and alive_z < max_z:
				wave_spawn_burst_timer -= dt
				if wave_spawn_burst_timer <= 0.0:
					wave_spawn_burst_timer = maxf(0.35, 1.05 - float(wave_number - 1) * 0.06)
					var burst: int = mini(12, mini(wave_to_spawn, max_z - alive_z))
					_spawn_endless_burst(burst)
			elif wave_to_spawn <= 0 and alive_z == 0:
				# Wave cleared! Award bonus coins & brief breather before harder wave
				var w_bonus: int = 150 + wave_number * 60
				coins_collected += w_bonus
				wave_break_timer = 4.5
				show_toast("WAVE %d CLEARED! +$%d BONUS! NEXT WAVE IN 4s..." % [wave_number, w_bonus], Color(0.38, 0.96, 0.56))
				AudioManager.play_sfx("revive")
	else:
		spawn_timer -= dt
		if spawn_timer <= 0.0 and alive_z < max_z:
			var base_interval: float = 2.6 if mode == "training" else maxf(0.55, 2.5 / spawn_scale - progress * 1.45)
			if frenzy_started:
				base_interval *= 0.58
			if mode == "boss":
				base_interval = 4.2
			spawn_timer = base_interval
			var pack: int = 1 if (mode == "training" or progress < 0.25) else (2 if progress < 0.65 else 3)
			if frenzy_started:
				pack += 1
			var p_x: float = get_active_warrior().position.x
			for i in range(pack):
				var side_sign: float = -1.0 if randf() < 0.5 else 1.0
				var spawn_x: float = clampf(p_x + side_sign * randf_range(540.0, 760.0), -890.0, 890.0)
				var zt: String = "walker" if mode == "training" else _pick_zombie_type_for_progress(progress)
				_spawn_zombie(zt, spawn_x)

	# Random supply crate drops (follows player indefinitely right in Endless Siege!)
	crate_timer -= dt
	if crate_timer <= 0.0:
		crate_timer = 26.0
		var px_drop: float = get_active_warrior().position.x + randf_range(-200.0, 260.0)
		var drop_x: float = maxf(-640.0, px_drop) if right_side_siege else clampf(px_drop, -640.0, 640.0)
		_spawn_pickup(["ak_ammo", "m4_ammo", "sniper_ammo", "health", "armor"][randi() % 5], Vector2(drop_x, 120.0))

	# Keep tactical anchor synced & tick warriors
	var p_war: WarriorEntity = get_active_warrior()
	for w in warriors:
		if current_command == "follow" or current_command == "regroup":
			w.ai_command_anchor = p_war.position
		w.tick(dt, zombies, warriors, pickups)

	airstrike_cd = maxf(0.0, airstrike_cd - raw_dt)

	# Tick Omega Mech OR all 4 individual Armored Tanks
	var p_tank: AbramsTank = get_player_tank()
	var leader_x: float = p_war.position.x
	if mech_merged and mech != null:
		var m_move: float = p_war.input_move_x
		var m_mg: bool = tank_mg_held or want_tank_mg_tap or (p_war != null and p_war.input_fire)
		var m_can: bool = tank_cannon_held or want_tank_cannon or (p_war != null and p_war.input_melee)
		want_tank_mg_tap = false
		want_tank_cannon = false
		mech.tick(dt, m_move, m_mg, m_can, zombies)
		leader_x = mech.position.x
		for w in warriors:
			if w != null and not w.is_dead and not w.is_downed:
				w.position = mech.position
				w.facing = mech.facing
	else:
		leader_x = p_tank.position.x if p_tank != null else p_war.position.x
		for idx_t in range(tanks.size()):
			var t_obj: AbramsTank = tanks[idx_t]
			if t_obj == null:
				continue
			if t_obj == p_tank:
				tank = t_obj
				var t_move: float = p_war.input_move_x
				var t_mg: bool = tank_mg_held or want_tank_mg_tap or (p_war != null and p_war.input_fire)
				var t_can: bool = tank_cannon_held or want_tank_cannon or (p_war != null and p_war.input_melee)
				want_tank_mg_tap = false
				want_tank_cannon = false
				t_obj.tick(dt, t_move, t_mg, t_can, zombies, p_war)
			elif t_obj.is_occupied():
				var slot_off: float = float(t_obj.get_spec().get("slot_offset_x", -195.0))
				if p_tank != null:
					slot_off -= float(p_tank.get_spec().get("slot_offset_x", 0.0))
				t_obj.tick_ai_crew(dt, zombies, leader_x, slot_off)
			else:
				t_obj.tick(dt, 0.0, false, false, zombies, p_war)
		if p_tank == null:
			want_tank_mg_tap = false
			want_tank_cannon = false

	# Tick hovering F-35B Lightning II (Havoc Missiles) & AH-64 Apache (Chain Gun + Hydra Rockets)
	if f35b != null:
		f35b.tick(dt, leader_x, zombies)
	if apache != null:
		apache.tick(dt, leader_x, zombies)

	# Tick pickups & collect
	var kept_p: Array[SupplyPickup] = []
	for p in pickups:
		if p.tick(dt):
			var picked: bool = false
			for w in warriors:
				if not w.is_dead and not w.is_downed and absf(w.position.x - p.position.x) < 38.0 and absf(w.position.y - p.position.y) < 64.0:
					_apply_pickup(w, p)
					p.collected = true
					p.queue_free()
					picked = true
					break
			if not picked:
				kept_p.append(p)
		else:
			p.queue_free()
	pickups = kept_p

	# Tick toxic puddles
	var kept_tz: Array[Dictionary] = []
	for tz in toxic_zones:
		tz["t"] = float(tz["t"]) - dt
		tz["tick"] = float(tz["tick"]) - dt
		if float(tz["tick"]) <= 0.0:
			tz["tick"] = 0.65
			for w in warriors:
				if not w.is_dead and not w.is_downed and w.on_ground and absf(w.position.x - float(tz["x"])) < float(tz["r"]):
					w.take_damage(5.0)
		if float(tz["t"]) > 0.0:
			kept_tz.append(tz)
	toxic_zones = kept_tz

	# Tick zombies & recycle to pool
	var kept_z: Array[ZombieEntity] = []
	for z in zombies:
		if z.tick(dt, warriors):
			kept_z.append(z)
		else:
			z.visible = false
			zombie_pool.append(z)
	zombies = kept_z

	_tick_fx(dt)

	# Smooth camera follow (UNLIMITED right-side advance in Endless Siege!)
	var cam_target: float = maxf(-420.0, p_war.position.x) if right_side_siege else clampf(p_war.position.x, -420.0, 420.0)
	camera_x = lerpf(camera_x, cam_target, minf(1.0, dt * 6.0))
	entities_layer.position.x = -camera_x + 640.0 + (randf_range(-screen_shake, screen_shake) if screen_shake > 0.2 else 0.0)
	fx_layer.position.x = entities_layer.position.x

	# Lightning timer
	if weather == "thunderstorm":
		lightning_timer -= dt
		if lightning_timer <= 0.0:
			lightning_timer = randf_range(6.0, 12.0)
			lightning_flash = 0.72
			AudioManager.play_sfx("thunder")
		lightning_flash = maxf(0.0, lightning_flash - dt * 2.2)

func _apply_pickup(w: WarriorEntity, p: SupplyPickup) -> void:
	match p.pickup_type:
		"ak_ammo": w.add_ammo("ak", int(p.amount))
		"m4_ammo": w.add_ammo("m4", int(p.amount))
		"sniper_ammo": w.add_ammo("sniper", int(p.amount))
		"health": w.heal(p.amount)
		"armor": w.add_armor(p.amount)
		"coin": coins_collected += int(p.amount)
		"xp": w.run_damage_dealt += 1.0 # triggers XP feel
		"speed_boost": w.speed_boost_timer = 8.0
		"damage_boost": w.damage_boost_timer = 8.0
		"shield": w.shield_timer = 6.0
		"cd_boost":
			w.special_cd_timer = 0.0
			w.ultimate_cd_timer = maxf(0.0, w.ultimate_cd_timer - 10.0)
	AudioManager.play_sfx("pickup", 0.06)
	var meta: Dictionary = GameData.PICKUP_META.get(p.pickup_type, {"label": "ITEM", "color": Color.WHITE})
	_spawn_float_text(w.position + Vector2(0, -90.0), String(meta["label"]), meta["color"] as Color, 14)

func _tick_fx(dt: float) -> void:
	var kept_tr: Array[Dictionary] = []
	for tr in tracers:
		tr["t"] = float(tr["t"]) - dt
		if float(tr["t"]) > 0.0:
			kept_tr.append(tr)
	tracers = kept_tr

	var kept_rg: Array[Dictionary] = []
	for rg in rings:
		rg["t"] = float(rg["t"]) - dt
		if float(rg["t"]) > 0.0:
			kept_rg.append(rg)
	rings = kept_rg

	var kept_pt: Array[Dictionary] = []
	for pt in particles:
		pt["t"] = float(pt["t"]) - dt
		var v: Vector2 = pt["v"] as Vector2
		v.y += 580.0 * dt
		pt["v"] = v
		pt["p"] = (pt["p"] as Vector2) + v * dt
		if float(pt["t"]) > 0.0:
			kept_pt.append(pt)
	particles = kept_pt

	var kept_ft: Array[Dictionary] = []
	for ft in float_texts:
		ft["t"] = float(ft["t"]) - dt
		ft["p"] = (ft["p"] as Vector2) + Vector2(0, -48.0 * dt)
		if float(ft["t"]) > 0.0:
			kept_ft.append(ft)
	float_texts = kept_ft

	for wd in weather_drops:
		var spd: float = float(wd["spd"])
		if weather in ["rain", "thunderstorm"]:
			wd["y"] = float(wd["y"]) + spd * dt
			wd["x"] = float(wd["x"]) - spd * 0.22 * dt
			if float(wd["y"]) > 740.0:
				wd["y"] = -20.0
				wd["x"] = randf_range(-100.0, 1460.0)
		elif weather == "wind":
			wd["x"] = float(wd["x"]) - spd * dt
			if float(wd["x"]) < -100.0:
				wd["x"] = 1400.0
				wd["y"] = randf_range(0.0, 560.0)
		elif weather == "fog":
			wd["x"] = float(wd["x"]) + 18.0 * dt
			if float(wd["x"]) > 1420.0:
				wd["x"] = -140.0

func _finish_and_go_results() -> void:
	var survivors: int = 0
	var total_shots: int = 0
	var total_hits: int = 0
	var w_stats: Dictionary = {}
	for w in warriors:
		var alive: bool = not w.is_dead and not w.is_downed
		if alive:
			survivors += 1
		total_shots += w.shots_fired
		total_hits += w.shots_hit
		w_stats[w.wid] = {
			"name": GameData.WARRIORS[w.wid]["name"],
			"alive": alive,
			"was_downed": w.was_downed,
			"kills": w.run_kills,
			"headshots": w.run_headshots,
			"melee_kills": w.run_melee_kills,
			"damage_dealt": int(round(w.run_damage_dealt)),
			"damage_taken": int(round(w.run_damage_taken)),
			"revivals": w.run_revivals,
		}
	var cfg: Dictionary = GameData.get_night_config(night_number)
	var bonus_coins: int = int(cfg["reward_coins"]) if victory_triggered else int(float(total_kills) * 2.5)
	var xp_earned: int = int(cfg["reward_xp"]) if victory_triggered else int(float(total_kills) * 4.0)
	var res: Dictionary = {
		"mode": mode,
		"night": night_number,
		"victory": victory_triggered,
		"elapsed_sec": elapsed_sec,
		"total_kills": total_kills,
		"survivors": survivors,
		"headshots": headshots_run,
		"melee_kills": melee_kills_run,
		"revivals": revivals_run,
		"boss_kills": boss_kills_run,
		"coins_earned": coins_collected + bonus_coins,
		"xp_earned": xp_earned,
		"accuracy": (float(total_hits) / float(maxi(1, total_shots))) * 100.0,
		"last_survivor": last_survivor_name,
		"weapon_kills": weapon_kills_run,
		"warrior_stats": w_stats,
	}
	res["new_achievements"] = SaveManager.record_battle_results(res)
	SceneFlow.go_to_results(res)

func _process(delta: float) -> void:
	if is_paused or _is_headless_test:
		return
	var dt: float = minf(delta, 0.05)
	_poll_keyboard_inputs()
	step_simulation(dt)
	queue_redraw()
	if hud != null and hud.has_method("refresh_hud"):
		hud.call("refresh_hud")

func _poll_keyboard_inputs() -> void:
	var p: WarriorEntity = get_active_warrior()
	if p == null or hud == null:
		return
	var touch_move: float = float(hud.call("get_touch_move_x"))
	var kb_move: float = 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb_move -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb_move += 1.0
	p.input_move_x = kb_move if absf(kb_move) > 0.01 else touch_move
	p.input_fire = Input.is_key_pressed(KEY_J) or bool(hud.call("is_touch_fire_held"))
	p.input_melee = Input.is_key_pressed(KEY_K) or bool(hud.call("is_touch_melee_held"))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		var p: WarriorEntity = get_active_warrior()
		match kc:
			KEY_ESCAPE, KEY_P: toggle_pause()
			KEY_1: switch_warrior(0)
			KEY_2: switch_warrior(1)
			KEY_3: switch_warrior(2)
			KEY_4: switch_warrior(3)
			KEY_Q:
				for i in range(1, 5):
					if switch_warrior((active_warrior_idx + i) % 4):
						break
			KEY_SPACE, KEY_W, KEY_UP:
				if p != null: p.input_jump = true
			KEY_SHIFT:
				if p != null: p.input_dodge = true
			KEY_R:
				if p != null: p.input_reload = true
			KEY_E:
				if mech_merged or get_player_tank() != null:
					want_tank_cannon = true
				elif p != null:
					p.input_special = true
			KEY_T:
				if mech_merged:
					split_tanks()
				else:
					toggle_tank()
			KEY_G:
				board_all_tanks()
			KEY_M:
				toggle_merge_mech()
			KEY_H:
				trigger_airstrike()
			KEY_F:
				if p != null: p.input_ultimate = true
			KEY_TAB:
				if p != null: p.cycle_weapon(1)
			KEY_Z: apply_command("follow")
			KEY_X: apply_command("hold")
			KEY_C: apply_command("attack")
			KEY_V: apply_command("regroup")

func get_active_boss() -> ZombieEntity:
	for z in zombies:
		if z.ztype == "boss" and not z.dead:
			return z
	return null

func _draw() -> void:
	var vp: Vector2 = get_viewport_rect().size
	var env: Dictionary = GameData.ENVIRONMENTS[env_id]
	var progress: float = clampf(elapsed_sec / night_duration, 0.0, 1.0) if mode == "campaign" else 0.45

	# Dynamic sky gradient: 8PM Sunset -> Midnight Dark -> 5:30AM Crimson -> 6AM Sunrise
	var sky_top: Color = env["sky_top"] as Color
	var sky_bot: Color = env["sky_bot"] as Color
	if progress < 0.25:
		var f: float = progress / 0.25
		sky_bot = sky_bot.lerp(Color(0.55, 0.24, 0.18), 1.0 - f)
	elif progress > 0.85:
		var f: float = (progress - 0.85) / 0.15
		sky_top = sky_top.lerp(Color(0.28, 0.36, 0.58), f)
		sky_bot = sky_bot.lerp(Color(0.98, 0.68, 0.32), f)
	if weather == "blood_moon":
		sky_bot = sky_bot.lerp(Color(0.52, 0.10, 0.14), 0.55)
	if lightning_flash > 0.05:
		sky_top = sky_top.lerp(Color(0.88, 0.94, 1.0), lightning_flash * 0.65)
		sky_bot = sky_bot.lerp(Color(0.88, 0.94, 1.0), lightning_flash * 0.45)

	# Smooth sky gradient
	var bands: int = 64
	for i in range(bands):
		var t: float = float(i) / float(bands)
		var c: Color = sky_top.lerp(sky_bot, t)
		var y0: float = t * ground_y
		draw_rect(Rect2(0, y0, vp.x + 80, ground_y / float(bands) + 2.0), c)

	# Moon / Rising Sun arc
	var orb_x: float = lerpf(160.0, vp.x - 160.0, progress)
	var orb_y: float = 210.0 - sin(progress * PI) * 120.0
	var orb_col: Color = Color(0.95, 0.22, 0.20) if weather == "blood_moon" else (Color(1.0, 0.84, 0.42) if progress > 0.86 else Color(0.94, 0.94, 0.86))
	draw_circle(Vector2(orb_x, orb_y), 68.0, Color(orb_col.r, orb_col.g, orb_col.b, 0.16))
	draw_circle(Vector2(orb_x, orb_y), 32.0, orb_col)

	# Infinite-wrapping parallax silhouettes (no empty void even 50,000 px right!)
	var wrap_span: float = 2380.0
	for prop in _bg_props:
		var layer: int = int(prop["layer"])
		var parallax: float = 0.28 if layer == 0 else 0.52
		var raw_px: float = float(prop["x"]) - camera_x * parallax + 640.0
		var px: float = fposmod(raw_px + 300.0, wrap_span) - 300.0
		var pw: float = float(prop["w"])
		var ph: float = float(prop["h"]) * (0.72 if layer == 0 else 0.95)
		var pcol: Color = sky_bot.darkened(0.45 if layer == 0 else 0.65)
		if env_id == "forest":
			draw_rect(Rect2(px, ground_y - ph * 0.4, pw * 0.25, ph * 0.4), pcol)
			var tri := PackedVector2Array([Vector2(px - pw * 0.4, ground_y - ph * 0.25), Vector2(px + pw * 0.12, ground_y - ph), Vector2(px + pw * 0.65, ground_y - ph * 0.25)])
			draw_colored_polygon(tri, pcol)
		elif env_id == "desert":
			var dune := PackedVector2Array([Vector2(px - pw, ground_y), Vector2(px, ground_y - ph * 0.35), Vector2(px + pw, ground_y)])
			draw_colored_polygon(dune, pcol)
		elif env_id == "graveyard":
			draw_rect(Rect2(px, ground_y - ph * 0.34, pw * 0.45, ph * 0.34), pcol)
			draw_circle(Vector2(px + pw * 0.225, ground_y - ph * 0.34), pw * 0.225, pcol)
		else:
			draw_rect(Rect2(px, ground_y - ph, pw, ph), pcol)
			if env_id == "castle":
				for b in range(3):
					draw_rect(Rect2(px + b * (pw * 0.38), ground_y - ph - 12.0, pw * 0.22, 12.0), pcol)

	# Ground plane + scrolling road distance dashes
	var gcol: Color = env["ground"] as Color
	draw_rect(Rect2(0, ground_y, vp.x + 80, vp.y - ground_y + 80), gcol)
	draw_line(Vector2(0, ground_y), Vector2(vp.x + 80, ground_y), env["line"] as Color, 3.0)
	var dash_off: float = fposmod(-camera_x, 120.0)
	var dx_mark: float = dash_off - 120.0
	while dx_mark < vp.x + 120.0:
		draw_rect(Rect2(dx_mark, ground_y + 28.0, 48.0, 4.0), Color(0.95, 0.90, 0.62, 0.16))
		dx_mark += 120.0

	# Toxic puddles & FX in world space
	var off_x: float = entities_layer.position.x
	for tz in toxic_zones:
		var tx: float = float(tz["x"]) + off_x
		var tr: float = float(tz["r"])
		draw_rect(Rect2(tx - tr, ground_y - 4.0, tr * 2.0, 10.0), Color(0.45, 0.92, 0.20, 0.52))
	for tr in tracers:
		var a: float = clampf(float(tr["t"]) / float(tr["max_t"]), 0.0, 1.0)
		var col: Color = tr["col"] as Color
		col.a = a
		draw_line((tr["p1"] as Vector2) + Vector2(off_x, 0), (tr["p2"] as Vector2) + Vector2(off_x, 0), col, float(tr["w"]))
	for rg in rings:
		var t: float = 1.0 - float(rg["t"]) / float(rg["max_t"])
		var col: Color = rg["col"] as Color
		col.a = (1.0 - t) * 0.85
		draw_arc((rg["c"] as Vector2) + Vector2(off_x, 0), float(rg["r"]) * t, 0.0, TAU, 32, col, 4.0 * (1.0 - t) + 1.5)
	for pt in particles:
		var col: Color = pt["col"] as Color
		col.a = clampf(float(pt["t"]) * 2.0, 0.0, 1.0)
		draw_circle((pt["p"] as Vector2) + Vector2(off_x, 0), float(pt["r"]), col)

	var font: Font = ThemeDB.fallback_font
	for ft in float_texts:
		var col: Color = ft["col"] as Color
		col.a = clampf(float(ft["t"]) * 1.6, 0.0, 1.0)
		draw_string(font, (ft["p"] as Vector2) + Vector2(off_x, 0), String(ft["txt"]), HORIZONTAL_ALIGNMENT_CENTER, -1, int(ft["sz"]), col)

	# Weather overlays
	if weather in ["rain", "thunderstorm"]:
		for wd in weather_drops:
			var p := Vector2(float(wd["x"]), float(wd["y"]))
			draw_line(p, p + Vector2(-4.0, float(wd["len"])), Color(0.70, 0.82, 0.96, 0.35), 1.3)
	elif weather == "wind":
		for wd in weather_drops:
			var p := Vector2(float(wd["x"]), float(wd["y"]))
			draw_line(p, p + Vector2(float(wd["len"]) * 1.8, 0.0), Color(0.85, 0.90, 0.95, 0.25), 1.4)
	elif weather == "fog":
		for wd in weather_drops:
			draw_circle(Vector2(float(wd["x"]), ground_y - 35.0), 120.0, Color(0.72, 0.78, 0.84, 0.06))
