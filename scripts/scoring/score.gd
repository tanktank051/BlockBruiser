class_name ScoreManager
extends RefCounted

var value := 0
var multiplier := 1

func add(cells: int, lines: int):
	value += (cells*Balance.CELL_POINTS + lines*Balance.LINE_POINTS)*multiplier
