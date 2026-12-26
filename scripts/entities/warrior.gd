class_name WarriorEntity
extends Node2D
## Playable AND intelligent AI-controlled stickman warrior.
## Supports MIKO, KEN, JIM, DINO with full shared weapons, specials, ultimates, revival, and tactical AI.

var battle: Node = null
var wid: String = "dino"
var is_player: bool = false
var facing: float = 1.0

# Core stats
var max_hp: float = 100.0
var hp: float = 100.0
var armor_hp: float = 0.0
var max_armor_hp: float = 100.0
var defense: float = 0.15
var speed: float = 250.0
var melee_mult: float = 1.0
var firearm_mult: float = 1.0
var reload_mult: float = 1.0
var ammo_mult: float = 1.0
var crit_chance: float = 0.15
var cd_mult: float = 1.0
var ult_mult: float = 1.0
var revive_speed_mult: float = 1.0
var ai_skill_mult: float = 1.0

# Physics
var vx: float = 0.0
var vy: float = 0.0
var ground_y: float = 0.0
var on_ground: bool = true
var dodge_timer: float = 0.0
var dodge_cd: float = 0.0
var dash_vx: float = 0.0
var dash_timer: float = 0.0
var dash_damage: float = 0.0
var dash_hit_ids: Dictionary = {}

# Weapon loadout (shared AK, M4, Dual Pistols + signature weapon)
var weapon_order: Array[String] = []
var weapon_idx: int = 0
var mag: Dictionary = {}
var reserve: Dictionary = {}
var fire_cd: float = 0.0
var melee_cd: float = 0.0
var reload_timer: float = 0.0
var is_reloading: bool = false
var combo_step: int = 0

# Abilities & temporary buffs
var special_cd_timer: float = 0.0
var ultimate_cd_timer: float = 0.0
var deadeye_timer: float = 0.0
var fury_timer: float = 0.0
var speed_boost_timer: float = 0.0
var damage_boost_timer: float = 0.0
var shield_timer: float = 0.0
var shadow_slashes_left: int = 0
var shadow_slash_timer: float = 0.0

# State machine
var is_downed: bool = false
var is_dead: bool = false
var downed_timer: float = 20.0
var revive_progress: float = 0.0
var was_downed: bool = false
var can_be_targeted: bool = true
var is_reviving_ally: bool = false
var in_tank: bool = false

# Animation & visual feedback
var anim_state: String = "idle"
var anim_time: float = 0.0
var flash_white: float = 0.0
var muzzle_flash: float = 0.0
var slash_arc: float = 0.0
var melee_anim_timer: float = 0.0
var band_color: Color = Color.WHITE
var armor_color: Color = Color.GRAY

# Per-warrior battle stats
var run_kills: int = 0
var run_headshots: int = 0
var run_melee_kills: int = 0
var run_damage_dealt: float = 0.0
var run_damage_taken: float = 0.0
var run_revivals: int = 0
var shots_fired: int = 0
var shots_hit: int = 0

# Input cache (set by battle_scene for player warrior)
var input_move_x: float = 0.0
var input_fire: bool = false
var input_melee: bool = false
var input_jump: bool = false
var input_dodge: bool = false
var input_reload: bool = false
var input_special: bool = false
var input_ultimate: bool = false

# AI helper state
var ai_think_timer: float = 0.0
var ai_hold_x: float = 0.0
var ai_command: String = "attack" # follow | hold | attack | regroup
var ai_command_anchor: Vector2 = Vector2.ZERO
var step_snd_timer: float = 0.0
var victory_pose: bool = false

