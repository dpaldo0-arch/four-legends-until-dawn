class_name AbramsTank
extends Node2D
## Drivable armored vehicle supporting 4 distinct tanks:
##   - "abrams"   : M1 Abrams  (120mm, 10 shots, M2 .50 cal MG ∞)
##   - "bradley"  : M2 Bradley (25mm/TOW, 18 shots, 7.62 coaxial MG ∞)
##   - "leopard2" : Leopard 2  (120mm L/55, 12 shots, MG3 roof MG ∞)
##   - "tiger"    : Tiger I    (88mm KwK 36, 10 shots, MG 34 roof MG ∞)
## Every tank has a main cannon + unlimited roof machine gun + AI crew support when unmanned by player!

const MAX_CANNON_SHOTS: int = 10

const TANK_SPECS: Dictionary = {
	"abrams": {
		"name": "M1 ABRAMS",
		"short": "ABRAMS",
		"preferred_wid": "dino",
		"hull_main": Color(0.56, 0.50, 0.36),
		"hull_dark": Color(0.36, 0.32, 0.24),
		"hull_hi": Color(0.70, 0.64, 0.48),
		"drive_speed": 180.0,
		"max_cannon": 10,
		"cannon_cd": 1.05,
		"cannon_dmg": 480.0,
		"cannon_blast": 195.0,
		"cannon_range": 860.0,
		"cannon_color": Color(1.0, 0.82, 0.32),
		"mg_cd": 0.09,
		"mg_dmg": 34.0,
		"mg_pierce": 2,
		"barrel_len": 124.0,
		"barrel_w": 8.0,
		"wheels": 7,
		"slot_offset_x": 0.0,
	},
	"bradley": {
		"name": "M2 BRADLEY",
		"short": "BRADLEY",
		"preferred_wid": "miko",
		"hull_main": Color(0.35, 0.44, 0.28),
		"hull_dark": Color(0.22, 0.28, 0.18),
		"hull_hi": Color(0.48, 0.58, 0.39),
		"drive_speed": 218.0,
		"max_cannon": 18,
		"cannon_cd": 0.58,
		"cannon_dmg": 265.0,
		"cannon_blast": 145.0,
		"cannon_range": 820.0,
		"cannon_color": Color(0.48, 0.88, 1.0),
		"mg_cd": 0.065,
		"mg_dmg": 28.0,
		"mg_pierce": 2,
		"barrel_len": 96.0,
		"barrel_w": 5.8,
		"wheels": 6,
		"slot_offset_x": -390.0,
	},
	"leopard2": {
		"name": "LEOPARD 2",
		"short": "LEO 2",
		"preferred_wid": "ken",
		"hull_main": Color(0.24, 0.35, 0.26),
		"hull_dark": Color(0.14, 0.22, 0.16),
		"hull_hi": Color(0.36, 0.49, 0.38),
		"drive_speed": 198.0,
		"max_cannon": 12,
		"cannon_cd": 0.90,
		"cannon_dmg": 460.0,
		"cannon_blast": 185.0,
		"cannon_range": 890.0,
		"cannon_color": Color(1.0, 0.56, 0.38),
		"mg_cd": 0.075,
		"mg_dmg": 32.0,
		"mg_pierce": 2,
		"barrel_len": 134.0,
		"barrel_w": 7.6,
		"wheels": 7,
		"slot_offset_x": -195.0,
	},
	"tiger": {
		"name": "TIGER I",
		"short": "TIGER",
		"preferred_wid": "jim",
		"hull_main": Color(0.34, 0.36, 0.39),
		"hull_dark": Color(0.19, 0.21, 0.23),
		"hull_hi": Color(0.48, 0.50, 0.54),
		"drive_speed": 148.0,
		"max_cannon": 10,
		"cannon_cd": 1.15,
		"cannon_dmg": 590.0,
		"cannon_blast": 225.0,
		"cannon_range": 860.0,
		"cannon_color": Color(1.0, 0.72, 0.28),
		"mg_cd": 0.085,
		"mg_dmg": 36.0,
		"mg_pierce": 2,
		"barrel_len": 120.0,
		"barrel_w": 8.8,
		"wheels": 8,
		"slot_offset_x": -585.0,
	},
}

