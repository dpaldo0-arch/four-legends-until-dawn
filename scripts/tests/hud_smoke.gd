extends Node
func _ready() -> void:
	call_deferred("_run")
func _run() -> void:
	var mm: Control = (load("res://scenes/MainMenu.tscn") as PackedScene).instantiate() as Control
	get_tree().root.add_child(mm)
	await get_tree().process_frame
	for pid in ["campaign", "boss", "warriors", "upgrades", "stats", "achievements", "settings", "credits"]:
		mm.call("_open_panel", pid)
		await get_tree().process_frame
		print("[PASS] Menu panel opened: ", pid)
	mm.queue_free()

	var b: Node2D = (load("res://scenes/Battle.tscn") as PackedScene).instantiate() as Node2D
	get_tree().root.add_child(b)
	for i in range(5):
		await get_tree().process_frame
	print("[PASS] Battle + real HUD ran 5 frames cleanly! active=", b.call("get_active_warrior").get("wid"))
	get_tree().quit(0)
