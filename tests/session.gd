extends SceneTree

class MemorySave extends SaveManager:
	func _init():
		best = 0
		sound = false
	func persist(): pass

var ui = preload("res://scenes/main/main.tscn").instantiate()
var failures := 0

func check(ok: bool, message: String):
	if not ok:
		failures += 1
		printerr(message)

func _init():
	run.call_deferred()

func run():
	ui.save = MemorySave.new()
	ui.game.generator = PieceGenerator.new(413)
	root.add_child(ui)
	await process_frame
	var n := ui.get_child_count()
	ui.pick(0,PieceController.MOUSE)
	ui.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(ui.drag.slot == -1 and ui.game.board.occupied.is_empty(),"focus")
	ui.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
	ui.pick(2,PieceController.MOUSE)
	ui.drag.point(Vector2.ZERO,ui.origin,ui.unit,ui.game.board)
	ui.drop()
	check(ui.returning > 0 and ui.game.board.occupied.is_empty(),"return")
	ui.pause_toggle()
	check(ui.game.paused and not ui.platform.active,"pause")
	ui.pause_toggle()
	var moves := 0
	var lines := 0
	for i in 20:
		while not ui.game.over and moves < 3000:
			if not ui.game.rescues.is_empty():
				ui.end_run()
				break
			var found := false
			for slot in 3:
				var p = ui.game.hand[slot]
				if not p: continue
				for y in 8:
					for x in 8:
						var at := Vector2i(x,y)
						if ui.game.board.fits(p,at):
							ui.pick(slot,PieceController.KEYBOARD)
							ui.drag.at = at
							ui.drag.update(ui.game.board)
							if ui.drag.clear.size(): lines += 1
							ui.drop()
							moves += 1
							found = true
							break
					if found: break
				if found: break
			if not found: break
		check(ui.game.over and not ui.platform.active,"game over")
		await process_frame
		var best: int = ui.save.best
		ui.pointer(ui.action.get_center(),PieceController.MOUSE,true,false)
		check(ui.save.best==best and best>0 and ui.game.score.value==0 and not ui.game.over,"restart")
		check(ui.effects.is_empty() and ui.get_child_count()==n,"cleanup")
	print("20 games, ",moves," moves, ",lines," clearing moves, ",failures," failures")
	quit(int(failures>0))