var battle: Node = null
var tank_type: String = "abrams"
var display_name: String = "M1 ABRAMS"
var short_name: String = "ABRAMS"
var occupant: WarriorEntity = null
var facing: float = 1.0
var ground_y: float = 535.0
var drive_speed: float = 180.0
var max_cannon_shots: int = MAX_CANNON_SHOTS

var cannon_shots: int = MAX_CANNON_SHOTS
var cannon_cd: float = 0.0
var mg_cd: float = 0.0
var mg_flash: float = 0.0
var cannon_flash: float = 0.0
var cannon_recoil: float = 0.0
var tread_phase: float = 0.0
var anim_time: float = 0.0
var crush_cd: float = 0.0
var show_enter_hint: bool = false
var ai_cannon_think: float = 0.8

var tank_level: int = 1
var base_max_cannon: int = MAX_CANNON_SHOTS
var base_drive_speed: float = 180.0
var cannon_dmg_mult: float = 1.0
var mg_dmg_mult: float = 1.0
var blast_mult: float = 1.0
var level_up_fx: float = 0.0

func get_spec() -> Dictionary:
	return TANK_SPECS.get(tank_type, TANK_SPECS["abrams"]) as Dictionary

func setup(p_battle: Node, p_pos: Vector2, p_ground_y: float, p_type: String = "abrams") -> void:
	battle = p_battle
	tank_type = p_type if TANK_SPECS.has(p_type) else "abrams"
	var sp: Dictionary = get_spec()
	display_name = String(sp["name"])
	short_name = String(sp["short"])
	base_drive_speed = float(sp["drive_speed"])
	base_max_cannon = int(sp["max_cannon"])
	tank_level = 1
	drive_speed = base_drive_speed
	max_cannon_shots = base_max_cannon
	cannon_dmg_mult = 1.0
	mg_dmg_mult = 1.0
	blast_mult = 1.0
	level_up_fx = 0.0
	position = p_pos
	ground_y = p_ground_y
	facing = 1.0
	cannon_shots = max_cannon_shots
	cannon_cd = 0.0
	mg_cd = 0.0
	ai_cannon_think = randf_range(0.5, 1.8)
	occupant = null

func level_up_to(new_level: int, refill_ammo: bool = true) -> void:
	if new_level <= tank_level:
		return
	tank_level = new_level
	var lv_bonus: int = tank_level - 1
	cannon_dmg_mult = 1.0 + float(lv_bonus) * 0.18
	mg_dmg_mult = 1.0 + float(lv_bonus) * 0.16
	blast_mult = minf(1.6, 1.0 + float(lv_bonus) * 0.06)
	drive_speed = base_drive_speed * minf(1.38, 1.0 + float(lv_bonus) * 0.04)
	max_cannon_shots = base_max_cannon + lv_bonus * 2
	if refill_ammo:
		cannon_shots = max_cannon_shots
	level_up_fx = 1.0
	if battle != null:
		battle.call("spawn_ring", position + Vector2(0, -40.0), 125.0, Color(1.0, 0.88, 0.30))

func is_occupied() -> bool:
	return occupant != null and not occupant.is_dead and not occupant.is_downed

func try_enter(w: WarriorEntity, ignore_distance: bool = false) -> bool:
	if w == null or w.is_dead or w.is_downed:
		return false
	if is_occupied():
		return false
	if not ignore_distance and absf(w.position.x - position.x) > 220.0:
		return false
	occupant = w
	w.in_tank = true
	w.can_be_targeted = true
	w.position = position
	w.facing = facing
	w.visible = false
	AudioManager.play_sfx("reload", 0.06)
	if battle != null and w.is_player:
		battle.call("show_toast", "IN %s! HOLD MG ∞ OR TAP CANNON (%d/%d)" % [display_name, cannon_shots, max_cannon_shots], get_spec()["cannon_color"] as Color)
	return true