func setup(p_battle: Node, p_wid: String, p_pos: Vector2, p_ground_y: float) -> void:
	battle = p_battle
	wid = p_wid
	position = p_pos
	ground_y = p_ground_y
	ai_hold_x = p_pos.x

	var meta: Dictionary = GameData.WARRIORS[wid]
	var cs: Dictionary = SaveManager.get_warrior_computed_stats(wid)
	max_hp = float(cs["max_hp"])
	hp = max_hp
	armor_hp = 0.0
	defense = float(cs["defense"])
	speed = float(cs["speed"])
	melee_mult = float(cs["melee_mult"])
	firearm_mult = float(cs["firearm_mult"])
	reload_mult = float(cs["reload_mult"])
	ammo_mult = float(cs["ammo_mult"])
	crit_chance = float(cs["crit_chance"])
	cd_mult = float(cs["cd_mult"])
	ult_mult = float(cs["ult_mult"])
	revive_speed_mult = float(cs["revive_speed_mult"])
	ai_skill_mult = float(cs["ai_skill_mult"])

	var cosm: Dictionary = SaveManager.get_selected_cosmetic_colors(wid)
	band_color = cosm["band"] as Color
	armor_color = cosm["armor"] as Color

	var sig: String = String(meta["sig_weapon"])
	weapon_order = [sig, "ak", "m4", "pistols"]
	weapon_idx = 0
	for w_id in ["ak", "m4", "pistols", "sniper"]:
		var wm: Dictionary = GameData.WEAPONS[w_id]
		var m_sz: int = int(round(float(wm["mag_size"]) * (ammo_mult if w_id != "pistols" else 1.0)))
		mag[w_id] = m_sz
		var r_sz: int = int(wm["start_reserve"])
		reserve[w_id] = -1 if bool(wm["unlimited_reserve"]) else int(round(float(r_sz) * ammo_mult))

	# Non-sniper warriors default to holding their signature melee weapon or AK; MIKO starts on sniper
	if wid == "jim" or wid == "ken" or wid == "dino":
		weapon_idx = 0
	else:
		weapon_idx = 0

	is_downed = false
	is_dead = false
	can_be_targeted = true
	was_downed = false
	revive_progress = 0.0
	downed_timer = 20.0
	victory_pose = false

func get_current_weapon() -> String:
	return weapon_order[weapon_idx]

func cycle_weapon(dir: int = 1) -> void:
	weapon_idx = (weapon_idx + dir + weapon_order.size()) % weapon_order.size()
	is_reloading = false
	reload_timer = 0.0
	AudioManager.play_sfx("switch", 0.04)

func select_weapon(w_id: String) -> void:
	var idx: int = weapon_order.find(w_id)
	if idx >= 0:
		weapon_idx = idx
		is_reloading = false
		reload_timer = 0.0

func get_ammo_display() -> String:
	var w_id: String = get_current_weapon()
	var wm: Dictionary = GameData.WEAPONS[w_id]
	if bool(wm["is_melee"]):
		return "∞ MELEE"
	var m: int = int(mag.get(w_id, 0))
	if bool(wm["unlimited_reserve"]):
		return "%d / ∞" % m
	var r: int = int(reserve.get(w_id, 0))
	return "%d / %d" % [m, r]

func add_ammo(w_id: String, amount: int) -> void:
	if not reserve.has(w_id) or int(reserve[w_id]) < 0:
		return
	reserve[w_id] = int(reserve[w_id]) + amount

func heal(amount: float) -> void:
	if is_dead:
		return
	hp = minf(max_hp, hp + amount)

func add_armor(amount: float) -> void:
	armor_hp = minf(max_armor_hp, armor_hp + amount)

func take_damage(raw_amount: float, _knock_dir: float = 0.0) -> void:
	if is_dead or is_downed or dodge_timer > 0.0 or victory_pose:
		return
	if shield_timer > 0.0:
		return
	var dmg: float = maxf(1.5, raw_amount * (1.0 - defense))
	if in_tank:
		if battle != null and bool(battle.get("mech_merged")):
			dmg = maxf(0.2, dmg * 0.08)
		else:
			dmg = maxf(0.5, dmg * 0.20)
	run_damage_taken += dmg
	flash_white = 1.0
	if armor_hp > 0.0:
		var absorbed: float = minf(armor_hp, dmg * 0.72)
		armor_hp -= absorbed
		dmg -= absorbed
	hp -= dmg
	if hp <= 0.0:
		hp = 0.0
		is_downed = true
		was_downed = true
		downed_timer = 20.0
		revive_progress = 0.0
		AudioManager.play_sfx("downed")
		if battle != null:
			battle.call("on_warrior_downed", self)

func get_damage_buff_mult() -> float:
	var m: float = 1.0
	if damage_boost_timer > 0.0:
		m *= 1.45
	if fury_timer > 0.0:
		m *= 1.45
	if deadeye_timer > 0.0:
		m *= 1.55
	return m

