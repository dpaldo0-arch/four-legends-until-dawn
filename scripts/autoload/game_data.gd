extends Node
## Single source of truth for Four Legends: Until Dawn game definitions.

const WARRIOR_IDS: Array[String] = ["miko", "ken", "jim", "dino"]

const WARRIORS: Dictionary = {
	"miko": {
		"id": "miko",
		"name": "MIKO",
		"title": "THE SNIPER",
		"color": Color(0.22, 0.56, 0.98),
		"accent": Color(0.55, 0.80, 1.0),
		"max_hp": 90.0,
		"defense": 0.08,
		"speed": 255.0,
		"jump_vel": -540.0,
		"melee_damage": 20.0,
		"melee_range": 68.0,
		"melee_cooldown": 0.50,
		"crit_chance": 0.24,
		"crit_mult": 2.1,
		"headshot_mult": 2.35,
		"accuracy": 0.98,
		"scale": 0.98,
		"shoulder_w": 18.0,
		"sig_weapon": "sniper",
		"sig_name": "Sniper Rifle",
		"special_name": "Piercing Shot",
		"special_desc": "Fires a high-velocity round that pierces every zombie in a line.",
		"special_cd": 6.5,
		"ultimate_name": "Deadeye",
		"ultimate_desc": "8s of ultra accuracy, boosted fire rate, and guaranteed heavy crits.",
		"ultimate_cd": 28.0,
		"preferred_range": 430.0,
		"cosmetics": [
			{"id": "default", "name": "Cobalt Operative", "cost": 0, "band": Color(0.22, 0.56, 0.98), "armor": Color(0.16, 0.21, 0.29)},
			{"id": "arctic", "name": "Arctic Frost", "cost": 350, "band": Color(0.52, 0.92, 1.0), "armor": Color(0.75, 0.82, 0.88)},
			{"id": "phantom", "name": "Midnight Phantom", "cost": 750, "band": Color(0.45, 0.35, 1.0), "armor": Color(0.09, 0.10, 0.18)},
		],
	},
	"ken": {
		"id": "ken",
		"name": "KEN",
		"title": "THE ASSASSIN",
		"color": Color(0.95, 0.24, 0.28),
		"accent": Color(1.0, 0.58, 0.45),
		"max_hp": 100.0,
		"defense": 0.14,
		"speed": 335.0,
		"jump_vel": -610.0,
		"melee_damage": 34.0,
		"melee_range": 96.0,
		"melee_cooldown": 0.26,
		"crit_chance": 0.22,
		"crit_mult": 1.9,
		"headshot_mult": 1.8,
		"accuracy": 0.90,
		"scale": 0.97,
		"shoulder_w": 17.0,
		"sig_weapon": "katana",
		"sig_name": "Katana",
		"special_name": "Lightning Dash",
		"special_desc": "Blits straight through nearby zombies slicing every enemy in path.",
		"special_cd": 5.5,
		"ultimate_name": "Shadow Slash",
		"ultimate_desc": "Unleashes a lightning-fast flurry of 7 devastating katana strikes.",
		"ultimate_cd": 26.0,
		"preferred_range": 78.0,
		"cosmetics": [
			{"id": "default", "name": "Crimson Ronin", "cost": 0, "band": Color(0.95, 0.24, 0.28), "armor": Color(0.14, 0.12, 0.16)},
			{"id": "emerald", "name": "Jade Viper", "cost": 350, "band": Color(0.18, 0.88, 0.54), "armor": Color(0.10, 0.22, 0.16)},
			{"id": "oni", "name": "Ember Oni", "cost": 750, "band": Color(1.0, 0.55, 0.12), "armor": Color(0.24, 0.08, 0.08)},
		],
	},
	"jim": {
		"id": "jim",
		"name": "JIM",
		"title": "THE TANK",
		"color": Color(0.68, 0.74, 0.82),
		"accent": Color(0.95, 0.72, 0.28),
		"max_hp": 250.0,
		"defense": 0.34,
		"speed": 205.0,
		"jump_vel": -480.0,
		"melee_damage": 62.0,
		"melee_range": 132.0,
		"melee_cooldown": 0.68,
		"crit_chance": 0.14,
		"crit_mult": 1.75,
		"headshot_mult": 1.65,
		"accuracy": 0.85,
		"scale": 1.24,
		"shoulder_w": 28.0,
		"sig_weapon": "greatsword",
		"sig_name": "Greatsword",
		"special_name": "Ground Smash",
		"special_desc": "Slams the earth, heavily knocking back and damaging surrounding zombies.",
		"special_cd": 7.5,
		"ultimate_name": "Earthquake",
		"ultimate_desc": "Triggers a massive tectonic shockwave across the frontline.",
		"ultimate_cd": 32.0,
		"preferred_range": 100.0,
		"cosmetics": [
			{"id": "default", "name": "Iron Vanguard", "cost": 0, "band": Color(0.65, 0.72, 0.82), "armor": Color(0.32, 0.36, 0.42)},
			{"id": "obsidian", "name": "Obsidian Juggernaut", "cost": 400, "band": Color(0.96, 0.62, 0.18), "armor": Color(0.14, 0.14, 0.17)},
			{"id": "titan", "name": "Steel Paladin", "cost": 800, "band": Color(0.45, 0.82, 0.96), "armor": Color(0.55, 0.60, 0.68)},
		],
	},
	"dino": {
		"id": "dino",
		"name": "DINO",
		"title": "THE GREAT",
		"color": Color(0.96, 0.78, 0.24),
		"accent": Color(0.92, 0.22, 0.24),
		"max_hp": 150.0,
		"defense": 0.22,
		"speed": 270.0,
		"jump_vel": -560.0,
		"melee_damage": 48.0,
		"melee_range": 146.0,
		"melee_cooldown": 0.44,
		"crit_chance": 0.18,
		"crit_mult": 1.85,
		"headshot_mult": 1.8,
		"accuracy": 0.92,
		"scale": 1.07,
		"shoulder_w": 22.0,
		"sig_weapon": "spear",
		"sig_name": "Golden Spear",
		"special_name": "Spear Charge",
		"special_desc": "Charges forward with spear extended, impaling and knocking back foes.",
		"special_cd": 6.5,
		"ultimate_name": "Spartan Fury",
		"ultimate_desc": "10s warcry boosting DINO and nearby teammates' damage (+45%) and speed.",
		"ultimate_cd": 30.0,
		"preferred_range": 122.0,
		"cosmetics": [
			{"id": "default", "name": "Golden Spartan", "cost": 0, "band": Color(0.96, 0.78, 0.24), "armor": Color(0.82, 0.64, 0.18)},
			{"id": "ares", "name": "Crimson Warlord", "cost": 450, "band": Color(0.96, 0.30, 0.24), "armor": Color(0.54, 0.14, 0.14)},
			{"id": "sun", "name": "Solar Champion", "cost": 900, "band": Color(1.0, 0.92, 0.45), "armor": Color(0.92, 0.76, 0.32)},
		],
	},
}