func exit_tank() -> void:
	if occupant == null:
		return
	var w: WarriorEntity = occupant
	occupant = null
	w.in_tank = false
	w.visible = true
	var min_x: float = -760.0
	var max_x: float = 9999999.0 if (battle != null and bool(battle.get("right_side_siege"))) else 760.0
	w.position = Vector2(clampf(position.x - 56.0, min_x, max_x), ground_y)
	w.on_ground = true
	AudioManager.play_sfx("switch", 0.05)

func fire_cannon(zombies: Array) -> bool:
	if not is_occupied():
		return false
	var sp: Dictionary = get_spec()
	if cannon_shots <= 0:
		if battle != null and occupant.is_player:
			battle.call("show_toast", "%s CANNON EMPTY (0/%d) — USE MG ∞!" % [display_name, max_cannon_shots], Color(1.0, 0.45, 0.25))
		cannon_cd = 0.35
		return false
	if cannon_cd > 0.0:
		return false

	cannon_shots -= 1
	cannon_cd = float(sp["cannon_cd"])
	cannon_flash = 1.0
	cannon_recoil = 20.0 if tank_type != "bradley" else 11.0
	AudioManager.play_sfx("tank_cannon", 0.07)
	if battle != null:
		battle.call("add_screen_shake", 16.0 if occupant.is_player else 6.0)

	var barrel_len: float = float(sp["barrel_len"])
	var muzzle := position + Vector2(facing * barrel_len, -54.0)
	var max_range: float = float(sp["cannon_range"])
	var impact_x: float = position.x + facing * max_range
	var best_d: float = max_range
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx * facing >= 20.0 and absf(dx) < best_d:
			best_d = absf(dx)
			impact_x = (z as Node2D).position.x

	var blast_r: float = float(sp["cannon_blast"]) * blast_mult
	var base_dmg: float = float(sp["cannon_dmg"]) * cannon_dmg_mult
	var impact_pt := Vector2(impact_x, ground_y - 26.0)
	if battle != null:
		var t_col: Color = sp["cannon_color"] as Color
		battle.call("spawn_tracer", muzzle, impact_pt, t_col, 9.0 if tank_type == "tiger" else (5.5 if tank_type == "bradley" else 8.0))
		battle.call("spawn_ring", impact_pt, blast_r, Color(1.0, 0.56, 0.16))
		battle.call("_spawn_particle_burst", impact_pt, Color(1.0, 0.62, 0.18), 18 if occupant.is_player else 8)
		battle.call("_spawn_particle_burst", impact_pt, Color(0.28, 0.26, 0.24), 8 if occupant.is_player else 4)

	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - impact_x
		if absf(dx) <= blast_r:
			var falloff: float = lerpf(1.0, 0.52, absf(dx) / blast_r)
			var dmg: float = base_dmg * falloff
			var kb_dir: float = facing if absf(dx) < 12.0 else signf(dx)
			z.call("take_damage", dmg, kb_dir, 420.0, occupant, "tank_cannon", false, true)
			occupant.run_damage_dealt += dmg

	if battle != null and occupant.is_player:
		if cannon_shots == 0:
			battle.call("show_toast", "%s CANNON EMPTY (0/%d) — MG ∞ READY!" % [display_name, max_cannon_shots], Color(1.0, 0.42, 0.22))
		else:
			battle.call("show_toast", "%s BOOM! CANNON: %d / %d LEFT" % [short_name, cannon_shots, max_cannon_shots], sp["cannon_color"] as Color)
	return true

