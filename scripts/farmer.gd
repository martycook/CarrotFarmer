extends Node2D

const SPEED := 4.5  # tiles per second
const SHOO_RADIUS := 2.2  # tiles
const SHOO_COOLDOWN := 0.45
const COTTAGE := Rect2()  # nothing in the way now the barn has gone
const LOOKS := [preload("res://art/farmer.svg"), preload("res://art/farmer_girl.svg")]  # boy, girl
const ROBOT := preload("res://art/robot.svg")

var grid_pos := Vector2(0.5, 3.5)
var speed_scale := 1.0
var cooldown_scale := 1.0
var tag := "YOU"  # shown above the head
var tag_color := Color.WHITE
var cooldown := 0.0
var shout := 0.0  # > 0 while the shoo ring is showing
var auto := false  # true while the computer is playing
var auto_target := Vector2.ZERO
var progress := 0.0  # > 0 while busy with a job, up to 1
var water_level := 0.0  # carrots' worth of water left in the can
var water_max := 4
var pouring := false
var hoeing := false
## The sign over the farmer's head for each job: [words, colour].
const ACTIONS := {
	"plant": ["PLANTING", Color("8a5a2b")],
	"water": ["WATERING", Color("1f7fc4")],
	"hoe": ["HOEING", Color("6b3f9e")],
	"nurse": ["NURSING", Color("3f8f2c")],
	"fill": ["FILLING CAN", Color("1f7fc4")],
	"shoo": ["SHOO!", Color("d9483b")],
}
var _action := ""
var _action_left := 0.0  # lets a quick job's sign linger long enough to read
var _sign := Node2D.new()  # the sign and whatever is in the farmer's hand
var _hoe := Sprite2D.new()
var _sprite := Sprite2D.new()
var _can := Sprite2D.new()


func _ready() -> void:
	_sprite.texture = LOOKS[0]
	_sprite.centered = false
	_sprite.offset = Vector2(-64, -180)
	_sprite.scale = Vector2.ONE * 0.5
	add_child(_sprite)
	_can.texture = preload("res://art/watering_can.svg")
	_can.scale = Vector2.ONE * 0.5
	add_child(_can)
	_hoe.texture = preload("res://art/hoe.svg")
	_hoe.scale = Vector2.ONE * 0.6
	_hoe.hide()
	add_child(_hoe)
	_sign.z_index = 20
	_sign.draw.connect(_draw_sign)
	add_child(_sign)
	position = Iso.to_screen(grid_pos)


func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	shout = maxf(shout - delta, 0.0)
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var step := Iso.dir_to_grid(input) * SPEED * speed_scale * delta
	if auto:
		step = (auto_target - grid_pos).limit_length(SPEED * speed_scale * delta)
		# Which way that looks on screen, so the sprite faces the right way.
		input = Vector2(step.x - step.y, step.x + step.y) if step.length() > 0.001 else Vector2.ZERO
	if input != Vector2.ZERO:
		# One axis at a time, so the farmer slides along the cottage walls.
		_try_move(Vector2(step.x, 0))
		_try_move(Vector2(0, step.y))
		if input.x != 0:
			_sprite.flip_h = input.x < 0
		_sprite.position.y = -absf(sin(Time.get_ticks_msec() * 0.015)) * 4.0
	else:
		_sprite.position.y = 0.0
	position = Iso.to_screen(grid_pos)
	# The can rides in the hand the farmer is facing, and tips to pour.
	var side := -1.0 if _sprite.flip_h else 1.0
	_can.position = Vector2(25.0 * side, -18.0 + _sprite.position.y)
	_can.flip_h = _sprite.flip_h
	_can.rotation = 0.6 * side if pouring else 0.0
	# The hoe takes the can's place while chopping.
	_hoe.visible = hoeing
	_can.visible = not hoeing
	_hoe.position = Vector2(30.0 * side, -26.0)
	_hoe.flip_h = _sprite.flip_h
	_hoe.rotation = side * (0.3 + 0.7 * absf(sin(Time.get_ticks_msec() * 0.012)))
	_action_left -= delta
	_sign.queue_redraw()
	queue_redraw()


func show_action(action: String) -> void:
	_action = action
	_action_left = 0.6


