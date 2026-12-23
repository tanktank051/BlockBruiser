class_name Piece
extends RefCounted

var id: String
var color: Color
var weight: int
var cells: Array[Vector2i]
var bounds: Vector2i
var count: int:
	get: return cells.size()

func _init(key: String, shape: Array[Vector2i], tint: Color, bias: int):
	id = key
	color = tint
	weight = bias
	reshape(shape)

func reshape(shape: Array[Vector2i]):
	cells = shape.duplicate()
	bounds = Vector2i.ZERO
	for p in cells:
		bounds = bounds.max(p + Vector2i.ONE)

func copy() -> Piece:
	return Piece.new(id,cells,color,weight)
