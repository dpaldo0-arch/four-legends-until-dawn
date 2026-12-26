extends Node
## Manages active session parameters and transitions between scenes.

var mode: String = "campaign" # campaign | endless | boss | training
var night_number: int = 1
var boss_index: int = 0
var last_result: Dictionary = {}
var open_panel_on_menu: String = "" # optional: upgrades, warriors, etc.

func start_campaign(night: int) -> void:
	mode = "campaign"
	night_number = maxi(1, mini(100, night))
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func start_endless() -> void:
	mode = "endless"
	night_number = 1
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func start_boss(b_idx: int) -> void:
	mode = "boss"
	boss_index = clampi(b_idx, 0, GameData.BOSS_ROSTER.size() - 1)
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func start_training() -> void:
	mode = "training"
	night_number = 1
	get_tree().change_scene_to_file("res://scenes/Battle.tscn")

func go_to_results(result_dict: Dictionary) -> void:
	last_result = result_dict
	get_tree().change_scene_to_file("res://scenes/ResultScreen.tscn")

func go_to_menu(panel: String = "") -> void:
	open_panel_on_menu = panel
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
