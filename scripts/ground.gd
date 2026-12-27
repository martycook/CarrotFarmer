extends Node2D
## Draws the isometric grass field and the tilled carrot bed.

const SOIL := preload("res://art/pack/soil.png")

var bed := Rect2i()


func _ready() -> void:
	grow(bed)


## Lays soil for a new, bigger bed.
func grow(new_bed: Rect2i) -> void:
	bed = new_bed
	for old in get_children():
		old.queue_free()
	# Each soil picture covers a 2 x 2 block of tiles.
	for x in range(bed.position.x, bed.end.x, 2):
		for y in range(bed.position.y, bed.end.y, 2):
			var soil := Sprite2D.new()
			soil.texture = SOIL
			soil.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			soil.scale = Vector2.ONE * (4.0 * Iso.HALF_W / SOIL.get_width())
			soil.position = Iso.to_screen(Vector2(x + 0.5, y + 0.5))
			add_child(soil)


func _draw() -> void:
	for x in Iso.SIZE:
		for y in Iso.SIZE:
			var cell := Vector2(x, y)
			var color := Color("a6b83f") if (x + y) % 2 == 0 else Color("9cae38")
			draw_colored_polygon(_diamond(cell), color)


func _diamond(c: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		Iso.to_screen(c + Vector2(-0.5, -0.5)),
		Iso.to_screen(c + Vector2(0.5, -0.5)),
		Iso.to_screen(c + Vector2(0.5, 0.5)),
		Iso.to_screen(c + Vector2(-0.5, 0.5)),
	])