func fire_mg(zombies: Array) -> bool:
	if not is_occupied() or mg_cd > 0.0:
		return false
	var sp: Dictionary = get_spec()
	mg_cd = float(sp["mg_cd"])
	mg_flash = 1.0
	if occupant.is_player:
		AudioManager.play_sfx("tank_mg", 0.09)
		if battle != null:
			battle.call("add_screen_shake", 2.0)

	var mg_muzzle := position + Vector2(facing * 52.0, -88.0)
	var range_px: float = 980.0
	var candidates: Array = []
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx * facing >= -20.0 and absf(dx) <= range_px:
			candidates.append(z)
	candidates.sort_custom(func(a, b): return absf((a as Node2D).position.x - position.x) < absf((b as Node2D).position.x - position.x))

	var end_x: float = mg_muzzle.x + facing * range_px
	var pierce_left: int = int(sp["mg_pierce"])
	var base_dmg: float = float(sp["mg_dmg"]) * mg_dmg_mult
	for z in candidates:
		if pierce_left <= 0:
			break
		var is_hs: bool = randf() < 0.22
		var is_crit: bool = randf() < 0.16
		var dmg: float = base_dmg * (1.8 if is_hs else 1.0) * (1.5 if is_crit else 1.0)
		z.call("take_damage", dmg, facing, 115.0, occupant, "tank_mg", is_hs, is_crit)
		occupant.run_damage_dealt += dmg
		end_x = (z as Node2D).position.x
		pierce_left -= 1

	if battle != null:
		battle.call("spawn_tracer", mg_muzzle, Vector2(end_x, mg_muzzle.y + randf_range(12.0, 42.0)), Color(1.0, 0.92, 0.48), 2.4)
	return true

func tick(dt: float, move_x: float, want_mg: bool, want_cannon: bool, zombies: Array, active_player: WarriorEntity) -> void:
	anim_time += dt
	cannon_cd = maxf(0.0, cannon_cd - dt)
	mg_cd = maxf(0.0, mg_cd - dt)
	mg_flash = maxf(0.0, mg_flash - dt * 14.0)
	cannon_flash = maxf(0.0, cannon_flash - dt * 8.0)
	cannon_recoil = lerpf(cannon_recoil, 0.0, minf(1.0, dt * 8.0))
	crush_cd = maxf(0.0, crush_cd - dt)

	if is_occupied():
		show_enter_hint = false
		var siege: bool = battle != null and bool(battle.get("right_side_siege"))
		var min_x: float = -720.0
		var max_x: float = 9999999.0 if siege else 640.0

		if absf(move_x) > 0.08:
			position.x += move_x * drive_speed * dt
			position.x = clampf(position.x, min_x, max_x)
			tread_phase += move_x * dt * 14.0
			# Light tread knockback / crush damage when driving through zombies
			if crush_cd <= 0.0:
				var hit_any: bool = false
				for z in zombies:
					if z == null or bool(z.get("dead")):
						continue
					if absf((z as Node2D).position.x - position.x) < 78.0:
						z.call("take_damage", 26.0, signf(move_x), 260.0, occupant, "tank_mg", false, false)
						hit_any = true
				if hit_any:
					crush_cd = 0.32

		# Keep barrel/MG aimed toward nearest live zombie (or right side in Endless Siege!)
		var nearest_z: Node2D = null
		var best_d: float = 1280.0
		for z in zombies:
			if z == null or bool(z.get("dead")):
				continue
			var d: float = absf((z as Node2D).position.x - position.x)
			if d < best_d:
				best_d = d
				nearest_z = z as Node2D
		if nearest_z != null:
			facing = 1.0 if nearest_z.position.x >= position.x else -1.0
		elif siege:
			facing = 1.0
		elif absf(move_x) > 0.08:
			facing = 1.0 if move_x > 0.0 else -1.0

		occupant.position = position
		occupant.facing = facing
		if want_mg:
			fire_mg(zombies)
		if want_cannon:
			fire_cannon(zombies)
	else:
		if occupant != null:
			exit_tank()
		show_enter_hint = active_player != null and not active_player.is_dead and not active_player.is_downed and absf(active_player.position.x - position.x) <= 220.0

	queue_redraw()

