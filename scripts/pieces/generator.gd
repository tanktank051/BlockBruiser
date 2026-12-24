class_name PieceGenerator
extends RefCounted

var rng := RandomNumberGenerator.new()
var pool: Array[Piece]
var total := 0

func _init(fixed_seed: int = -1):
	if fixed_seed >= 0:
		rng.seed = fixed_seed
	for key in Balance.POOL:
		var data: Array = Balance.POOL[key]
		var rows: PackedStringArray = data[0].split("/")
		var shape: Array[Vector2i]
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "1":
					shape.append(Vector2i(x,y))
		for i in data[3]:
			var piece := Piece.new(key+str(i),shape,Balance.COLORS[data[2]],data[1])
			pool.append(piece)
			total += piece.weight
			for j in shape.size():
				shape[j] = Vector2i(piece.bounds.y-1-shape[j].y,shape[j].x)

func opening(index: int) -> Array[Piece]:
	if index >= Balance.OPENING.size(): return deal()
	var result: Array[Piece]
	for id in Balance.OPENING[index]:
		for piece in pool:
			if piece.id == id:
				result.append(piece.copy())
				break
	return result

func deal() -> Array[Piece]:
	var result: Array[Piece]
	while result.size() < 3:
		var ticket := rng.randi_range(1,total)
		for p in pool:
			ticket -= p.weight
			if ticket <= 0:
				if result.size() < 2 or p.id != result[0].id or p.id != result[1].id:
					result.append(p.copy())
				break
	return result
