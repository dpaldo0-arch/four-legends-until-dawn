class_name AirSupportUnit
extends Node2D
## Overhead air support units hovering above the battlefield & following the convoy forever right:
##   - "f35b"   : F-35B Lightning II (STOVL hovering jet sending curved Havoc Missile salvos!)
##   - "apache" : AH-64 Apache gunship (30mm Chain Gun bursts + Hydra Rocket barrages!)
## Both level up automatically every wave alongside tanks and zombies.

var battle: Node = null
var unit_type: String = "f35b" # "f35b" | "apache"
var unit_level: int = 1
var ground_y: float = 535.0
var hover_height: float = 330.0
var follow_offset_x: float = -80.0
var anim_time: float = 0.0

var main_cd: float = 1.6
var gun_cd: float = 0.2
var dmg_mult: float = 1.0
var rockets: Array[Dictionary] = []
var gun_flash: float = 0.0
var bay_open: float = 0.0

func setup(p_battle: Node, p_type: String, p_ground_y: float) -> void:
	battle = p_battle
	unit_type = p_type
	ground_y = p_ground_y
	unit_level = 1
	dmg_mult = 1.0
	if unit_type == "f35b":
		hover_height = 355.0
		follow_offset_x = -120.0
		main_cd = 1.8
	else: # apache
		hover_height = 245.0
		follow_offset_x = -320.0
		main_cd = 2.6
		gun_cd = 0.22
	position = Vector2(follow_offset_x, ground_y - hover_height)
	rockets.clear()

func level_up_to(new_level: int) -> void:
	if new_level <= unit_level:
		return
	unit_level = new_level
	dmg_mult = 1.0 + float(unit_level - 1) * 0.18

func launch_salvo(zombies: Array, forced: bool = false) -> bool:
	if battle == null:
		return false
	var targets: Array = []
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx >= -180.0 and dx <= 1250.0:
			targets.append(z)
	if targets.is_empty() and not forced:
		return false

	var count: int = (4 + mini(4, unit_level - 1)) if unit_type == "f35b" else (4 + mini(3, unit_level - 1))
	bay_open = 1.0
	if unit_type == "f35b":
		AudioManager.play_sfx("explosion", 0.10)
	else:
		AudioManager.play_sfx("tank_cannon", 0.16)

	for i in range(count):
		var tx: float = position.x + 420.0 + float(i) * 95.0
		if not targets.is_empty():
			var tz: Node2D = targets[i % targets.size()] as Node2D
			tx = tz.position.x + randf_range(-28.0, 28.0)
		var sp := position + Vector2(22.0 + float(i) * 8.0, 18.0)
		var dur: float = randf_range(0.48, 0.72) if unit_type == "f35b" else randf_range(0.32, 0.48)
		rockets.append({
			"p": sp,
			"start": sp,
			"target": Vector2(tx, ground_y - 22.0),
			"t": 0.0,
			"dur": dur,
			"arc": randf_range(-85.0, -30.0) if unit_type == "f35b" else -10.0,
			"kind": "havoc" if unit_type == "f35b" else "hydra",
			"dmg": (340.0 if unit_type == "f35b" else 220.0) * dmg_mult,
			"blast": (145.0 if unit_type == "f35b" else 110.0),
		})
	return true

func _fire_apache_chaingun(zombies: Array) -> void:
	if battle == null:
		return
	var best: Node2D = null
	var best_d: float = 1150.0
	for z in zombies:
		if z == null or bool(z.get("dead")):
			continue
		var dx: float = (z as Node2D).position.x - position.x
		if dx >= -80.0 and dx < best_d:
			best_d = dx
			best = z as Node2D
	if best == null:
		return
	gun_flash = 1.0
	var lead_w: WarriorEntity = battle.call("get_active_warrior") as WarriorEntity
	var muzzle := position + Vector2(36.0, 22.0)
	var dmg: float = 34.0 * dmg_mult
	best.call("take_damage", dmg, 1.0, 95.0, lead_w, "apache_gun", randf() < 0.2, randf() < 0.14)
	if lead_w != null:
		lead_w.run_damage_dealt += dmg
	battle.call("spawn_tracer", muzzle, best.position + Vector2(0, -34.0), Color(1.0, 0.72, 0.24), 2.8)