const WEAPONS: Dictionary = {
	"ak": {
		"id": "ak",
		"name": "AK-47",
		"is_melee": false,
		"damage": 30.0,
		"fire_rate": 0.14,
		"mag_size": 30,
		"start_reserve": 120,
		"reload_time": 1.7,
		"spread": 0.045,
		"range": 680.0,
		"knockback": 85.0,
		"pierce": 1,
		"unlimited_reserve": false,
	},
	"m4": {
		"id": "m4",
		"name": "M4",
		"is_melee": false,
		"damage": 23.0,
		"fire_rate": 0.095,
		"mag_size": 30,
		"start_reserve": 150,
		"reload_time": 1.45,
		"spread": 0.025,
		"range": 700.0,
		"knockback": 65.0,
		"pierce": 1,
		"unlimited_reserve": false,
	},
	"pistols": {
		"id": "pistols",
		"name": "Dual Pistols",
		"is_melee": false,
		"damage": 16.0,
		"fire_rate": 0.21,
		"mag_size": 24,
		"start_reserve": -1,
		"reload_time": 1.15,
		"spread": 0.038,
		"range": 560.0,
		"knockback": 48.0,
		"pierce": 1,
		"unlimited_reserve": true,
	},
	"sniper": {
		"id": "sniper",
		"name": "Sniper Rifle",
		"is_melee": false,
		"damage": 108.0,
		"fire_rate": 0.92,
		"mag_size": 6,
		"start_reserve": 30,
		"reload_time": 1.95,
		"spread": 0.005,
		"range": 1050.0,
		"knockback": 220.0,
		"pierce": 4,
		"unlimited_reserve": false,
	},
	"katana": {
		"id": "katana",
		"name": "Katana",
		"is_melee": true,
		"unlimited_reserve": true,
	},
	"greatsword": {
		"id": "greatsword",
		"name": "Greatsword",
		"is_melee": true,
		"unlimited_reserve": true,
	},
	"spear": {
		"id": "spear",
		"name": "Golden Spear",
		"is_melee": true,
		"unlimited_reserve": true,
	},
}