func tick_ai_crew(dt: float, zombies: Array, leader_x: float, slot_offset: float) -> void:
	## Autonomous AI control when a teammate rides this tank!
	if not is_occupied() or occupant.is_player:
		return
	var target_x: float = maxf(-690.0, leader_x + slot_offset)
	var dx_form: float = target_x - position.x
	var move_x: float = 0.0
	if absf(dx_form) > 28.0:
		move_x = clampf(dx_form / 120.0, -1.0, 1.0)

	# Shoot roof MG continuously at any zombie in range
	var want_mg: bool = false
	var nearby_cnt: int = 0
	var has_heavy: bool = false
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var d: float = absf((z as Node2D).position.x - position.x)
		if d < 920.0:
			want_mg = true
		if d < 820.0:
			nearby_cnt += 1
			if String(z.get("ztype")) in ["boss", "brute", "mutant", "armored"]:
				has_heavy = true

	# Smart cannon usage on clusters / heavies
	ai_cannon_think = maxf(0.0, ai_cannon_think - dt)
	var want_can: bool = false
	if cannon_shots > 0 and cannon_cd <= 0.0 and ai_cannon_think <= 0.0:
		if nearby_cnt >= 3 or has_heavy:
			want_can = true
			ai_cannon_think = randf_range(1.6, 2.8)

	tick(dt, move_x, want_mg, want_can, zombies, null)

