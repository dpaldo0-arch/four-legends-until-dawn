class_name ZombieEntity
extends Node2D
## Zombie enemy supporting all 9 types, knockback, hit reactions, toxic puddles, screamer alerts, and Boss attack patterns.

var battle: Node = null
var ztype: String = "walker"
var max_hp: float = 50.0
var hp: float = 50.0
var speed: float = 70.0
var damage: float = 9.0
var armor: float = 0.0
var attack_cd: float = 1.0
var attack_range: float = 42.0
var attack_timer: float = 0.0
var facing: float = -1.0
var vx_knock: float = 0.0
var anim_time: float = 0.0
var flash_white: float = 0.0
var is_attacking: bool = false
var attack_anim_timer: float = 0.0
var dead: bool = false
var dead_timer: float = 0.0
var xp_reward: int = 10
var coin_reward: int = 5
var boss_name: String = ""
var boss_skin: Color = Color(0, 0, 0, 0)
var special_timer: float = 3.5
var leap_vx: float = 0.0
var vy: float = 0.0
var ground_y: float = 0.0
var level: int = 1
var scream_cooldown: float = 6.0

func setup(
	p_battle: Node,
	p_type: String,
	p_pos: Vector2,
	p_ground_y: float,
	hp_scale: float = 1.0,
	dmg_scale: float = 1.0,
	p_boss_meta: Dictionary = {},
	p_level: int = 1
) -> void:
	battle = p_battle
	ztype = p_type
	level = maxi(1, p_level)
	position = p_pos
	ground_y = p_ground_y
	var m: Dictionary = GameData.ZOMBIES[ztype]
	var lv_bonus: int = level - 1
	max_hp = float(m["hp"]) * hp_scale
	speed = float(m["speed"]) * minf(1.45, 1.0 + float(lv_bonus) * 0.03) * randf_range(0.92, 1.10)
	damage = float(m["damage"]) * dmg_scale
	armor = minf(0.45, float(m["armor"]) + float(lv_bonus) * 0.02)
	attack_cd = float(m["atk_cd"])
	attack_range = float(m["atk_range"])
	xp_reward = int(round(float(m["xp"]) * (1.0 + float(lv_bonus) * 0.15)))
	coin_reward = int(round(float(m["coins"]) * (1.0 + float(lv_bonus) * 0.15)))
	boss_name = ""
	boss_skin = Color(0, 0, 0, 0)
	if ztype == "boss" and not p_boss_meta.is_empty():
		boss_name = "%s (LV.%d)" % [String(p_boss_meta.get("name", "Titan Overlord")), level]
		max_hp *= float(p_boss_meta.get("hp_mult", 1.0))
		speed *= float(p_boss_meta.get("speed_mult", 1.0))
		boss_skin = p_boss_meta.get("skin", Color(0.32, 0.16, 0.22)) as Color
	hp = max_hp
	dead = false
	dead_timer = 0.0
	vx_knock = 0.0
	leap_vx = 0.0
	vy = 0.0
	flash_white = 0.0
	attack_timer = randf_range(0.1, 0.4)
	special_timer = 3.8
	scream_cooldown = randf_range(3.0, 5.5)
	anim_time = randf() * 5.0
	visible = true

func get_body_height() -> float:
	if ztype == "crawler":
		return 24.0
	return 70.0 * float(GameData.ZOMBIES[ztype]["scale"])

func get_head_y() -> float:
	if ztype == "crawler":
		return position.y - 14.0
	return position.y - 68.0 * float(GameData.ZOMBIES[ztype]["scale"])

func take_damage(amount: float, knock_dir: float, knock_force: float, attacker: Node, weapon_id: String, is_headshot: bool, is_crit: bool) -> void:
	if dead:
		return
	var reduced: float = maxf(2.0, amount * (1.0 - armor))
	hp -= reduced
	flash_white = 1.0
	var kb_resist: float = 0.18 if ztype == "boss" else (0.38 if ztype in ["brute", "mutant"] else 1.0)
	vx_knock = clampf(vx_knock + knock_dir * knock_force * kb_resist, -420.0, 420.0)
	if battle != null:
		battle.call("on_zombie_damaged", self, reduced, is_headshot, is_crit, attacker)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		dead_timer = 0.0
		if battle != null:
			battle.call("on_zombie_killed", self, attacker, weapon_id, is_headshot)
	else:
		AudioManager.play_sfx("zombie_hit", 0.16)

