## Grid <-> screen maths shared by everything on the isometric field.
## Cell centres are whole numbers from (0, 0) to (SIZE - 1, SIZE - 1).
class_name Iso

const SIZE := 8
const HALF_W := 48.0
const HALF_H := 24.0
const ORIGIN := Vector2(640, 110)


static func to_screen(g: Vector2) -> Vector2:
	return ORIGIN + Vector2((g.x - g.y) * HALF_W, (g.x + g.y) * HALF_H)


## The grid position under a point on screen.
static func to_grid(screen: Vector2) -> Vector2:
	var d := screen - ORIGIN
	return Vector2(d.x / HALF_W + d.y / HALF_H, d.y / HALF_H - d.x / HALF_W) / 2.0


## Turns a direction on screen (e.g. "up") into a direction on the grid.
static func dir_to_grid(s: Vector2) -> Vector2:
	return Vector2(s.x + s.y, s.y - s.x).normalized()