func _draw() -> void:
	var f: float = 1.0 if facing >= 0.0 else -1.0
	var sp: Dictionary = get_spec()
	var hull_col: Color = sp["hull_main"] as Color
	var dark_col: Color = sp["hull_dark"] as Color
	var hi_col: Color = sp["hull_hi"] as Color
	var steel := Color(0.16, 0.18, 0.20)
	var track_col := Color(0.09, 0.09, 0.11)
	var wheels: int = int(sp["wheels"])
	var barrel_len: float = float(sp["barrel_len"])
	var barrel_w: float = float(sp["barrel_w"])

	# Ground shadow
	draw_rect(Rect2(-82, -3, 164, 9), Color(0, 0, 0, 0.42))

	# Track assembly
	var tr_w: float = 152.0 if tank_type == "tiger" else 148.0
	draw_rect(Rect2(-tr_w * 0.5, -24, tr_w, 22), track_col)
	draw_arc(Vector2(-tr_w * 0.5 + 4, -13), 11.0, PI * 0.5, PI * 1.5, 10, track_col, 6.0)
	draw_arc(Vector2(tr_w * 0.5 - 4, -13), 11.0, -PI * 0.5, PI * 0.5, 10, track_col, 6.0)

	# Road wheels (unique count/style per tank)
	var span: float = tr_w - 30.0
	for i in range(wheels):
		var wx: float = -span * 0.5 + float(i) * (span / float(maxi(1, wheels - 1)))
		var wr: float = 8.8 if tank_type == "tiger" else 8.0
		draw_circle(Vector2(wx, -13), wr, Color(0.15, 0.16, 0.18))
		draw_circle(Vector2(wx, -13), wr * 0.56, dark_col)
		var spoke_ang: float = tread_phase + float(i) * 0.6
		draw_line(Vector2(wx, -13), Vector2(wx + cos(spoke_ang) * (wr * 0.5), -13 + sin(spoke_ang) * (wr * 0.5)), steel, 1.5)

	# Animated tread cleats
	for i in range(10):
		var offset: float = fmod(float(i) * 15.0 + tread_phase * 2.0, tr_w - 2.0)
		if offset < 0.0:
			offset += tr_w - 2.0
		draw_rect(Rect2(-tr_w * 0.5 + 1.0 + offset, -2.5, 7.0, 2.5), Color(0.28, 0.28, 0.30))

	# Distinct Hull Silhouette per Tank
	var hull: PackedVector2Array
	if tank_type == "bradley":
		hull = PackedVector2Array([
			Vector2(-74 * f, -22), Vector2(-74 * f, -46),
			Vector2(48 * f, -46), Vector2(78 * f, -32), Vector2(72 * f, -22),
		])
	elif tank_type == "tiger":
		hull = PackedVector2Array([
			Vector2(-79 * f, -22), Vector2(-79 * f, -44),
			Vector2(66 * f, -44), Vector2(80 * f, -32), Vector2(78 * f, -22),
		])
	elif tank_type == "leopard2":
		hull = PackedVector2Array([
			Vector2(-78 * f, -22), Vector2(-70 * f, -43),
			Vector2(50 * f, -43), Vector2(84 * f, -30), Vector2(74 * f, -22),
		])
	else: # abrams
		hull = PackedVector2Array([
			Vector2(-78 * f, -22), Vector2(-72 * f, -42),
			Vector2(54 * f, -44), Vector2(82 * f, -32), Vector2(76 * f, -22),
		])
	draw_colored_polygon(hull, hull_col)
	draw_polyline(hull, dark_col, 2.2)

	# Side armor skirt panels + unique emblems
	for i in range(5):
		var sx: float = -58.0 + float(i) * 23.0
		draw_rect(Rect2(sx, -35, 20, 14), dark_col if i % 2 == 0 else hull_col.darkened(0.12))
		draw_rect(Rect2(sx, -35, 20, 14), Color(0.14, 0.14, 0.15), false, 1.1)
	if tank_type == "tiger":
		# Iconic Balkenkreuz-inspired cross emblem on Tiger hull
		draw_rect(Rect2(-4 * f - 6, -34, 12, 12), Color(0.12, 0.12, 0.12))
		draw_line(Vector2(-4 * f - 5, -28), Vector2(-4 * f + 5, -28), Color(0.92, 0.92, 0.92), 2.5)
		draw_line(Vector2(-4 * f, -33), Vector2(-4 * f, -23), Color(0.92, 0.92, 0.92), 2.5)
	elif tank_type == "bradley":
		# Rear troop ramp seam
		draw_line(Vector2(-66 * f, -44), Vector2(-66 * f, -23), Color(0.12, 0.16, 0.10), 2.0)

	# Headlight glow cone
	draw_circle(Vector2(72 * f, -34), 3.4, Color(1.0, 0.96, 0.72))
	var beam := PackedVector2Array([
		Vector2(74 * f, -36), Vector2(170 * f, -60),
		Vector2(170 * f, -6), Vector2(74 * f, -30),
	])
	draw_colored_polygon(beam, Color(1.0, 0.94, 0.68, 0.08))

	# Main Cannon Barrel (with recoil kick!)
	var rec_x: float = -cannon_recoil * f
	var barrel_start := Vector2(20 * f + rec_x, -55 if tank_type == "bradley" else -54)
	var barrel_end := Vector2(barrel_len * f + rec_x, barrel_start.y)
	draw_line(barrel_start, barrel_end, dark_col, barrel_w)
	draw_line(barrel_start + Vector2(0, -1.5), barrel_end + Vector2(0, -1.5), hi_col, maxf(1.8, barrel_w * 0.34))
	if tank_type == "tiger":
		# Iconic Tiger I double-baffle muzzle brake
		draw_rect(Rect2(barrel_end.x - 8 * f, barrel_end.y - 7.0, 14.0 * f, 14.0), dark_col)
	elif tank_type == "abrams" or tank_type == "leopard2":
		# Bore evacuator mid-barrel bulge
		var ev_x: float = (66.0 if tank_type == "leopard2" else 62.0) * f + rec_x
		draw_rect(Rect2(ev_x - 10.0, barrel_start.y - 6.0, 20.0, 12.0), hull_col)

	if cannon_flash > 0.05:
		var fc := barrel_end + Vector2(f * 18.0 * cannon_flash, 0)
		draw_circle(fc, 28.0 * cannon_flash, Color(1.0, 0.62, 0.16, cannon_flash * 0.85))
		draw_circle(fc, 15.0 * cannon_flash, Color(1.0, 0.96, 0.75, cannon_flash))

	# Distinct Turret Silhouette per Tank
	var turret: PackedVector2Array
	if tank_type == "bradley":
		turret = PackedVector2Array([
			Vector2(-32 * f, -46), Vector2(-30 * f, -68),
			Vector2(18 * f, -68), Vector2(28 * f, -56), Vector2(26 * f, -46),
		])
	elif tank_type == "leopard2":
		# Iconic wedge arrowhead composite turret front!
		turret = PackedVector2Array([
			Vector2(-56 * f, -43), Vector2(-50 * f, -67),
			Vector2(12 * f, -67), Vector2(54 * f, -55), Vector2(36 * f, -43),
		])
	elif tank_type == "tiger":
		# Iconic heavy boxy Panzer turret
		turret = PackedVector2Array([
			Vector2(-44 * f, -44), Vector2(-42 * f, -70),
			Vector2(30 * f, -70), Vector2(34 * f, -58), Vector2(32 * f, -44),
		])
	else: # abrams
		turret = PackedVector2Array([
			Vector2(-52 * f, -44), Vector2(-46 * f, -67),
			Vector2(14 * f, -68), Vector2(44 * f, -58), Vector2(36 * f, -44),
		])
	draw_colored_polygon(turret, hi_col.darkened(0.08))
	draw_polyline(turret, dark_col, 2.2)

	# Bradley side-mounted TOW missile launcher box!
	if tank_type == "bradley":
		draw_rect(Rect2(-12 * f - 8, -73, 18, 13), Color(0.24, 0.30, 0.20))
		draw_rect(Rect2(-12 * f - 8, -73, 18, 13), Color(0.12, 0.14, 0.10), false, 1.4)
		draw_circle(Vector2(-12 * f + 6 * f, -67), 3.0, Color(0.95, 0.45, 0.22))

	# Radio antenna
	draw_line(Vector2(-40 * f, -67), Vector2(-48 * f - sin(anim_time * 7.0) * 3.0, -108), Color(0.18, 0.18, 0.20), 1.6)

	# Commander cupola + Roof-mounted Unlimited Machine Gun
	draw_rect(Rect2(-8 * f - 10, -76, 20, 9), dark_col)
	if is_occupied():
		draw_circle(Vector2(-6 * f, -82), 6.2, Color(0.06, 0.07, 0.09))
		draw_line(Vector2(-12 * f, -84), Vector2(0 * f, -84), occupant.band_color, 2.8)
	var mg_base := Vector2(4 * f, -88)
	var mg_tip := Vector2(52 * f, -88)
	draw_line(Vector2(4 * f, -76), mg_base, steel, 3.0)
	draw_rect(Rect2((4.0 * f) - 7.0, -93.0, 14.0, 9.0), Color(0.20, 0.22, 0.24))
	draw_line(mg_base, mg_tip, Color(0.14, 0.15, 0.17), 3.6)
	draw_rect(Rect2((-4.0 * f) - 4.0, -86.0, 8.0, 7.0), Color(0.28, 0.34, 0.20))
	if mg_flash > 0.08:
		var mfc := mg_tip + Vector2(f * 10.0 * mg_flash, 0)
		draw_circle(mfc, 10.0 * mg_flash, Color(1.0, 0.90, 0.42, mg_flash))

	# World-space status label
	var font: Font = ThemeDB.fallback_font
	var name_col: Color = sp["cannon_color"] as Color
	if is_occupied():
		var col: Color = name_col if cannon_shots > 0 else Color(1.0, 0.42, 0.28)
		var txt: String = "%s LV.%d  %d/%d | MG ∞" % [short_name, tank_level, cannon_shots, max_cannon_shots] if cannon_shots > 0 else "%s LV.%d EMPTY | MG ∞" % [short_name, tank_level]
		draw_string(font, Vector2(-108, -118), txt, HORIZONTAL_ALIGNMENT_CENTER, 216, 11, col)
	elif show_enter_hint:
		var bob: float = sin(anim_time * 6.0) * 3.0
		draw_string(font, Vector2(-108, -118 + bob), "[T] ENTER %s LV.%d" % [display_name, tank_level], HORIZONTAL_ALIGNMENT_CENTER, 216, 12, name_col)
	else:
		draw_string(font, Vector2(-96, -118), "%s LV.%d (%d/%d)" % [short_name, tank_level, cannon_shots, max_cannon_shots], HORIZONTAL_ALIGNMENT_CENTER, 192, 11, Color(0.84, 0.88, 0.94, 0.85))
