extends Node2D
## A weed on a bed tile. A sprout can be planted over; once it flowers it has to be hoed.

var grid_pos := Vector2.ZERO
var level := 1  # 1 = sprout, 2 = flowering


func _ready() -> void:
	position = Iso.to_screen(grid_pos)


func blocks() -> bool:
	return level >= 2


func grow() -> void:
	level = 2
	queue_redraw()


func _draw() -> void:
	# Dark, spiky leaves, so they don't pass for carrot tops.
	var tufts: Array = [Vector2.ZERO]
	if blocks():
		tufts = [Vector2(-17, 0), Vector2(15, -3), Vector2(0, -9), Vector2(2, 9)]
	var size := 1.0 if blocks() else 0.7
	for base: Vector2 in tufts:
		for leaf: Vector2 in [Vector2(-13, -8), Vector2(-7, -18), Vector2(1, -21), Vector2(9, -16), Vector2(13, -6)]:
			var tip := base + leaf * size
			var side := leaf.orthogonal().normalized() * 3.5 * size
			draw_colored_polygon(PackedVector2Array([base + side, tip, base - side]), Color("3f5a1e"))
			draw_line(base, tip, Color("7a9a32"), 1.0)
	if blocks():
		for flower: Vector2 in [Vector2(-18, -17), Vector2(14, -22), Vector2(1, -28)]:
			draw_circle(flower, 4.5, Color("9b4fc4"))
			draw_circle(flower, 1.8, Color("ffd45a"))
