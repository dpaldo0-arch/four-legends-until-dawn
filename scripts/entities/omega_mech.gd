class_name OmegaMech
extends Node2D
## Combined Transformer-style super mech formed when all 4 tanks merge:
##   - Tiger I     -> heavy charcoal legs + shin cannons
##   - M1 Abrams   -> desert-tan sloped armored torso + glowing Arc Reactor core
##   - M2 Bradley  -> olive-drab left shoulder + TOW missile pod
##   - Leopard 2   -> forest-green wedge right shoulder + long L/55 shoulder cannon
## Armed with SUPER MG ∞ (quad-stream piercing storm, unlimited ammo) + Mega Cannon!

var battle: Node = null
var mech_level: int = 1
var facing: float = 1.0
var ground_y: float = 535.0
var walk_phase: float = 0.0
var anim_time: float = 0.0
var merge_anim: float = 0.0 # 0 -> 1 over 0.8s during transformation

var super_mg_cd: float = 0.0
var super_mg_flash: float = 0.0
var mega_cannon_cd: float = 0.0
var mega_cannon_flash: float = 0.0
var mega_recoil: float = 0.0
var max_mega_shots: int = 20
var mega_shots: int = 20
var crush_cd: float = 0.0

var base_speed: float = 205.0
var drive_speed: float = 205.0
var dmg_mult: float = 1.0
var blast_mult: float = 1.0

func setup(p_battle: Node, p_pos: Vector2, p_ground_y: float, p_level: int = 1, p_initial_shots: int = 20) -> void:
	battle = p_battle
	position = p_pos
	ground_y = p_ground_y
	facing = 1.0
	mech_level = 1
	level_up_to(maxi(1, p_level), false)
	mega_shots = maxi(p_initial_shots, max_mega_shots)
	merge_anim = 0.0
	super_mg_cd = 0.0
	mega_cannon_cd = 0.0
	super_mg_flash = 0.0
	mega_cannon_flash = 0.0
	mega_recoil = 0.0
	visible = true

func level_up_to(new_level: int, refill_ammo: bool = true) -> void:
	if new_level < mech_level:
		return
	var increased: bool = new_level > mech_level
	mech_level = new_level
	var lv_bonus: int = mech_level - 1
	dmg_mult = 1.0 + float(lv_bonus) * 0.20
	blast_mult = minf(1.65, 1.0 + float(lv_bonus) * 0.07)
	drive_speed = base_speed * minf(1.40, 1.0 + float(lv_bonus) * 0.04)
	max_mega_shots = 20 + lv_bonus * 4
	if refill_ammo or increased:
		mega_shots = max_mega_shots
	if increased and battle != null:
		battle.call("spawn_ring", position + Vector2(0, -100.0), 210.0, Color(0.28, 0.94, 1.0))

func fire_super_mg(zombies: Array) -> bool:
	if super_mg_cd > 0.0 or battle == null:
		return false
	super_mg_cd = 0.055 # Blazing 18 rounds/sec quad-stream SUPER MG ∞!
	super_mg_flash = 1.0
	AudioManager.play_sfx("tank_mg", 0.14)
	battle.call("add_screen_shake", 2.8)

	var lead_w: WarriorEntity = battle.call("get_active_warrior") as WarriorEntity
	var range_px: float = 1100.0
	var candidates: Array = []
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx * facing >= -30.0 and absf(dx) <= range_px:
			candidates.append(z)
	candidates.sort_custom(func(a, b): return absf((a as Node2D).position.x - position.x) < absf((b as Node2D).position.x - position.x))

	var muzzles: Array[Vector2] = [
		position + Vector2(facing * 64.0, -148.0),
		position + Vector2(facing * 68.0, -134.0),
		position + Vector2(facing * 42.0, -182.0),
		position + Vector2(facing * 48.0, -72.0),
	]
	var hit_end_x: float = position.x + facing * range_px
	var pierce_left: int = 4 # Quad piercing storm tears straight through hordes!
	for z in candidates:
		if pierce_left <= 0:
			break
		var is_hs: bool = randf() < 0.28
		var is_crit: bool = randf() < 0.22
		var dmg: float = 48.0 * dmg_mult * (1.7 if is_hs else 1.0) * (1.45 if is_crit else 1.0)
		z.call("take_damage", dmg, facing, 175.0, lead_w, "omega_mg", is_hs, is_crit)
		if lead_w != null:
			lead_w.run_damage_dealt += dmg
		hit_end_x = (z as Node2D).position.x
		pierce_left -= 1

	for i in range(muzzles.size()):
		var t_col: Color = Color(0.32, 0.96, 1.0) if i % 2 == 0 else Color(1.0, 0.88, 0.32)
		var end_y: float = muzzles[i].y + randf_range(28.0, 118.0) if muzzles[i].y < ground_y - 120.0 else ground_y - randf_range(20.0, 56.0)
		battle.call("spawn_tracer", muzzles[i], Vector2(hit_end_x + randf_range(-20.0, 40.0), end_y), t_col, 3.6)
	return true

