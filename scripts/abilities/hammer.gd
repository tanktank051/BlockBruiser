extends RefCounted

const A = preload("res://resources/balance/abilities.gd")
static func area(at: Vector2i) -> Rect2i:
	var size := Vector2i.ONE*A.HAMMER_SIZE
	return Rect2i((at-size/2).clamp(Vector2i.ZERO,Vector2i.ONE*Balance.SIZE-size),size)