const ZOMBIES: Dictionary = {
	"walker": {
		"id": "walker", "name": "Walker", "hp": 52.0, "speed": 72.0, "damage": 9.0,
		"armor": 0.0, "scale": 1.0, "atk_cd": 1.05, "atk_range": 42.0,
		"xp": 10, "coins": 5, "skin": Color(0.42, 0.56, 0.40), "eye": Color(0.95, 0.92, 0.35),
	},
	"runner": {
		"id": "runner", "name": "Runner", "hp": 36.0, "speed": 158.0, "damage": 7.5,
		"armor": 0.0, "scale": 0.94, "atk_cd": 0.72, "atk_range": 40.0,
		"xp": 14, "coins": 7, "skin": Color(0.56, 0.44, 0.42), "eye": Color(1.0, 0.35, 0.25),
	},
	"crawler": {
		"id": "crawler", "name": "Crawler", "hp": 32.0, "speed": 112.0, "damage": 8.0,
		"armor": 0.0, "scale": 0.72, "atk_cd": 0.85, "atk_range": 38.0,
		"xp": 12, "coins": 6, "skin": Color(0.36, 0.46, 0.34), "eye": Color(0.85, 1.0, 0.25),
	},
	"armored": {
		"id": "armored", "name": "Armored Zombie", "hp": 115.0, "speed": 64.0, "damage": 13.0,
		"armor": 0.42, "scale": 1.08, "atk_cd": 1.2, "atk_range": 46.0,
		"xp": 24, "coins": 13, "skin": Color(0.38, 0.45, 0.46), "eye": Color(1.0, 0.65, 0.2),
	},
	"brute": {
		"id": "brute", "name": "Brute", "hp": 220.0, "speed": 56.0, "damage": 22.0,
		"armor": 0.22, "scale": 1.38, "atk_cd": 1.45, "atk_range": 62.0,
		"xp": 38, "coins": 20, "skin": Color(0.34, 0.44, 0.32), "eye": Color(1.0, 0.48, 0.15),
	},
	"toxic": {
		"id": "toxic", "name": "Toxic Zombie", "hp": 74.0, "speed": 80.0, "damage": 11.0,
		"armor": 0.05, "scale": 1.02, "atk_cd": 1.1, "atk_range": 46.0,
		"xp": 22, "coins": 12, "skin": Color(0.42, 0.72, 0.24), "eye": Color(0.68, 1.0, 0.20),
	},
	"screamer": {
		"id": "screamer", "name": "Screamer", "hp": 58.0, "speed": 96.0, "damage": 8.0,
		"armor": 0.0, "scale": 0.96, "atk_cd": 1.0, "atk_range": 42.0,
		"xp": 20, "coins": 11, "skin": Color(0.58, 0.46, 0.62), "eye": Color(1.0, 0.25, 0.75),
	},
	"mutant": {
		"id": "mutant", "name": "Mutant", "hp": 310.0, "speed": 106.0, "damage": 24.0,
		"armor": 0.26, "scale": 1.32, "atk_cd": 1.1, "atk_range": 58.0,
		"xp": 56, "coins": 32, "skin": Color(0.52, 0.28, 0.38), "eye": Color(1.0, 0.20, 0.20),
	},
	"boss": {
		"id": "boss", "name": "Titan Overlord", "hp": 1400.0, "speed": 64.0, "damage": 34.0,
		"armor": 0.32, "scale": 2.15, "atk_cd": 1.65, "atk_range": 98.0,
		"xp": 260, "coins": 180, "skin": Color(0.32, 0.16, 0.22), "eye": Color(1.0, 0.25, 0.12),
	},
}