func fire_mega_cannon(zombies: Array) -> bool:
	if mega_cannon_cd > 0.0 or battle == null:
		return false
	if mega_shots <= 0:
		battle.call("show_toast", "MEGA CANNON EMPTY (0/%d) — USE SUPER MG ∞!" % max_mega_shots, Color(0.42, 0.92, 1.0))
		mega_cannon_cd = 0.32
		return false

	mega_shots -= 1
	mega_cannon_cd = 0.85
	mega_cannon_flash = 1.0
	mega_recoil = 24.0
	AudioManager.play_sfx("tank_cannon", 0.05)
	AudioManager.play_sfx("explosion", 0.06)
	battle.call("add_screen_shake", 20.0)

	var lead_w: WarriorEntity = battle.call("get_active_warrior") as WarriorEntity
	var muzzle := position + Vector2(facing * 124.0, -162.0)
	var max_range: float = 980.0
	var impact_x: float = position.x + facing * max_range
	var best_d: float = max_range
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx * facing >= 20.0 and absf(dx) < best_d:
			best_d = absf(dx)
			impact_x = (z as Node2D).position.x

	var blast_r: float = 285.0 * blast_mult
	var base_dmg: float = 820.0 * dmg_mult
	var impact_pt := Vector2(impact_x, ground_y - 30.0)
	battle.call("spawn_tracer", muzzle, impact_pt, Color(0.32, 0.96, 1.0), 18.0)
	battle.call("spawn_tracer", muzzle, impact_pt, Color(1.0, 0.94, 0.58), 8.0)
	battle.call("spawn_ring", impact_pt, blast_r, Color(0.32, 0.96, 1.0))
	battle.call("spawn_ring", impact_pt, blast_r * 0.72, Color(1.0, 0.62, 0.16))
	battle.call("_spawn_particle_burst", impact_pt, Color(0.32, 0.96, 1.0), 20)
	battle.call("_spawn_particle_burst", impact_pt, Color(1.0, 0.72, 0.22), 18)

	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - impact_x
		if absf(dx) <= blast_r:
			var falloff: float = lerpf(1.0, 0.58, absf(dx) / blast_r)
			var dmg: float = base_dmg * falloff
			var kb_dir: float = facing if absf(dx) < 12.0 else signf(dx)
			z.call("take_damage", dmg, kb_dir, 520.0, lead_w, "omega_cannon", false, true)
			if lead_w != null:
				lead_w.run_damage_dealt += dmg

	battle.call("show_toast", "OMEGA BEAM! %d / %d LEFT" % [mega_shots, max_mega_shots], Color(0.36, 0.96, 1.0))
	return true

func tick(dt: float, move_x: float, want_mg: bool, want_cannon: bool, zombies: Array) -> void:
	anim_time += dt
	merge_anim = minf(1.0, merge_anim + dt * 1.45)
	super_mg_cd = maxf(0.0, super_mg_cd - dt)
	mega_cannon_cd = maxf(0.0, mega_cannon_cd - dt)
	super_mg_flash = maxf(0.0, super_mg_flash - dt * 15.0)
	mega_cannon_flash = maxf(0.0, mega_cannon_flash - dt * 8.0)
	mega_recoil = lerpf(mega_recoil, 0.0, minf(1.0, dt * 8.0))
	crush_cd = maxf(0.0, crush_cd - dt)

	var siege: bool = battle != null and bool(battle.get("right_side_siege"))
	var min_x: float = -700.0
	var max_x: float = 9999999.0 if siege else 640.0

	if absf(move_x) > 0.08:
		position.x += move_x * drive_speed * dt
		position.x = clampf(position.x, min_x, max_x)
		walk_phase += move_x * dt * 8.5
		if crush_cd <= 0.0:
			var hit_any: bool = false
			var lead_w: WarriorEntity = battle.call("get_active_warrior") as WarriorEntity if battle != null else null
			for z in zombies:
				if z == null or bool(z.get("dead")):
					continue
				if absf((z as Node2D).position.x - position.x) < 92.0:
					z.call("take_damage", 55.0 * dmg_mult, signf(move_x), 340.0, lead_w, "omega_mg", false, false)
					hit_any = true
			if hit_any:
				crush_cd = 0.28

	# Keep facing aimed toward nearest live zombie (or right side in Endless Siege!)
	var nearest_z: Node2D = null
	var best_d: float = 1350.0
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

	if want_mg:
		fire_super_mg(zombies)
	if want_cannon:
		fire_mega_cannon(zombies)
	queue_redraw()

