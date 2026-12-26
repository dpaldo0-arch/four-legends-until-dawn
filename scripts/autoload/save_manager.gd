extends Node
## Atomic local JSON save manager with backup recovery, version migration, and export/import.

const SAVE_PATH := "user://four_legends_save.json"
const BACKUP_PATH := "user://four_legends_save.bak"
const SAVE_VERSION := 1

var data: Dictionary = {}

func _ready() -> void:
	load_game()

static func create_default_save() -> Dictionary:
	var warriors_prog: Dictionary = {}
	for wid in GameData.WARRIOR_IDS:
		warriors_prog[wid] = {
			"level": 1,
			"xp": 0,
			"kills": 0,
			"headshots": 0,
			"melee_kills": 0,
			"damage_dealt": 0,
			"revivals": 0,
			"nights_survived": 0,
			"unlocked_cosmetics": ["default"],
			"selected_cosmetic": "default",
			"upgrades": {
				"max_hp": 0, "armor": 0, "speed": 0, "melee_dmg": 0,
				"firearm_dmg": 0, "reload_speed": 0, "ammo_cap": 0,
				"crit_chance": 0, "special_cd": 0, "ult_power": 0,
			},
		}
	return {
		"version": SAVE_VERSION,
		"coins": 120,
		"xp_pool": 0,
		"current_night": 1,
		"highest_night_completed": 0,
		"endless_best_seconds": 0.0,
		"endless_best_kills": 0,
		"boss_kills": 0,
		"total_kills": 0,
		"total_nights_survived": 0,
		"total_playtime_sec": 0.0,
		"total_headshots": 0,
		"total_melee_kills": 0,
		"total_revivals": 0,
		"total_coins_earned": 120,
		"weapon_kills": {"ak": 0, "m4": 0, "pistols": 0, "sniper": 0, "katana": 0, "greatsword": 0, "spear": 0, "ability": 0},
		"team_upgrades": {"ai_skill": 0, "revive_speed": 0, "supply_luck": 0, "coin_bonus": 0},
		"warriors": warriors_prog,
		"achievements": {},
		"settings": {
			"music_vol": 0.65,
			"sfx_vol": 0.85,
			"ambience_vol": 0.55,
			"graphics_quality": "high", # low / medium / high
			"screen_shake": true,
			"slow_mo_finish": true,
			"auto_aim": true,
			"sensitivity": 1.0,
			"button_scale": 1.0,
			"left_handed": false,
			"vibration": true,
			"keybinds": {
				"left": "A", "right": "D", "jump": "W", "dodge": "Shift",
				"fire": "J", "melee": "K", "reload": "R",
				"special": "E", "ultimate": "F", "weapon": "Tab",
			},
		},
	}

func load_game(custom_path: String = "") -> void:
	var path: String = custom_path if custom_path != "" else SAVE_PATH
	var loaded: Dictionary = _read_json(path)
	if loaded.is_empty() and custom_path == "":
		loaded = _read_json(BACKUP_PATH)
	if loaded.is_empty():
		data = create_default_save()
	else:
		data = _merge_defaults(create_default_save(), loaded)
	_apply_audio_settings()

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed as Dictionary
	return {}

