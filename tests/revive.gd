extends SceneTree

var checks := 0
var failures := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr(label)

func _init():
	run.call_deferred()

func run():
	var game := GameManager.new()
	game.restart()
	check(game.revive().is_empty(),"cannot revive while playing")
	var moves := [Vector2i(0,0),Vector2i(3,0),Vector2i(0,1),Vector2i(2,1),Vector2i(5,1),Vector2i(2,2),Vector2i(4,2),Vector2i(0,3),Vector2i(3,3)]
	for i in moves.size():
		check(not game.play(i%3,moves[i]).is_empty(),"opening move")
	check(game.combo.level==4 and game.score.value==1032 and game.tray_index==3,"four clears in nine moves")
	for piece in game.generator.pool:

		game.restart()
		game.hand = [null,piece,null]
		for y in 8:
			for x in 8:
				if x!=y or piece.count==1: game.board.occupied[Vector2i(x,y)] = Color.RED
		check(not game.can_continue(),"blocked "+piece.id)
		game.over = true
		game.combo.advance(1)
		game.stats.lines = 7
		game.score.value = 1234
		var cleared := game.revive()
		check(cleared.size() in range(1,11) and game.board.occupied.size()+cleared.size()==(64 if piece.count==1 else 56),"limited pocket")
		check(game.can_continue() and not game.over and game.hand[1]==piece,"legal move "+piece.id)
		check(game.score.value==1234 and game.stats.lines==7 and game.combo.level==0,"retain progress")
		game.over = true
		check(game.revive().is_empty() and game.over,"only once")
	var ui = preload("res://scenes/main/main.tscn").instantiate()
	ui.save.sound = false
	ui.save.best = 99999
	root.add_child(ui)
	await process_frame
	ui.pointer(Vector2(400,200),PieceController.MOUSE,false,false)
	check(ui.watcher.target==Vector2(400,200),"cursor")
	ui.pointer(ui.slots[0].get_center(),0,true,false)
	ui.pointer(ui.origin+Vector2(190,230),0,false,false)
	check(ui.watcher.target==ui.drag.target(ui.origin,ui.unit),"touch piece")
	ui.cancel(false)
	ui.game = game
	game.revived = false
	ui.update_actions()
	ui.pointer(ui.revive_button.get_center(),0,true,false)
	check(game.revived and not game.over and ui.platform.active and ui.watcher.visible,"button")
	ui.restart()
	check(not game.revived and ui.rescue_cells.is_empty() and game.score.value==0,"new chance")
	for mobile in [true,false]:
		var watcher = ui.watcher
		watcher.rng.seed = 13
		var area := Vector2(640,1168) if mobile else Vector2(1280,720)
		watcher.arrange(Vector2(40,50),560,mobile,area)
		watcher.blocked.clear()
		var peek := false
		var inside := false
		var outside := false
		var ticks := 0
		var flights := 0
		for i in 6000:
			watcher.mood.wake()
			ticks += 1
			var dragging := i >= 4500
			if dragging: watcher.target = watcher.finish
			watcher.advance(0.02,dragging,5 if dragging else 4)
			if watcher.elapsed == 0:
				check(ticks>=250 and ticks<=400,"5-8 seconds between departures")
				flights += 1
				ticks = 0
			if watcher.peek!=0 and watcher.elapsed>watcher.travel: peek=true
			if Rect2(120,130,400,400).has_point(watcher.position): inside=true
			if not Rect2(40,50,560,560).has_point(watcher.position): outside=true
		check(flights>=15 and flights<=24,"flight frequency")
		check(peek and inside and outside,"free flight and peeking")
		watcher.arrange(Vector2(40,50),560,mobile,area)
		for i in 30: watcher.advance(0.02,false,3)
		check(watcher.dance==0,"no dance at smash")
		for i in 30: watcher.advance(0.02,false,4)
		check(is_equal_approx(watcher.dance,0.63),"brutal dance")
		for i in 30: watcher.advance(0.02,false,5)
		check(watcher.dance==1 and watcher.scale.x!=watcher.scale.y,"bruiser bounce")
		for i in 30: watcher.advance(0.02,false,0)
		check(watcher.dance==0 and watcher.scale.x==watcher.scale.y,"dance settles")
	print(checks," opening, revive and watcher checks, ",failures," failures")
	quit(int(failures>0))
