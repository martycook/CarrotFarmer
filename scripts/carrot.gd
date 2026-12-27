extends Node2D

const EAT_TIME := 2.5  # seconds a rabbit needs
const NURSE_TIME := 1.5  # seconds to heal a carrot that is almost gone

var grid_pos := Vector2.ZERO
var eaten := 0.0  # 0 = whole, 1 = gone
var watered := false  # dry carrots earn no seed and are eaten twice as fast
var _sprite := Sprite2D.new()
var _gauge := Node2D.new()  # the one water marker: drop, dial or tick
var _filled := 0.0  # how far the current watering has got
var _pour_left := 0.0  # > 0 while water is landing
var _tick_left := 0.0  # > 0 while the "done" tick is showing


func _ready() -> void:
	_sprite.texture = preload("res://art/carrot.svg")
	_sprite.centered = false
	_sprite.offset = Vector2(-40, -90)
	add_child(_sprite)
	_gauge.position = Vector2(14, -24)
	_gauge.z_index = 10
	_gauge.draw.connect(_draw_gauge)
	add_child(_gauge)
	position = Iso.to_screen(grid_pos)
	_show_damage()


## Returns true on the bite that finishes the carrot.
func nibble(delta: float) -> bool:
	var pace := (1.0 if watered else 2.0)
	eaten += delta * pace / EAT_TIME
	_show_damage()
	return eaten >= 1.0


func nurse(delta: float) -> void:
	eaten = maxf(eaten - delta / NURSE_TIME, 0.0)
	_show_damage()


## Call every frame while being watered; "amount" runs from 0 to 1.
func pour(amount: float) -> void:
	_filled = minf(amount, 1.0)
	_pour_left = 0.1
	_gauge.queue_redraw()


func water() -> void:
	watered = true
	_pour_left = 0.0
	_tick_left = 1.5
	_gauge.queue_redraw()
	_show_damage()


func dry_out() -> void:
	watered = false
	_show_damage()


func is_hurt() -> bool:
	return eaten > 0.0


func _process(delta: float) -> void:
	if _pour_left <= 0.0 and _tick_left <= 0.0:
		return
	_pour_left -= delta
	_tick_left -= delta
	_gauge.queue_redraw()


## Sits on the carrot's shoulder and is only ever one thing: a blue drop (needs
## water), a filling dial (being watered) or a tick (done).
func _draw_gauge() -> void:
	if watered:
		# A touch bigger when it has just been done.
		if _tick_left > 0.0:
			_gauge.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 1.3)
		_gauge.draw_circle(Vector2.ZERO, 9.0, Color.WHITE)
		_gauge.draw_circle(Vector2.ZERO, 7.5, Color("3f9f35"))
		_gauge.draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-1, 3.5), Vector2(4.5, -3.5)]), Color.WHITE, 2.5)
	elif _pour_left > 0.0:
		_gauge.draw_circle(Vector2.ZERO, 11.0, Color.WHITE)
		_gauge.draw_circle(Vector2.ZERO, 9.5, Color("1d2b36"))
		var points := PackedVector2Array([Vector2.ZERO])
		for i in 25:
			points.append(Vector2.from_angle(-PI / 2 + TAU * _filled * i / 24.0) * 9.5)
		if _filled > 0.02:
			_gauge.draw_colored_polygon(points, Color("4fc3f7"))
	else:
		var drop := Color("4fc3f7")
		_gauge.draw_circle(Vector2(0, 3), 6.0, drop)
		_gauge.draw_colored_polygon(PackedVector2Array([Vector2(-5.5, 1), Vector2(0, -10), Vector2(5.5, 1)]), drop)


func _show_damage() -> void:
	var hurt := clampf(eaten, 0.0, 1.0)
	var grown := (1.0 if watered else 0.65)
	_sprite.scale = Vector2.ONE * 0.5 * grown * (1.0 - 0.4 * hurt)
	_sprite.modulate = Color.WHITE.lerp(Color("b59a6a"), hurt)
	_gauge.queue_redraw()
	queue_redraw()


func _draw() -> void:
	# Dark, wet soil marks a carrot that has had its water.
	if watered:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
		draw_circle(Vector2.ZERO, 22.0, Color(0.2, 0.11, 0.06, 0.65))
		draw_set_transform(Vector2.ZERO)

	# Health bar, only while damaged.
	if eaten <= 0.0:
		return
	draw_rect(Rect2(-16, 8, 32, 6), Color("33261a"))
	draw_rect(Rect2(-15, 9, 30.0 * clampf(1.0 - eaten, 0.0, 1.0), 4), Color("7ddc4a"))
