extends Node2D
## Plant carrots, defend them from waves of rabbits, recover, repeat.
## You and the robot take turns, a wave each, in your own copies of the garden.

const Ground := preload("res://scripts/ground.gd")
const Farmer := preload("res://scripts/farmer.gd")
const Carrot := preload("res://scripts/carrot.gd")
const Rabbit := preload("res://scripts/rabbit.gd")
const Autoplay := preload("res://scripts/autoplay.gd")
const Orders := preload("res://scripts/orders.gd")
const Weed := preload("res://scripts/weed.gd")
const Finale := preload("res://scripts/finale.gd")

## REPORT is the status screen between rounds; nothing moves until it is closed.
enum Phase { PREP, WAVE, OVER, REPORT }

@export var start_seeds := 5  # about a row
# A round allows for planting one carrot fewer than there are seeds, so something has to give.
@export var seconds_per_new_carrot := 5.0  # hoe, plant and water one
@export var seconds_per_carrot := 2.5  # water one that is already in
@export var walk_seconds := 5.0  # extra, for the trips to the well
@export var good_score := 0.8  # share chased off early that earns extra time
@export var poor_score := 0.5  # below this, the next break is shorter
@export var score_seconds := 5.0  # time won or lost
@export var bonus_every := 5.0  # a point for each this many seconds left, when starting early
@export var most_bonus := 5
@export var shortest_prep := 15.0
@export var big_can_wave := 5  # first round with the bigger can
@export var big_can_size := 8
@export var cpu_skill := 0.75  # how fast the robot does jobs and shouts, compared with you
@export var cpu_walk := 0.55  # how fast it walks, compared with you
@export var demo_waves := 2
@export var fast_forward := 4.0  # holding F during the robot's turn
@export var first_weeds := 16  # flowering weeds in the fresh bed: every square
@export var new_weeds := 3  # sprouts that appear after each wave
@export var weed_spread := 0.5  # chance a flowering weed seeds a neighbouring tile
@export var hoe_seconds := 1.2
@export var can_size := 4  # carrots one trip to the well can water
@export var plant_seconds := 0.6
@export var water_seconds := 0.7
@export var fill_seconds := 1.0
@export var first_wave_rabbits := 4
@export var extra_rabbits_per_wave := 4
@export var rabbit_growth := 4  # each step up is this much bigger than the last
@export var shout_fear := 0.5  # two shouts send a rabbit running
@export var bump_fear := 1.6  # per second of the farmer standing against it
@export var rabbit_speed := 1.6  # tiles per second in wave 1
@export var speed_per_wave := 0.4
@export var appetite_per_wave := 0.45  # how much faster they eat each wave
@export var bed := Rect2i(2, 2, 4, 4)  # carrot bed, in tiles

## Everything that belongs to one player and is put away while the other plays.
const OWN := ["wave", "seeds", "water", "can_size", "score", "shooed",
		"_planted", "_lost", "_early_total", "_play_time", "_round_points", "prep_left", "_prep_total", "bed"]

const WELL := Vector2(5.6, -0.3)  # where the farmer stands to fill the can
const WELL_REACH := 1.0
## The bed gets bigger when these waves are next.
const BED_SIZES := {3: Rect2i(1, 2, 6, 4), 5: Rect2i(1, 1, 6, 6)}
const VIEW_CENTRE := Vector2(640, 263)
const VIEW_ZOOM := 1.7
const LENGTHS := {"Short": 3, "Medium": 5, "Long": 8}  # rounds in a game

# Static, so they survive the reload between turns.
static var farmer_look := 0  # picked on the title screen
static var demo := false  # watching the robot play a couple of waves
static var best_score := 0
var computer := false  # true when the robot is at the controls
var turn := 0  # 0 is you, 1 is the robot
var match_seed := 0  # both players get each wave's rabbits from the same places
var _saved: Array[Dictionary] = [{}, {}]
var _out: Array[bool] = [false, false]  # has lost every carrot
var score := 0
var _bot := Autoplay.new()
var _orders := Orders.new()  # what the person last clicked
var _goal := Line2D.new()  # marks where they are headed
var _card_button := Button.new()
var _robot_picture := TextureRect.new()
var _solo_button := Button.new()
var _back_button := Button.new()
var _demo_button := Button.new()
var _intro_step := 0  # which start screen is up: demo, farmer, robot or length
var _rounds := 0  # rounds in this game; 0 means no limit, as in the demo
var _length_buttons: Array[Button] = []
var _solo := false  # playing alone, with no robot turns
var _menu_button := Button.new()
var _fast_button := Button.new()
var _go_button := Button.new()
var _rng := RandomNumberGenerator.new()
var _intro := false
var _planted := 0
var _lost := 0  # carrots eaten by rabbits
var _early_total := 0
var _play_time := 0.0
var _card_title := Label.new()
var _picks := HBoxContainer.new()
var _pick_buttons: Array[Button] = []
var phase := Phase.PREP
var water := 0
var _ground: Ground
var _job := ""  # what holding E is working on
var _job_done := 0.0  # 0 to 1
var wave := 1
var seeds := 0
var shooed := 0
var prep_left := 0.0
var _prep_total := 1.0
var _timer_bar := ProgressBar.new()
var _timer_fill := StyleBoxFlat.new()
var _timer_text := Label.new()
var _to_spawn := 0
var _wave_size := 0
var _chased_early := 0  # rabbits shooed before they finished a carrot
var _spawn_in := 0.0
var _start_requested := false
var _bonus := 0  # points for starting this wave early
var _round_points := 0  # what the last wave earned, early bonus included
var _ready_card := false  # the card up now is "Ready for round N?"
var _shoo_requested := false
var _farmer: Farmer
var _cursor := Line2D.new()
var _world := Node2D.new()
var _status := Label.new()
var _seed_box := Control.new()
var _card := CenterContainer.new()  # the status screen
var _hud: CanvasLayer
var _finale: Finale  # the victory party
var _card_text := Label.new()
var _card_time := 0.0


