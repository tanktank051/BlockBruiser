extends SceneTree

class MemorySave extends SaveManager:
	func _init():
		sound = false
		practice_seen = false
	func persist(): pass

var ui = preload("res://scenes/main/main.tscn").instantiate()
func _init(): run.call_deferred()

func tap(rect: Rect2):
	ui.pointer(rect.get_center(),0,true,false)
	ui.pointer(rect.get_center(),0,false,true)

func run():
	ui.save = MemorySave.new()
	root.add_child(ui)
	await process_frame
	var w = ui.watcher
	w.start = w.blocked[0].position
	w.finish = w.start
	w.bend = w.start
	w.target = w.start
	w.modulate.a = 0.2
	w.advance(0.02,true)
	assert(w.modulate.a==1 and w.z_index>ui.z_index)
	var game = ui.game
	for i in 2:
		ui.pick(i,PieceController.KEYBOARD)
		ui.drag.at = Vector2i(i*3,0)
		ui.drop()
	var p = ui.practice
	var b = ui.powers
	assert(p.offer)
	tap(p.invite)
	assert(p.saved==game)
	for i in 4:
		await process_frame
		assert(p.lesson==i and not ui.game.board.has_move(ui.game.hand),"lesson %d" % i)
		assert(ui.game.board.lines().count==0)
		tap(b.buttons[i])
		if i<2: tap(ui.slots[0])
		if i==1:
			b.toggle(ui,Vector2i.RIGHT)
			tap(b.ok)
			assert(ui.game.energy.value==45)
			b.toggle(ui,Vector2i.ZERO)
			tap(b.ok)
		elif i>=2:
			tap(b.ok)
			assert(ui.game.stats.used==0)
			if i==2: tap(b.flip)
			tap(Rect2(ui.cell(Vector2i(5,3) if i==2 else Vector2i(3,3)),Vector2.ONE))
			tap(b.ok)
		assert(ui.game.stats.used==1 and ui.game.energy.value==0)
		assert(ui.game.board.fits(ui.game.hand[0],p.GOALS[i].position))
		ui.pick(0,PieceController.KEYBOARD)
		ui.drag.at = p.GOALS[i].position
		ui.drop()
		assert(p.delay>0)
		p.advance(ui,1.3)
	assert(ui.game==game and game.score.value==108 and ui.save.best==108 and game.energy.value==20)
	ui.pause_toggle()
	tap(p.replay)
	assert(p.saved==game)
	tap(p.leave)
	assert(ui.game==game and not game.paused)
	print("Practice OK")
	quit()