const BOSS_ROSTER: Array[Dictionary] = [
	{"id": 0, "name": "Rotten Colossus", "unlock_night": 1, "hp_mult": 1.0, "speed_mult": 1.0, "env": "city", "skin": Color(0.28, 0.38, 0.28)},
	{"id": 1, "name": "Blight Matriarch", "unlock_night": 5, "hp_mult": 1.35, "speed_mult": 1.08, "env": "forest", "skin": Color(0.34, 0.56, 0.22)},
	{"id": 2, "name": "Gravebreaker", "unlock_night": 10, "hp_mult": 1.75, "speed_mult": 1.12, "env": "graveyard", "skin": Color(0.32, 0.34, 0.42)},
	{"id": 3, "name": "Iron Revenant", "unlock_night": 20, "hp_mult": 2.25, "speed_mult": 1.10, "env": "military", "skin": Color(0.36, 0.40, 0.46)},
	{"id": 4, "name": "Dread Sovereign", "unlock_night": 35, "hp_mult": 2.9, "speed_mult": 1.18, "env": "castle", "skin": Color(0.42, 0.16, 0.22)},
	{"id": 5, "name": "Dust Leviathan", "unlock_night": 50, "hp_mult": 3.6, "speed_mult": 1.22, "env": "desert", "skin": Color(0.56, 0.40, 0.24)},
	{"id": 6, "name": "Crimson Tyrant", "unlock_night": 75, "hp_mult": 4.6, "speed_mult": 1.25, "env": "village", "skin": Color(0.46, 0.12, 0.14)},
	{"id": 7, "name": "Omega Specimen", "unlock_night": 100, "hp_mult": 6.0, "speed_mult": 1.30, "env": "bunker", "skin": Color(0.24, 0.10, 0.34)},
]

const ENVIRONMENTS: Dictionary = {
	"city": {"name": "Abandoned City", "ground": Color(0.14, 0.15, 0.18), "line": Color(0.26, 0.28, 0.33), "sky_top": Color(0.06, 0.09, 0.18), "sky_bot": Color(0.32, 0.16, 0.22)},
	"forest": {"name": "Dark Forest", "ground": Color(0.10, 0.15, 0.10), "line": Color(0.20, 0.30, 0.20), "sky_top": Color(0.04, 0.08, 0.12), "sky_bot": Color(0.14, 0.22, 0.20)},
	"graveyard": {"name": "Graveyard", "ground": Color(0.12, 0.14, 0.14), "line": Color(0.24, 0.28, 0.28), "sky_top": Color(0.05, 0.07, 0.14), "sky_bot": Color(0.22, 0.20, 0.30)},
	"military": {"name": "Military Base", "ground": Color(0.16, 0.16, 0.14), "line": Color(0.34, 0.32, 0.26), "sky_top": Color(0.07, 0.10, 0.16), "sky_bot": Color(0.26, 0.22, 0.20)},
	"castle": {"name": "Ruined Castle", "ground": Color(0.14, 0.13, 0.16), "line": Color(0.30, 0.27, 0.33), "sky_top": Color(0.06, 0.06, 0.15), "sky_bot": Color(0.28, 0.16, 0.28)},
	"desert": {"name": "Desert Wasteland", "ground": Color(0.26, 0.19, 0.12), "line": Color(0.45, 0.32, 0.19), "sky_top": Color(0.10, 0.07, 0.14), "sky_bot": Color(0.46, 0.24, 0.16)},
	"village": {"name": "Abandoned Village", "ground": Color(0.14, 0.13, 0.11), "line": Color(0.29, 0.25, 0.20), "sky_top": Color(0.06, 0.08, 0.16), "sky_bot": Color(0.30, 0.18, 0.18)},
	"bunker": {"name": "Underground Bunker", "ground": Color(0.12, 0.13, 0.15), "line": Color(0.25, 0.30, 0.34), "sky_top": Color(0.05, 0.07, 0.09), "sky_bot": Color(0.12, 0.16, 0.19)},
}