func tick(dt: float, anchor_x: float, zombies: Array) -> void:
	anim_time += dt
	gun_flash = maxf(0.0, gun_flash - dt * 12.0)
	bay_open = maxf(0.0, bay_open - dt * 1.4)

	# Smoothly hover overhead relative to convoy / camera anchor (unlimited right!)
	var target_x: float = anchor_x + follow_offset_x + sin(anim_time * 0.9) * 38.0
	var target_y: float = ground_y - hover_height + sin(anim_time * 2.1) * 9.0
	position.x = lerpf(position.x, target_x, minf(1.0, dt * 3.2))
	position.y = lerpf(position.y, target_y, minf(1.0, dt * 4.0))

	# Automatic weapons firing
	main_cd -= dt
	if main_cd <= 0.0:
		if launch_salvo(zombies, false):
			var base_cd: float = 2.1 if unit_type == "f35b" else 2.9
			main_cd = maxf(1.05, base_cd - float(unit_level - 1) * 0.10)
		else:
			main_cd = 0.45

	if unit_type == "apache":
		gun_cd -= dt
		if gun_cd <= 0.0:
			gun_cd = maxf(0.10, 0.18 - float(unit_level - 1) * 0.01)
			_fire_apache_chaingun(zombies)

	# Update flying Havoc missiles & Hydra rockets
	var kept: Array[Dictionary] = []
	var lead_w: WarriorEntity = battle.call("get_active_warrior") as WarriorEntity if battle != null else null
	for r in rockets:
		var t_val: float = float(r["t"]) + dt
		var dur: float = float(r["dur"])
		var frac: float = clampf(t_val / dur, 0.0, 1.0)
		var st: Vector2 = r["start"] as Vector2
		var tg: Vector2 = r["target"] as Vector2
		var pos_now: Vector2 = st.lerp(tg, frac)
		pos_now.y += sin(frac * PI) * float(r["arc"])
		r["p"] = pos_now
		r["t"] = t_val
		if frac >= 1.0:
			# Impact explosion!
			var br: float = float(r["blast"])
			var bd: float = float(r["dmg"])
			if battle != null:
				var ring_c: Color = Color(1.0, 0.36, 0.18) if String(r["kind"]) == "havoc" else Color(1.0, 0.72, 0.24)
				battle.call("spawn_ring", tg, br, ring_c)
				battle.call("_spawn_particle_burst", tg, ring_c, 10)
				battle.call("add_screen_shake", 6.5 if String(r["kind"]) == "havoc" else 4.0)
			for z in zombies:
				if z == null or bool(z.get("dead")):
					continue
				var dx: float = (z as Node2D).position.x - tg.x
				if absf(dx) <= br:
					z.call("take_damage", bd, 1.0 if dx >= 0 else -1.0, 310.0, lead_w, String(r["kind"]), false, true)
					if lead_w != null:
						lead_w.run_damage_dealt += bd
		else:
			kept.append(r)
	rockets = kept
	queue_redraw()

