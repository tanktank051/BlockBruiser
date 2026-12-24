extends RefCounted

var earned := 0
var destroyed := 0
var used := 0
var lines := 0
var best_combo := 0
var longest_streak := 0

func track(cleared: int, state: Dictionary):
	lines += cleared
	if cleared:
		best_combo = maxi(best_combo,state.multiplier)
		longest_streak = maxi(longest_streak,state.streak)