const ENV_ORDER: Array[String] = ["city", "forest", "graveyard", "military", "castle", "desert", "village", "bunker"]
const WEATHER_TYPES: Array[String] = ["clear", "rain", "fog", "thunderstorm", "wind", "blood_moon"]

const WARRIOR_UPGRADES: Array[Dictionary] = [
	{"id": "max_hp", "name": "Maximum Health", "max_lvl": 10, "base_cost": 45, "step": 0.12, "fmt": "+%d%% HP"},
	{"id": "armor", "name": "Armor Plating", "max_lvl": 10, "base_cost": 50, "step": 0.03, "fmt": "+%d%% DEF"},
	{"id": "speed", "name": "Movement Speed", "max_lvl": 8, "base_cost": 45, "step": 0.05, "fmt": "+%d%% SPD"},
	{"id": "melee_dmg", "name": "Melee Damage", "max_lvl": 10, "base_cost": 50, "step": 0.12, "fmt": "+%d%%"},
	{"id": "firearm_dmg", "name": "Firearm Damage", "max_lvl": 10, "base_cost": 55, "step": 0.12, "fmt": "+%d%%"},
	{"id": "reload_speed", "name": "Reload Speed", "max_lvl": 8, "base_cost": 45, "step": 0.07, "fmt": "+%d%%"},
	{"id": "ammo_cap", "name": "Ammo Capacity", "max_lvl": 8, "base_cost": 50, "step": 0.15, "fmt": "+%d%%"},
	{"id": "crit_chance", "name": "Critical Chance", "max_lvl": 8, "base_cost": 60, "step": 0.03, "fmt": "+%d%%"},
	{"id": "special_cd", "name": "Ability Cooldown", "max_lvl": 8, "base_cost": 55, "step": 0.06, "fmt": "-%d%% CD"},
	{"id": "ult_power", "name": "Ultimate Power", "max_lvl": 8, "base_cost": 65, "step": 0.14, "fmt": "+%d%%"},
]

const TEAM_UPGRADES: Array[Dictionary] = [
	{"id": "ai_skill", "name": "Teammate AI Mastery", "max_lvl": 10, "base_cost": 70, "step": 0.10, "fmt": "+%d%%"},
	{"id": "revive_speed", "name": "Revival Speed", "max_lvl": 8, "base_cost": 60, "step": 0.12, "fmt": "+%d%%"},
	{"id": "supply_luck", "name": "Supply Drop Rate", "max_lvl": 8, "base_cost": 65, "step": 0.08, "fmt": "+%d%%"},
	{"id": "coin_bonus", "name": "Coin Bounty", "max_lvl": 10, "base_cost": 80, "step": 0.10, "fmt": "+%d%%"},
]

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_blood", "name": "First Blood", "desc": "Defeat your first zombie.", "goal": 1},
	{"id": "brotherhood", "name": "Brotherhood", "desc": "All four warriors survive a night.", "goal": 1},
	{"id": "deadeye", "name": "Deadeye", "desc": "Achieve 100 headshots.", "goal": 100},
	{"id": "shadow_warrior", "name": "Shadow Warrior", "desc": "Defeat 500 zombies using KEN.", "goal": 500},
	{"id": "unbreakable", "name": "Unbreakable", "desc": "Survive a night with JIM without being downed.", "goal": 1},
	{"id": "the_great", "name": "The Great", "desc": "Defeat 1,000 zombies using DINO.", "goal": 1000},
	{"id": "last_man", "name": "Last Man Standing", "desc": "Survive a night with only one warrior left.", "goal": 1},
	{"id": "dawn_survivor", "name": "Dawn Survivor", "desc": "Complete 10 campaign nights.", "goal": 10},
	{"id": "zombie_slayer", "name": "Zombie Slayer", "desc": "Defeat 10,000 zombies.", "goal": 10000},
	{"id": "immortal_legends", "name": "Immortal Legends", "desc": "Complete all 100 campaign nights.", "goal": 100},
]