func _ready() -> void:
	_add_controls()
	RenderingServer.set_default_clear_color(Color("9cae38"))
	match_seed = randi_range(1, 1000000)
	seeds = start_seeds

	_ground = Ground.new()
	_ground.bed = bed
	add_child(_ground)

	# Outlines the soil tile the farmer would plant on.
	_cursor.width = 3.0
	_cursor.default_color = Color(1, 1, 1, 0.9)
	for corner: Vector2 in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
		_cursor.add_point(corner * Vector2(Iso.HALF_W, Iso.HALF_H))
	_cursor.hide()
	add_child(_cursor)

	_goal.width = 3.0
	_goal.default_color = Color("ffd45a")
	_goal.points = _cursor.points
	_goal.hide()
	add_child(_goal)

	# Zoomed in on the field, so everything is easy to see on a small screen.
	var camera := Camera2D.new()
	camera.position = VIEW_CENTRE
	camera.zoom = Vector2.ONE * VIEW_ZOOM
	add_child(camera)

	_world.name = "World"
	_world.y_sort_enabled = true
	add_child(_world)
	_add_scenery()

	_farmer = Farmer.new()
	_farmer.name = "Farmer"
	_world.add_child(_farmer)
	_rng.seed = match_seed
	_sow_weeds(first_weeds, 2)
	prep_left = _round_time()
	_prep_total = prep_left
	_saved = [_snapshot(), _snapshot()]  # two identical fresh gardens
	turn = 1 if demo else 0
	_dress_farmer()

	_build_hud()
	if demo:
		_close_report()  # they have already said yes, so straight into it
	else:
		_show_intro()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_input(event: InputEvent) -> void:
	# Touches arrive as left clicks too.
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not computer and (phase == Phase.PREP or phase == Phase.WAVE):
			_orders.click(self, make_input_local(event).position)
	elif event.is_action_pressed("restart"):
		_new_match()
	elif demo:
		if event.is_action_pressed("demo") or event.is_action_pressed("start_wave"):
			_new_match()
	elif _intro and event.is_action_pressed("demo"):
		demo = true
		_reload()
	elif _intro and _intro_step == 1 and event.is_action_pressed("move_left"):
		_pick(0)
	elif _intro and _intro_step == 1 and event.is_action_pressed("move_right"):
		_pick(1)
	elif event.is_action_pressed("start_wave") and phase == Phase.OVER:
		_new_match()
	elif event.is_action_pressed("start_wave") and phase == Phase.REPORT:
		_close_report()
	elif computer:
		return
	elif event.is_action_pressed("start_wave") and phase == Phase.PREP:
		_start_requested = true
	elif event.is_action_pressed("shoo") and phase == Phase.WAVE:
		_shoo_requested = true


## Back to the title screen for a fresh pair of gardens.
func _new_match() -> void:
	demo = false
	_reload()


func _reload() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	get_tree().reload_current_scene.call_deferred()


func _process(delta: float) -> void:
	var hurry := computer and (Input.is_action_pressed("fast") or _fast_button.button_pressed) and phase != Phase.OVER
	Engine.time_scale = fast_forward if hurry else 1.0
	if computer:
		_drive(delta)
	elif phase == Phase.PREP or phase == Phase.WAVE:
		_steer(delta)
	match phase:
		Phase.PREP:
			_process_prep(delta)
		Phase.WAVE:
			_process_wave(delta)
	if phase == Phase.PREP or phase == Phase.WAVE:
		_play_time += delta
	_show_water()
	_update_hud()


## Lets the computer player choose what to do this frame.
func _drive(delta: float) -> void:
	match phase:
		Phase.REPORT:
			# Cards wait for you, unless there is nobody left to press Enter for.
			if not demo and not _out[0]:
				return
			_card_time += delta
			if _card_time >= 5.0:
				if demo and wave > demo_waves:
					_new_match()
				else:
					_close_report()
		Phase.PREP:
			if _bot.tend(self):
				_start_requested = true
		Phase.WAVE:
			if _bot.defend(self):
				_shoo_requested = true
	_farmer.auto_target = _bot.target


