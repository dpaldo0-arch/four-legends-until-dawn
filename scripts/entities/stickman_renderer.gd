class_name StickmanRenderer
extends RefCounted
## High-craft procedural 2D articulated stickman renderer for warriors & zombies.
## Smooth limb kinematics, flowing capes/headbands, distinct weapons, and slash arcs.

static func draw_warrior(
	ci: CanvasItem,
	origin: Vector2,
	wid: String,
	facing: float,
	anim_state: String,
	anim_time: float,
	weapon_id: String,
	band_color: Color,
	armor_color: Color,
	is_selected: bool = false,
	flash_white: float = 0.0,
	fury_active: bool = false,
	shield_active: bool = false,
	muzzle_flash: float = 0.0,
	slash_arc: float = 0.0
) -> void:
	var meta: Dictionary = GameData.WARRIORS[wid]
	var sc: float = float(meta["scale"])
	var f: float = 1.0 if facing >= 0.0 else -1.0

	# Selection ring under feet
	if is_selected:
		ci.draw_arc(origin + Vector2(0, -3), 24.0 * sc, 0.0, TAU, 24, Color(band_color.r, band_color.g, band_color.b, 0.85), 2.5)
		# Floating indicator chevron above head
		var tip_y: float = origin.y - 102.0 * sc + sin(anim_time * 6.0) * 3.0
		var chev := PackedVector2Array([
			Vector2(origin.x, tip_y + 8),
			Vector2(origin.x - 7, tip_y - 2),
			Vector2(origin.x + 7, tip_y - 2),
		])
		ci.draw_colored_polygon(chev, band_color)

	# Ground shadow
	var shadow_col := Color(0, 0, 0, 0.34)
	_draw_ellipse(ci, origin + Vector2(0, 2), 18.0 * sc, 5.0 * sc, shadow_col)

	if fury_active:
		ci.draw_arc(origin + Vector2(0, -40 * sc), 38.0 * sc, 0.0, TAU, 20, Color(1.0, 0.78, 0.18, 0.52 + 0.25 * sin(anim_time * 12.0)), 3.0)

	# Body color (stickman black, flash white on hit)
	var body_col: Color = Color(0.06, 0.07, 0.09)
	if flash_white > 0.01:
		body_col = body_col.lerp(Color(1, 0.92, 0.86), flash_white)
		armor_color = armor_color.lerp(Color.WHITE, flash_white * 0.7)

	# Compute pose offsets
	var hip_y: float = -34.0 * sc
	var lean: float = 0.0
	var leg_swing: float = 0.0
	var bob: float = 0.0
	var arm_raise: float = 0.0
	var body_rot: float = 0.0
	var drop_y: float = 0.0

	match anim_state:
		"idle":
			bob = sin(anim_time * 3.2) * 2.0
			lean = 0.05 * f
		"walk":
			leg_swing = sin(anim_time * 11.0) * 0.65
			bob = absf(sin(anim_time * 11.0)) * -3.5
			lean = 0.12 * f
		"run":
			leg_swing = sin(anim_time * 16.0) * 0.95
			bob = absf(sin(anim_time * 16.0)) * -5.5
			lean = 0.22 * f
		"jump":
			leg_swing = 0.45
			bob = -4.0
			lean = 0.08 * f
		"dodge":
			leg_swing = 0.7
			lean = 0.55 * f
			body_rot = 0.35 * f
			drop_y = 6.0
		"melee":
			lean = 0.32 * f
			arm_raise = 1.0 - clampf(fmod(anim_time * 5.0, 1.0), 0.0, 1.0)
			leg_swing = 0.42
		"shoot":
			lean = 0.08 * f
			bob = -1.0
		"reload":
			lean = 0.14 * f
			bob = 2.0
			arm_raise = 0.35
		"special", "ultimate":
			lean = 0.38 * f
			arm_raise = 0.85
			bob = -4.0
		"downed":
			drop_y = 26.0 * sc
			body_rot = -1.25 * f
		"dead":
			drop_y = 30.0 * sc
			body_rot = -1.52 * f
		"revive":
			drop_y = 10.0 * sc
			lean = 0.35 * f
		"victory":
			bob = absf(sin(anim_time * 5.0)) * -7.0
			arm_raise = 1.25

	var hip := origin + Vector2(0, hip_y + bob + drop_y)
	var spine_dir := Vector2(sin(lean + body_rot), -cos(lean + body_rot))
	var shoulder := hip + spine_dir * (27.0 * sc)
	var head_pos := shoulder + spine_dir * (14.5 * sc)

	# DINO's flowing red cape behind body
	if wid == "dino":
		var wave1: float = sin(anim_time * 8.0) * 6.0
		var wave2: float = sin(anim_time * 8.0 - 1.3) * 11.0
		var cape_speed_pull: float = -f * (22.0 if anim_state in ["run", "dodge", "special"] else 13.0) * sc
		var cape := PackedVector2Array([
			shoulder + Vector2(-f * 4.0 * sc, -2.0),
			shoulder + Vector2(cape_speed_pull * 0.9, 12.0 * sc + wave1 * 0.5),
			hip + Vector2(cape_speed_pull * 1.45, 22.0 * sc + wave2),
			hip + Vector2(cape_speed_pull * 0.55, 26.0 * sc + wave1),
			shoulder + Vector2(f * 3.0 * sc, 4.0),
		])
		ci.draw_colored_polygon(cape, Color(0.84, 0.14, 0.18, 0.95))
		ci.draw_polyline(cape, Color(0.55, 0.08, 0.10), 1.5)

	# Limb widths
	var limb_w: float = (6.8 if wid == "jim" else 4.8) * sc
	var torso_w: float = (13.0 if wid == "jim" else 9.0 if wid == "dino" else 6.6) * sc

	# Legs (two articulated segments each)
	var leg_len: float = 17.5 * sc
	var hip_spread: float = 3.0 * sc
	if anim_state in ["downed", "dead"]:
		ci.draw_line(hip, hip + Vector2(-f * 18 * sc, 4), body_col, limb_w)
		ci.draw_line(hip, hip + Vector2(-f * 16 * sc, 9), body_col.lightened(0.08), limb_w * 0.92)
	else:
		for s in [-1.0, 1.0]:
			var ang: float = leg_swing * s
			var thigh_end := hip + Vector2(sin(ang) * leg_len + s * hip_spread * 0.3, cos(ang) * leg_len)
			var knee_bend: float = maxf(0.0, -s * leg_swing * 0.45)
			var foot := thigh_end + Vector2(sin(ang - knee_bend) * leg_len * 0.95, cos(ang - knee_bend) * leg_len * 0.95)
			# Clamp foot near ground slightly
			foot.y = minf(foot.y, origin.y + 1.0)
			var lc: Color = body_col if s > 0 else body_col.lightened(0.09)
			ci.draw_line(hip, thigh_end, lc, limb_w)
			ci.draw_line(thigh_end, foot, lc, limb_w * 0.9)
			# Armored greaves for JIM and DINO
			if wid == "jim" or wid == "dino":
				ci.draw_line(thigh_end, foot, armor_color, limb_w * 0.65)

	# Torso
	ci.draw_line(hip, shoulder, body_col, torso_w)
	# Chest armor / tactical vest accents
	match wid:
		"miko":
			var vest := PackedVector2Array([
				shoulder + Vector2(-6 * sc, 3 * sc), shoulder + Vector2(6 * sc, 3 * sc),
				hip + Vector2(5 * sc, -4 * sc), hip + Vector2(-5 * sc, -4 * sc),
			])
			ci.draw_colored_polygon(vest, armor_color)
			ci.draw_line(shoulder + Vector2(0, 4 * sc), hip + Vector2(0, -5 * sc), band_color, 1.8)
		"ken":
			var sash := PackedVector2Array([
				shoulder + Vector2(-f * 5 * sc, 2 * sc), shoulder + Vector2(f * 5 * sc, 2 * sc),
				hip + Vector2(f * 4 * sc, 0), hip + Vector2(-f * 4 * sc, 0),
			])
			ci.draw_colored_polygon(sash, armor_color)
			ci.draw_line(hip + Vector2(-5 * sc, -2 * sc), hip + Vector2(5 * sc, -2 * sc), band_color, 3.0 * sc)
		"jim":
			var plate := PackedVector2Array([
				shoulder + Vector2(-11 * sc, 0), shoulder + Vector2(11 * sc, 0),
				hip + Vector2(9 * sc, -2 * sc), hip + Vector2(-9 * sc, -2 * sc),
			])
			ci.draw_colored_polygon(plate, armor_color)
			ci.draw_circle(shoulder + Vector2(-10 * sc, 2 * sc), 7.0 * sc, armor_color.lightened(0.14))
			ci.draw_circle(shoulder + Vector2(10 * sc, 2 * sc), 7.0 * sc, armor_color.lightened(0.14))
		"dino":
			var cuirass := PackedVector2Array([
				shoulder + Vector2(-8 * sc, 0), shoulder + Vector2(8 * sc, 0),
				hip + Vector2(6 * sc, -1 * sc), hip + Vector2(-6 * sc, -1 * sc),
			])
			ci.draw_colored_polygon(cuirass, armor_color)
			ci.draw_circle(shoulder + Vector2(f * 6 * sc, 2 * sc), 4.0 * sc, Color(0.95, 0.85, 0.35))

	# Head
	var head_r: float = 10.6 * sc
	ci.draw_circle(head_pos, head_r, body_col)

	# Headgear & glowing eyes
	if wid == "miko" or wid == "ken":
		# Headband
		var band_y: float = head_pos.y - 3.5 * sc
		ci.draw_line(Vector2(head_pos.x - head_r * 0.95, band_y), Vector2(head_pos.x + head_r * 0.95, band_y), band_color, 4.2 * sc)
		# Flowing tails behind head
		var tail_wave: float = sin(anim_time * 12.0) * 5.0
		var tail1 := PackedVector2Array([
			Vector2(head_pos.x - f * head_r * 0.8, band_y),
			Vector2(head_pos.x - f * (head_r + 12.0 * sc), band_y - 2.0 + tail_wave * 0.5),
			Vector2(head_pos.x - f * (head_r + 22.0 * sc), band_y + 3.0 + tail_wave),
		])
		ci.draw_polyline(tail1, band_color, 3.0 * sc)
		ci.draw_line(Vector2(head_pos.x + f * 3.0 * sc, head_pos.y - 0.5 * sc), Vector2(head_pos.x + f * 7.2 * sc, head_pos.y - 1.2 * sc), band_color.lightened(0.45), 2.3 * sc)
	elif wid == "jim":
		# Armored helmet visor
		ci.draw_arc(head_pos, head_r + 1.0, PI, TAU, 16, armor_color.lightened(0.1), 5.0 * sc)
		ci.draw_line(head_pos + Vector2(f * 2 * sc, -1 * sc), head_pos + Vector2(f * 8 * sc, -1 * sc), Color(1.0, 0.78, 0.25), 2.6 * sc)
	elif wid == "dino":
		# Golden Spartan helm crest
		var crest := PackedVector2Array([
			head_pos + Vector2(-f * 7 * sc, -head_r + 1),
			head_pos + Vector2(0, -head_r - 9 * sc),
			head_pos + Vector2(f * 9 * sc, -head_r + 2),
		])
		ci.draw_colored_polygon(crest, Color(0.90, 0.16, 0.18))
		ci.draw_arc(head_pos, head_r + 0.5, PI * 0.9, TAU * 1.05, 16, armor_color.lightened(0.15), 3.6 * sc)
		ci.draw_line(head_pos + Vector2(f * 2.5 * sc, -1 * sc), head_pos + Vector2(f * 7.5 * sc, -1.5 * sc), Color(1.0, 0.88, 0.35), 2.4 * sc)

	# Arms + Weapon
	var hand_pos := shoulder + Vector2(f * 18.0 * sc, 5.0 * sc)
	if anim_state == "victory":
		hand_pos = shoulder + Vector2(f * 8.0 * sc, -26.0 * sc)
		ci.draw_line(shoulder, hand_pos, body_col, limb_w * 0.88)
		ci.draw_line(shoulder, shoulder + Vector2(-f * 14.0 * sc, -18.0 * sc), body_col.lightened(0.08), limb_w * 0.85)
	elif anim_state == "melee":
		var swing_ang: float = lerpf(-1.6, 0.95, 1.0 - arm_raise)
		hand_pos = shoulder + Vector2(f * cos(swing_ang) * 22.0 * sc, sin(swing_ang) * 22.0 * sc)
		ci.draw_line(shoulder, hand_pos, body_col, limb_w * 0.88)
		ci.draw_line(shoulder, shoulder + Vector2(f * 10 * sc, 10 * sc), body_col.lightened(0.08), limb_w * 0.82)
	else:
		ci.draw_line(shoulder, hand_pos, body_col, limb_w * 0.88)
		ci.draw_line(shoulder, shoulder + Vector2(f * 10 * sc, 10 * sc), body_col.lightened(0.08), limb_w * 0.82)

	if anim_state not in ["dead", "downed"]:
		_draw_weapon(ci, hand_pos, f, weapon_id, sc, anim_state, arm_raise, muzzle_flash, band_color)

	# Slash arc effect
	if slash_arc > 0.01:
		var arc_r: float = (float(meta["melee_range"]) * 0.72)
		var col_a: Color = Color(band_color.r, band_color.g, band_color.b, slash_arc * 0.78)
		if f > 0:
			ci.draw_arc(shoulder + Vector2(10, 4), arc_r, -1.25, 0.85, 16, col_a, 6.0 * slash_arc + 2.0)
		else:
			ci.draw_arc(shoulder + Vector2(-10, 4), arc_r, PI - 0.85, PI + 1.25, 16, col_a, 6.0 * slash_arc + 2.0)

	# Shield bubble
	if shield_active:
		ci.draw_arc(hip + Vector2(0, -14 * sc), 38.0 * sc, 0.0, TAU, 24, Color(0.45, 0.88, 1.0, 0.72), 2.5)