const PICKUP_META: Dictionary = {
	"ak_ammo": {"label": "+AK AMMO", "color": Color(0.95, 0.72, 0.28)},
	"m4_ammo": {"label": "+M4 AMMO", "color": Color(0.75, 0.85, 0.95)},
	"sniper_ammo": {"label": "+SNIPER AMMO", "color": Color(0.32, 0.68, 1.0)},
	"health": {"label": "+HEALTH", "color": Color(0.24, 0.88, 0.44)},
	"armor": {"label": "+ARMOR", "color": Color(0.55, 0.78, 0.96)},
	"coin": {"label": "+COINS", "color": Color(1.0, 0.86, 0.22)},
	"xp": {"label": "+XP", "color": Color(0.78, 0.48, 1.0)},
	"speed_boost": {"label": "SPEED BOOST", "color": Color(0.32, 0.96, 0.88)},
	"damage_boost": {"label": "DAMAGE BOOST", "color": Color(1.0, 0.36, 0.28)},
	"shield": {"label": "SHIELD", "color": Color(0.45, 0.85, 1.0)},
	"cd_boost": {"label": "CD RESET", "color": Color(0.98, 0.56, 0.92)},
}

static func get_upgrade_cost(base_cost: int, current_level: int) -> int:
	return int(round(float(base_cost) * pow(1.42, float(current_level))))

static func get_night_config(night_num: int) -> Dictionary:
	var n: int = maxi(1, mini(100, night_num))
	var env_idx: int = ((n - 1) / 3) % ENV_ORDER.size()
	var env_id: String = ENV_ORDER[env_idx]
	var weather: String = WEATHER_TYPES[(n * 5 + env_idx) % WEATHER_TYPES.size()]
	if n == 1:
		weather = "clear"
	elif n % 10 == 0:
		weather = "blood_moon"
	var has_boss: bool = (n % 5 == 0) or (n == 1)
	var hp_scale: float = 1.0 + float(n - 1) * 0.085
	var dmg_scale: float = 1.0 + float(n - 1) * 0.045
	var spawn_scale: float = 1.0 + float(n - 1) * 0.055
	# Full 10-minute real-time night (600s) for Campaign survival
	var duration_sec: float = 600.0
	var boss_id: int = mini(BOSS_ROSTER.size() - 1, int(float(n) / 14.0))
	return {
		"night": n,
		"env_id": env_id,
		"weather": weather,
		"has_boss": (n % 5 == 0),
		"is_milestone": (n % 10 == 0),
		"boss_id": boss_id,
		"hp_scale": hp_scale,
		"dmg_scale": dmg_scale,
		"spawn_scale": spawn_scale,
		"duration_sec": duration_sec,
		"reward_coins": 80 + n * 18,
		"reward_xp": 120 + n * 24,
	}

static func format_clock(progress: float) -> String:
	## progress 0.0 = 8:00 PM (20:00), 1.0 = 6:00 AM (30:00 -> 6:00 AM)
	var clamped: float = clampf(progress, 0.0, 1.0)
	var total_mins: int = int(round(clamped * 600.0))
	var hour_24: int = (20 + (total_mins / 60)) % 24
	var minute: int = total_mins % 60
	var ampm: String = "PM" if hour_24 >= 12 else "AM"
	var hour_12: int = hour_24 % 12
	if hour_12 == 0:
		hour_12 = 12
	return "%d:%02d %s" % [hour_12, minute, ampm]

static func format_remaining(seconds_left: float) -> String:
	var s: int = maxi(0, int(ceil(seconds_left)))
	return "%02d:%02d" % [s / 60, s % 60]
