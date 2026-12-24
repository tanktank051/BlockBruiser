extends RefCounted

static func apply(piece: Piece) -> Piece:
	if not piece: return null
	var cells: Array[Vector2i]
	var changed := false
	for p in piece.cells:
		var q := Vector2i(piece.bounds.y-1-p.y,p.x)
		if not piece.cells.has(q): changed = true
		cells.append(q)
	if not changed: return null
	var result := piece.copy()
	result.reshape(cells)
	return result
