extends RefCounted
const Config = preload("res://resources/balance/abilities.gd")

static func apply(piece: Piece, removed: Array) -> Piece:
	if not piece or removed.is_empty() or removed.size()>Config.MAX_CUT or removed.size()>=piece.count: return null
	var cells := piece.cells.duplicate()
	for p in removed:
		if not cells.has(p): return null
		cells.erase(p)
	var min_pos := piece.bounds
	var connected: Array[Vector2i] = [cells[0]]
	var i := 0
	while i<connected.size():
		var p := connected[i]
		min_pos = min_pos.min(p)
		for dir in [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]:
			var q: Vector2i = p+dir
			if q in cells and not q in connected: connected.append(q)
		i += 1
	if connected.size()!=cells.size(): return null
	for j in cells.size(): cells[j] -= min_pos
	var result := piece.copy()
	result.reshape(cells)
	return result
