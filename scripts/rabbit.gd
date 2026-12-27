extends Node2D
## Hops to the nearest carrot, eats it, and runs home when shooed.

signal carrot_eaten

const FEAR_FADE := 0.15  # fear lost per second
const DRY_CRAVING := 0.5  # chance of heading for a dry carrot, if there is one

const Carrot := preload("res://scripts/carrot.gd")

var grid_pos := Vector2.ZERO
var home := Vector2.ZERO
var speed := 1.8  # tiles per second
var fleeing := false
var appetite := 1.0  # eating speed
var fear := 0.0  # it runs when this reaches 1
var ate_carrot := false  # true once it has finished one
var _target: Carrot
var _sprite := Sprite2D.new()


func _ready() -> void:
	home = grid_pos
	_sprite.texture = preload("res://art/rabbit.svg")
	_sprite.centered = false
	_sprite.offset = Vector2(-56, -114)
	_sprite.scale = Vector2.ONE * 0.5
	add_child(_sprite)
	position = Iso.to_screen(grid_pos)


## Frightens the rabbit a bit. Returns true if that sends it running.
func scare(amount: float) -> bool:
	fear += amount
	queue_redraw()
	if fear < 1.0:
		return false
	flee()
	return true


func _draw() -> void:
	# How close it is to giving up.
	if fear > 0.0 and not fleeing:
		draw_rect(Rect2(-17, -68, 34, 7), Color("33261a"))
		draw_rect(Rect2(-16, -67, 32.0 * minf(fear, 1.0), 5), Color("ff8a3d"))


func flee() -> void:
	fleeing = true
	queue_redraw()
	_target = null


func update(delta: float, carrots: Array) -> void:
	if fleeing:
		if _hop_towards(home, speed * 2.5, delta):
			queue_free()
		return

	# Courage creeps back if the farmer leaves it alone.
	if fear > 0.0:
		fear = maxf(fear - FEAR_FADE * delta, 0.0)
		queue_redraw()

	if not is_instance_valid(_target) or _target.is_queued_for_deletion():
		_target = _nearest(carrots)
	if _target == null:
		return

	# Sit just beside the carrot so both stay visible.
	if _hop_towards(_target.grid_pos + Vector2(0.15, 0.15), speed, delta):
		_sprite.position.y = sin(Time.get_ticks_msec() * 0.02) * 2.0
		if _target.nibble(delta * appetite):
			_target.queue_free()
			_target = null
			ate_carrot = true
			_sprite.scale = Vector2.ONE * 0.6  # a full rabbit looks plumper
			carrot_eaten.emit()


func _hop_towards(goal: Vector2, pace: float, delta: float) -> bool:
	if grid_pos.distance_to(goal) < 0.05:
		return true
	var before := position.x
	grid_pos = grid_pos.move_toward(goal, pace * delta)
	position = Iso.to_screen(grid_pos)
	_sprite.flip_h = position.x < before
	_sprite.position.y = -absf(sin(Time.get_ticks_msec() * 0.012)) * 12.0
	return false


## The closest carrot, though rabbits often pick the closest dry one instead.
func _nearest(carrots: Array) -> Carrot:
	var dry := carrots.filter(func(c: Carrot) -> bool: return not c.watered)
	if not dry.is_empty() and randf() < DRY_CRAVING:
		carrots = dry
	var best: Carrot = null
	for c: Carrot in carrots:
		if best == null or grid_pos.distance_squared_to(c.grid_pos) < grid_pos.distance_squared_to(best.grid_pos):
			best = c
	return best