func _draw_sign() -> void:
	if _action_left <= 0.0 or not ACTIONS.has(_action):
		return
	var words: String = ACTIONS[_action][0]
	var color: Color = ACTIONS[_action][1]
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x + 20.0
	# Under the feet instead when the farmer is near the top of the screen.
	var top := 26.0 if get_global_transform_with_canvas().origin.y < 300.0 else -184.0
	var frame := Rect2(-width / 2.0, top, width, 32)
	_sign.draw_rect(frame.grow(3), Color.WHITE)
	_sign.draw_rect(frame, color)
	_sign.draw_string(font, Vector2(frame.position.x + 10, top + 24), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
	# A seed bag in the hand while planting.
	if _action == "plant":
		var side := -1.0 if _sprite.flip_h else 1.0
		var hand := Vector2(-28.0 * side, -26)
		var cloth := Color("c9a066")
		_sign.draw_circle(hand, 11.0, Color("3a2a1c"))
		_sign.draw_circle(hand, 9.0, cloth)
		_sign.draw_rect(Rect2(hand + Vector2(-5, -15), Vector2(10, 7)), cloth)
		# What is falling out of it.
		var fall := fmod(Time.get_ticks_msec() * 0.04, 14.0)
		var bit := Color("5a3a18")
		for i in 3:
			_sign.draw_circle(hand + Vector2((i - 1) * 6.0, 10.0 + fposmod(fall + i * 5.0, 14.0)), 2.5, bit)


func _try_move(step: Vector2) -> void:
	var limit := Vector2.ONE * (Iso.SIZE - 0.7)
	var next := (grid_pos + step).clamp(Vector2(-0.3, -0.3), limit)
	if not COTTAGE.has_point(next):
		grid_pos = next


## 0 is the boy, 1 is the girl.
func set_look(which: int) -> void:
	_sprite.texture = LOOKS[which]


func set_robot() -> void:
	_sprite.texture = ROBOT


## Returns true if the farmer was ready to shout.
func shoo() -> bool:
	if cooldown > 0.0:
		return false
	cooldown = SHOO_COOLDOWN * cooldown_scale
	show_action("shoo")
	shout = 0.25
	return true


func _draw() -> void:
	_draw_water_meter()
	# Name tag and pointer, so it's clear who is who.
	draw_string_outline(ThemeDB.fallback_font, Vector2(-30, -134), tag, HORIZONTAL_ALIGNMENT_CENTER, 60, 16, 6, Color("33261a"))
	draw_string(ThemeDB.fallback_font, Vector2(-30, -134), tag, HORIZONTAL_ALIGNMENT_CENTER, 60, 16, tag_color)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, -130), Vector2(6, -130), Vector2(0, -123)]), tag_color)
	if pouring:
		var side := -1.0 if _sprite.flip_h else 1.0
		var fall := fmod(Time.get_ticks_msec() * 0.03, 8.0)
		for i in 3:
			draw_circle(Vector2((40.0 + i * 4.0) * side, -12.0 + fall + i * 4.0), 2.5, Color("4fc3f7"))
	if progress > 0.0:
		draw_rect(Rect2(-22, -120, 44, 8), Color("33261a"))
		draw_rect(Rect2(-21, -119, 42.0 * minf(progress, 1.0), 6), Color("ffd45a"))
	if shout <= 0.0:
		return
	var grow := 1.0 - shout / 0.25
	var points := PackedVector2Array()
	for i in 33:
		var offset := Vector2.from_angle(TAU * i / 32.0) * SHOO_RADIUS * grow
		points.append(Iso.to_screen(grid_pos + offset) - position)
	draw_polyline(points, Color(1, 1, 1, 0.9), 4.0)


## One segment per carrot the can holds. Turns red when nearly empty.
func _draw_water_meter() -> void:
	var low := water_level <= water_max * 0.25
	var blink := low and Time.get_ticks_msec() % 600 < 300
	var frame := Rect2(-26, -108, 52, 11)
	draw_rect(frame.grow(2), Color("e8483a") if blink else Color("33261a"))
	draw_rect(frame, Color("1d2b36"))
	var width := frame.size.x / water_max
	for i in water_max:
		var full := clampf(water_level - i, 0.0, 1.0)
		if full > 0.0:
			draw_rect(Rect2(frame.position.x + i * width + 0.5, frame.position.y + 1, (width - 1.0) * full, 9),
					Color("e8483a") if low else Color("4fc3f7"))