## Carries out the person's last click. The movement keys override it.
func _steer(delta: float) -> void:
	if Input.get_vector("move_left", "move_right", "move_up", "move_down") != Vector2.ZERO:
		_orders.clear()
	if _orders.follow(self, delta):
		_shoo_requested = true
	_farmer.auto = _orders.kind != ""
	_goal.visible = _orders.kind != "" and _orders.kind != "rabbit"
	_goal.position = Iso.to_screen(_orders.spot)


## Keeps the meter and can in step with filling and pouring.
func _show_water() -> void:
	var level := float(water)
	if _job.begins_with("water"):
		level -= minf(_job_done, 1.0)
	elif _job == "fill":
		level = lerpf(water, can_size, minf(_job_done, 1.0))
	_farmer.water_level = level
	_farmer.water_max = can_size
	_farmer.pouring = _job.begins_with("water")
	_farmer.hoeing = _job.begins_with("hoe")
	if _job != "":
		_farmer.show_action(_job.get_slice(" ", 0))


func _process_prep(delta: float) -> void:
	_process_chores(delta * (cpu_skill if computer else 1.0))

	prep_left = maxf(prep_left - delta, 0.0)
	# The wave waits until there is something to defend.
	if (prep_left <= 0.0 or _start_requested) and not _carrots().is_empty():
		_bonus = _early_bonus() if _start_requested else 0
		score += _bonus
		_start_wave()
	_start_requested = false


## Seconds for the coming round, before any bonus or penalty for chasing.
func _round_time() -> float:
	var planting := mini(seeds, bed.get_area() - _carrots().size())
	return walk_seconds + seconds_per_new_carrot * maxi(planting - 1, 0) + seconds_per_carrot * _carrots().size()


## What calling the rabbits now is worth. Only once the seed is all planted.
func _early_bonus() -> int:
	if seeds > 0 and _carrots().size() < bed.get_area():
		return 0
	return mini(ceili(prep_left / bonus_every), most_bonus)


## Holding E does whichever job fits where the farmer is standing.
func _process_chores(delta: float) -> void:
	var tile := Vector2i(_farmer.grid_pos.round())
	var hurt := _nearest_carrot(func(c: Carrot) -> bool: return c.is_hurt())
	var dry := _nearest_carrot(func(c: Carrot) -> bool: return not c.watered)
	var weed := _weed_at(tile)
	var can_plant := seeds > 0 and bed.has_point(tile) and _carrot_at(tile) == null and not (weed and weed.blocks())
	# A sprout is planted over while there is seed, and hoed once there is none.
	var can_hoe := weed != null and (weed.blocks() or seeds <= 0)

	var job := ""
	var seconds := 1.0
	if water < can_size and _farmer.grid_pos.distance_to(WELL) <= WELL_REACH:
		job = "fill"
		seconds = fill_seconds
	elif hurt != null:
		job = "nurse %d" % hurt.get_instance_id()
	elif can_hoe:
		job = "hoe %s" % tile
		seconds = hoe_seconds if weed.blocks() else hoe_seconds * 0.5
	elif can_plant:
		job = "plant %s" % tile
		seconds = plant_seconds
	elif dry != null and water > 0:
		job = "water %d" % dry.get_instance_id()
		seconds = water_seconds

	# Outlines the tile or carrot that holding E would work on.
	var aim: Carrot = null
	if job.begins_with("nurse"):
		aim = hurt
	elif job.begins_with("water"):
		aim = dry
	_cursor.visible = aim != null or job.begins_with("plant") or job.begins_with("hoe")
	_cursor.position = Iso.to_screen(aim.grid_pos if aim else Vector2(tile))

	var holding := _bot.holding if computer else _orders.holding or Input.is_action_pressed("plant")
	if job == "" or not holding:
		_job = ""
		_farmer.progress = 0.0
		return
	if job.begins_with("nurse"):
		_job = job
		hurt.nurse(delta)  # its own health bar shows the progress
		return
	if job != _job:
		_job = job
		_job_done = 0.0
	_job_done += delta / seconds
	if job.begins_with("water"):
		dry.pour(_job_done)
	# Filling and watering already show on the water meter.
	_farmer.progress = 0.0 if job == "fill" or job.begins_with("water") else _job_done
	if _job_done < 1.0:
		return

	_job = ""
	_farmer.progress = 0.0
	if job == "fill":
		water = can_size
	elif job.begins_with("hoe"):
		_clear_weed(weed)
	elif job.begins_with("plant"):
		_plant(tile)
	elif job.begins_with("water"):
		dry.water()
		water -= 1


func _nearest_carrot(wanted: Callable) -> Carrot:
	var best: Carrot = null
	var reach := 0.8
	for c: Carrot in _carrots():
		var distance := c.grid_pos.distance_to(_farmer.grid_pos)
		if wanted.call(c) and distance <= reach:
			best = c
			reach = distance
	return best


