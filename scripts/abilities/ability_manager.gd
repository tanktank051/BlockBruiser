extends RefCounted
const A = preload("res://resources/balance/abilities.gd")
const Hammer = preload("res://scripts/abilities/hammer.gd")
const Lightning = preload("res://scripts/abilities/lightning.gd")
const Rotate = preload("res://scripts/abilities/rotate.gd")
const Cut = preload("res://scripts/abilities/cut.gd")

static func selectable(piece: Piece, id: int) -> bool:
	if not piece: return false
	if id==A.ROTATE: return Rotate.apply(piece)!=null
	return id==A.CUT and piece.count>1

static func available(game, id: int) -> bool:
	if game.over or game.paused or id<0 or id>=A.COST.size() or game.energy.value<A.COST[id]: return false
	if not game.rescues.is_empty() and not id in game.rescues: return false
	if id>=A.LIGHTNING: return not game.board.occupied.is_empty()
	for piece in game.hand:
		if selectable(piece,id): return true
	return false

static func use(game, id: int, slot: int, removed: Array) -> Dictionary:
	if not available(game,id) or slot<0 or slot>=game.hand.size(): return {}
	var piece: Piece = game.hand[slot]
	if not selectable(piece,id): return {}
	var next := Rotate.apply(piece) if id==A.ROTATE else Cut.apply(piece,removed)
	if not next: return {}
	game.hand[slot] = next
	game.energy.value -= A.COST[id]
	game.stats.used += 1
	game.evaluate()
	return {"id":id,"slot":slot,"old":piece}

static func area(id: int, at: Vector2i, vertical: bool) -> Rect2i:
	if not Rect2i(0,0,Balance.SIZE,Balance.SIZE).has_point(at): return Rect2i()
	if id==A.HAMMER: return Hammer.area(at)
	if id==A.LIGHTNING: return Lightning.area(at,vertical)
	return Rect2i()

static func victims(board: BoardModel, region: Rect2i) -> Dictionary:
	var cells := {}
	for p in board.occupied:
		if region.has_point(p): cells[p] = board.occupied[p]
	return cells

static func strike(game,id: int,at: Vector2i,vertical: bool) -> Dictionary:
	if not available(game,id): return {}
	var region := area(id,at,vertical)
	var cells := victims(game.board,region)
	if cells.is_empty(): return {}
	for p in cells: game.board.occupied.erase(p)
	game.energy.value -= A.COST[id]
	game.stats.used += 1
	game.stats.destroyed += cells.size()
	game.evaluate()
	return {"id":id,"cells":cells,"area":region,"vertical":vertical}
