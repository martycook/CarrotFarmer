extends RefCounted
## The computer player. Each frame it picks where its farmer should walk
## and which "buttons" to press; main.gd then treats those like a person's.

const Farmer := preload("res://scripts/farmer.gd")
const Carrot := preload("res://scripts/carrot.gd")
const Rabbit := preload("res://scripts/rabbit.gd")

var target := Vector2.ZERO  # where to walk, in tiles
var holding := false  # is it holding E?


## Between waves: nurse, plant, water, weed, then call the next wave.
## Returns true once there is nothing left to do.
func tend(main: Node) -> bool:
	var carrots: Array = main._carrots()
	var here: Vector2 = main._farmer.grid_pos

	var hurt := carrots.filter(func(c: Carrot) -> bool: return c.is_hurt())
	if not hurt.is_empty():
		return _work_at(_closest(hurt, here), here)

	if main.seeds > 0:
		var empty := _empty_tiles(main)
		if not empty.is_empty():
			return _work_at(_closest_spot(empty, here), here)

	var dry := carrots.filter(func(c: Carrot) -> bool: return not c.watered)
	if not dry.is_empty():
		return _work_at(_closest(dry, here) if main.water > 0 else main.WELL, here)

	var weeds: Array = main._weeds()
	var thick := weeds.filter(func(w: Node2D) -> bool: return w.blocks())
	# Make room first if there is seed with nowhere to go.
	if main.seeds > 0 and _empty_tiles(main).is_empty() and not thick.is_empty():
		return _work_at(_closest(thick, here), here)

	if not weeds.is_empty():
		return _work_at(_closest(weeds if thick.is_empty() else thick, here), here)

	holding = false
	target = here
	return true


## During a wave: run at the rabbit closest to a carrot. Returns true to shoo.
func defend(main: Node) -> bool:
	holding = false
	var here: Vector2 = main._farmer.grid_pos
	var carrots: Array = main._carrots()
	var shoo := false
	var urgent: Rabbit = null
	var best := INF
	for rabbit: Rabbit in main._rabbits():
		if rabbit.fleeing:
			continue
		var away := rabbit.grid_pos.distance_to(here)
		if away <= Farmer.SHOO_RADIUS * 0.9:
			shoo = true
		var danger := INF
		for c: Carrot in carrots:
			danger = minf(danger, rabbit.grid_pos.distance_to(c.grid_pos))
		# Mostly the rabbit nearest a carrot, but don't cross the field for a tie.
		var rank := danger + away * 0.3
		if rank < best:
			best = rank
			urgent = rabbit
	target = urgent.grid_pos if urgent else Vector2(main.bed.get_center())
	return shoo


## Walks to a spot and holds E once there.
func _work_at(spot: Vector2, here: Vector2) -> bool:
	target = spot
	holding = here.distance_to(spot) < 0.15
	return false


func _closest(carrots: Array, here: Vector2) -> Vector2:
	return _closest_spot(carrots.map(func(c: Node2D) -> Vector2: return c.grid_pos), here)


func _closest_spot(spots: Array, here: Vector2) -> Vector2:
	var best: Vector2 = spots[0]
	for spot: Vector2 in spots:
		if here.distance_squared_to(spot) < here.distance_squared_to(best):
			best = spot
	return best


func _empty_tiles(main: Node) -> Array:
	var tiles := []
	for x in range(main.bed.position.x, main.bed.end.x):
		for y in range(main.bed.position.y, main.bed.end.y):
			var weed: Node2D = main._weed_at(Vector2i(x, y))
			if main._carrot_at(Vector2i(x, y)) == null and not (weed and weed.blocks()):
				tiles.append(Vector2(x, y))
	return tiles
