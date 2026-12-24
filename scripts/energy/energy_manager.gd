extends RefCounted

const Rules = preload("res://resources/balance/energy.gd")
var value := 0

func gain(lines: int, level: int, perfect: bool) -> int:
	if lines<=0: return 0
	var last := Rules.LINES.size()-1
	var amount: int = Rules.LINES[mini(last,lines)]+maxi(0,lines-last)*Rules.EXTRA
	amount += Rules.COMBO[level]+(Rules.PERFECT if perfect else 0)
	amount = mini(Rules.CAP-value,amount)
	value += amount
	return amount
