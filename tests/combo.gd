extends SceneTree

var checks := 0
var failures := 0
var game := GameManager.new()

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr(label)

func place(lines: int) -> Dictionary:
	game.board.occupied.clear()
	for y in lines:
		for x in 7:
			game.board.occupied[Vector2i(x,y)] = Color.RED
	for piece in game.generator.pool:
		if piece.id == "three1": game.hand[0] = piece.copy()
	var before := game.score.value
	var old_level := game.combo.level
	var old_safe := game.combo.safe
	var old_streak := game.combo.streak
	var predicted := game.combo.preview(lines)
	check(game.combo.level==old_level and game.combo.safe==old_safe and game.combo.streak==old_streak,"pure preview")
	var result := game.play(0,Vector2i(7,0))
	check(result.count==lines and result.combo==predicted,"preview and commit")
	check(game.score.value-before==3+predicted.bonus,"cell points remain fixed")
	return result.combo

func _init():
	game.restart()
	check(place(0).level==0,"no series yet")
	check(place(2).bonus==200 and game.combo.level==1,"one increase per move")
	check(place(0).safe==1,"first miss")
	var before := game.score.value
	check(game.play(1,Vector2i(-1,0)).is_empty() and game.combo.safe==1,"invalid move")
	game.paused = true
	check(game.play(1,Vector2i.ZERO).is_empty() and game.score.value==before,"paused")
	game.paused = false
	check(place(0).warning and game.combo.safe==0 and game.combo.level==1,"last chance")
	check(place(1).bonus==200 and game.combo.safe==2,"recovery")
	check(place(1).level==3,"smash")
	check(place(2).bonus==800,"brutal double")
	check(place(3).bonus==1500 and game.combo.level==5,"bruiser triple")
	for i in 10:
		var state := place(1)
		check(state.level==5 and not state.up and state.bonus==500,"hold")
	check(game.stats.lines==19 and game.stats.best_combo==5 and game.stats.longest_streak==15,"run stats")
	place(0)
	place(0)
	check(place(0).lost and game.combo.streak==0 and game.combo.level==0,"third miss resets")
	check(place(1).bonus==100 and game.stats.longest_streak==15,"new streak")
	game.restart()
	check(game.stats.lines==0 and game.stats.best_combo==0 and game.stats.longest_streak==0 and game.combo.level==0,"restart")
	print(checks," combo checks, ",failures," failures")
	quit(int(failures>0))