static func _draw_weapon(
	ci: CanvasItem,
	hand: Vector2,
	f: float,
	weapon_id: String,
	sc: float,
	anim_state: String,
	arm_raise: float,
	muzzle_flash: float,
	accent: Color
) -> void:
	match weapon_id:
		"sniper":
			var gun_end := hand + Vector2(f * 42.0 * sc, -2.0 * sc)
			ci.draw_line(hand - Vector2(f * 10 * sc, -1 * sc), gun_end, Color(0.22, 0.26, 0.32), 4.0 * sc)
			ci.draw_line(hand + Vector2(f * 6 * sc, -5 * sc), hand + Vector2(f * 18 * sc, -5 * sc), Color(0.12, 0.14, 0.18), 3.2 * sc)
			ci.draw_circle(hand + Vector2(f * 18 * sc, -5 * sc), 2.1 * sc, accent)
			if muzzle_flash > 0.01:
				_draw_muzzle_flash(ci, gun_end, f, muzzle_flash, 18.0, Color(0.65, 0.88, 1.0))
		"ak":
			var gun_end := hand + Vector2(f * 28.0 * sc, -1.0 * sc)
			ci.draw_line(hand - Vector2(f * 8 * sc, -2 * sc), hand + Vector2(f * 2 * sc, -1 * sc), Color(0.46, 0.28, 0.16), 4.2 * sc)
			ci.draw_line(hand, gun_end, Color(0.18, 0.19, 0.22), 3.8 * sc)
			ci.draw_line(hand + Vector2(f * 11 * sc, 0), hand + Vector2(f * 13 * sc, 9 * sc), Color(0.32, 0.20, 0.12), 2.8 * sc)
			if muzzle_flash > 0.01:
				_draw_muzzle_flash(ci, gun_end, f, muzzle_flash, 13.0, Color(1.0, 0.82, 0.35))
		"m4":
			var gun_end := hand + Vector2(f * 26.0 * sc, -1.5 * sc)
			ci.draw_line(hand - Vector2(f * 8 * sc, 0), gun_end, Color(0.24, 0.27, 0.31), 3.6 * sc)
			ci.draw_line(hand + Vector2(f * 6 * sc, -4 * sc), hand + Vector2(f * 13 * sc, -4 * sc), Color(0.15, 0.17, 0.20), 2.5 * sc)
			if muzzle_flash > 0.01:
				_draw_muzzle_flash(ci, gun_end, f, muzzle_flash, 11.0, Color(1.0, 0.90, 0.55))
		"pistols":
			var gun1 := hand + Vector2(f * 14.0 * sc, -2.0 * sc)
			var gun2 := hand + Vector2(f * 9.0 * sc, 6.0 * sc)
			ci.draw_line(hand, gun1, Color(0.28, 0.30, 0.34), 3.2 * sc)
			ci.draw_line(hand - Vector2(f * 3, -6), gun2, Color(0.22, 0.24, 0.28), 3.0 * sc)
			if muzzle_flash > 0.01:
				_draw_muzzle_flash(ci, gun1, f, muzzle_flash, 9.0, Color(1.0, 0.85, 0.4))
		"katana":
			var ang: float = -0.35 if anim_state != "melee" else lerpf(-1.55, 0.72, 1.0 - arm_raise)
			var tip := hand + Vector2(f * cos(ang) * 48.0 * sc, sin(ang) * 48.0 * sc)
			ci.draw_line(hand, tip, Color(0.86, 0.92, 0.98), 3.0 * sc)
			ci.draw_line(hand, tip, Color(accent.r, accent.g, accent.b, 0.45), 1.6 * sc)
			ci.draw_line(hand + Vector2(0, -4), hand + Vector2(0, 4), Color(0.92, 0.72, 0.22), 3.2 * sc)
		"greatsword":
			var ang: float = -0.9 if anim_state != "melee" else lerpf(-1.75, 0.85, 1.0 - arm_raise)
			var dir := Vector2(f * cos(ang), sin(ang))
			var tip := hand + dir * (66.0 * sc)
			ci.draw_line(hand, tip, Color(0.68, 0.74, 0.82), 9.0 * sc)
			ci.draw_line(hand, tip, Color(0.90, 0.94, 0.98), 3.0 * sc)
			ci.draw_line(hand - dir.orthogonal() * 10.0, hand + dir.orthogonal() * 10.0, Color(0.88, 0.68, 0.25), 4.5 * sc)
		"spear":
			var ang: float = -0.18 if anim_state != "melee" else lerpf(-0.55, 0.12, 1.0 - arm_raise)
			var dir := Vector2(f * cos(ang), sin(ang))
			var back := hand - dir * (22.0 * sc)
			var tip := hand + dir * (58.0 * sc)
			ci.draw_line(back, tip, Color(0.76, 0.56, 0.18), 3.6 * sc)
			var head_pts := PackedVector2Array([
				tip + dir * (16.0 * sc),
				tip - dir * 2.0 + dir.orthogonal() * (5.5 * sc),
				tip - dir * 2.0 - dir.orthogonal() * (5.5 * sc),
			])
			ci.draw_colored_polygon(head_pts, Color(1.0, 0.88, 0.34))