func tick(dt: float, zombies: Array, allies: Array, pickups: Array) -> void:
	anim_time += dt
	flash_white = maxf(0.0, flash_white - dt * 5.5)
	muzzle_flash = maxf(0.0, muzzle_flash - dt * 11.0)
	slash_arc = maxf(0.0, slash_arc - dt * 5.5)
	melee_anim_timer = maxf(0.0, melee_anim_timer - dt)

	fire_cd = maxf(0.0, fire_cd - dt)
	melee_cd = maxf(0.0, melee_cd - dt)
	dodge_cd = maxf(0.0, dodge_cd - dt)
	dodge_timer = maxf(0.0, dodge_timer - dt)
	special_cd_timer = maxf(0.0, special_cd_timer - dt)
	ultimate_cd_timer = maxf(0.0, ultimate_cd_timer - dt)
	deadeye_timer = maxf(0.0, deadeye_timer - dt)
	fury_timer = maxf(0.0, fury_timer - dt)
	speed_boost_timer = maxf(0.0, speed_boost_timer - dt)
	damage_boost_timer = maxf(0.0, damage_boost_timer - dt)
	shield_timer = maxf(0.0, shield_timer - dt)

	if in_tank and not is_dead and not is_downed:
		can_be_targeted = true
		input_jump = false
		input_dodge = false
		input_reload = false
		input_special = false
		input_ultimate = false
		return

	if is_dead:
		can_be_targeted = false
		anim_state = "dead"
		queue_redraw()
		return

	if victory_pose:
		can_be_targeted = false
		anim_state = "victory"
		queue_redraw()
		return

	if is_downed:
		can_be_targeted = false
		anim_state = "downed"
		downed_timer -= dt
		if downed_timer <= 0.0:
			is_downed = false
			is_dead = true
			if battle != null:
				battle.call("on_warrior_defeated", self)
		queue_redraw()
		return

	can_be_targeted = true

	# Shadow Slash flurry ultimate for KEN
	if shadow_slashes_left > 0:
		shadow_slash_timer -= dt
		if shadow_slash_timer <= 0.0:
			shadow_slash_timer = 0.14
			shadow_slashes_left -= 1
			_perform_shadow_slash_hit(zombies)

	# Active dash (KEN Lightning Dash or DINO Spear Charge)
	if dash_timer > 0.0:
		dash_timer -= dt
		position.x += dash_vx * dt
		var r_max: float = 9999999.0 if (battle != null and bool(battle.get("right_side_siege"))) else 760.0
		position.x = clampf(position.x, -760.0, r_max)
		anim_state = "special"
		for z in zombies:
			if z == null or bool(z.get("dead")):
				continue
			var zid: int = z.get_instance_id()
			if not dash_hit_ids.has(zid) and absf((z as Node2D).position.x - position.x) < 62.0:
				dash_hit_ids[zid] = true
				var is_c: bool = randf() < crit_chance
				var d_amt: float = dash_damage * (1.6 if is_c else 1.0)
				z.call("take_damage", d_amt, signf(dash_vx), 210.0, self, String(GameData.WARRIORS[wid]["sig_weapon"]), false, is_c)
				run_damage_dealt += d_amt
		queue_redraw()
		return

	# Handle reload timer
	if is_reloading:
		reload_timer -= dt
		if reload_timer <= 0.0:
			_finish_reload()

	is_reviving_ally = false
	var move_x: float = 0.0
	var want_fire: bool = false
	var want_melee: bool = false
	var want_jump: bool = false
	var want_dodge: bool = false
	var want_reload: bool = false
	var want_special: bool = false
	var want_ultimate: bool = false

	if is_player:
		move_x = input_move_x
		want_fire = input_fire
		want_melee = input_melee
		want_jump = input_jump
		want_dodge = input_dodge
		want_reload = input_reload
		want_special = input_special
		want_ultimate = input_ultimate
		input_jump = false
		input_dodge = false
		input_reload = false
		input_special = false
		input_ultimate = false
	else:
		var ai_act: Dictionary = _compute_ai(dt, zombies, allies, pickups)
		move_x = float(ai_act["move_x"])
		want_fire = bool(ai_act["fire"])
		want_melee = bool(ai_act["melee"])
		want_jump = bool(ai_act["jump"])
		want_dodge = bool(ai_act["dodge"])
		want_reload = bool(ai_act["reload"])
		want_special = bool(ai_act["special"])
		want_ultimate = bool(ai_act["ultimate"])
		is_reviving_ally = bool(ai_act["reviving"])

	# Player proximity auto-revive of downed teammates
	if is_player:
		for a in allies:
			if a != self and bool(a.get("is_downed")):
				if absf((a as Node2D).position.x - position.x) < 62.0:
					_advance_revive(a, dt)
					is_reviving_ally = true
					break

	# Movement & jumping
	var cur_speed: float = speed * (1.30 if speed_boost_timer > 0.0 else 1.0) * (1.18 if fury_timer > 0.0 else 1.0)
	if want_dodge and dodge_cd <= 0.0:
		dodge_timer = 0.28
		dodge_cd = 1.65
		var dir: float = signf(move_x) if absf(move_x) > 0.1 else facing
		vx = dir * cur_speed * 2.15
		facing = dir
		AudioManager.play_sfx("switch", 0.15)
	elif dodge_timer <= 0.0:
		vx = move_x * cur_speed
		if absf(move_x) > 0.08:
			facing = 1.0 if move_x > 0.0 else -1.0

	if want_jump and on_ground:
		vy = float(GameData.WARRIORS[wid]["jump_vel"])
		on_ground = false

	position.x += vx * dt
	var r_max_m: float = 9999999.0 if (battle != null and bool(battle.get("right_side_siege"))) else 760.0
	position.x = clampf(position.x, -760.0, r_max_m)
	if not on_ground:
		vy += 1250.0 * dt
		position.y += vy * dt
		if position.y >= ground_y:
			position.y = ground_y
			vy = 0.0
			on_ground = true

	# Footstep audio for controlled warrior
	if is_player and on_ground and absf(vx) > 60.0:
		step_snd_timer -= dt
		if step_snd_timer <= 0.0:
			step_snd_timer = 0.28
			AudioManager.play_sfx("step", 0.12)

	# Auto-aim toward nearest zombie if enabled (or for AI)
	if (not is_player or bool(SaveManager.get_setting("auto_aim", true))) and (want_fire or want_melee or want_special):
		var nearest: Node2D = _find_nearest_zombie(zombies, 900.0)
		if nearest != null and absf(move_x) < 0.05:
			facing = 1.0 if nearest.position.x >= position.x else -1.0
		elif nearest != null and (want_fire or want_melee):
			facing = 1.0 if nearest.position.x >= position.x else -1.0

	if want_reload and not is_reloading:
		_start_reload()
	if want_special and special_cd_timer <= 0.0:
		_use_special(zombies)
	if want_ultimate and ultimate_cd_timer <= 0.0:
		_use_ultimate(zombies, allies)
	if want_melee and melee_cd <= 0.0:
		_perform_melee(zombies)
	if want_fire and fire_cd <= 0.0 and not is_reloading:
		var w_id: String = get_current_weapon()
		if bool(GameData.WEAPONS[w_id]["is_melee"]):
			if melee_cd <= 0.0:
				_perform_melee(zombies)
		else:
			_fire_weapon(w_id, zombies)

	# Animation state selection
	if dodge_timer > 0.0:
		anim_state = "dodge"
	elif not on_ground:
		anim_state = "jump"
	elif is_reviving_ally:
		anim_state = "revive"
	elif melee_anim_timer > 0.0:
		anim_state = "melee"
	elif is_reloading:
		anim_state = "reload"
	elif muzzle_flash > 0.2:
		anim_state = "shoot"
	elif absf(vx) > cur_speed * 0.65:
		anim_state = "run"
	elif absf(vx) > 15.0:
		anim_state = "walk"
	else:
		anim_state = "idle"

	queue_redraw()

