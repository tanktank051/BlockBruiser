class_name GameManager
extends RefCounted

const ComboManager = preload("res://scripts/scoring/combo_manager.gd")
const RunStats = preload("res://scripts/scoring/run_stats.gd")
const Energy = preload("res://scripts/energy/energy_manager.gd")
var energy: Energy
var combo: ComboManager
var stats: RunStats
var generator := PieceGenerator.new()
var board: BoardModel
var score: ScoreManager
var hand: Array[Piece]
var over := false
var paused := false
var tray_index := 0
var revived := false
var rescues := []
const Solver = preload("res://scripts/abilities/last_stand.gd")

func evaluate():
	rescues.clear()
	if not board.has_move(hand):
		rescues = Solver.new().options(board,hand,energy.value)
		over = rescues.is_empty()
	else: over = false

func surrender():
	if not rescues.is_empty() and not paused:
		rescues.clear()
		over = true

func restart():
	rescues.clear()
	energy = Energy.new()
	board = BoardModel.new()
	combo = ComboManager.new()
	stats = RunStats.new()
	score = ScoreManager.new()
	revived = false
	tray_index = 0
	hand = generator.opening(tray_index)
	over = false
	paused = false

func can_continue() -> bool:
	return not over and (not rescues.is_empty() or board.has_move(hand))

func play(slot: int, at: Vector2i) -> Dictionary:
	if paused or over or not hand[slot]:
		return {}
	var piece := hand[slot]
	var result := board.place(piece,at)
	if result.is_empty():
		return {}
	result.combo = combo.advance(result.count)
	stats.track(result.count,result.combo)
	result.energy = energy.gain(result.count,combo.level,board.occupied.is_empty())
	stats.earned += result.energy
	stats.destroyed += result.cells.size()
	score.add(piece.count,result.combo.bonus)
	hand[slot] = null
	result.refill = hand.count(null) == 3
	if result.refill:
		tray_index += 1
		hand = generator.opening(tray_index)
	evaluate()
	return result

func revive() -> Dictionary:
	if not over or revived: return {}
	var removed := board.rescue(hand)
	if removed.is_empty(): return {}
	revived = true
	over = false
	combo = ComboManager.new()
	return removed