func _process_wave(delta: float) -> void:
	_spawn_in -= delta
	if _to_spawn > 0 and _spawn_in <= 0.0:
		_spawn_rabbit()
		_to_spawn -= 1
		_spawn_in = maxf(2.0 * pow(0.8, wave - 1), 0.2)

	var shouted := _shoo_requested and _farmer.shoo()
	_shoo_requested = false
	var rabbits := _rabbits()
	for rabbit: Rabbit in rabbits:
		# Shouting reaches further; standing against a rabbit wears it down too.
		var away := rabbit.grid_pos.distance_to(_farmer.grid_pos)
		var fright := 0.0
		if shouted and away <= Farmer.SHOO_RADIUS:
			fright += shout_fear
		if away <= 0.7:
			fright += bump_fear * delta
		if not rabbit.fleeing and fright > 0.0 and rabbit.scare(fright):
			shooed += 1
			if not rabbit.ate_carrot:
				_chased_early += 1
				_early_total += 1
		rabbit.update(delta, _carrots())

	if _carrots().is_empty():
		_game_over()
	elif _to_spawn == 0 and _rabbits().is_empty():
		_end_wave()


func _start_wave() -> void:
	phase = Phase.WAVE
	_cursor.hide()
	_orders.clear()
	_job = ""
	_farmer.progress = 0.0
	var step := wave - 1
	@warning_ignore("integer_division")
	_wave_size = first_wave_rabbits + extra_rabbits_per_wave * step + rabbit_growth * step * (step - 1) / 2
	_to_spawn = _wave_size
	_rng.seed = match_seed + wave * 1000
	_chased_early = 0
	_spawn_in = 0.5


func _end_wave() -> void:
	# A point for every carrot saved, and one more if it was grown (watered).
	var points := 0
	for c: Carrot in _carrots():
		points += 2 if c.watered else 1
		c.dry_out()
	score += points
	_round_points = points + _bonus
	wave += 1
	var news := "+%d points (total %d)" % [points, score]
	if _bonus > 0:
		news += "\nEarly start bonus: +%d (included in the total)" % _bonus
	if BED_SIZES.has(wave):
		bed = BED_SIZES[wave]
		_ground.grow(bed)
		news += "\nBigger garden!"
	if wave == big_can_wave:
		can_size = big_can_size
		news += "\nBigger watering can!  Waters %d carrots" % can_size
	# New seed depends on how well the rabbits were kept off. Never much over a row.
	var share := float(_chased_early) / maxi(_wave_size, 1)
	var earned := 1 + roundi(share * (_seed_limit() - 1))
	earned = mini(earned, _seed_limit() - seeds)
	seeds += earned
	news += "\nSeeds: +%d  (you have %d)" % [earned, seeds]

	_grow_weeds()
	var thick := _weeds().filter(func(w: Weed) -> bool: return w.blocks()).size()
	if thick > 0:
		news += "\nWeeds: %d %s to hoe" % [thick, "patch" if thick == 1 else "patches"]

	prep_left = _round_time()

	# Chasing rabbits off before they finish a carrot wins time; doing badly loses it.
	var change := 0.0
	if share >= good_score:
		change = score_seconds
	elif share < poor_score:
		change = -score_seconds
	prep_left = maxf(prep_left + change, shortest_prep)
	news += "\nChased off early: %d of %d (%d%%)" % [_chased_early, _wave_size, floori(share * 100.0)]
	if change > 0.0:
		news += "  +%d seconds!" % score_seconds
	elif change < 0.0:
		news += "  -%d seconds" % score_seconds
	_prep_total = prep_left
	var whose := "Robot's" if turn == 1 else "Your"
	_finish_round(news, "%s wave %d results" % [whose, wave - 1])


## A player has lost every carrot.
func _game_over() -> void:
	if demo:
		_new_match()
		return
	_out[turn] = true
	for rabbit: Rabbit in _rabbits():
		rabbit.queue_free()
	var who := "The robot's" if turn == 1 else "Your"
	_finish_round("%s carrots are all gone!\nFinal score: %d,  waves survived: %d" % [who, score, wave - 1],
			"Out of carrots!")


## Shows how the wave went and hands the garden to whoever is next.
func _finish_round(news: String, title: String) -> void:
	_saved[turn] = _snapshot()
	if demo:
		_show_report(news)
		_card_title.text = title
		return
	# Over when neither has a round left, or you are out and the robot is already ahead.
	if (_done(0) and _done(1)) or (_out[0] and _saved[1].score > _saved[0].score):
		_final_screen()
		return
	var played := turn  # handing over changes turn
	var next := 1 - turn
	if _done(next):
		next = turn
	if next != turn:
		_hand_over(next)
	var up: String
	if next == 0:
		up = "Your turn: wave %d  (%d seconds to get ready)" % [wave, ceili(prep_left)]
	elif _out[0]:
		up = "The robot plays on: wave %d" % wave
	else:
		up = "Next: the robot's wave %d" % wave
	# Once you have both played the same wave, say who did better at it.
	if played == 1 and not _out[0]:
		var verdict := _verdict()
		title = verdict[0]
		news = verdict[1]  # the robot's own seeds and weeds are left off
	_show_report(news + "\n\n" + up, "Start" if next == 0 else "Watch")
	_card_title.text = title


## Title and score line comparing the wave you and the robot have both just played.
func _verdict() -> Array:
	var you := _saved[0]
	var robot := _saved[1]
	if _out[1]:
		return ["You did better!", "The robot lost its garden. You still have yours."]
	var mine: int = you._round_points
	var theirs: int = robot._round_points
	var title := "It's a draw!"
	if mine != theirs:
		title = "You did better!" if mine > theirs else "The robot did better!"
	return [title, "Wave %d:  You +%d   -   Robot +%d\nTotal:  You %d   -   Robot %d"
			% [robot.wave - 1, mine, theirs, you.score, robot.score]]