func _advance_revive(ally: Node, dt: float) -> void:
	var cur_p: float = float(ally.get("revive_progress")) + dt * 0.48 * revive_speed_mult
	ally.set("revive_progress", cur_p)
	if cur_p >= 1.0:
		ally.set("is_downed", false)
		ally.set("revive_progress", 0.0)
		var rev_hp: float = float(ally.get("max_hp")) * 0.48
		ally.set("hp", rev_hp)
		run_revivals += 1
		AudioManager.play_sfx("revive")
		if battle != null:
			battle.call("on_warrior_revived", self, ally)

func _start_reload() -> void:
	var w_id: String = get_current_weapon()
	var wm: Dictionary = GameData.WEAPONS[w_id]
	if bool(wm["is_melee"]):
		return
	var max_m: int = int(round(float(wm["mag_size"]) * (ammo_mult if w_id != "pistols" else 1.0)))
	if int(mag.get(w_id, 0)) >= max_m:
		return
	if not bool(wm["unlimited_reserve"]) and int(reserve.get(w_id, 0)) <= 0:
		# Auto switch to Dual Pistols when completely dry
		select_weapon("pistols")
		return
	is_reloading = true
	reload_timer = float(wm["reload_time"]) * reload_mult
	AudioManager.play_sfx("reload", 0.05)

