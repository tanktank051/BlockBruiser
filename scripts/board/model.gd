class_name BoardModel
extends RefCounted

const N := Balance.SIZE
var occupied := {}

func fits(piece: Piece, at: Vector2i) -> bool:
	if at.x < 0 or at.y < 0 or at.x + piece.bounds.x > N or at.y + piece.bounds.y > N:
		return false
	for offset in piece.cells:
		if occupied.has(at+offset):
			return false
	return true

func has_move(hand: Array) -> bool:
	for piece in hand:
		if piece:
			for y in N:
				for x in N:
					if fits(piece,Vector2i(x,y)):
						return true
	return false

# Evaluate both axes against one snapshot, including optional preview.
func lines(extra := {}) -> Dictionary:
	var cleared := {}
	var count := 0
	for axis in [Vector2i.RIGHT,Vector2i.DOWN]:
		for i in N:
			var start := Vector2i(axis.y,axis.x)*i
			var full := true
			for j in N:
				var p: Vector2i = start+axis*j
				if not occupied.has(p) and not extra.has(p):
					full = false
					break
			if full:
				count += 1
				for j in N:
					var p: Vector2i = start+axis*j
					cleared[p] = occupied.get(p,extra.get(p))
	return {"count":count,"cells":cleared}

func place(piece: Piece, at: Vector2i) -> Dictionary:
	if not fits(piece,at):
		return {}
	for offset in piece.cells:
		occupied[at+offset] = piece.color
	var result := lines()
	for p in result.cells:
		occupied.erase(p)
	return result
