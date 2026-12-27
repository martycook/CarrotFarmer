extends Node2D
## The victory party: the winner dances with the bunnies while ticker tape and glitter fall.
## Dancers sit either side of the results card; the glitter falls in front of it.

const RABBIT := preload("res://art/rabbit.svg")
const TAPE_COLORS := [Color("ff4f6d"), Color("ffd45a"), Color("4fc3f7"), Color("7bd35a"), Color("c77dff"), Color("ff9a3d")]
const GLITTER_COLORS := [Color("fff3c4"), Color("ffd45a"), Color("ffffff"), Color("b8f0ff"), Color("ffc2e6")]
const FLOOR_Y := 650.0
const BEAT := 0.42  # seconds per dance step

var _size := Vector2(1280, 720)
var _time := 0.0
var _dancers: Array[Dictionary] = []  # {node, rabbit, phase, scale, base}
var _tape: Array[Dictionary] = []
var _glitter: Array[Dictionary] = []
var _front := Node2D.new()


## Winners are the farmer pictures to dance, one normally, two for a tie.
func start(winners: Array[Texture2D]) -> void:
	_size = get_viewport_rect().size
	_front.z_index = 10  # above the results card
	_front.draw.connect(_draw_glitter)
	add_child(_front)

	var rabbit_spots: Array[float] = [70.0, 295.0, 1010.0, 1225.0]
	if winners.size() == 1:
		_add_dancer(winners[0], Vector2(175, FLOOR_Y), 1.25, false)
		rabbit_spots = [65.0, 290.0, 1000.0, 1115.0, 1225.0]
	else:
		_add_dancer(winners[0], Vector2(175, FLOOR_Y), 1.15, false)
		_add_dancer(winners[1], Vector2(_size.x - 175.0, FLOOR_Y), 1.15, false)
	for i in rabbit_spots.size():
		_add_dancer(RABBIT, Vector2(rabbit_spots[i], FLOOR_Y), 0.8 + 0.12 * (i % 3), true)

	for i in 200:
		_tape.append(_new_tape(true))
	for i in 110:
		_glitter.append(_new_glitter(true))


func _add_dancer(texture: Texture2D, at: Vector2, size: float, rabbit: bool) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.offset = Vector2(-56, -114) if rabbit else Vector2(-64, -180)
	sprite.position = at
	sprite.scale = Vector2.ONE * size
	add_child(sprite)
	_dancers.append({"node": sprite, "rabbit": rabbit, "phase": randf() * TAU if rabbit else 0.0,
			"scale": size, "base": at})


func _new_tape(anywhere: bool) -> Dictionary:
	return {
		"pos": Vector2(randf() * _size.x, randf_range(-_size.y, 0.0) if not anywhere else randf() * _size.y),
		"fall": randf_range(70.0, 150.0),
		"sway": randf_range(20.0, 60.0),
		"spin": randf_range(2.0, 6.0),
		"phase": randf() * TAU,
		"length": randf_range(26.0, 54.0),
		"color": TAPE_COLORS[randi() % TAPE_COLORS.size()],
	}


func _new_glitter(anywhere: bool) -> Dictionary:
	return {
		"pos": Vector2(randf() * _size.x, randf() * _size.y if anywhere else -10.0),
		"fall": randf_range(40.0, 110.0),
		"sway": randf_range(8.0, 25.0),
		"phase": randf() * TAU,
		"size": randf_range(2.0, 5.5),
		"twinkle": randf_range(4.0, 9.0),
		"color": GLITTER_COLORS[randi() % GLITTER_COLORS.size()],
	}


func _process(delta: float) -> void:
	_time += delta
	var step := _time / BEAT
	for d in _dancers:
		var sprite: Sprite2D = d.node
		if d.rabbit:
			# Hops, turning to face the other way on each landing.
			var hop := absf(sin(step * PI + d.phase))
			sprite.position = d.base + Vector2(0, -hop * 38.0)
			sprite.rotation = sin(step * PI + d.phase) * 0.18
			sprite.flip_h = int(floorf((step + d.phase) / 2.0)) % 2 == 0
			sprite.scale = Vector2(1.0 + (1.0 - hop) * 0.06, 1.0 - (1.0 - hop) * 0.06) * d.scale
		else:
			# The winner bounces, sways side to side and steps from foot to foot.
			var bounce := absf(sin(step * PI))
			sprite.position = d.base + Vector2(sin(step * PI * 0.5) * 22.0, -bounce * 30.0)
			sprite.rotation = sin(step * PI * 0.5) * 0.14
			sprite.flip_h = cos(step * PI * 0.5) < 0.0
			sprite.scale = Vector2(1.0 + (1.0 - bounce) * 0.05, 1.0 - (1.0 - bounce) * 0.05) * d.scale

	for i in _tape.size():
		var t := _tape[i]
		t.pos += Vector2(sin(_time * 1.5 + t.phase) * t.sway, t.fall) * delta
		if t.pos.y > _size.y + 40.0:
			_tape[i] = _new_tape(false)
	for i in _glitter.size():
		var g := _glitter[i]
		g.pos += Vector2(sin(_time * 2.0 + g.phase) * g.sway, g.fall) * delta
		if g.pos.y > _size.y + 10.0:
			_glitter[i] = _new_glitter(false)
	queue_redraw()
	_front.queue_redraw()


## Ticker tape: little strips that flip as they tumble, seen edge-on half the time.
func _draw() -> void:
	for t in _tape:
		var turn: float = _time * t.spin + t.phase
		var width := 13.0 * absf(cos(turn))
		var tilt := Vector2.from_angle(sin(turn * 0.5) * 0.8 + PI / 2.0)
		var along: Vector2 = tilt * t.length * 0.5
		var across := tilt.orthogonal() * maxf(width, 1.5) * 0.5
		var shade: Color = t.color if cos(turn) > 0.0 else (t.color as Color).darkened(0.25)
		draw_colored_polygon(PackedVector2Array([
				t.pos - along - across, t.pos - along + across,
				t.pos + along + across, t.pos + along - across]), shade)


## Glitter: four-point stars that twinkle.
func _draw_glitter() -> void:
	for g in _glitter:
		var shine := 0.5 + 0.5 * sin(_time * g.twinkle + g.phase)
		var r: float = g.size * (0.4 + shine)
		var color: Color = g.color
		color.a = 0.35 + 0.65 * shine
		var p: Vector2 = g.pos
		_front.draw_colored_polygon(PackedVector2Array([
				p + Vector2(0, -r), p + Vector2(r * 0.25, -r * 0.25), p + Vector2(r, 0), p + Vector2(r * 0.25, r * 0.25),
				p + Vector2(0, r), p + Vector2(-r * 0.25, r * 0.25), p + Vector2(-r, 0), p + Vector2(-r * 0.25, -r * 0.25)]), color)