func _finish_reload() -> void:
	is_reloading = false
	var w_id: String = get_current_weapon()
	var wm: Dictionary = GameData.WEAPONS[w_id]
	if bool(wm["is_melee"]):
		return
	var max_m: int = int(round(float(wm["mag_size"]) * (ammo_mult if w_id != "pistols" else 1.0)))
	var cur_m: int = int(mag.get(w_id, 0))
	var needed: int = max_m - cur_m
	if bool(wm["unlimited_reserve"]):
		mag[w_id] = max_m
	else:
		var avail: int = int(reserve.get(w_id, 0))
		var take: int = mini(needed, avail)
		mag[w_id] = cur_m + take
		reserve[w_id] = avail - take

func _fire_weapon(w_id: String, zombies: Array) -> void:
	var wm: Dictionary = GameData.WEAPONS[w_id]
	var cur_m: int = int(mag.get(w_id, 0))
	if cur_m <= 0:
		if not bool(wm["unlimited_reserve"]) and int(reserve.get(w_id, 0)) <= 0:
			select_weapon("pistols")
			if is_player and battle != null:
				battle.call("show_toast", "OUT OF AMMO -> DUAL PISTOLS", Color(1.0, 0.82, 0.35))
			return
		_start_reload()
		return

	mag[w_id] = cur_m - 1
	var rate_mult: float = 0.65 if deadeye_timer > 0.0 else 1.0
	fire_cd = float(wm["fire_rate"]) * rate_mult
	muzzle_flash = 1.0
	shots_fired += 1
	AudioManager.play_sfx(w_id, 0.09)

	# Auto-reload Dual Pistols or auto-switch empty primaries
	if int(mag[w_id]) <= 0:
		if bool(wm["unlimited_reserve"]) or int(reserve.get(w_id, 0)) > 0:
			_start_reload()
		else:
			select_weapon("pistols")

	var range_px: float = float(wm["range"])
	var pierce_left: int = int(wm["pierce"]) + (2 if deadeye_timer > 0.0 else 0)
	var base_dmg: float = float(wm["damage"]) * firearm_mult * get_damage_buff_mult()
	if w_id == "sniper" and wid == "miko":
		base_dmg *= 1.18
	var spread: float = float(wm["spread"]) * (0.15 if deadeye_timer > 0.0 else 1.0)
	var origin_pt := position + Vector2(facing * 26.0, -48.0 * float(GameData.WARRIORS[wid]["scale"]))

	# Sort zombies in firing direction by distance
	var candidates: Array = []
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dzx: float = (z as Node2D).position.x - position.x
		if dzx * facing >= -12.0 and absf(dzx) <= range_px:
			candidates.append(z)
	candidates.sort_custom(func(a, b): return absf((a as Node2D).position.x - position.x) < absf((b as Node2D).position.x - position.x))

	var hit_end_x: float = origin_pt.x + facing * range_px
	var did_hit: bool = false
	for z in candidates:
		if pierce_left <= 0:
			break
		# Slight spread miss chance only at long range
		var accuracy: float = float(GameData.WARRIORS[wid]["accuracy"])
		if deadeye_timer > 0.0:
			accuracy = 1.0
		if randf() > accuracy + (1.0 - spread) * 0.08:
			continue
		var is_hs: bool = (randf() < (0.58 if deadeye_timer > 0.0 else (0.28 if w_id == "sniper" else 0.14)))
		var is_crit: bool = (randf() < (1.0 if deadeye_timer > 0.0 else crit_chance))
		var mult: float = (float(GameData.WARRIORS[wid]["headshot_mult"]) if is_hs else 1.0) * (float(GameData.WARRIORS[wid]["crit_mult"]) if is_crit else 1.0)
		var dmg: float = base_dmg * mult
		z.call("take_damage", dmg, facing, float(wm["knockback"]), self, w_id, is_hs, is_crit)
		run_damage_dealt += dmg
		did_hit = true
		hit_end_x = (z as Node2D).position.x
		pierce_left -= 1

	if did_hit:
		shots_hit += 1

	if battle != null:
		var col: Color = Color(0.55, 0.85, 1.0) if w_id == "sniper" else Color(1.0, 0.90, 0.45)
		battle.call("spawn_tracer", origin_pt, Vector2(hit_end_x, origin_pt.y + randf_range(-8.0, 8.0)), col, 3.0 if w_id == "sniper" else 1.6)

