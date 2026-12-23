class_name PieceController
extends RefCounted

const NONE := -3
const KEYBOARD := -2
const MOUSE := -1
var owner := NONE
var slot := -1
var at := Vector2i.ZERO
var valid := false
var clear := {}
var line_count := 0
var center: Vector2
var piece: Piece
var tilt := 0.0
var spin := 0.0
var lag := Vector2.ZERO
var last_target := Vector2.ZERO
var tracking := false
var pressed_at := Vector2.ZERO
var armed := false

# Motion only affects rendering. Release always commits the projected cell.
func animate(target: Vector2, unit: float, dt: float):
	if not tracking:
		last_target = target
		tracking = true
	var motion := ((target-last_target)/unit).limit_length(1.6)
	last_target = target
	lag = (lag-motion*0.28).limit_length(0.23)*exp(-17.0*dt)
	spin = clampf(spin+motion.x*2.35+motion.y*0.65,-4.5,4.5)
	var remaining := minf(dt,0.12)
	while remaining > 0.0:
		var step_time := minf(remaining,1.0/120.0)
		spin -= (225.0*tilt+13.0*spin)*step_time
		tilt = clampf(tilt+spin*step_time,-0.15,0.15)
		remaining -= step_time

func grid_center(origin: Vector2, unit: float) -> Vector2:
	return origin+(Vector2(at)+Vector2(piece.bounds)*0.5)*unit

func target(origin: Vector2, unit: float) -> Vector2:
	var grid := grid_center(origin,unit)
	if owner == KEYBOARD: return grid
	if not valid: return center
	var distance := center.distance_to(grid)/unit
	return grid.lerp(center,0.10+0.38*smoothstep(0.12,0.68,distance))

func begin(index: int, source: int, game: GameManager) -> bool:
	if owner != NONE or not game.hand[index]:
		return false
	owner = source
	armed = source < 0
	spin = -0.85
	slot = index
	piece = game.hand[index]
	at = (Vector2i.ONE*Balance.SIZE-piece.bounds)/2
	update(game.board)
	return true

func point(pos: Vector2, origin: Vector2, unit: float, board: BoardModel):
	center = pos
	if owner >= 0:
		# A tap on the tray must never place a tall piece on the bottom rows.
		if not armed and pos.distance_to(pressed_at) > unit*0.22:
			armed = true
		center.y -= unit*(piece.bounds.y*0.5+Balance.TOUCH_LIFT)
		if not armed:
			valid = false
			clear = {}
			line_count = 0
			at = Vector2i(-10,-10)
			return
	var raw := (center-origin)/unit-Vector2(piece.bounds)*0.5
	var nearest := Vector2i(raw.round())
	# Small dead band at cell boundaries avoids fingertip jitter.
	var band := 0.60 if owner >= 0 else 0.545
	if valid:
		if absf(raw.x-at.x) < band: nearest.x = at.x
		if absf(raw.y-at.y) < band: nearest.y = at.y
	if owner >= 0:
		var edge := nearest.clamp(Vector2i.ZERO,Vector2i.ONE*Balance.SIZE-piece.bounds)
		if raw.distance_to(Vector2(edge)) < 0.72: nearest = edge
	if nearest == at: return
	at = nearest
	update(board)

func step(delta: Vector2i, board: BoardModel):
	at = (at+delta).clamp(Vector2i.ZERO,Vector2i.ONE*Balance.SIZE-piece.bounds)
	update(board)

func update(board: BoardModel):
	valid = board.fits(piece,at)
	clear = {}
	line_count = 0
	if valid:
		var extra := {}
		for p in piece.cells:
			extra[at+p] = piece.color
		var result := board.lines(extra)
		clear = result.cells
		line_count = result.count

func reset():
	owner = NONE
	tracking = false
	valid = false
	tilt = 0.0
	spin = 0.0
	lag = Vector2.ZERO
	slot = -1
	piece = null
	clear = {}
	line_count = 0