func tick(dt: float, warriors: Array) -> bool:
	anim_time += dt
	flash_white = maxf(0.0, flash_white - dt * 6.0)
	if dead:
		dead_timer += dt
		position.x += vx_knock * dt * 0.4
		vx_knock = lerpf(vx_knock, 0.0, dt * 6.0)
		queue_redraw()
		return dead_timer < 1.15

	attack_timer = maxf(0.0, attack_timer - dt)
	if attack_anim_timer > 0.0:
		attack_anim_timer -= dt
		is_attacking = attack_anim_timer > 0.0

	# Gravity for boss leap
	if position.y < ground_y or vy < 0.0:
		vy += 1100.0 * dt
		position.y += vy * dt
		if position.y >= ground_y:
			position.y = ground_y
			vy = 0.0
			if ztype == "boss" and absf(leap_vx) > 50.0 and battle != null:
				battle.call("spawn_boss_shockwave", position.x, damage * 1.15)
				leap_vx = 0.0

	# Find nearest living (or downed) warrior
	var target: Node2D = null
	var best_dist: float = 99999.0
	for w in warriors:
		if w == null or not bool(w.get("can_be_targeted")):
			continue
		var d: float = absf((w as Node2D).position.x - position.x)
		if d < best_dist:
			best_dist = d
			target = w as Node2D

	if target != null:
		var dx: float = target.position.x - position.x
		facing = 1.0 if dx >= 0.0 else -1.0

		if ztype == "screamer":
			scream_cooldown -= dt
			if scream_cooldown <= 0.0 and best_dist < 560.0 and battle != null:
				scream_cooldown = 9.0
				battle.call("on_screamer_alert", position.x)

		if ztype == "boss":
			special_timer -= dt
			if special_timer <= 0.0 and position.y >= ground_y - 1.0 and battle != null:
				special_timer = randf_range(4.2, 6.2)
				var roll: int = randi() % 3
				if roll == 0 and best_dist < 420.0:
					# Leap attack
					vy = -440.0
					leap_vx = facing * clampf(best_dist * 1.35, 180.0, 380.0)
					AudioManager.play_sfx("boss_roar")
				elif roll == 1:
					# Ground slam shockwave
					battle.call("spawn_boss_shockwave", position.x, damage * 1.1)
				else:
					# Toxic spit + summon minions
					battle.call("on_boss_summon", position.x)
					battle.call("spawn_toxic_zone", position.x + facing * 130.0, 5.0)

		if best_dist > attack_range:
			var move_vx: float = leap_vx if absf(leap_vx) > 20.0 else (facing * speed)
			position.x += (move_vx + vx_knock) * dt
		else:
			position.x += vx_knock * dt
			if attack_timer <= 0.0:
				attack_timer = attack_cd
				is_attacking = true
				attack_anim_timer = 0.25
				if target.has_method("take_damage"):
					target.call("take_damage", damage, facing)
	else:
		position.x += vx_knock * dt

	vx_knock = lerpf(vx_knock, 0.0, dt * 8.0)
	var z_max: float = 9999999.0 if (battle != null and bool(battle.get("right_side_siege"))) else 920.0
	position.x = clampf(position.x, -920.0, z_max)
	queue_redraw()
	return true

func _draw() -> void:
	var dp: float = clampf(dead_timer / 1.1, 0.0, 1.0) if dead else 0.0
	StickmanRenderer.draw_zombie(self, Vector2.ZERO, ztype, facing, anim_time, is_attacking, flash_white, dp, boss_skin)
	# Compact health bar + LV badge for damaged / leveled non-boss zombies
	if not dead and ztype != "boss":
		var bw: float = 34.0 * float(GameData.ZOMBIES[ztype]["scale"])
		var by: float = -get_body_height() - 16.0
		if hp < max_hp:
			draw_rect(Rect2(-bw * 0.5, by, bw, 4.5), Color(0.08, 0.08, 0.10, 0.78))
			draw_rect(Rect2(-bw * 0.5, by, bw * clampf(hp / max_hp, 0.0, 1.0), 4.5), Color(0.92, 0.28, 0.24))
		if level > 1:
			draw_string(ThemeDB.fallback_font, Vector2(-20.0, by - 4.0), "LV.%d" % level, HORIZONTAL_ALIGNMENT_CENTER, 40.0, 9, Color(1.0, 0.78, 0.36, 0.90))
