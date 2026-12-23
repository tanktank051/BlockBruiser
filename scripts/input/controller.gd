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
var center: Vector2
var piece: Piece

func begin(index: int, source: int, game: GameManager) -> bool:
	if owner != NONE or not game.hand[index]:
		return false
	owner = source
	slot = index
	piece = game.hand[index]
	at = (Vector2i.ONE*Balance.SIZE-piece.bounds)/2
	update(game.board)
	return true

func point(pos: Vector2, origin: Vector2, unit: float, board: BoardModel):
	center = pos
	if owner >= 0:
		center.y -= unit*(piece.bounds.y*0.5+Balance.TOUCH_LIFT)
	at = Vector2i(((center-origin)/unit-Vector2(piece.bounds)*0.5).round())
	update(board)

func step(delta: Vector2i, board: BoardModel):
	at = (at+delta).clamp(Vector2i.ZERO,Vector2i.ONE*Balance.SIZE-piece.bounds)
	update(board)

func update(board: BoardModel):
	valid = board.fits(piece,at)
	clear = {}
	if valid:
		var extra := {}
		for p in piece.cells:
			extra[at+p] = piece.color
		clear = board.lines(extra).cells

func reset():
	owner = NONE
	slot = -1
	piece = null
	clear = {}