func _draw() -> void:
	var f: float = 1.0 if facing >= 0.0 else -1.0
	var s_ease: float = 1.0 - pow(1.0 - merge_anim, 3.0)
	var bob: float = absf(sin(walk_phase)) * 6.0
	var stride: float = sin(walk_phase) * 18.0

	# Transformer colors from all 4 merged tanks!
	var tiger_col := Color(0.36, 0.38, 0.42)     # Tiger I charcoal legs
	var tiger_dark := Color(0.18, 0.20, 0.23)
	var abrams_col := Color(0.58, 0.52, 0.36)    # M1 Abrams tan torso
	var abrams_dark := Color(0.35, 0.31, 0.22)
	var bradley_col := Color(0.34, 0.46, 0.28)   # M2 Bradley olive pod
	var bradley_dark := Color(0.20, 0.28, 0.16)
	var leo_col := Color(0.22, 0.37, 0.26)       # Leopard 2 forest shoulder
	var leo_dark := Color(0.13, 0.22, 0.16)
	var gold := Color(1.0, 0.84, 0.26)
	var cyan := Color(0.28, 0.96, 1.0)

	# Ground shadow + glowing merge aura
	draw_rect(Rect2(-92, -4, 184, 11), Color(0, 0, 0, 0.48))
	if merge_anim < 0.98:
		draw_circle(Vector2(0, -115), 140.0 * (1.0 - merge_anim * 0.4), Color(0.28, 0.96, 1.0, (1.0 - merge_anim) * 0.35))

	draw_set_transform(Vector2(0, -bob), 0.0, Vector2(lerpf(0.65, 1.0, s_ease), lerpf(0.55, 1.0, s_ease)))

	# --- 1. TIGER I HEAVY ARMORED LEGS ---
	for side in [-1.0, 1.0]:
		var lx: float = side * 34.0 + (stride if side > 0 else -stride) * 0.7
		# Armored foot tread block
		draw_rect(Rect2(lx - 24, -18, 48, 18), tiger_dark)
		draw_rect(Rect2(lx - 20, -15, 40, 12), tiger_col)
		# Shin / knee armor
		draw_rect(Rect2(lx - 18, -76, 36, 58), tiger_col)
		draw_rect(Rect2(lx - 18, -76, 36, 58), tiger_dark, false, 2.4)
		# Cross knee plate
		draw_circle(Vector2(lx + 4 * f, -58), 8.0, tiger_dark)
		draw_line(Vector2(lx + 4 * f - 4, -58), Vector2(lx + 4 * f + 4, -58), Color.WHITE, 2.0)
		draw_line(Vector2(lx + 4 * f, -62), Vector2(lx + 4 * f, -54), Color.WHITE, 2.0)

	# Tiger shin twin-barrel forward MG
	draw_line(Vector2(28 * f, -72), Vector2(56 * f, -72), Color(0.14, 0.15, 0.18), 6.0)

	# Pelvis / waist piston block
	draw_rect(Rect2(-40, -96, 80, 26), tiger_dark)
	draw_rect(Rect2(-34, -92, 68, 18), abrams_dark)

	# --- 2. M1 ABRAMS SLOPED CHEST TORSO + ARC REACTOR CORE ---
	var chest := PackedVector2Array([
		Vector2(-58, -96), Vector2(-68, -168),
		Vector2(68, -168), Vector2(58, -96),
	])
	draw_colored_polygon(chest, abrams_col)
	draw_polyline(chest, abrams_dark, 3.0)
	# Sloped front chest reactive plates
	draw_rect(Rect2(-48, -156, 96, 46), abrams_dark)
	draw_rect(Rect2(-44, -152, 88, 38), abrams_col.lightened(0.08))
	# Glowing Arc Reactor chest core!
	var pulse: float = 0.85 + sin(anim_time * 8.0) * 0.15
	draw_circle(Vector2(0, -133), 20.0 * pulse, Color(cyan.r, cyan.g, cyan.b, 0.35))
	draw_circle(Vector2(0, -133), 13.5, cyan)
	draw_circle(Vector2(0, -133), 7.0, Color.WHITE)
	draw_arc(Vector2(0, -133), 16.0, 0.0, TAU, 16, gold, 2.2)

	# --- 3. M2 BRADLEY SHOULDER & TOW MISSILE POD (BACK/UPPER) ---
	draw_rect(Rect2(-82 * f - 14, -196, 36, 44), bradley_col)
	draw_rect(Rect2(-82 * f - 14, -196, 36, 44), bradley_dark, false, 2.4)
	# 4 visible missile tube caps
	for row in range(2):
		for col in range(2):
			draw_circle(Vector2(-82 * f - 4 + col * 14, -186 + row * 16), 5.0, Color(0.95, 0.42, 0.20))

	# --- 4. LEOPARD 2 WEDGE SHOULDER & OMEGA L/55 RAIL CANNON (RIGHT/FRONT) ---
	var rec_x: float = -mega_recoil * f
	var sh_poly := PackedVector2Array([
		Vector2(38 * f, -166), Vector2(56 * f, -206),
		Vector2(98 * f, -188), Vector2(82 * f, -146),
	])
	draw_colored_polygon(sh_poly, leo_col)
	draw_polyline(sh_poly, leo_dark, 2.6)
	# Massive Combined Omega Rail Cannon
	var can_start := Vector2(40 * f + rec_x, -162)
	var can_end := Vector2(128 * f + rec_x, -162)
	draw_line(can_start, can_end, leo_dark, 14.0)
	draw_line(can_start + Vector2(0, -2.5), can_end + Vector2(0, -2.5), cyan, 4.0)
	draw_rect(Rect2(72 * f + rec_x - 12, -172, 24, 20), leo_col)
	if mega_cannon_flash > 0.05:
		draw_circle(can_end + Vector2(f * 20, 0), 34.0 * mega_cannon_flash, Color(cyan.r, cyan.g, cyan.b, mega_cannon_flash * 0.9))
		draw_circle(can_end + Vector2(f * 20, 0), 18.0 * mega_cannon_flash, Color.WHITE)

	# --- 5. SUPER MG ∞ FOREARM QUAD-GATLING ---
	var arm_x: float = 46 * f
	draw_rect(Rect2(arm_x - 16, -152, 34, 28), abrams_dark)
	draw_line(Vector2(arm_x + 4 * f, -145), Vector2(arm_x + 34 * f, -145), Color(0.14, 0.16, 0.19), 5.0)
	draw_line(Vector2(arm_x + 4 * f, -135), Vector2(arm_x + 34 * f, -135), Color(0.14, 0.16, 0.19), 5.0)
	if super_mg_flash > 0.08:
		draw_circle(Vector2(arm_x + 38 * f, -140), 15.0 * super_mg_flash, Color(1.0, 0.92, 0.42, super_mg_flash))
		draw_circle(Vector2(arm_x + 38 * f, -140), 9.0 * super_mg_flash, cyan)

	# --- 6. TRANSFORMER HEAD + GOLDEN SPARTAN V-FIN CREST ---
	draw_rect(Rect2(-24, -206, 48, 38), abrams_dark)
	draw_rect(Rect2(-19, -201, 38, 28), Color(0.20, 0.24, 0.30))
	# Glowing visor eye strip
	draw_rect(Rect2(-14 + 4 * f, -193, 28, 7), cyan)
	# Iconic Bold Golden Transformer V-Fin crest!
	draw_line(Vector2(0, -200), Vector2(-46, -234), Color(0.22, 0.14, 0.02), 11.0)
	draw_line(Vector2(0, -200), Vector2(46, -234), Color(0.22, 0.14, 0.02), 11.0)
	draw_line(Vector2(0, -200), Vector2(-46, -234), gold, 7.0)
	draw_line(Vector2(0, -200), Vector2(46, -234), gold, 7.0)
	draw_line(Vector2(0, -204), Vector2(0, -238), Color(1.0, 0.28, 0.22), 6.0)
	draw_circle(Vector2(0, -201), 6.5, gold)

	# Reset transform before crisp world label
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var font: Font = ThemeDB.fallback_font
	var txt: String = "OMEGA TITAN MECH LV.%d  %d/%d | SUPER MG ∞" % [mech_level, mega_shots, max_mega_shots]
	draw_string(font, Vector2(-175, -248), txt, HORIZONTAL_ALIGNMENT_CENTER, 350, 12, cyan)
