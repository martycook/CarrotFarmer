extends RefCounted
## What the player last clicked or tapped, and how their farmer carries it out:
## walk over, then do the job there (or keep shouting until the rabbit runs).

const Farmer := preload("res://scripts/farmer.gd")
const Carrot := preload("res://scripts/carrot.gd")
const Rabbit := preload("res://scripts/rabbit.gd")

# Where the well is drawn, for clicking on.
const WELL_AREA := Rect2(885, 100, 125, 155)

var kind := ""  # "", "walk", "hoe", "plant", "carrot", "well" or "rabbit"
var spot := Vector2.ZERO  # where to go, in tiles
var holding := false  # doing the job (the old "holding E")
var _thing: Node2D  # the carrot or rabbit that was clicked
var _was := Vector2.INF
var _stuck := 0.0


func clear() -> void:
	kind = ""
	holding = false
	_thing = null
	_stuck = 0.0


## `at` is the clicked point on screen.
func click(main: Node, at: Vector2) -> void:
	clear()
	if main.phase == main.Phase.WAVE:
		# Generous, because rabbits move and fingers are wide.
		var rabbit := _under(main._rabbits().filter(func(r: Rabbit) -> bool: return not r.fleeing), at, Vector2(0, -22), 55.0)
		if rabbit:
			kind = "rabbit"
			_thing = rabbit
			spot = rabbit.grid_pos
			return
	else:
		var carrot := _under(main._carrots(), at, Vector2(0, -18), 28.0)
		if carrot:
			_aim_carrot(carrot)
			return
		if WELL_AREA.has_point(at):
			kind = "well"
			spot = main.WELL
			return
	var grid := Iso.to_grid(at)
	var tile := Vector2i(grid.round())
	if main.phase == main.Phase.PREP and main.bed.has_point(tile):
		var there: Carrot = main._carrot_at(tile)
		if there:
			_aim_carrot(there)
		else:
			var weed: Node2D = main._weed_at(tile)
			kind = "hoe" if weed and (weed.blocks() or main.seeds <= 0) else "plant"
			spot = Vector2(tile)
		return
	grid = grid.clamp(Vector2(-0.3, -0.3), Vector2.ONE * (Iso.SIZE - 0.7))
	if not Farmer.COTTAGE.has_point(grid):
		kind = "walk"
		spot = grid


## Call every frame while there is an order. Returns true to shout.
func follow(main: Node, delta: float) -> bool:
	holding = false
	if kind == "":
		return false
	var farmer: Farmer = main._farmer
	var shout := false
	if kind == "rabbit":
		if not is_instance_valid(_thing) or _thing.fleeing:
			clear()
			return false
		spot = _thing.grid_pos
		shout = farmer.grid_pos.distance_to(spot) <= Farmer.SHOO_RADIUS * 0.9
	var arrived := farmer.grid_pos.distance_to(spot) < 0.15
	if _finished(main, arrived):
		clear()
		return false
	holding = arrived and kind != "walk"
	# Give up rather than push against something forever.
	_stuck = _stuck + delta if not arrived and farmer.grid_pos.is_equal_approx(_was) else 0.0
	_was = farmer.grid_pos
	if _stuck > 0.4:
		clear()
		return false
	farmer.auto_target = spot
	return shout


func _finished(main: Node, arrived: bool) -> bool:
	match kind:
		"walk":
			return arrived
		"hoe":
			return main._weed_at(Vector2i(spot)) == null
		"plant":
			return main.seeds <= 0 or main._carrot_at(Vector2i(spot)) != null
		"carrot":
			if not is_instance_valid(_thing) or _thing.is_queued_for_deletion():
				return true
			var carrot: Carrot = _thing
			var can_water: bool = not carrot.watered and main.water > 0
			return arrived and not (carrot.is_hurt() or can_water)
		"well":
			return main.water >= main.can_size
	return false


func _aim_carrot(carrot: Carrot) -> void:
	kind = "carrot"
	_thing = carrot
	spot = carrot.grid_pos


## The node drawn nearest the point, if any is within reach.
func _under(nodes: Array, at: Vector2, offset: Vector2, reach: float) -> Node2D:
	var best: Node2D = null
	for node: Node2D in nodes:
		var distance := at.distance_to(node.position + offset)
		if distance <= reach:
			best = node
			reach = distance
	return best