## Out of carrots, or has played every round.
func _done(who: int) -> bool:
	return _out[who] or (_rounds > 0 and _saved[who].wave > _rounds)


func _final_screen() -> void:
	phase = Phase.OVER
	_cursor.hide()
	_farmer.set_process(false)
	var you := _saved[0]
	var robot := _saved[1]
	var record: bool = you.score > best_score
	best_score = maxi(best_score, you.score)
	_card_title.text = "It's a tie!" if you.score == robot.score else ("You win!" if you.score > robot.score else "The robot wins!")
	var lines := [
		"Points:  You %d   -   Robot %d" % [you.score, robot.score],
		"Your best: %d%s" % [best_score, "  (new!)" if record else ""],
		"",
		"Waves survived:  You %d   -   Robot %d" % [you.wave - 1, robot.wave - 1],
		"Rabbits chased off:  You %d   -   Robot %d" % [you.shooed, robot.shooed],
		"Carrots planted:  You %d   -   Robot %d" % [you._planted, robot._planted],
		"Carrots eaten:  You %d   -   Robot %d" % [you._lost, robot._lost],
	]
	if _solo:
		_card_title.text = "Out of carrots!" if _out[0] else "Game complete!"
		lines = [
			"Points: %d" % you.score,
			"Your best: %d%s" % [best_score, "  (new!)" if record else ""],
			"",
			"Waves survived: %d" % (you.wave - 1),
			"Rabbits chased off: %d" % you.shooed,
			"Carrots planted: %d" % you._planted,
			"Carrots eaten: %d" % you._lost,
		]
	_card_button.text = "Play again"
	_start_finale(you.score, robot.score)
	_goal.hide()
	_picks.hide()
	_card_text.text = "\n".join(lines)
	_card.show()


## The winner dances with the bunnies. Both do in a tie, and you do when playing alone.
func _start_finale(yours: int, robots: int) -> void:
	var winners: Array[Texture2D] = []
	if _solo or yours >= robots:
		winners.append(Farmer.LOOKS[farmer_look])
	if not _solo and robots >= yours:
		winners.append(Farmer.ROBOT)
	_finale = Finale.new()
	_hud.add_child(_finale)
	_hud.move_child(_finale, _card.get_index())  # behind the card
	_finale.start(winners)


## A copy of the current player's garden and numbers.
func _snapshot() -> Dictionary:
	var saved := {}
	for key: String in OWN:
		saved[key] = get(key)
	saved.carrots = _carrots().map(func(c: Carrot) -> Dictionary:
		return {"at": c.grid_pos, "eaten": c.eaten, "watered": c.watered})
	saved.weeds = _weeds().map(func(w: Weed) -> Dictionary: return {"at": w.grid_pos, "level": w.level})
	saved.stands = _farmer.grid_pos
	return saved


## Puts away the current garden and brings out the other player's.
func _hand_over(next: int) -> void:
	_saved[turn] = _snapshot()
	turn = next
	for c: Carrot in _carrots():
		c.remove_from_group("carrots")
		c.queue_free()
	for w: Weed in _weeds():
		_clear_weed(w)
	var saved := _saved[turn]
	for was: Dictionary in saved.weeds:
		_add_weed(was.at, was.level)
	for key: String in OWN:
		set(key, saved[key])
	for was: Dictionary in saved.carrots:
		var carrot := Carrot.new()
		carrot.grid_pos = was.at
		carrot.eaten = was.eaten
		carrot.watered = was.watered
		carrot.add_to_group("carrots")
		_world.add_child(carrot)
	_ground.grow(bed)
	_farmer.grid_pos = saved.stands
	_job = ""
	_farmer.progress = 0.0
	_dress_farmer()


## Sets the farmer up as whoever's turn it is.
func _dress_farmer() -> void:
	computer = turn == 1
	_farmer.auto = computer
	_farmer.auto_target = _farmer.grid_pos
	_bot.target = _farmer.grid_pos
	_farmer.tag = "CPU" if computer else "YOU"
	_farmer.tag_color = Color("ff6a50") if computer else Color.WHITE
	_farmer.speed_scale = cpu_walk if computer else 1.0
	_farmer.cooldown_scale = 1.0 / cpu_skill if computer else 1.0
	if computer:
		_farmer.set_robot()
	else:
		_farmer.set_look(farmer_look)
	_farmer.position = Iso.to_screen(_farmer.grid_pos)
	_farmer.queue_redraw()


func _plant(tile: Vector2i) -> void:
	var carrot := Carrot.new()
	carrot.grid_pos = Vector2(tile)
	carrot.add_to_group("carrots")
	_world.add_child(carrot)
	var weed := _weed_at(tile)
	if weed:
		_clear_weed(weed)
	seeds -= 1
	_planted += 1


func _carrot_at(tile: Vector2i) -> Carrot:
	for c: Carrot in _carrots():
		if Vector2i(c.grid_pos) == tile:
			return c
	return null


