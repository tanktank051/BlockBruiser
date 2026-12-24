extends SceneTree

class MemorySave extends SaveManager:
	func _init():
		sound = false
		introduced = false
	func persist(): pass

var ui = preload("res://scenes/main/main.tscn").instantiate()

func _init():
	run.call_deferred()

func place(i: int,at: Vector2i):
	ui.pick(i,PieceController.KEYBOARD)
	ui.drag.at = at
	ui.drop()

func run():
	ui.save = MemorySave.new()
	root.add_child(ui)
	await process_frame
	assert(ui.guide.active and ui.guide.slot==0)
	place(0,Vector2i(1,2))
	assert(ui.guide.slot==-1 and not ui.save.introduced)
	ui.restart()
	place(1,Vector2i(0,4))
	assert(ui.guide.slot==0 and ui.guide.goal==Vector2i(5,4))
	place(0,ui.guide.goal)
	assert(ui.save.introduced and not ui.guide.active and ui.guide.remaining>0)
	assert(ui.game.energy.value==20)
	ui.restart()
	assert(not ui.guide.active and ui.guide.remaining==0)
	ui.save.introduced = false
	ui.restart()
	place(0,Vector2i(0,0))
	assert(ui.guide.slot==1 and ui.guide.goal==Vector2i(3,0))
	ui.guide.advance(ui,26)
	assert(not ui.guide.active)
	place(1,Vector2i(3,0))
	assert(ui.save.introduced)
	print("Meeting OK")
	quit()
