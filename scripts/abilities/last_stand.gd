extends RefCounted

const M = preload("res://scripts/abilities/ability_manager.gd")
const A = M.A
var seen := {}

func options(board: BoardModel, hand: Array, energy: int) -> Array:
	var result := []
	for id in [A.HAMMER,A.LIGHTNING,A.ROTATE,A.CUT]:
		if energy<A.COST[id]: continue
		seen.clear()
		if search(board,hand,energy,id): result.append(id)
	return result

# Only the piece eventually placed needs editing. Clearing and editing commute.
func search(board: BoardModel, hand: Array, energy: int, first := -1) -> bool:
	if first<0 and board.has_move(hand): return true
	if first<0 and energy<A.COST.min(): return false
	if first in [-1,A.HAMMER] and energy>=A.COST[A.HAMMER]:
		for piece in hand:
			if piece and piece.bounds.x<=A.HAMMER_SIZE and piece.bounds.y<=A.HAMMER_SIZE: return true
		if strike_path(board,hand,energy,A.HAMMER): return true
	if first in [-1,A.LIGHTNING] and energy>=A.COST[A.LIGHTNING]:
		if strike_path(board,hand,energy,A.LIGHTNING): return true
	for piece in hand:
		if not piece: continue
		var signature := 0
		for p in piece.cells: signature |= 1<<(p.x+p.y*Balance.SIZE)
		var key := [signature,first,board.occupied.keys()]
		if seen.get(key,-1)>=energy: continue
		seen[key]=energy
		if first in [-1,A.ROTATE] and energy>=A.COST[A.ROTATE]:
			var turned := M.Rotate.apply(piece)
			if turned and search(board,[turned],energy-A.COST[A.ROTATE]): return true
		if first in [-1,A.CUT] and energy>=A.COST[A.CUT]:
			for i in piece.count:
				for j in range(i,piece.count):
					var cut := [piece.cells[i]]
					if i!=j: cut.append(piece.cells[j])
					var edited := M.Cut.apply(piece,cut)
					if edited and search(board,[edited],energy-A.COST[A.CUT]): return true
	return false

func strike_path(board: BoardModel,hand: Array,energy: int,id: int) -> bool:
	var n := Balance.SIZE
	var regions := []
	if id==A.LIGHTNING:
		for i in n:
			for vertical in [true,false]:
				regions.append(M.Lightning.area(Vector2i(i,i),vertical))
	else:
		for y in n-A.HAMMER_SIZE+1:
			for x in n-A.HAMMER_SIZE+1:
				regions.append(Rect2i(Vector2i(x,y),Vector2i.ONE*A.HAMMER_SIZE))
	for rect in regions:
		var after := BoardModel.new()
		after.occupied = board.occupied.duplicate()
		for p in M.victims(board,rect): after.occupied.erase(p)
		if after.occupied.size()<board.occupied.size() and search(after,hand,energy-A.COST[id]): return true
	return false
