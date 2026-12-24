extends RefCounted

static func area(at: Vector2i, vertical: bool) -> Rect2i:
	var n := Balance.SIZE
	if vertical: return Rect2i(at.x,0,1,n)
	return Rect2i(0,at.y,n,1)