func _weeds() -> Array:
	return get_tree().get_nodes_in_group("weeds").filter(
		func(w: Node) -> bool: return not w.is_queued_for_deletion())


func _weed_at(tile: Vector2i) -> Weed:
	for w: Weed in _weeds():
		if Vector2i(w.grid_pos) == tile:
			return w
	return null


func _add_weed(at: Vector2, level: int) -> void:
	var weed := Weed.new()
	weed.grid_pos = at
	weed.level = level
	weed.add_to_group("weeds")
	_world.add_child(weed)


func _clear_weed(weed: Weed) -> void:
	weed.remove_from_group("weeds")
	weed.queue_free()


## Bed tiles with neither a carrot nor a weed.
func _bare_tiles() -> Array:
	var tiles := []
	for x in range(bed.position.x, bed.end.x):
		for y in range(bed.position.y, bed.end.y):
			var tile := Vector2i(x, y)
			if _carrot_at(tile) == null and _weed_at(tile) == null:
				tiles.append(tile)
	return tiles


func _sow_weeds(count: int, level: int) -> void:
	var tiles := _bare_tiles()
	for i in mini(count, tiles.size()):
		_add_weed(Vector2(tiles.pop_at(_rng.randi_range(0, tiles.size() - 1))), level)


## Between waves: flowering weeds spread, sprouts flower, and new ones come up.
func _grow_weeds() -> void:
	_rng.seed = match_seed + wave * 77
	var bare := _bare_tiles()
	for weed: Weed in _weeds():
		if not weed.blocks():
			weed.grow()
			continue
		var near := bare.filter(func(t: Vector2i) -> bool: return Vector2(t).distance_to(weed.grid_pos) < 1.1)
		if not near.is_empty() and _rng.randf() < weed_spread:
			var tile: Vector2i = near[_rng.randi_range(0, near.size() - 1)]
			bare.erase(tile)
			_add_weed(Vector2(tile), 1)
	_sow_weeds(new_weeds, 1)


func _add_scenery() -> void:
	# Only what's used, plus a little greenery out of the way.
	_add_prop(preload("res://art/pack/well.png"), Vector2(945, 220), 0.34, Vector2(142, 340))
	_add_prop(preload("res://art/pack/apple_tree.png"), Vector2(345, 190), 0.22, Vector2(285, 560))
	_add_prop(preload("res://art/pack/bush.png"), Vector2(950, 420), 0.35, Vector2(98, 150))


## anchor is the pixel in the picture that sits on the ground at "at".
func _add_prop(texture: Texture2D, at: Vector2, size: float, anchor: Vector2) -> void:
	var prop := Sprite2D.new()
	prop.texture = texture
	prop.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prop.centered = false
	prop.offset = -anchor
	prop.scale = Vector2.ONE * size
	prop.position = at
	_world.add_child(prop)


func _carrots() -> Array:
	return get_tree().get_nodes_in_group("carrots").filter(
		func(c: Node) -> bool: return not c.is_queued_for_deletion())


func _rabbits() -> Array:
	return get_tree().get_nodes_in_group("rabbits").filter(
		func(r: Node) -> bool: return not r.is_queued_for_deletion())


func _spawn_rabbit() -> void:
	# Anywhere around the edge of the field.
	var far := Iso.SIZE - 0.5
	var along := _rng.randf_range(0.0, Iso.SIZE - 1.0)
	var spots := [Vector2(far, along), Vector2(along, far), Vector2(along, -0.5), Vector2(-0.5, along)]
	var rabbit := Rabbit.new()
	rabbit.grid_pos = spots[_rng.randi_range(0, spots.size() - 1)]
	rabbit.speed = rabbit_speed + speed_per_wave * (wave - 1)
	rabbit.appetite = 1.0 + appetite_per_wave * (wave - 1)
	rabbit.add_to_group("rabbits")
	rabbit.carrot_eaten.connect(func() -> void: _lost += 1)
	_world.add_child(rabbit)


func _update_hud() -> void:
	_update_timer_bar()
	var who := "Robot" if turn == 1 else "You"
	var text := "%s    Score: %d" % [who, score]
	if not demo and not _solo:
		var them: int = _saved[1 - turn].score
		text += "  (%s: %d)" % ["you" if turn == 1 else "robot", them]
	text += "    Carrots: %d    Seeds: %d" % [_carrots().size(), seeds]
	_status.text = text
	_menu_button.text = "Stop demo" if demo else "Restart"
	_menu_button.visible = not _intro
	_fast_button.visible = computer and phase != Phase.OVER
	_go_button.visible = not computer and phase == Phase.PREP and not _carrots().is_empty()
	var bonus := _early_bonus()
	_go_button.text = "Bring on the rabbits!" + ("  +%d" % bonus if bonus > 0 else "")
	_seed_box.visible = phase != Phase.OVER
	_seed_box.queue_redraw()


## The most seed anyone can hold: a row of the bed and one spare.
func _seed_limit() -> int:
	return bed.size.x + 1


