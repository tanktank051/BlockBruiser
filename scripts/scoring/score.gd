class_name ScoreManager
extends RefCounted

var value := 0

func add(cells: int, line_bonus: int):
	value += cells*Balance.CELL_POINTS + line_bonus
