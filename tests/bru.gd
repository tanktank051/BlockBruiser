extends SceneTree

class MemorySave extends SaveManager:
	func _init():
		sound = false
		best = 1
	func persist(): pass

var failures := 0
var checks := 0

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		printerr(label)

func _init(): run.call_deferred()

func run():
	var ui = preload("res://scenes/main/main.tscn").instantiate()
	ui.save = MemorySave.new()
	root.add_child(ui)
	ui.set_process(false)
	var w = ui.watcher
	var m = w.mood
	ui._process(0.35)
	var p: Vector2 = w.position
	ui.pointer(p,-1,true,false)
	check(m.joy>0,"tap")
	ui.pointer(p,-1,true,false)
	ui.pointer(p,-1,true,false)
	check(m.sad>0,"three pokes")
	for dx in [-18,18,-18,18]:
		ui.pointer(p+Vector2(dx,0),-1,false,false)
	check(m.love>0 and m.sad==0,"pet")
	check(ui.game.score.value==0 and ui.drag.slot==-1,"pet does not play")
	m.idle=19.9
	ui._process(0.2)
	check(m.asleep,"idle sleep")
	var elapsed: float = w.elapsed
	ui._process(2)
	check(w.elapsed==elapsed,"sleep holds flight")
	ui.pointer(p,0,true,false)
	check(not m.asleep,"wake on touch")
	ui.pointer(ui.slots[0].get_center(),0,true,false)
	check(ui.drag.slot==0,"tray wins")
	ui.cancel(false)
	ui.pick(0,PieceController.KEYBOARD)
	ui.drop()
	check(m.confetti>0 and m.stars>0,"record")
	ui._process(1.5)
	ui.pick(1,PieceController.KEYBOARD)
	ui.drag.at = Vector2i.ZERO
	ui.drop()
	check(m.confetti==0,"record once")
	ui.restart()
	for y in range(3):
		for x in range(7):
			ui.game.board.occupied[Vector2i(x,y)] = Color.RED
	for piece in ui.game.generator.pool:
		if piece.id=="three1": ui.game.hand[0]=piece.copy()
	ui.pick(0,PieceController.KEYBOARD)
	ui.drag.at=Vector2i(7,0)
	ui.drop()
	check(m.spin>0 and m.stars>0,"triple")
	ui._process(0.38)
	check(absf(w.face.get_shader_parameter("flip")+PI)<0.01,"flip halfway")
	ui._process(0.5)
	check(m.spin==0,"flip done")
	ui.restart()
	for y in 8:
		for x in 8:
			if x!=y and x!=(y+1)%8: ui.game.board.occupied[Vector2i(x,y)] = Color.RED
	ui.game.hand[0]=ui.game.generator.pool[0]
	ui.pick(0,PieceController.KEYBOARD)
	ui.drag.at=Vector2i.ZERO
	ui.drop()
	check(m.danger and m.defeated,"danger and loss")
	ui._process(0.1)
	check(w.face.get_shader_parameter("tears")==1.0,"tears")
	ui.revive()
	check(not m.defeated and m.revive>0 and not m.danger,"revival")
	ui.restart()
	check(not m.asleep and m.revive==0 and m.spin==0 and m.love==0,"reset")
	print(checks," Living Bru checks, ",failures," failures")
	quit(int(failures>0))