func _draw() -> void:
	# Draw flying Havoc missiles / Hydra rockets in local coordinates
	for r in rockets:
		var lp: Vector2 = (r["p"] as Vector2) - position
		var is_havoc: bool = String(r["kind"]) == "havoc"
		var tail_off: Vector2 = Vector2(-24.0, -14.0)
		draw_line(lp, lp + tail_off, Color(0.92, 0.94, 0.98, 0.55), 3.0 if is_havoc else 2.0)
		draw_circle(lp + Vector2(-4, -2), 5.0 if is_havoc else 3.5, Color(1.0, 0.55, 0.18))
		draw_rect(Rect2(lp.x - 5, lp.y - 2.5, 11.0 if is_havoc else 8.0, 5.0 if is_havoc else 3.5), Color(0.95, 0.26, 0.20) if is_havoc else Color(0.95, 0.86, 0.35))

	var font: Font = ThemeDB.fallback_font
	if unit_type == "f35b":
		# --- F-35B LIGHTNING II STOVL HOVERING STEALTH JET ---
		var body := Color(0.32, 0.35, 0.40)
		var dark := Color(0.18, 0.20, 0.24)
		var hi := Color(0.48, 0.52, 0.58)
		# Downward STOVL Lift-Fan & Rear Swiveled Nozzle plasma plumes!
		var flicker: float = 0.82 + sin(anim_time * 38.0) * 0.18
		var plume_l := PackedVector2Array([Vector2(6, 12), Vector2(-6, 12), Vector2(-12, 62 * flicker), Vector2(12, 62 * flicker)])
		var plume_r := PackedVector2Array([Vector2(-46, 10), Vector2(-60, 10), Vector2(-68, 72 * flicker), Vector2(-38, 72 * flicker)])
		draw_colored_polygon(plume_l, Color(0.32, 0.86, 1.0, 0.52))
		draw_colored_polygon(plume_r, Color(1.0, 0.62, 0.24, 0.62))
		# Main stealth fuselage
		var fuse := PackedVector2Array([
			Vector2(-74, -4), Vector2(-46, -12), Vector2(28, -11),
			Vector2(76, 2), Vector2(44, 12), Vector2(-62, 12),
		])
		draw_colored_polygon(fuse, body)
		draw_polyline(fuse, dark, 2.0)
		# Canted twin stealth tail fin
		var fin := PackedVector2Array([Vector2(-66, -6), Vector2(-50, -34), Vector2(-34, -8)])
		draw_colored_polygon(fin, dark)
		# Gold-tinted bubble stealth canopy
		var canopy := PackedVector2Array([Vector2(4, -10), Vector2(26, -20), Vector2(48, -6), Vector2(10, -4)])
		draw_colored_polygon(canopy, Color(0.95, 0.78, 0.26, 0.85))
		draw_polyline(canopy, hi, 1.5)
		# Swept stealth wing & open Havoc missile bay glow
		draw_line(Vector2(-24, 4), Vector2(22, 6), hi, 5.0)
		if bay_open > 0.1:
			draw_rect(Rect2(-12, 11, 34, 6), Color(1.0, 0.36, 0.18, bay_open))
		draw_string(font, Vector2(-72, -40), "F-35B LV.%d  HAVOC" % unit_level, HORIZONTAL_ALIGNMENT_CENTER, 144, 11, Color(0.42, 0.92, 1.0))
	else:
		# --- AH-64 APACHE ATTACK HELICOPTER ---
		var heli := Color(0.24, 0.28, 0.24)
		var dark := Color(0.12, 0.14, 0.12)
		var canopy_c := Color(0.62, 0.84, 0.96, 0.80)
		draw_set_transform(Vector2.ZERO, 0.08, Vector2.ONE) # Forward attack pitch!
		# Tail boom + tail fin + spinning tail rotor
		draw_line(Vector2(-26, -4), Vector2(-88, -10), heli, 9.0)
		var tfin := PackedVector2Array([Vector2(-86, -8), Vector2(-96, -32), Vector2(-78, -28), Vector2(-76, -8)])
		draw_colored_polygon(tfin, dark)
		var tr_ang: float = anim_time * 32.0
		draw_line(Vector2(-92 + cos(tr_ang) * 14, -22 + sin(tr_ang) * 14), Vector2(-92 - cos(tr_ang) * 14, -22 - sin(tr_ang) * 14), Color(0.85, 0.90, 0.95, 0.72), 2.5)
		# Armored fuselage + stepped dual tandem cockpit
		var body_h := PackedVector2Array([
			Vector2(-38, -14), Vector2(18, -16), Vector2(46, 0),
			Vector2(54, 10), Vector2(28, 16), Vector2(-34, 12),
		])
		draw_colored_polygon(body_h, heli)
		draw_polyline(body_h, dark, 2.0)
		var glass := PackedVector2Array([Vector2(6, -15), Vector2(26, -12), Vector2(46, 1), Vector2(8, 2)])
		draw_colored_polygon(glass, canopy_c)
		# Stub wing + Hydra rocket pod
		draw_rect(Rect2(-12, 6, 30, 12), dark)
		draw_circle(Vector2(18, 12), 4.0, Color(0.95, 0.45, 0.22))
		# Chin-mounted 30mm M230 Chain Gun
		draw_line(Vector2(26, 16), Vector2(44, 24), Color(0.15, 0.16, 0.18), 3.4)
		if gun_flash > 0.08:
			draw_circle(Vector2(48, 26), 9.0 * gun_flash, Color(1.0, 0.86, 0.36, gun_flash))
		# Landing gear wheels
		draw_line(Vector2(2, 14), Vector2(10, 24), dark, 2.5)
		draw_circle(Vector2(10, 24), 4.5, Color(0.08, 0.08, 0.09))
		# High-speed main rotor disc blur
		draw_line(Vector2(-4, -15), Vector2(-4, -27), dark, 4.5)
		var r_w: float = 82.0 + sin(anim_time * 48.0) * 8.0
		draw_line(Vector2(-4 - r_w, -27), Vector2(-4 + r_w, -27), Color(0.82, 0.88, 0.94, 0.62), 3.4)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_string(font, Vector2(-72, -46), "APACHE LV.%d  ROCKETS" % unit_level, HORIZONTAL_ALIGNMENT_CENTER, 144, 11, Color(1.0, 0.78, 0.32))
