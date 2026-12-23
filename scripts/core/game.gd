class_name GameManager
extends RefCounted

var generator := PieceGenerator.new()
var board: BoardModel
var score: ScoreManager
var hand: Array[Piece]
var over := false
var paused := false

func restart():
	board = BoardModel.new()
	score = ScoreManager.new()
	hand = generator.deal(true)
	over = false
	paused = false

func can_continue() -> bool:
	return board.has_move(hand)

func play(slot: int, at: Vector2i) -> Dictionary:
	if paused or over or not hand[slot]:
		return {}
	var piece := hand[slot]
	var result := board.place(piece,at)
	if result.is_empty():
		return {}
	score.add(piece.count,result.count)
	hand[slot] = null
	result.refill = hand.count(null) == 3
	if result.refill:
		hand = generator.deal()
	over = not can_continue()
	return result