## A packet of seeds, one slot each, emptying as they are planted.
func _draw_seeds() -> void:
	var slots := maxi(_seed_limit(), seeds)
	var frame := Rect2(0, 0, maxf(slots * 40.0 + 20.0, 200.0), 90)
	_seed_box.draw_rect(frame, Color("4a3524"))
	_seed_box.draw_rect(frame, Color("e3b54a"), false, 3.0)
	_seed_box.draw_string(ThemeDB.fallback_font, Vector2(12, 30), "Seeds left: %d" % seeds,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
	for i in slots:
		_seed_box.draw_set_transform(Vector2(30 + i * 40, 62), 0.5, Vector2(0.7, 1.0))
		_seed_box.draw_circle(Vector2.ZERO, 17.0, Color("ffd45a") if i < seeds else Color("2e2014"))
		if i < seeds:
			_seed_box.draw_circle(Vector2(-5, -6), 4.0, Color("fff3c4"))
	_seed_box.draw_set_transform(Vector2.ZERO)


## The big bar: a countdown between waves, rabbits still to go during one.
func _update_timer_bar() -> void:
	_timer_bar.visible = phase == Phase.PREP or phase == Phase.WAVE
	if phase == Phase.PREP:
		_timer_bar.value = prep_left / _prep_total
		if prep_left > 0.0:
			_timer_text.text = "Wave %d starts in %d seconds" % [wave, ceili(prep_left)]
		else:
			_timer_text.text = "Plant a carrot to start wave %d" % wave
		_timer_fill.bg_color = Color("d9483b") if prep_left <= 10.0 else Color("3f8f2c")
	elif phase == Phase.WAVE:
		var left := _to_spawn + _rabbits().filter(func(r: Rabbit) -> bool: return not r.fleeing).size()
		_timer_bar.value = float(left) / maxi(_wave_size, 1)
		_timer_text.text = "Wave %d: %d of %d rabbits still to chase off" % [wave, left, _wave_size]
		_timer_fill.bg_color = Color("c97a1e")


## The start screens: offer a demo, pick a farmer, who to play and how long, then the Ready card.
func _show_intro() -> void:
	_show_report("Do you want to watch a demo first?", "No")
	_intro = true
	_intro_step = 0
	_card_title.text = "Carrot Farmer"
	_demo_button.show()


func _show_farmer_choice() -> void:
	_show_report("", "Next")
	_intro_step = 1
	_card_title.text = "Choose your farmer"
	_card_text.hide()
	_picks.show()
	_back_button.show()
	_pick(farmer_look)


func _show_mode_choice() -> void:
	_show_report("Do you want to compete with the robot?", "Yes")
	_intro_step = 2
	_solo = false  # may have come back from the next screen
	_out[1] = false
	_card_title.text = "Meet the robot"
	_robot_picture.show()
	_back_button.show()
	_solo_button.show()


func _show_length_choice() -> void:
	_show_report("How long do you want the game to be?")
	_intro_step = 3
	_rounds = 0
	_card_title.text = "Game length"
	_card_button.hide()
	_back_button.show()
	for button in _length_buttons:
		button.show()


func _choose_length(rounds: int) -> void:
	_rounds = rounds
	_close_report()


## One start screen back.
func _go_back() -> void:
	if _intro_step == 1:
		_show_intro()
	elif _intro_step == 2:
		_show_farmer_choice()
	else:
		_show_mode_choice()


func _show_report(message: String, button := "Continue") -> void:
	phase = Phase.REPORT
	_ready_card = false
	_orders.clear()
	_goal.hide()
	_card_button.text = button
	_robot_picture.hide()
	_card_button.show()
	for length in _length_buttons:
		length.hide()
	_solo_button.hide()
	_back_button.hide()
	_demo_button.hide()
	_card_text.show()
	_card_title.text = "Round results"
	_picks.hide()
	_card_text.text = message
	_card_time = 0.0
	_card.show()
	_farmer.set_process(false)
	_cursor.hide()


## The robot counts as already out, so every turn is yours.
func _play_alone() -> void:
	_solo = true
	_out[1] = true
	_close_report()


func _pick(which: int) -> void:
	farmer_look = which
	_farmer.set_look(which)
	for i in _pick_buttons.size():
		_pick_buttons[i].button_pressed = i == which


func _close_report() -> void:
	if _intro and _intro_step == 0:
		_show_farmer_choice()
		return
	if _intro and _intro_step == 1:
		_show_mode_choice()
		return
	if _intro and _intro_step == 2:
		_show_length_choice()
		return
	if _intro and _rounds == 0:
		_rounds = LENGTHS.Medium  # Enter was pressed instead of a button
	# Your results lead to one more card, so your round never starts by surprise.
	if not _ready_card and not computer:
		_intro = false
		_show_report("Your turn", "Go!")
		_card_title.text = "Ready for round %d%s?" % [wave, " of %d" % _rounds if _rounds > 0 else ""]
		_ready_card = true
		return
	phase = Phase.PREP
	_orders.clear()
	_start_requested = false
	_card.hide()
	_farmer.set_process(true)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	_hud = hud
	add_child(hud)
	for label: Label in [_status, _card_text]:
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", Color("33261a"))
		label.add_theme_constant_override("outline_size", 8)
	hud.add_child(_status)
	_seed_box.position = Vector2(20, 612)
	_seed_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seed_box.draw.connect(_draw_seeds)
	hud.add_child(_seed_box)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("33261a")
	back.set_corner_radius_all(10)
	back.set_border_width_all(3)
	back.border_color = Color("33261a")
	_timer_fill.set_corner_radius_all(10)
	_timer_fill.set_border_width_all(3)
	_timer_fill.border_color = Color("33261a")
	_timer_bar.add_theme_stylebox_override("background", back)
	_timer_bar.add_theme_stylebox_override("fill", _timer_fill)
	_timer_bar.show_percentage = false
	_timer_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_bar.max_value = 1.0
	_timer_bar.step = 0.0
	_timer_bar.position = Vector2(370, 658)
	_timer_bar.size = Vector2(520, 48)
	hud.add_child(_timer_bar)
	_timer_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_timer_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer_text.add_theme_color_override("font_outline_color", Color("33261a"))
	_timer_text.add_theme_constant_override("outline_size", 6)
	_timer_text.add_theme_font_size_override("font_size", 26)
	_timer_bar.add_child(_timer_text)

	_status.position = Vector2(20, 14)
	_status.add_theme_font_size_override("font_size", 30)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("4a3524")
	panel_style.border_color = Color("e3b54a")
	panel_style.set_border_width_all(5)
	panel_style.set_corner_radius_all(18)
	panel_style.set_content_margin_all(32)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", panel_style)
	_card_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_text.add_theme_font_size_override("font_size", 30)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.add_theme_font_size_override("font_size", 48)
	_card_title.add_theme_color_override("font_color", Color("ffd45a"))
	column.add_child(_card_title)

	# Two picture buttons for choosing the farmer.
	_picks.alignment = BoxContainer.ALIGNMENT_CENTER
	_picks.add_theme_constant_override("separation", 40)
	column.add_child(_picks)
	var chosen := panel_style.duplicate() as StyleBoxFlat
	chosen.bg_color = Color("7a5a2e")
	chosen.set_content_margin_all(10)
	var plain := chosen.duplicate() as StyleBoxFlat
	plain.bg_color = Color("3a2a1c")
	plain.border_color = Color("6b5236")
	for i in Farmer.LOOKS.size():
		var button := Button.new()
		button.icon = Farmer.LOOKS[i]
		button.text = ["Boy", "Girl"][i]
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 28)
		for look: String in ["normal", "hover"]:
			button.add_theme_stylebox_override(look, plain)
		for look: String in ["pressed", "hover_pressed"]:
			button.add_theme_stylebox_override(look, chosen)
		button.pressed.connect(_pick.bind(i))
		_picks.add_child(button)
		_pick_buttons.append(button)
	_robot_picture.texture = Farmer.ROBOT
	_robot_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_robot_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_robot_picture.custom_minimum_size = Vector2(0, 220)
	column.add_child(_robot_picture)
	column.add_child(_card_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	_dress_button(_back_button, "Back", 32, row, _go_back)
	_dress_button(_solo_button, "No", 32, row, _play_alone)
	_dress_button(_card_button, "Continue", 32, row, _press_card)
	_dress_button(_demo_button, "Yes", 32, row, func() -> void:
		demo = true
		_reload())
	for length: String in LENGTHS:
		var choice := Button.new()
		_dress_button(choice, length, 32, row, _choose_length.bind(LENGTHS[length]))
		choice.hide()
		_length_buttons.append(choice)
	_dress_button(_menu_button, "Restart", 28, hud, _new_match)
	_menu_button.position = Vector2(1100, 8)
	_dress_button(_fast_button, "Fast >>", 28, hud, func() -> void: pass)
	_fast_button.toggle_mode = true
	_fast_button.position = Vector2(930, 8)
	_dress_button(_go_button, "Bring on the rabbits!", 26, hud, func() -> void: _start_requested = true)
	_go_button.position = Vector2(915, 654)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.add_child(panel)
	_card.hide()
	hud.add_child(_card)


## A big, finger-friendly button.
func _dress_button(button: Button, text: String, size: int, parent: Node, action: Callable) -> void:
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", size)
	var looks := {"normal": "7a5a2e", "hover": "93702f", "pressed": "b8892f", "hover_pressed": "b8892f"}
	for look: String in looks:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(looks[look])
		box.border_color = Color("e3b54a")
		box.set_border_width_all(3)
		box.set_corner_radius_all(12)
		box.content_margin_left = 22
		box.content_margin_right = 22
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		button.add_theme_stylebox_override(look, box)
	button.pressed.connect(action)
	parent.add_child(button)


## The card's main button does what Enter used to.
func _press_card() -> void:
	if phase == Phase.OVER or demo:
		if demo and phase == Phase.REPORT:
			_close_report()
		else:
			_new_match()
	elif phase == Phase.REPORT:
		_close_report()


func _add_controls() -> void:
	var controls := {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"shoo": [KEY_SPACE],
		"plant": [KEY_E],
		"start_wave": [KEY_ENTER, KEY_KP_ENTER],
		"restart": [KEY_R],
		"demo": [KEY_P],
		"fast": [KEY_F],
	}
	for action: String in controls:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in controls[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