static func _draw_muzzle_flash(ci: CanvasItem, pos: Vector2, f: float, amt: float, size: float, col: Color) -> void:
	var r: float = size * amt
	ci.draw_circle(pos + Vector2(f * r * 0.4, 0), r * 0.55, Color(1.0, 1.0, 0.88, amt))
	ci.draw_line(pos, pos + Vector2(f * r * 1.6, 0), Color(col.r, col.g, col.b, amt * 0.9), r * 0.42)

static func draw_zombie(
	ci: CanvasItem,
	origin: Vector2,
	ztype: String,
	facing: float,
	anim_time: float,
	is_attacking: bool,
	flash_white: float,
	dead_progress: float,
	boss_skin_override: Color = Color(0, 0, 0, 0)
) -> void:
	var meta: Dictionary = GameData.ZOMBIES[ztype]
	var sc: float = float(meta["scale"])
	var f: float = 1.0 if facing >= 0.0 else -1.0
	var skin: Color = boss_skin_override if boss_skin_override.a > 0.1 else (meta["skin"] as Color)
	var eye_col: Color = meta["eye"] as Color
	if flash_white > 0.01:
		skin = skin.lerp(Color.WHITE, flash_white * 0.85)

	_draw_ellipse(ci, origin + Vector2(0, 2), 16.0 * sc, 4.5 * sc, Color(0, 0, 0, 0.30 * (1.0 - dead_progress * 0.6)))

	var alpha: float = 1.0 - clampf((dead_progress - 0.55) / 0.45, 0.0, 1.0)
	skin.a = alpha
	eye_col.a = alpha
	var outline: Color = Color(0.08, 0.10, 0.08, alpha)

	var shamble: float = sin(anim_time * (14.0 if ztype == "runner" else 6.5))
	var rot: float = lerpf(0.0, -1.48 * f, minf(1.0, dead_progress * 1.8))
	var drop_y: float = (30.0 if ztype == "crawler" else 0.0) * sc + minf(1.0, dead_progress * 1.8) * 28.0 * sc
	var hip := origin + Vector2(0, -32.0 * sc + drop_y)
	var lean: float = (0.34 if ztype != "boss" else 0.18) * f + rot
	var spine := Vector2(sin(lean), -cos(lean))
	var shoulder := hip + spine * (25.0 * sc)
	var head := shoulder + spine * (13.0 * sc)
	var limb_w: float = (7.2 if ztype in ["brute", "mutant", "boss"] else 4.8) * sc

	if ztype == "crawler":
		ci.draw_line(origin + Vector2(-f * 20 * sc, -5 * sc), origin + Vector2(f * 10 * sc, -10 * sc), skin, limb_w)
		ci.draw_circle(origin + Vector2(f * 14 * sc, -12 * sc), 8.5 * sc, skin)
		ci.draw_circle(origin + Vector2(f * 18 * sc, -13 * sc), 2.2 * sc, eye_col)
		ci.draw_line(origin + Vector2(f * 8 * sc, -10 * sc), origin + Vector2(f * 22 * sc + shamble * 4, -2 * sc), skin, limb_w * 0.85)
		return

	# Legs
	if dead_progress < 0.25:
		for s in [-1.0, 1.0]:
			var ang: float = shamble * 0.55 * s
			var foot := hip + Vector2(sin(ang) * 30.0 * sc, cos(ang) * 30.0 * sc)
			foot.y = minf(foot.y, origin.y + 1.0)
			ci.draw_line(hip, foot, skin.darkened(0.18), limb_w)
	else:
		ci.draw_line(hip, hip + Vector2(-f * 20 * sc, 5), skin.darkened(0.2), limb_w)

	# Torso
	ci.draw_line(hip, shoulder, skin, limb_w * 1.65)
	if ztype == "armored":
		ci.draw_line(hip + Vector2(0, -4 * sc), shoulder, Color(0.28, 0.32, 0.36, alpha), limb_w * 1.9)
	elif ztype == "boss":
		ci.draw_circle(shoulder, 16.0 * sc, skin.darkened(0.25))
		# Boss shoulder spikes
		for sp in [-1.0, 1.0]:
			var spike := PackedVector2Array([
				shoulder + Vector2(sp * 14 * sc, -4 * sc),
				shoulder + Vector2(sp * 22 * sc, -20 * sc),
				shoulder + Vector2(sp * 6 * sc, -8 * sc),
			])
			ci.draw_colored_polygon(spike, Color(0.18, 0.12, 0.14, alpha))
	elif ztype == "toxic":
		ci.draw_circle(shoulder + Vector2(-f * 2, 7 * sc), 6.0 * sc, Color(0.62, 1.0, 0.20, alpha * 0.85))

	# Head + glowing eyes
	var head_r: float = 10.2 * sc
	ci.draw_circle(head, head_r, outline)
	ci.draw_circle(head, head_r - 1.2, skin)
	ci.draw_circle(head + Vector2(f * 4.5 * sc, -1.5 * sc), 2.3 * sc, eye_col)
	if ztype == "screamer":
		ci.draw_circle(head + Vector2(f * 5.0 * sc, 4.0 * sc), 3.4 * sc, Color(0.12, 0.04, 0.10, alpha))

	# Reaching / attacking arms
	var atk_ext: float = 10.0 * sc if is_attacking else 0.0
	var hand1 := shoulder + Vector2(f * (22.0 * sc + atk_ext), (-6.0 if is_attacking else 3.0) * sc + shamble * 3.0)
	var hand2 := shoulder + Vector2(f * (17.0 * sc + atk_ext), 8.0 * sc - shamble * 3.0)
	ci.draw_line(shoulder, hand1, skin, limb_w * 0.88)
	ci.draw_line(shoulder, hand2, skin.darkened(0.14), limb_w * 0.82)

static func _draw_ellipse(ci: CanvasItem, center: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, col)
