class_name SupplyPickup
extends Node2D
## Collectible floating battlefield supply item (ammo, health, armor, coins, XP, boosts).

var pickup_type: String = "coin"
var amount: float = 10.0
var lifetime: float = 18.0
var bob_time: float = 0.0
var collected: bool = false
var vy: float = -180.0
var ground_y: float = 0.0

func setup(p_type: String, p_pos: Vector2, p_ground_y: float, p_amount: float = 0.0) -> void:
	pickup_type = p_type
	position = p_pos
	ground_y = p_ground_y
	bob_time = randf() * TAU
	if p_amount > 0.0:
		amount = p_amount
	else:
		match p_type:
			"ak_ammo": amount = 30.0
			"m4_ammo": amount = 30.0
			"sniper_ammo": amount = 6.0
			"health": amount = 42.0
			"armor": amount = 35.0
			"coin": amount = 18.0
			"xp": amount = 35.0
			_: amount = 10.0

func tick(dt: float) -> bool:
	if collected:
		return false
	lifetime -= dt
	bob_time += dt * 4.5
	if position.y < ground_y - 16.0 or vy < 0.0:
		vy += 680.0 * dt
		position.y += vy * dt
		if position.y >= ground_y - 16.0:
			position.y = ground_y - 16.0
			vy = 0.0
	queue_redraw()
	return lifetime > 0.0

func _draw() -> void:
	var meta: Dictionary = GameData.PICKUP_META.get(pickup_type, {"color": Color.WHITE})
	var col: Color = meta["color"] as Color
	var y_off: float = sin(bob_time) * 4.5
	var alpha: float = 1.0 if lifetime > 3.0 else (0.45 + 0.55 * absf(sin(lifetime * 12.0)))
	col.a = alpha
	draw_circle(Vector2(0, y_off), 14.0, Color(col.r, col.g, col.b, alpha * 0.28))
	draw_arc(Vector2(0, y_off), 12.0, 0.0, TAU, 16, col, 2.2)

	match pickup_type:
		"health":
			draw_rect(Rect2(-3, y_off - 7, 6, 14), col)
			draw_rect(Rect2(-7, y_off - 3, 14, 6), col)
		"armor", "shield":
			var sh := PackedVector2Array([
				Vector2(0, y_off - 8), Vector2(7, y_off - 4), Vector2(6, y_off + 4), Vector2(0, y_off + 8), Vector2(-6, y_off + 4), Vector2(-7, y_off - 4)
			])
			draw_colored_polygon(sh, col)
		"coin":
			draw_circle(Vector2(0, y_off), 6.8, col)
			draw_arc(Vector2(0, y_off), 4.0, 0.0, TAU, 12, Color(0.55, 0.36, 0.04, alpha), 1.5)
		"ak_ammo", "m4_ammo", "sniper_ammo":
			draw_rect(Rect2(-6, y_off - 6, 12, 12), Color(0.14, 0.16, 0.20, alpha))
			for i in range(3):
				draw_line(Vector2(-3 + i * 3, y_off + 4), Vector2(-3 + i * 3, y_off - 4), col, 2.0)
		"xp":
			var star := PackedVector2Array([
				Vector2(0, y_off - 8), Vector2(2.5, y_off - 2.5), Vector2(8, y_off), Vector2(2.5, y_off + 2.5),
				Vector2(0, y_off + 8), Vector2(-2.5, y_off + 2.5), Vector2(-8, y_off), Vector2(-2.5, y_off - 2.5),
			])
			draw_colored_polygon(star, col)
		_:
			# Boost lightning bolt
			var bolt := PackedVector2Array([
				Vector2(2, y_off - 8), Vector2(-5, y_off + 1), Vector2(0, y_off + 1), Vector2(-2, y_off + 8), Vector2(5, y_off - 1), Vector2(0, y_off - 1),
			])
			draw_colored_polygon(bolt, col)