func _perform_melee(zombies: Array) -> void:
	var meta: Dictionary = GameData.WARRIORS[wid]
	melee_cd = float(meta["melee_cooldown"])
	melee_anim_timer = minf(0.24, melee_cd * 0.8)
	slash_arc = 1.0
	combo_step = (combo_step + 1) % 3
	var sig: String = String(meta["sig_weapon"])
	AudioManager.play_sfx(sig if sig in ["katana", "greatsword", "spear"] else "katana", 0.10)

	var rng_px: float = float(meta["melee_range"])
	var dmg_base: float = float(meta["melee_damage"]) * melee_mult * get_damage_buff_mult() * (1.25 if combo_step == 2 else 1.0)
	var max_hits: int = 5 if wid == "jim" else (3 if wid == "dino" else 2)
	var hit_count: int = 0
	var kb: float = 210.0 if wid == "jim" else (140.0 if wid == "dino" else 85.0)
	for z in zombies:
		if hit_count >= max_hits:
			break
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx * facing >= -24.0 and absf(dx) <= rng_px:
			var is_c: bool = randf() < crit_chance
			var d_amt: float = dmg_base * (float(meta["crit_mult"]) if is_c else 1.0)
			z.call("take_damage", d_amt, facing, kb, self, sig, false, is_c)
			run_damage_dealt += d_amt
			hit_count += 1

func _use_special(zombies: Array) -> void:
	var meta: Dictionary = GameData.WARRIORS[wid]
	special_cd_timer = float(meta["special_cd"]) * cd_mult
	AudioManager.play_sfx("ability")
	match wid:
		"miko":
			# Piercing Shot: huge line beam piercing all zombies!
			var dmg: float = 195.0 * firearm_mult * get_damage_buff_mult()
			var o_pt := position + Vector2(facing * 30.0, -48.0)
			var end_x: float = position.x + facing * 1150.0
			for z in zombies:
				if z == null or bool(z.get("dead")):
					continue
				if ((z as Node2D).position.x - position.x) * facing >= -12.0:
					z.call("take_damage", dmg, facing, 260.0, self, "ability", true, true)
					run_damage_dealt += dmg
			muzzle_flash = 1.0
			if battle != null:
				battle.call("spawn_tracer", o_pt, Vector2(end_x, o_pt.y), Color(0.35, 0.85, 1.0), 6.5)
				battle.call("add_screen_shake", 9.0)
		"ken":
			# Lightning Dash
			dash_vx = facing * 920.0
			dash_timer = 0.24
			dash_damage = 115.0 * melee_mult * get_damage_buff_mult()
			dash_hit_ids.clear()
			dodge_timer = 0.30
			if battle != null:
				battle.call("add_screen_shake", 6.0)
		"jim":
			# Ground Smash
			AudioManager.play_sfx("explosion")
			for z in zombies:
				if z == null or bool(z.get("dead")):
					continue
				var dx: float = (z as Node2D).position.x - position.x
				if absf(dx) <= 210.0:
					var d_amt: float = 120.0 * melee_mult * get_damage_buff_mult()
					z.call("take_damage", d_amt, 1.0 if dx >= 0 else -1.0, 340.0, self, "ability", false, true)
					run_damage_dealt += d_amt
			if battle != null:
				battle.call("spawn_ring", position + Vector2(0, -10), 210.0, Color(0.95, 0.72, 0.25))
				battle.call("add_screen_shake", 13.0)
		"dino":
			# Spear Charge
			dash_vx = facing * 740.0
			dash_timer = 0.34
			dash_damage = 128.0 * melee_mult * get_damage_buff_mult()
			dash_hit_ids.clear()
			dodge_timer = 0.38
			if battle != null:
				battle.call("add_screen_shake", 8.0)

