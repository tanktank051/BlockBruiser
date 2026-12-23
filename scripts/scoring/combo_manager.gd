extends RefCounted

const Config = preload("res://resources/balance/combo.gd")
var level := 0
var safe := 0
var streak := 0

# Preview and commit use the same transition. Only legal placements consume moves.
func preview(lines: int) -> Dictionary:
	var next := level
	var reserve := safe
	var length := streak
	if lines > 0:
		next = mini(level+1,Config.MAX_LEVEL)
		reserve = Config.SAFE_MOVES
		length += 1
	elif reserve > 0:
		reserve -= 1
	else:
		next = 0
		length = 0
	return {
		"level":next, "safe":reserve, "streak":length,
		"up":next>level, "lost":next<level,
		"warning":safe>0 and reserve==0 and next>0,
		"multiplier":Config.MULTIPLIERS[next],
		"bonus":lines*Balance.LINE_POINTS*Config.MULTIPLIERS[next]
	}

func advance(lines: int) -> Dictionary:
	var result := preview(lines)
	level = result.level
	safe = result.safe
	streak = result.streak
	return result