func _merge_defaults(base: Dictionary, incoming: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate(true)
	for k in incoming.keys():
		if result.has(k) and typeof(result[k]) == TYPE_DICTIONARY and typeof(incoming[k]) == TYPE_DICTIONARY:
			result[k] = _merge_defaults(result[k] as Dictionary, incoming[k] as Dictionary)
		else:
			result[k] = incoming[k]
	return result

func save_game(custom_path: String = "") -> bool:
	var path: String = custom_path if custom_path != "" else SAVE_PATH
	var tmp_path: String = path + ".tmp"
	data["version"] = SAVE_VERSION
	var f: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	if custom_path == "" and FileAccess.file_exists(SAVE_PATH):
		var old_bytes: PackedByteArray = FileAccess.get_file_as_bytes(SAVE_PATH)
		if old_bytes.size() > 2:
			var bf: FileAccess = FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if bf != null:
				bf.store_buffer(old_bytes)
				bf.close()
	var dir: DirAccess = DirAccess.open("user://")
	if dir != null and custom_path == "":
		if dir.file_exists("four_legends_save.json"):
			dir.remove("four_legends_save.json")
		var err: Error = dir.rename("four_legends_save.json.tmp", "four_legends_save.json")
		return err == OK
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(tmp_path)
	var out: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if out == null:
		return false
	out.store_buffer(raw)
	out.close()
	return true

func export_save_string() -> String:
	return JSON.stringify(data, "\t")

func import_save_string(json_text: String) -> bool:
	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed as Dictionary
	if not d.has("warriors") or not d.has("coins"):
		return false
	data = _merge_defaults(create_default_save(), d)
	save_game()
	_apply_audio_settings()
	return true

func _apply_audio_settings() -> void:
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null and audio.has_method("apply_volumes"):
		var s: Dictionary = data.get("settings", {})
		audio.call("apply_volumes", float(s.get("music_vol", 0.65)), float(s.get("sfx_vol", 0.85)), float(s.get("ambience_vol", 0.55)))

func get_setting(key: String, default_val: Variant = null) -> Variant:
	var s: Dictionary = data.get("settings", {})
	return s.get(key, default_val)

func set_setting(key: String, val: Variant) -> void:
	if not data.has("settings"):
		data["settings"] = {}
	(data["settings"] as Dictionary)[key] = val
	_apply_audio_settings()
	save_game()

func get_warrior_upgrade_level(wid: String, stat_id: String) -> int:
	var w_all: Dictionary = data.get("warriors", {})
	var w: Dictionary = w_all.get(wid, {})
	var u: Dictionary = w.get("upgrades", {})
	return int(u.get(stat_id, 0))

func get_team_upgrade_level(stat_id: String) -> int:
	var t: Dictionary = data.get("team_upgrades", {})
	return int(t.get(stat_id, 0))

func get_warrior_computed_stats(wid: String) -> Dictionary:
	var base: Dictionary = GameData.WARRIORS[wid]
	var lvl_hp: int = get_warrior_upgrade_level(wid, "max_hp")
	var lvl_arm: int = get_warrior_upgrade_level(wid, "armor")
	var lvl_spd: int = get_warrior_upgrade_level(wid, "speed")
	var lvl_mel: int = get_warrior_upgrade_level(wid, "melee_dmg")
	var lvl_gun: int = get_warrior_upgrade_level(wid, "firearm_dmg")
	var lvl_rel: int = get_warrior_upgrade_level(wid, "reload_speed")
	var lvl_amm: int = get_warrior_upgrade_level(wid, "ammo_cap")
	var lvl_crt: int = get_warrior_upgrade_level(wid, "crit_chance")
	var lvl_cd: int = get_warrior_upgrade_level(wid, "special_cd")
	var lvl_ult: int = get_warrior_upgrade_level(wid, "ult_power")
	var lvl_rev: int = get_team_upgrade_level("revive_speed")
	var lvl_ai: int = get_team_upgrade_level("ai_skill")
	var w_lvl: int = int(((data.get("warriors", {}) as Dictionary).get(wid, {}) as Dictionary).get("level", 1))
	var level_bonus: float = 1.0 + float(w_lvl - 1) * 0.03
	return {
		"max_hp": float(base["max_hp"]) * (1.0 + float(lvl_hp) * 0.12) * level_bonus,
		"defense": minf(0.68, float(base["defense"]) + float(lvl_arm) * 0.03),
		"speed": float(base["speed"]) * (1.0 + float(lvl_spd) * 0.05),
		"melee_mult": (1.0 + float(lvl_mel) * 0.12) * level_bonus,
		"firearm_mult": (1.0 + float(lvl_gun) * 0.12) * level_bonus,
		"reload_mult": maxf(0.42, 1.0 - float(lvl_rel) * 0.07),
		"ammo_mult": 1.0 + float(lvl_amm) * 0.15,
		"crit_chance": minf(0.65, float(base["crit_chance"]) + float(lvl_crt) * 0.03),
		"cd_mult": maxf(0.45, 1.0 - float(lvl_cd) * 0.06),
		"ult_mult": 1.0 + float(lvl_ult) * 0.14,
		"revive_speed_mult": 1.0 + float(lvl_rev) * 0.12,
		"ai_skill_mult": 1.0 + float(lvl_ai) * 0.10,
	}

func buy_warrior_upgrade(wid: String, stat_id: String) -> bool:
	var meta: Dictionary = {}
	for item in GameData.WARRIOR_UPGRADES:
		if item["id"] == stat_id:
			meta = item
			break
	if meta.is_empty():
		return false
	var cur: int = get_warrior_upgrade_level(wid, stat_id)
	if cur >= int(meta["max_lvl"]):
		return false
	var cost: int = GameData.get_upgrade_cost(int(meta["base_cost"]), cur)
	if int(data.get("coins", 0)) < cost:
		return false
	data["coins"] = int(data["coins"]) - cost
	data["warriors"][wid]["upgrades"][stat_id] = cur + 1
	save_game()
	return true

func buy_team_upgrade(stat_id: String) -> bool:
	var meta: Dictionary = {}
	for item in GameData.TEAM_UPGRADES:
		if item["id"] == stat_id:
			meta = item
			break
	if meta.is_empty():
		return false
	var cur: int = get_team_upgrade_level(stat_id)
	if cur >= int(meta["max_lvl"]):
		return false
	var cost: int = GameData.get_upgrade_cost(int(meta["base_cost"]), cur)
	if int(data.get("coins", 0)) < cost:
		return false
	data["coins"] = int(data["coins"]) - cost
	data["team_upgrades"][stat_id] = cur + 1
	save_game()
	return true

func buy_or_select_cosmetic(wid: String, cosmetic_id: String) -> bool:
	var w_prog: Dictionary = data["warriors"][wid]
	var unlocked: Array = w_prog.get("unlocked_cosmetics", ["default"])
	if cosmetic_id in unlocked:
		w_prog["selected_cosmetic"] = cosmetic_id
		save_game()
		return true
	for c in GameData.WARRIORS[wid]["cosmetics"]:
		if c["id"] == cosmetic_id:
			var cost: int = int(c["cost"])
			if int(data.get("coins", 0)) < cost:
				return false
			data["coins"] = int(data["coins"]) - cost
			unlocked.append(cosmetic_id)
			w_prog["unlocked_cosmetics"] = unlocked
			w_prog["selected_cosmetic"] = cosmetic_id
			save_game()
			return true
	return false

func get_selected_cosmetic_colors(wid: String) -> Dictionary:
	var sel: String = String(((data.get("warriors", {}) as Dictionary).get(wid, {}) as Dictionary).get("selected_cosmetic", "default"))
	for c in GameData.WARRIORS[wid]["cosmetics"]:
		if c["id"] == sel:
			return {"band": c["band"], "armor": c["armor"]}
	return {"band": GameData.WARRIORS[wid]["color"], "armor": Color(0.18, 0.20, 0.26)}

func record_battle_results(res: Dictionary) -> Array[String]:
	var newly_unlocked: Array[String] = []
	var kills: int = int(res.get("total_kills", 0))
	var coins_earned: int = int(res.get("coins_earned", 0))
	var mode: String = String(res.get("mode", "campaign"))
	var victory: bool = bool(res.get("victory", false))
	var night_num: int = int(res.get("night", 1))
	var survived_sec: float = float(res.get("elapsed_sec", 0.0))
	var survivors: int = int(res.get("survivors", 0))
	var boss_kills_run: int = int(res.get("boss_kills", 0))
	var headshots_run: int = int(res.get("headshots", 0))
	var melee_kills_run: int = int(res.get("melee_kills", 0))
	var revivals_run: int = int(res.get("revivals", 0))

	if mode == "training":
		return newly_unlocked

	data["coins"] = int(data.get("coins", 0)) + coins_earned
	data["total_coins_earned"] = int(data.get("total_coins_earned", 0)) + coins_earned
	data["total_kills"] = int(data.get("total_kills", 0)) + kills
	data["total_headshots"] = int(data.get("total_headshots", 0)) + headshots_run
	data["total_melee_kills"] = int(data.get("total_melee_kills", 0)) + melee_kills_run
	data["total_revivals"] = int(data.get("total_revivals", 0)) + revivals_run
	data["boss_kills"] = int(data.get("boss_kills", 0)) + boss_kills_run
	data["total_playtime_sec"] = float(data.get("total_playtime_sec", 0.0)) + survived_sec

	var wk: Dictionary = data.get("weapon_kills", {})
	var run_wk: Dictionary = res.get("weapon_kills", {})
	for k in run_wk.keys():
		wk[k] = int(wk.get(k, 0)) + int(run_wk[k])
	data["weapon_kills"] = wk

	var w_stats: Dictionary = res.get("warrior_stats", {})
	for wid in GameData.WARRIOR_IDS:
		var wp: Dictionary = data["warriors"][wid]
		var rs: Dictionary = w_stats.get(wid, {})
		wp["kills"] = int(wp.get("kills", 0)) + int(rs.get("kills", 0))
		wp["headshots"] = int(wp.get("headshots", 0)) + int(rs.get("headshots", 0))
		wp["melee_kills"] = int(wp.get("melee_kills", 0)) + int(rs.get("melee_kills", 0))
		wp["damage_dealt"] = int(wp.get("damage_dealt", 0)) + int(rs.get("damage_dealt", 0))
		wp["revivals"] = int(wp.get("revivals", 0)) + int(rs.get("revivals", 0))
		if bool(rs.get("alive", false)) and victory:
			wp["nights_survived"] = int(wp.get("nights_survived", 0)) + 1
		var gain_xp: int = int(res.get("xp_earned", 0)) if bool(rs.get("alive", false)) else int(float(res.get("xp_earned", 0)) * 0.4)
		wp["xp"] = int(wp.get("xp", 0)) + gain_xp
		var lvl: int = int(wp.get("level", 1))
		while int(wp["xp"]) >= lvl * 180 and lvl < 50:
			wp["xp"] = int(wp["xp"]) - lvl * 180
			lvl += 1
		wp["level"] = lvl

	if victory and mode == "campaign":
		data["total_nights_survived"] = int(data.get("total_nights_survived", 0)) + 1
		if night_num > int(data.get("highest_night_completed", 0)):
			data["highest_night_completed"] = night_num
		data["current_night"] = mini(100, maxi(int(data.get("current_night", 1)), night_num + 1))

	if mode == "endless":
		if survived_sec > float(data.get("endless_best_seconds", 0.0)):
			data["endless_best_seconds"] = survived_sec
		if kills > int(data.get("endless_best_kills", 0)):
			data["endless_best_kills"] = kills

	# Achievements check
	var ach: Dictionary = data.get("achievements", {})
	var check_unlock := func(aid: String, cond: bool) -> void:
		if cond and not bool(ach.get(aid, false)):
			ach[aid] = true
			newly_unlocked.append(aid)

	check_unlock.call("first_blood", int(data["total_kills"]) >= 1)
	check_unlock.call("brotherhood", victory and survivors == 4)
	check_unlock.call("deadeye", int(data["total_headshots"]) >= 100)
	check_unlock.call("shadow_warrior", int(data["warriors"]["ken"]["kills"]) >= 500)
	check_unlock.call("unbreakable", victory and not bool((w_stats.get("jim", {}) as Dictionary).get("was_downed", false)) and bool((w_stats.get("jim", {}) as Dictionary).get("alive", false)))
	check_unlock.call("the_great", int(data["warriors"]["dino"]["kills"]) >= 1000)
	check_unlock.call("last_man", victory and survivors == 1)
	check_unlock.call("dawn_survivor", int(data["highest_night_completed"]) >= 10)
	check_unlock.call("zombie_slayer", int(data["total_kills"]) >= 10000)
	check_unlock.call("immortal_legends", int(data["highest_night_completed"]) >= 100)
	data["achievements"] = ach

	save_game()
	return newly_unlocked