func _use_ultimate(zombies: Array, allies: Array) -> void:
	var meta: Dictionary = GameData.WARRIORS[wid]
	ultimate_cd_timer = float(meta["ultimate_cd"]) * cd_mult
	AudioManager.play_sfx("ultimate")
	match wid:
		"miko":
			deadeye_timer = 8.0 * ult_mult
			if battle != null:
				battle.call("show_toast", "MIKO: DEADEYE ACTIVE!", Color(0.35, 0.78, 1.0))
				battle.call("spawn_ring", position + Vector2(0, -45), 90.0, Color(0.35, 0.78, 1.0))
		"ken":
			shadow_slashes_left = 7
			shadow_slash_timer = 0.05
			dodge_timer = 1.05
			if battle != null:
				battle.call("show_toast", "KEN: SHADOW SLASH!", Color(1.0, 0.35, 0.35))
		"jim":
			AudioManager.play_sfx("explosion")
			for z in zombies:
				if z == null or bool(z.get("dead")):
					continue
				var dx: float = (z as Node2D).position.x - position.x
				if absf(dx) <= 460.0:
					var d_amt: float = 210.0 * melee_mult * ult_mult * get_damage_buff_mult()
					z.call("take_damage", d_amt, 1.0 if dx >= 0 else -1.0, 400.0, self, "ability", false, true)
					run_damage_dealt += d_amt
			if battle != null:
				battle.call("show_toast", "JIM: EARTHQUAKE!", Color(0.96, 0.76, 0.25))
				battle.call("spawn_ring", position + Vector2(0, -10), 460.0, Color(1.0, 0.65, 0.20))
				battle.call("add_screen_shake", 18.0)
		"dino":
			for a in allies:
				if a != null and not bool(a.get("is_dead")):
					if absf((a as Node2D).position.x - position.x) <= 520.0 or a == self:
						a.set("fury_timer", 10.0 * ult_mult)
			if battle != null:
				battle.call("show_toast", "DINO: SPARTAN FURY! TEAM BOOSTED!", Color(1.0, 0.85, 0.25))
				battle.call("spawn_ring", position + Vector2(0, -35), 320.0, Color(1.0, 0.82, 0.22))
				battle.call("add_screen_shake", 10.0)

func _perform_shadow_slash_hit(zombies: Array) -> void:
	var target: Node2D = _find_nearest_zombie(zombies, 420.0)
	if target != null:
		var r_max_s: float = 9999999.0 if (battle != null and bool(battle.get("right_side_siege"))) else 750.0
		position.x = clampf(target.position.x - facing * 42.0, -750.0, r_max_s)
		facing = 1.0 if target.position.x >= position.x else -1.0
		slash_arc = 1.0
		AudioManager.play_sfx("katana", 0.22)
		var dmg: float = 95.0 * melee_mult * ult_mult * get_damage_buff_mult()
		target.call("take_damage", dmg, facing, 140.0, self, "ability", true, true)
		run_damage_dealt += dmg

func _find_nearest_zombie(zombies: Array, max_d: float) -> Node2D:
	var best: Node2D = null
	var best_d: float = max_d
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var d: float = absf((z as Node2D).position.x - position.x)
		if d < best_d:
			best_d = d
			best = z as Node2D
	return best

