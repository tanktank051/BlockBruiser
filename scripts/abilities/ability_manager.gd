extends RefCounted
const A = preload("res://resources/balance/abilities.gd")
const Rotate = preload("res://scripts/abilities/rotate.gd")
const Cut = preload("res://scripts/abilities/cut.gd")

static func selectable(piece: Piece, id: int) -> bool:
	if not piece: return false
	if id==A.ROTATE: return Rotate.apply(piece)!=null
	return id==A.CUT and piece.count>1

static func available(game, id: int) -> bool:
	if game.over or game.paused or id<0 or id>=2 or game.energy.value<A.COST[id]: return false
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
	return {"id":id,"slot":slot,"old":piece}