func _compute_ai(dt: float, zombies: Array, allies: Array, pickups: Array) -> Dictionary:
	var out: Dictionary = {
		"move_x": 0.0, "fire": false, "melee": false, "jump": false,
		"dodge": false, "reload": false, "special": false, "ultimate": false, "reviving": false,
	}
	ai_think_timer -= dt

	# 1. Revive downed ally if safe
	var downed_ally: Node2D = null
	for a in allies:
		if a != self and bool(a.get("is_downed")):
			downed_ally = a as Node2D
			break
	if downed_ally != null:
		var nearest_to_ally: float = 9999.0
		for z in zombies:
			if z != null and not bool(z.get("dead")):
				nearest_to_ally = minf(nearest_to_ally, absf((z as Node2D).position.x - downed_ally.position.x))
		if nearest_to_ally > 110.0 or hp > max_hp * 0.5:
			var dx_a: float = downed_ally.position.x - position.x
			if absf(dx_a) > 48.0:
				out["move_x"] = signf(dx_a)
			else:
				_advance_revive(downed_ally, dt)
				out["reviving"] = true
			return out

	# 2. Collect urgent health or ammo pickup
	for p in pickups:
		if p == null or bool(p.get("collected")):
			continue
		var pt: String = String(p.get("pickup_type"))
		var pd: float = absf((p as Node2D).position.x - position.x)
		var wants_it: bool = (pt == "health" and hp < max_hp * 0.65) or (pt == "armor" and armor_hp < 40.0) or (pt in ["sniper_ammo", "ak_ammo", "m4_ammo"] and pd < 200.0)
		if wants_it and pd < 280.0:
			out["move_x"] = signf((p as Node2D).position.x - position.x)
			break

	# 3. Tactical command positioning
	if ai_command == "follow" or ai_command == "regroup":
		var dx_c: float = ai_command_anchor.x - position.x
		var tol: float = 75.0 if ai_command == "regroup" else 135.0
		if absf(dx_c) > tol:
			out["move_x"] = signf(dx_c)
	elif ai_command == "hold":
		var dx_h: float = ai_hold_x - position.x
		if absf(dx_h) > 45.0:
			out["move_x"] = signf(dx_h)

	# 4. Combat targeting by warrior specialty
	var nearest: Node2D = _find_nearest_zombie(zombies, 980.0)
	if nearest == null:
		return out

	var dx: float = nearest.position.x - position.x
	var dist: float = absf(dx)
	facing = 1.0 if dx >= 0.0 else -1.0
	var pref_range: float = float(GameData.WARRIORS[wid]["preferred_range"])

	# Smart weapon selection per role
	if wid == "miko":
		if int(reserve.get("sniper", 0)) > 0 or int(mag.get("sniper", 0)) > 0:
			if get_current_weapon() != "sniper":
				select_weapon("sniper")
		elif int(reserve.get("m4", 0)) > 0 or int(mag.get("m4", 0)) > 0:
			if get_current_weapon() != "m4":
				select_weapon("m4")
		else:
			if get_current_weapon() != "pistols":
				select_weapon("pistols")
		# Kite back if zombie gets too close
		if dist < 170.0 and ai_command != "hold":
			out["move_x"] = -signf(dx)
			if dist < 85.0:
				out["dodge"] = true
		elif dist > 520.0 and ai_command == "attack":
			out["move_x"] = signf(dx)
		if dist < 820.0:
			out["fire"] = true
	else:
		# KEN, JIM, DINO aggressively hold frontline & swap to ranged when far
		var sig: String = String(GameData.WARRIORS[wid]["sig_weapon"])
		var melee_r: float = float(GameData.WARRIORS[wid]["melee_range"])
		if dist <= melee_r + 18.0:
			if get_current_weapon() != sig:
				select_weapon(sig)
			out["melee"] = true
		elif dist > melee_r + 80.0 and ai_command == "attack":
			out["move_x"] = signf(dx)
			if int(mag.get("ak", 0)) > 0 or int(reserve.get("ak", 0)) > 0:
				if get_current_weapon() != "ak":
					select_weapon("ak")
			elif get_current_weapon() != "pistols":
				select_weapon("pistols")
			if dist < 560.0:
				out["fire"] = true
		else:
			if ai_command == "attack" and dist > pref_range:
				out["move_x"] = signf(dx)
			out["melee"] = true

	# Smart Special / Ultimate usage
	var nearby_count: int = 0
	for z in zombies:
		if z != null and not bool(z.get("dead")) and absf((z as Node2D).position.x - position.x) < 230.0:
			nearby_count += 1
	if special_cd_timer <= 0.0 and ((wid == "miko" and dist > 180.0) or nearby_count >= 2):
		out["special"] = true
	if ultimate_cd_timer <= 0.0 and nearby_count >= 4:
		out["ultimate"] = true
	if not is_reloading and int(mag.get(get_current_weapon(), 1)) <= 0:
		out["reload"] = true

	return out

func _draw() -> void:
	StickmanRenderer.draw_warrior(
		self, Vector2.ZERO, wid, facing, anim_state, anim_time,
		get_current_weapon(), band_color, armor_color, is_player,
		flash_white, fury_timer > 0.0, shield_timer > 0.0, muzzle_flash, slash_arc
	)
	var sc: float = float(GameData.WARRIORS[wid]["scale"])
	var bar_y: float = -88.0 * sc
	# Overhead compact HP / armor bar
	if not is_dead and not victory_pose:
		var bw: float = 42.0
		draw_rect(Rect2(-bw * 0.5, bar_y, bw, 5.0), Color(0.06, 0.07, 0.10, 0.85))
		var hp_col: Color = band_color if is_player else (Color(0.26, 0.86, 0.44) if hp > max_hp * 0.45 else Color(0.95, 0.34, 0.24))
		if is_downed:
			hp_col = Color(1.0, 0.72, 0.18)
			draw_rect(Rect2(-bw * 0.5, bar_y, bw * clampf(downed_timer / 20.0, 0.0, 1.0), 5.0), hp_col)
			if revive_progress > 0.01:
				draw_rect(Rect2(-bw * 0.5, bar_y - 6.0, bw * revive_progress, 4.0), Color(0.35, 0.96, 0.58))
		else:
			draw_rect(Rect2(-bw * 0.5, bar_y, bw * clampf(hp / max_hp, 0.0, 1.0), 5.0), hp_col)
			if armor_hp > 0.0:
				draw_rect(Rect2(-bw * 0.5, bar_y - 4.0, bw * clampf(armor_hp / max_armor_hp, 0.0, 1.0), 3.0), Color(0.55, 0.82, 1.0))
